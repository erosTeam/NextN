import { common } from '@kit.AbilityKit'
import { util } from '@kit.ArkTS'
import { preferences } from '@kit.ArkData'
import { TranslationKeys } from '../settings/TranslationKeys'
import {
  LLM_CONSUMER_MANGA_TRANSLATION,
  LlmConsumerBinding,
  LlmSourceProfile,
} from '../model/LlmSourceProfile'
import { LlmSourceProfileRepository } from '../storage/LlmSourceProfileRepository'
import {
  COMIC_TRANSLATION_DEFAULT_SOURCE_LANGUAGE,
  COMIC_TRANSLATION_DEFAULT_TARGET_LANGUAGE,
  COMIC_VISUAL_ROUTE_LOCAL,
  ComicTranslationLanguages,
  ComicVisualProviderSettings,
  ComicVisualProviderSettingsSnapshot,
  TORII_DEFAULT_MODEL_ID,
  TORII_FONT_NOTO,
} from './ComicVisualProviderSettings'
import {
  MangaWebSettings,
  MangaWebSettingsSnapshot,
} from './MangaWebSettings'
import {
  MangaTranslatorUiAccount,
  MangaTranslatorUiAccountStore,
} from './MangaTranslatorUiAccountStore'
import {
  ToriiWholePageCredential,
  ToriiWholePageSecretStore,
} from '../services/ToriiWholePageSecretStore'

export const DEFAULT_COMIC_CONFIGURATION_ID: string = 'default'
export const MAX_COMIC_TRANSLATION_CONFIGURATIONS: number = 16
export const MAX_COMIC_TRANSLATION_CONFIGURATION_NAME: number = 60

const MAX_CONFIGURATIONS_CHARS: number = 131072
const MAX_CONFIGURATION_SECRETS_CHARS: number = 262144

export class ComicTranslationConfiguration {
  configurationId: string = DEFAULT_COMIC_CONFIGURATION_ID
  configurationName: string = ''
  route: string = COMIC_VISUAL_ROUTE_LOCAL
  sourceLanguage: string = COMIC_TRANSLATION_DEFAULT_SOURCE_LANGUAGE
  targetLanguage: string = COMIC_TRANSLATION_DEFAULT_TARGET_LANGUAGE
  multimodalTranslationEnabled: boolean = true
  toriiModelId: string = TORII_DEFAULT_MODEL_ID
  toriiFontId: string = TORII_FONT_NOTO
  koharuUrl: string = ''
  selfHostedUrl: string = ''
  sourceProfileId: string = ''
  modelId: string = ''
  reasoningEffort: string = ''

  copy(): ComicTranslationConfiguration {
    const out: ComicTranslationConfiguration = new ComicTranslationConfiguration()
    out.configurationId = this.configurationId
    out.configurationName = this.configurationName
    out.route = this.route
    out.sourceLanguage = this.sourceLanguage
    out.targetLanguage = this.targetLanguage
    out.multimodalTranslationEnabled = this.multimodalTranslationEnabled
    out.toriiModelId = this.toriiModelId
    out.toriiFontId = this.toriiFontId
    out.koharuUrl = this.koharuUrl
    out.selfHostedUrl = this.selfHostedUrl
    out.sourceProfileId = this.sourceProfileId
    out.modelId = this.modelId
    out.reasoningEffort = this.reasoningEffort
    return out
  }
}

export class ComicTranslationConfigurationSecrets {
  toriiApiKey: string = ''
  koharuToken: string = ''
  selfHostedUsername: string = ''
  selfHostedPassword: string = ''

  copy(): ComicTranslationConfigurationSecrets {
    const out: ComicTranslationConfigurationSecrets = new ComicTranslationConfigurationSecrets()
    out.toriiApiKey = this.toriiApiKey
    out.koharuToken = this.koharuToken
    out.selfHostedUsername = this.selfHostedUsername
    out.selfHostedPassword = this.selfHostedPassword
    return out
  }
}

export class ComicTranslationConfigurationsSnapshot {
  activeId: string = DEFAULT_COMIC_CONFIGURATION_ID
  items: ComicTranslationConfiguration[] = []

  active(): ComicTranslationConfiguration {
    for (let i: number = 0; i < this.items.length; i++) {
      if (this.items[i].configurationId === this.activeId) {
        return this.items[i]
      }
    }
    if (this.items.length > 0) {
      return this.items[0]
    }
    return new ComicTranslationConfiguration()
  }
}

type SecretMap = Record<string, ComicTranslationConfigurationSecrets>

/**
 * Named comic translation configurations backed by NextN's existing flat active keys.
 * Non-secret metadata stays in COMIC_TRANSLATION_CONFIGURATIONS; credentials live exclusively
 * in COMIC_TRANSLATION_CONFIGURATION_SECRETS (encrypted backup only).
 * Switching/editing always mirrors the active configuration into the live flat settings stores
 * so every runtime consumer stays consistent without a separate lookup path.
 */
export class ComicTranslationConfigurations {
  private static writeTail: Promise<void> = Promise.resolve()

  static normalizeName(raw: string): string {
    return raw.replace(/[\r\n\t]/g, '').trim().slice(0, MAX_COMIC_TRANSLATION_CONFIGURATION_NAME)
  }

  static async load(
    context: common.UIAbilityContext,
  ): Promise<ComicTranslationConfigurationsSnapshot> {
    const store: preferences.Preferences = await preferences.getPreferences(
      context,
      TranslationKeys.VISUAL_STORE,
    )
    // Validate before migration, active-ID repair or any change to live credentials.
    const secretMap: SecretMap = ComicTranslationConfigurations.readSecrets(store)
    const items: ComicTranslationConfiguration[] = ComicTranslationConfigurations.readItems(store)
    let activeId: string = store.getSync(
      TranslationKeys.COMIC_TRANSLATION_ACTIVE_CONFIGURATION_ID,
      DEFAULT_COMIC_CONFIGURATION_ID,
    ) as string
    if (items.length === 0) {
      const initial: ComicTranslationConfiguration =
        await ComicTranslationConfigurations.captureLiveMetadata(
          context,
          DEFAULT_COMIC_CONFIGURATION_ID,
          '',
        )
      const secrets: ComicTranslationConfigurationSecrets =
        await ComicTranslationConfigurations.captureLiveSecrets(context)
      secretMap[initial.configurationId] = secrets
      await ComicTranslationConfigurations.writeAll(store, [initial], initial.configurationId, secretMap)
      const snap: ComicTranslationConfigurationsSnapshot =
        new ComicTranslationConfigurationsSnapshot()
      snap.activeId = initial.configurationId
      snap.items = [initial]
      return snap
    }
    if (!ComicTranslationConfigurations.containsId(items, activeId)) {
      activeId = items[0].configurationId
      store.putSync(TranslationKeys.COMIC_TRANSLATION_ACTIVE_CONFIGURATION_ID, activeId)
      store.flushSync()
    }
    const snap: ComicTranslationConfigurationsSnapshot =
      new ComicTranslationConfigurationsSnapshot()
    snap.activeId = activeId
    snap.items = items
    return snap
  }

  static syncActive(context: common.UIAbilityContext): Promise<void> {
    return ComicTranslationConfigurations.enqueue(async (): Promise<void> => {
      const snap: ComicTranslationConfigurationsSnapshot =
        await ComicTranslationConfigurations.load(context)
      const store: preferences.Preferences = await preferences.getPreferences(
        context,
        TranslationKeys.VISUAL_STORE,
      )
      const secrets: SecretMap = ComicTranslationConfigurations.readSecrets(store)
      const idx: number = ComicTranslationConfigurations.indexOfId(snap.items, snap.activeId)
      if (idx < 0) {
        return
      }
      const existing: ComicTranslationConfiguration = snap.items[idx]
      snap.items[idx] = await ComicTranslationConfigurations.captureLiveMetadata(
        context,
        existing.configurationId,
        existing.configurationName,
      )
      secrets[existing.configurationId] =
        await ComicTranslationConfigurations.captureLiveSecrets(context)
      await ComicTranslationConfigurations.writeAll(store, snap.items, snap.activeId, secrets)
    })
  }

  static async switchTo(
    context: common.UIAbilityContext,
    targetId: string,
  ): Promise<ComicTranslationConfigurationsSnapshot> {
    let result: ComicTranslationConfigurationsSnapshot =
      new ComicTranslationConfigurationsSnapshot()
    await ComicTranslationConfigurations.enqueue(async (): Promise<void> => {
      const snap: ComicTranslationConfigurationsSnapshot =
        await ComicTranslationConfigurations.load(context)
      if (targetId === snap.activeId) {
        result = snap
        return
      }
      const targetIdx: number = ComicTranslationConfigurations.indexOfId(snap.items, targetId)
      if (targetIdx < 0) {
        throw new Error('Comic translation configuration not found')
      }
      const store: preferences.Preferences = await preferences.getPreferences(
        context,
        TranslationKeys.VISUAL_STORE,
      )
      const secrets: SecretMap = ComicTranslationConfigurations.readSecrets(store)
      const currentIdx: number = ComicTranslationConfigurations.indexOfId(snap.items, snap.activeId)
      if (currentIdx >= 0) {
        const current: ComicTranslationConfiguration = snap.items[currentIdx]
        snap.items[currentIdx] = await ComicTranslationConfigurations.captureLiveMetadata(
          context,
          current.configurationId,
          current.configurationName,
        )
        secrets[current.configurationId] =
          await ComicTranslationConfigurations.captureLiveSecrets(context)
      }
      const target: ComicTranslationConfiguration = snap.items[targetIdx]
      await ComicTranslationConfigurations.writeAll(store, snap.items, target.configurationId, secrets, context, target)
      snap.activeId = target.configurationId
      result = snap
    })
    return result
  }

  static async create(
    context: common.UIAbilityContext,
    rawName: string,
  ): Promise<ComicTranslationConfigurationsSnapshot> {
    const name: string = ComicTranslationConfigurations.normalizeName(rawName)
    if (name.length === 0) {
      throw new Error('Configuration name is required')
    }
    let result: ComicTranslationConfigurationsSnapshot =
      new ComicTranslationConfigurationsSnapshot()
    await ComicTranslationConfigurations.enqueue(async (): Promise<void> => {
      const snap: ComicTranslationConfigurationsSnapshot =
        await ComicTranslationConfigurations.load(context)
      if (snap.items.length >= MAX_COMIC_TRANSLATION_CONFIGURATIONS) {
        throw new Error('Configuration limit reached')
      }
      const store: preferences.Preferences = await preferences.getPreferences(
        context,
        TranslationKeys.VISUAL_STORE,
      )
      const secrets: SecretMap = ComicTranslationConfigurations.readSecrets(store)
      const currentIdx: number = ComicTranslationConfigurations.indexOfId(snap.items, snap.activeId)
      if (currentIdx >= 0) {
        const current: ComicTranslationConfiguration = snap.items[currentIdx]
        snap.items[currentIdx] = await ComicTranslationConfigurations.captureLiveMetadata(
          context,
          current.configurationId,
          current.configurationName,
        )
        secrets[current.configurationId] =
          await ComicTranslationConfigurations.captureLiveSecrets(context)
      }
      const fresh: ComicTranslationConfiguration = new ComicTranslationConfiguration()
      fresh.configurationId = util.generateRandomUUID(true)
      fresh.configurationName = name
      fresh.targetLanguage = ComicTranslationLanguages.normalizeTarget(snap.active().targetLanguage)
      const freshSecrets: ComicTranslationConfigurationSecrets =
        new ComicTranslationConfigurationSecrets()
      snap.items.push(fresh)
      secrets[fresh.configurationId] = freshSecrets
      await ComicTranslationConfigurations.writeAll(store, snap.items, fresh.configurationId, secrets, context, fresh)
      snap.activeId = fresh.configurationId
      result = snap
    })
    return result
  }

  static async rename(
    context: common.UIAbilityContext,
    id: string,
    rawName: string,
  ): Promise<ComicTranslationConfigurationsSnapshot> {
    const name: string = ComicTranslationConfigurations.normalizeName(rawName)
    if (name.length === 0) {
      throw new Error('Configuration name is required')
    }
    let result: ComicTranslationConfigurationsSnapshot =
      new ComicTranslationConfigurationsSnapshot()
    await ComicTranslationConfigurations.enqueue(async (): Promise<void> => {
      const snap: ComicTranslationConfigurationsSnapshot =
        await ComicTranslationConfigurations.load(context)
      const idx: number = ComicTranslationConfigurations.indexOfId(snap.items, id)
      if (idx < 0) {
        throw new Error('Comic translation configuration not found')
      }
      snap.items[idx].configurationName = name
      const store: preferences.Preferences = await preferences.getPreferences(
        context,
        TranslationKeys.VISUAL_STORE,
      )
      const secrets: SecretMap = ComicTranslationConfigurations.readSecrets(store)
      await ComicTranslationConfigurations.writeAll(store, snap.items, snap.activeId, secrets)
      result = snap
    })
    return result
  }

  static async remove(
    context: common.UIAbilityContext,
    id: string,
  ): Promise<ComicTranslationConfigurationsSnapshot> {
    let result: ComicTranslationConfigurationsSnapshot =
      new ComicTranslationConfigurationsSnapshot()
    await ComicTranslationConfigurations.enqueue(async (): Promise<void> => {
      const snap: ComicTranslationConfigurationsSnapshot =
        await ComicTranslationConfigurations.load(context)
      if (snap.items.length <= 1) {
        throw new Error('Cannot delete the last configuration')
      }
      const idx: number = ComicTranslationConfigurations.indexOfId(snap.items, id)
      if (idx < 0) {
        result = snap
        return
      }
      const store: preferences.Preferences = await preferences.getPreferences(
        context,
        TranslationKeys.VISUAL_STORE,
      )
      const secrets: SecretMap = ComicTranslationConfigurations.readSecrets(store)
      const deletingActive: boolean = snap.activeId === id
      snap.items.splice(idx, 1)
      const nextSecrets: SecretMap = {}
      const keys: string[] = Object.keys(secrets)
      for (let i: number = 0; i < keys.length; i++) {
        if (keys[i] !== id) {
          nextSecrets[keys[i]] = secrets[keys[i]]
        }
      }
      const nextActiveId: string = deletingActive ? snap.items[0].configurationId : snap.activeId
      await ComicTranslationConfigurations.writeAll(store, snap.items, nextActiveId, nextSecrets,
        context, deletingActive ? snap.items[0] : undefined)
      snap.activeId = nextActiveId
      result = snap
    })
    return result
  }

  static referencesSourceSync(
    context: common.UIAbilityContext,
    sourceProfileId: string,
  ): boolean {
    if (sourceProfileId.length === 0) {
      return false
    }
    try {
      const store: preferences.Preferences = preferences.getPreferencesSync(
        context,
        { name: TranslationKeys.VISUAL_STORE },
      )
      const items: ComicTranslationConfiguration[] = ComicTranslationConfigurations.readItems(store)
      for (let i: number = 0; i < items.length; i++) {
        if (items[i].sourceProfileId === sourceProfileId) {
          return true
        }
      }
    } catch (_) {
      return false
    }
    return false
  }

  private static enqueue(task: () => Promise<void>): Promise<void> {
    const next: Promise<void> = ComicTranslationConfigurations.writeTail.then(task, task)
    ComicTranslationConfigurations.writeTail = next.then(() => {}, () => {})
    return next
  }

  private static async captureLiveMetadata(
    context: common.UIAbilityContext,
    id: string,
    name: string,
  ): Promise<ComicTranslationConfiguration> {
    const visual: ComicVisualProviderSettingsSnapshot =
      await ComicVisualProviderSettings.load(context)
    const mtu: MangaWebSettingsSnapshot =
      await MangaWebSettings.load(context)
    const binding: LlmConsumerBinding =
      LlmSourceProfileRepository.currentBinding(LLM_CONSUMER_MANGA_TRANSLATION)
    const item: ComicTranslationConfiguration = new ComicTranslationConfiguration()
    item.configurationId = id
    item.configurationName = name
    item.route = visual.route
    item.sourceLanguage = visual.sourceLanguage
    item.targetLanguage = visual.targetLanguage
    item.multimodalTranslationEnabled = visual.multimodalTranslationEnabled
    item.toriiModelId = visual.toriiModelId
    item.toriiFontId = visual.toriiFontId
    item.koharuUrl = visual.koharuUrl
    item.selfHostedUrl = mtu.baseUrl
    item.sourceProfileId = binding.sourceProfileId
    item.modelId = binding.modelId
    item.reasoningEffort = binding.reasoningEffort
    return item
  }

  private static async captureLiveSecrets(
    context: common.UIAbilityContext,
  ): Promise<ComicTranslationConfigurationSecrets> {
    const torii: ToriiWholePageCredential = await ToriiWholePageSecretStore.read(context)
    const koharuToken: string = await ComicVisualProviderSettings.readKoharuToken(context)
    const mtu: MangaTranslatorUiAccount = await MangaTranslatorUiAccountStore.read(context)
    const out: ComicTranslationConfigurationSecrets = new ComicTranslationConfigurationSecrets()
    out.toriiApiKey = torii.toriiApiKey
    out.koharuToken = koharuToken
    out.selfHostedUsername = mtu.username
    out.selfHostedPassword = mtu.password
    return out
  }

  private static async applyToLive(
    context: common.UIAbilityContext,
    config: ComicTranslationConfiguration,
    secrets: ComicTranslationConfigurationSecrets,
  ): Promise<void> {
    const visual: ComicVisualProviderSettingsSnapshot = new ComicVisualProviderSettingsSnapshot()
    visual.route = config.route
    visual.sourceLanguage = ComicTranslationLanguages.normalizeSource(config.sourceLanguage)
    visual.targetLanguage = ComicTranslationLanguages.normalizeTarget(config.targetLanguage)
    visual.multimodalTranslationEnabled = config.multimodalTranslationEnabled
    visual.toriiModelId = config.toriiModelId
    visual.toriiFontId = config.toriiFontId
    visual.koharuUrl = config.koharuUrl
    await ComicVisualProviderSettings.save(context, visual)
    await ComicVisualProviderSettings.saveKoharuToken(context, secrets.koharuToken)

    const torii: ToriiWholePageCredential = new ToriiWholePageCredential()
    torii.toriiApiKey = secrets.toriiApiKey
    await ToriiWholePageSecretStore.save(context, torii)

    const mtu: MangaWebSettingsSnapshot = new MangaWebSettingsSnapshot()
    mtu.baseUrl = config.selfHostedUrl
    await MangaWebSettings.save(context, mtu)
    const mtuCred: MangaTranslatorUiAccount =
      secrets.selfHostedUsername.length > 0 && secrets.selfHostedPassword.length > 0
        ? MangaTranslatorUiAccount.account(
          secrets.selfHostedUsername,
          secrets.selfHostedPassword,
        )
        : new MangaTranslatorUiAccount()
    await MangaTranslatorUiAccountStore.save(context, mtuCred)

    const binding: LlmConsumerBinding = new LlmConsumerBinding()
    binding.consumerId = LLM_CONSUMER_MANGA_TRANSLATION
    const profiles: LlmSourceProfile[] = LlmSourceProfileRepository.currentProfiles()
    const profileExists: boolean = config.sourceProfileId.length > 0 &&
      profiles.some((p: LlmSourceProfile): boolean => p.sourceProfileId === config.sourceProfileId)
    if (profileExists) {
      binding.sourceProfileId = config.sourceProfileId
      binding.modelId = config.modelId
      binding.reasoningEffort = config.reasoningEffort
    }
    await LlmSourceProfileRepository.saveBinding(context, binding)
  }

  private static readItems(store: preferences.Preferences): ComicTranslationConfiguration[] {
    try {
      const raw: string = store.getSync(TranslationKeys.COMIC_TRANSLATION_CONFIGURATIONS, '') as string
      if (raw.length === 0 || raw.length > MAX_CONFIGURATIONS_CHARS) {
        return []
      }
      const parsed: Object = JSON.parse(raw) as Object
      if (!Array.isArray(parsed)) {
        return []
      }
      const out: ComicTranslationConfiguration[] = []
      const seen: Set<string> = new Set<string>()
      for (let i: number = 0; i < parsed.length && out.length < MAX_COMIC_TRANSLATION_CONFIGURATIONS; i++) {
        const entry: ComicTranslationConfiguration = parsed[i] as ComicTranslationConfiguration
        if (!entry || typeof entry.configurationId !== 'string' ||
          entry.configurationId.length === 0 || seen.has(entry.configurationId)) {
          continue
        }
        seen.add(entry.configurationId)
        const item: ComicTranslationConfiguration = new ComicTranslationConfiguration()
        item.configurationId = entry.configurationId
        item.configurationName = typeof entry.configurationName === 'string'
          ? ComicTranslationConfigurations.normalizeName(entry.configurationName)
          : ''
        item.route = typeof entry.route === 'string' ? entry.route : COMIC_VISUAL_ROUTE_LOCAL
        item.sourceLanguage = ComicTranslationLanguages.normalizeSource(
          typeof entry.sourceLanguage === 'string'
            ? entry.sourceLanguage
            : COMIC_TRANSLATION_DEFAULT_SOURCE_LANGUAGE,
        )
        item.targetLanguage = ComicTranslationLanguages.normalizeTarget(
          typeof entry.targetLanguage === 'string'
            ? entry.targetLanguage
            : COMIC_TRANSLATION_DEFAULT_TARGET_LANGUAGE,
        )
        item.multimodalTranslationEnabled = entry.multimodalTranslationEnabled !== false
        item.toriiModelId = typeof entry.toriiModelId === 'string' && entry.toriiModelId.length > 0
          ? entry.toriiModelId
          : TORII_DEFAULT_MODEL_ID
        item.toriiFontId = typeof entry.toriiFontId === 'string' && entry.toriiFontId.length > 0
          ? entry.toriiFontId
          : TORII_FONT_NOTO
        item.koharuUrl = typeof entry.koharuUrl === 'string' ? entry.koharuUrl : ''
        item.selfHostedUrl = typeof entry.selfHostedUrl === 'string' ? entry.selfHostedUrl : ''
        item.sourceProfileId = typeof entry.sourceProfileId === 'string'
          ? entry.sourceProfileId
          : ''
        item.modelId = typeof entry.modelId === 'string' ? entry.modelId : ''
        item.reasoningEffort = typeof entry.reasoningEffort === 'string'
          ? entry.reasoningEffort
          : ''
        out.push(item)
      }
      return out
    } catch (_) {
      return []
    }
  }

  private static readSecrets(store: preferences.Preferences): SecretMap {
    // A plaintext restore or an installation predating multiple profiles has no secret map.
    const secretKey: string = TranslationKeys.COMIC_TRANSLATION_CONFIGURATION_SECRETS
    if (!store.hasSync(secretKey)) {
      return {}
    }
    const raw = store.getSync(secretKey, '')
    if (typeof raw !== 'string' || raw.length > MAX_CONFIGURATION_SECRETS_CHARS) {
      throw new Error('Comic translation configuration secrets are invalid')
    }
    try {
      const parsed = JSON.parse(raw) as SecretMap
      if (!parsed || typeof parsed !== 'object' || Array.isArray(parsed)) {
        throw new Error('Invalid map')
      }
      const out: SecretMap = {}
      for (const key of Object.keys(parsed)) {
        const entry = parsed[key]
        if (!entry || typeof entry !== 'object' || Array.isArray(entry) ||
          typeof entry.toriiApiKey !== 'string' || typeof entry.koharuToken !== 'string' ||
          typeof entry.selfHostedUsername !== 'string' || typeof entry.selfHostedPassword !== 'string' ||
          (entry.selfHostedUsername.length === 0) !== (entry.selfHostedPassword.length === 0)) {
          throw new Error('Invalid entry')
        }
        const value = new ComicTranslationConfigurationSecrets()
        value.toriiApiKey = entry.toriiApiKey
        value.koharuToken = entry.koharuToken
        value.selfHostedUsername = entry.selfHostedUsername
        value.selfHostedPassword = entry.selfHostedPassword
        out[key] = value
      }
      return out
    } catch (_) {
      // Never propagate parser diagnostics containing credential text.
      throw new Error('Comic translation configuration secrets are invalid')
    }
  }

  private static async writeAll(
    store: preferences.Preferences,
    items: ComicTranslationConfiguration[],
    activeId: string,
    secrets: SecretMap,
    context?: common.UIAbilityContext,
    activate?: ComicTranslationConfiguration,
  ): Promise<void> {
    const metadata = JSON.stringify(items)
    const credentials = JSON.stringify(secrets)
    if (metadata.length > MAX_CONFIGURATIONS_CHARS || credentials.length > MAX_CONFIGURATION_SECRETS_CHARS) {
      throw new Error('Comic translation configurations are too large')
    }
    const keys: string[] = [TranslationKeys.COMIC_TRANSLATION_CONFIGURATIONS,
      TranslationKeys.COMIC_TRANSLATION_ACTIVE_CONFIGURATION_ID, TranslationKeys.COMIC_TRANSLATION_CONFIGURATION_SECRETS]
    const previous = keys.map((key: string): string => store.getSync(key, '') as string)
    const live = context && activate
      ? await ComicTranslationConfigurations.captureLiveMetadata(context, '', '') : undefined
    const current = context && activate ? await ComicTranslationConfigurations.captureLiveSecrets(context) : undefined
    try {
      if (context && activate) {
        await ComicTranslationConfigurations.applyToLive(context, activate,
          secrets[activeId] ?? new ComicTranslationConfigurationSecrets())
      }
      store.putSync(keys[0], metadata)
      store.putSync(keys[1], activeId)
      if (Object.keys(secrets).length === 0) {
        store.deleteSync(keys[2])
      } else {
        store.putSync(keys[2], credentials)
      }
      store.flushSync()
    } catch (error) {
      for (let i = 0; i < keys.length; i++) {
        if (previous[i].length > 0) {
          store.putSync(keys[i], previous[i])
        } else {
          store.deleteSync(keys[i])
        }
      }
      if (context && live && current) {
        await ComicTranslationConfigurations.applyToLive(context, live, current)
      }
      store.flushSync()
      throw error as Error
    }
  }

  private static indexOfId(items: ComicTranslationConfiguration[], id: string): number {
    for (let i: number = 0; i < items.length; i++) {
      if (items[i].configurationId === id) {
        return i
      }
    }
    return -1
  }

  private static containsId(items: ComicTranslationConfiguration[], id: string): boolean {
    return ComicTranslationConfigurations.indexOfId(items, id) >= 0
  }
}
