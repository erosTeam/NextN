import { BackupSecretDenylist } from './BackupSecretDenylist'
import { connectReaderDisplay } from '../state/ReaderDisplayState'
import { PageBookmarkRepository } from '../storage/PageBookmarkRepository'
import { ReaderLayoutPresets } from '../settings/ReaderLayoutPresets'
import { common } from '@kit.AbilityKit'
import { util } from '@kit.ArkTS'
import { BackupChecksum } from './BackupChecksum'
import { BackupCrypto, BackupSealResult } from './BackupCrypto'
import { BackupLocalDataAdapter } from './BackupLocalDataAdapter'
import { BackupPreferencesAdapter } from './BackupPreferencesAdapter'
import { BackupSecretsAdapter } from './BackupSecretsAdapter'
import { SyncScheduler } from '../sync/SyncScheduler'
import { NhLocalUserTagService } from '../services/NhLocalUserTagService'
import { NhAccountSessionService } from '../services/NhAccountSessionService'
import {
  BackupAppMetadata,
  BackupCipherMeta,
  BackupData,
  BackupEncryptedEnvelope,
  BackupEnvelopeV1,
  BackupExportOptions,
  BackupLocalDataSection,
  BackupParseResult,
  BackupPreview,
  BackupRestoreResult,
  BackupRestorePhase,
  BackupSectionName,
  BackupSettingsValue,
} from './BackupTypes'
import {
  BACKUP_APP_ID,
  BACKUP_MAGIC,
  BACKUP_MIN_SUPPORTED_SCHEMA_VERSION,
  BACKUP_SCHEMA_VERSION,
  MAX_BACKUP_BYTES,
} from './BackupTypes'

type SettingsMap = Record<string, BackupSettingsValue>

/**
 * Orchestrates settings backup/restore (ported from the NextE backup chain).
 * Plaintext export = the non-secret Preferences keys + durable RDB datasets.
 * Encrypted export = plaintext + secret keys, sealed under a password
 * (AES-256-GCM). Import recognizes an encrypted file without the password and
 * asks for one; a wrong password fails GCM auth and surfaces as
 * 'bad_password'. WebDAV automatic-sync suspension is intentionally not wired
 * here yet: NextN's SyncScheduler/WebDAV chain lands in Phase 2, and the
 * restore transaction gains the same suspend/resume guard then.
 */
export class BackupService {
  // A section name is not evidence of decryption. Only an envelope returned by
  // decryptAndPreview can enter the credential/account transition.
  private static decrypted: WeakSet<BackupEnvelopeV1> = new WeakSet<BackupEnvelopeV1>()

  static async serializeBackup(
    context: common.UIAbilityContext,
    metadata: BackupAppMetadata,
    options: BackupExportOptions,
  ): Promise<string> {
    const envelope: BackupEnvelopeV1 = await BackupService.buildEnvelope(context, metadata, options)
    if (options.includeSecrets) {
      const sealed: BackupSealResult = BackupCrypto.seal(JSON.stringify(envelope), options.password)
      const container: BackupEncryptedEnvelope = {
        magic: BACKUP_MAGIC,
        appId: BACKUP_APP_ID,
        schemaVersion: envelope.schemaVersion,
        minSupportedSchemaVersion: envelope.minSupportedSchemaVersion,
        encrypted: true,
        createdAt: envelope.createdAt,
        appVersion: envelope.appVersion,
        appVersionCode: envelope.appVersionCode,
        cipherMeta: sealed.cipherMeta,
        ciphertext: sealed.ciphertext,
      }
      return BackupService.checkedOutput(JSON.stringify(container, null, 2))
    }
    return BackupService.checkedOutput(JSON.stringify(envelope, null, 2))
  }

  private static checkedOutput(raw: string): string {
    // The picker must never write a file that the importer's UTF-8 limit rejects.
    if (BackupService.isTooLarge(raw)) {
      throw new Error('backup file is too large')
    }
    return raw
  }

  private static async buildEnvelope(
    context: common.UIAbilityContext,
    metadata: BackupAppMetadata,
    options: BackupExportOptions,
  ): Promise<BackupEnvelopeV1> {
    await connectReaderDisplay().finishWrites()
    const prefs: SettingsMap = await BackupPreferencesAdapter.exportPortablePreferences(context)
    const localData: BackupLocalDataSection = await BackupLocalDataAdapter.exportSection(context)
    const sections: BackupSectionName[] = ['preferences', 'localData']
    const data: BackupData = { preferences: prefs, localData: localData }
    const envelope: BackupEnvelopeV1 = {
      magic: BACKUP_MAGIC,
      appId: BACKUP_APP_ID,
      schemaVersion: BACKUP_SCHEMA_VERSION,
      minSupportedSchemaVersion: BACKUP_MIN_SUPPORTED_SCHEMA_VERSION,
      createdAt: new Date().toISOString(),
      appVersion: metadata.appVersion,
      appVersionCode: metadata.appVersionCode,
      sections: sections,
      counts: {
        preferences: BackupPreferencesAdapter.count(prefs),
        localData: {
          pageBookmarks: localData.pageBookmarks?.length ?? 0,
          readProgress: localData.readProgress.length,
          viewedHistory: localData.viewedHistory.length,
          searchHistory: localData.searchHistory.length,
          quickSearches: localData.quickSearches.length,
          homeSubtabs: localData.homeSubtabs === undefined ? 0 : localData.homeSubtabs.profiles.length,
          localUserTags: localData.localUserTags === undefined ? 0 : localData.localUserTags.length,
          localUserTagSettings: localData.localUserTagSettings === undefined
            ? 0
            : localData.localUserTagSettings.length,
          localBlockRules: localData.localBlock.rules.length,
          settingsTableGroups: Object.keys(localData.settingsTables).length,
        },
      },
      data: data,
    }
    if (options.includeSecrets) {
      const secrets: SettingsMap = await BackupSecretsAdapter.exportSecrets(context)
      data.secrets = secrets
      envelope.sections = ['preferences', 'localData', 'secrets']
      envelope.counts.secrets = BackupPreferencesAdapter.count(secrets)
    }
    return await BackupChecksum.signEnvelope(envelope)
  }

  // Parse a raw file. A recognized encrypted container returns ok=false + encrypted=true +
  // 'password_required' so the caller prompts for a password.
  static async parseAndPreview(raw: string): Promise<BackupParseResult> {
    return BackupService.parseEnvelope(raw, false)
  }

  static async decryptAndPreview(raw: string, password: string): Promise<BackupParseResult> {
    if (BackupService.isTooLarge(raw)) {
      return { ok: false, code: 'too_large', message: 'backup file is too large' }
    }
    let container: BackupEncryptedEnvelope
    try {
      container = JSON.parse(raw) as BackupEncryptedEnvelope
    } catch (_error) {
      return { ok: false, code: 'not_json', message: 'not a valid JSON file' }
    }
    if (
      !container ||
      container.magic !== BACKUP_MAGIC ||
      container.appId !== BACKUP_APP_ID ||
      container.encrypted !== true
    ) {
      return { ok: false, code: 'foreign_backup', message: 'not a NextN backup' }
    }
    const meta: BackupCipherMeta | undefined = container.cipherMeta
    if (
      meta === undefined ||
      meta === null ||
      typeof meta !== 'object' ||
      Array.isArray(meta) ||
      typeof container.ciphertext !== 'string' ||
      container.ciphertext.length === 0 ||
      !BackupCrypto.isSupportedMeta(meta)
    ) {
      return { ok: false, code: 'malformed', message: 'backup is malformed' }
    }
    let plaintext: string
    try {
      plaintext = BackupCrypto.open(container.ciphertext, password, meta)
    } catch (_error) {
      return { ok: false, code: 'bad_password', message: 'wrong password or damaged backup' }
    }
    return BackupService.parseEnvelope(plaintext, true)
  }

  private static async parseEnvelope(
    raw: string,
    fromEncrypted: boolean,
  ): Promise<BackupParseResult> {
    if (BackupService.isTooLarge(raw)) {
      return { ok: false, code: 'too_large', message: 'backup file is too large' }
    }
    let parsed: Object
    try {
      parsed = JSON.parse(raw) as Object
    } catch (_error) {
      return { ok: false, code: 'not_json', message: 'not a valid JSON file' }
    }
    if (Array.isArray(parsed) || parsed === null || typeof parsed !== 'object') {
      return { ok: false, code: 'not_json', message: 'backup root must be an object' }
    }
    if (!fromEncrypted && BackupService.isEncryptedContainer(parsed)) {
      return {
        ok: false,
        encrypted: true,
        code: 'password_required',
        message: 'backup is encrypted',
      }
    }
    const envelope = parsed as BackupEnvelopeV1
    if (envelope.magic !== BACKUP_MAGIC || envelope.appId !== BACKUP_APP_ID) {
      return { ok: false, code: 'foreign_backup', message: 'not a NextN backup' }
    }
    if (
      envelope.schemaVersion > BACKUP_SCHEMA_VERSION ||
      envelope.minSupportedSchemaVersion > BACKUP_SCHEMA_VERSION
    ) {
      return { ok: false, code: 'unsupported_version', message: 'unsupported backup version' }
    }
    if (Array.isArray(envelope.sections) && !fromEncrypted && envelope.sections.indexOf('secrets') >= 0) {
      return { ok: false, code: 'plaintext_secret', message: 'plaintext_secret' }
    }
    if (!fromEncrypted && BackupService.containsCredentials(envelope.data)) {
      return { ok: false, code: 'plaintext_secret', message: 'plaintext_secret' }
    }
    if (!BackupService.hasCompleteLocalDataTopology(envelope)) {
      return { ok: false, code: 'malformed', message: 'backup sections are malformed' }
    }
    const checksumOk: boolean = await BackupChecksum.verifyEnvelope(envelope)
    if (!checksumOk) {
      return { ok: false, code: 'bad_checksum', message: 'backup failed integrity check' }
    }
    if (fromEncrypted) BackupService.decrypted.add(envelope)
    return { ok: true, envelope: envelope, code: '', message: '' }
  }

  private static containsCredentials(data: BackupData): boolean {
    if (!data || typeof data !== 'object') return false
    if (data.secrets !== undefined) return true
    const prefs = data.preferences
    return !!prefs && typeof prefs === 'object' &&
      Object.keys(prefs).some((key: string): boolean => BackupSecretDenylist.isSecret(key))
  }

  private static validValues(values: SettingsMap): boolean {
    if (!values || typeof values !== 'object' || Array.isArray(values)) return false
    for (const key of Object.keys(values)) {
      const value = values[key]
      if (key === '__proto__' || key === 'constructor' || key === 'prototype' ||
        (typeof value !== 'boolean' && typeof value !== 'string' && !Number.isFinite(value))) return false
    }
    return true
  }

  private static isTooLarge(raw: string): boolean {
    return new util.TextEncoder().encodeInto(raw).length > MAX_BACKUP_BYTES
  }

  private static isEncryptedContainer(value: Object): boolean {
    const container = value as BackupEncryptedEnvelope
    return (
      container.magic === BACKUP_MAGIC &&
      container.appId === BACKUP_APP_ID &&
      container.encrypted === true
    )
  }

  /**
   * `localData` replaces durable RDB datasets rather than merging them. Keep
   * old preference-only backups valid, but reject a declared partial snapshot
   * before preview or restore can turn absent arrays into destructive empty
   * replacements.
   */
  private static hasCompleteLocalDataTopology(envelope: BackupEnvelopeV1): boolean {
    if (!envelope || envelope.magic !== BACKUP_MAGIC || envelope.appId !== BACKUP_APP_ID ||
      envelope.schemaVersion !== BACKUP_SCHEMA_VERSION ||
      envelope.minSupportedSchemaVersion !== BACKUP_MIN_SUPPORTED_SCHEMA_VERSION ||
      !Array.isArray(envelope.sections) || !envelope.sections.includes('preferences') ||
      new Set<BackupSectionName>(envelope.sections).size !== envelope.sections.length ||
      !envelope.counts || typeof envelope.counts !== 'object' || Array.isArray(envelope.counts)) return false
    const data: BackupData | undefined = envelope.data
    if (data === undefined || data === null || typeof data !== 'object' || Array.isArray(data)) {
      return false
    }
    const counts = envelope.counts
    if (data.preferences === undefined || !BackupService.validValues(data.preferences) ||
      counts.preferences !== Object.keys(data.preferences).length ||
      envelope.sections.includes('secrets') !== (data.secrets !== undefined) ||
      (data.secrets === undefined ? counts.secrets !== undefined :
        !BackupService.validValues(data.secrets) || counts.secrets !== Object.keys(data.secrets).length)) return false
    const declaresLocalData: boolean = envelope.sections.indexOf('localData') >= 0
    const localData: BackupLocalDataSection | undefined = data.localData
    if (declaresLocalData !== (localData !== undefined)) {
      return false
    }
    const expected = 1 + (declaresLocalData ? 1 : 0) + (data.secrets === undefined ? 0 : 1)
    if (envelope.sections.length !== expected || Object.keys(data).length !== expected) return false
    const c = counts.localData
    if (localData === undefined) return c === undefined
    if (!BackupLocalDataAdapter.hasCompleteRestoreShape(localData)) return false
    // Early V1 snapshots omit optional counters. A supplied counter must match the actual dataset.
    if (c === undefined) return true
    return c !== null && typeof c === 'object' && !Array.isArray(c) &&
      c.readProgress === localData.readProgress.length && c.viewedHistory === localData.viewedHistory.length &&
      c.searchHistory === localData.searchHistory.length && c.quickSearches === localData.quickSearches.length &&
      c.localBlockRules === localData.localBlock.rules.length &&
      c.settingsTableGroups === Object.keys(localData.settingsTables).length &&
      (c.pageBookmarks === undefined || c.pageBookmarks === (localData.pageBookmarks?.length ?? 0)) &&
      (c.homeSubtabs === undefined || c.homeSubtabs === (localData.homeSubtabs?.profiles.length ?? 0)) &&
      (c.localUserTags === undefined || c.localUserTags === (localData.localUserTags?.length ?? 0)) &&
      (c.localUserTagSettings === undefined || c.localUserTagSettings === (localData.localUserTagSettings?.length ?? 0))
  }

  static preview(envelope: BackupEnvelopeV1): BackupPreview {
    return {
      createdAt: envelope.createdAt,
      appVersion: envelope.appVersion,
      appVersionCode: envelope.appVersionCode,
      sections: envelope.sections,
      counts: envelope.counts,
      hasSecrets: envelope.sections.indexOf('secrets') >= 0,
    }
  }

  static async restoreBackup(
    context: common.UIAbilityContext,
    envelope: BackupEnvelopeV1,
  ): Promise<BackupRestoreResult> {
    const fromEncrypted = BackupService.decrypted.has(envelope)
    if (!fromEncrypted && envelope && BackupService.containsCredentials(envelope.data)) {
      return { ok: false, restoredSections: [], failedSections: ['secrets'], phase: 'plaintext_secret', message: 'plaintext_secret' }
    }
    if (!BackupService.hasCompleteLocalDataTopology(envelope)) {
      return { ok: false, restoredSections: [], failedSections: [], phase: 'invalid', message: 'invalid' }
    }
    let accountTransitionEpoch: number = -1
    if (!await PageBookmarkRepository.beginRestore()) {
      return { ok: false, restoredSections: [], failedSections: ['localData'], phase: 'snapshot', message: 'snapshot' }
    }
    let committed = false
    let suspended = false
    let phase: BackupRestorePhase = 'snapshot'
    let failedSection: BackupSectionName = 'preferences'
    try {
      await ReaderLayoutPresets.beginRestore()
      phase = 'sync'
      SyncScheduler.suspendAutomaticSync()
      suspended = true
      phase = 'snapshot'
      await connectReaderDisplay().finishWrites()
      const rollbackPreferences: SettingsMap = await BackupPreferencesAdapter.exportPreferences(context)
      failedSection = 'localData'
      const rollbackLocalData: BackupLocalDataSection = await BackupLocalDataAdapter.exportSection(context)
      // Never import the portable active list during rollback. It loses deletion
      // times and would advance the clock even for backups with no bookmarks.
      rollbackLocalData.pageBookmarks = undefined
      failedSection = 'secrets'
      const rollbackSecrets: SettingsMap = await BackupSecretsAdapter.exportSecrets(context, false)
      if (fromEncrypted) {
        accountTransitionEpoch = await NhAccountSessionService.beginBackupRestoreTransition(context)
        if (accountTransitionEpoch < 0) {
          return {
            ok: false,
            restoredSections: [],
            failedSections: ['secrets'],
            phase: 'snapshot', message: 'snapshot',
          }
        }
      }
      phase = 'write'
      try {
        if (envelope.data.preferences !== undefined) {
          failedSection = 'preferences'
          await BackupPreferencesAdapter.restore(context, envelope.data.preferences, false)
        }
        if (envelope.data.localData !== undefined) {
          failedSection = 'localData'
          await BackupLocalDataAdapter.restoreSection(context, envelope.data.localData)
        } else {
          // Preference-only envelopes carry no RDB datasets in NextN.
          failedSection = 'localData'
          await BackupLocalDataAdapter.restoreLegacyPreferences(context)
        }
        if (fromEncrypted && envelope.data.secrets !== undefined) {
          failedSection = 'secrets'
          await BackupSecretsAdapter.restoreSecrets(context, envelope.data.secrets, false)
        }
        phase = 'webdav'
        failedSection = 'secrets'
        await BackupPreferencesAdapter.restoreWebDavCredentialGroup(
          context,
          envelope.data.preferences === undefined ? {} : envelope.data.preferences,
          envelope.data.secrets === undefined ? {} : envelope.data.secrets,
          fromEncrypted,
        )
        phase = 'reapply'
        failedSection = 'preferences'
        await BackupPreferencesAdapter.reapply(context)
        failedSection = 'secrets'
        await BackupSecretsAdapter.reapply(context)
        failedSection = 'localData'
        await NhLocalUserTagService.restore(context)
        committed = true
      } catch (error) {
        // Restore independent stores even if one rollback step fails. Never report
        // a complete rollback until the live models have also been rehydrated.
        let reverted = true
        try { await BackupPreferencesAdapter.replace(context, rollbackPreferences, false) } catch (_) { reverted = false }
        try { await PageBookmarkRepository.rollbackRestore(context) } catch (_) { reverted = false }
        try { await BackupLocalDataAdapter.restoreSection(context, rollbackLocalData) } catch (_) { reverted = false }
        try { await BackupSecretsAdapter.restoreSecrets(context, rollbackSecrets, true) } catch (_) { reverted = false }
        try { await BackupPreferencesAdapter.reapply(context) } catch (_) { reverted = false }
        try { await BackupSecretsAdapter.reapply(context) } catch (_) { reverted = false }
        try { await NhLocalUserTagService.restore(context) } catch (_) { reverted = false }
        return {
          ok: false, restoredSections: [], failedSections: [failedSection],
          phase: phase, rollback: reverted ? 'reverted' : 'failed', message: phase,
        }
      }
      return {
        ok: true,
        restoredSections: envelope.sections,
        failedSections: [],
        message: '',
      }
    } catch (_error) {
      return {
        ok: false,
        restoredSections: [],
        failedSections: phase === 'sync' ? [] : [failedSection],
        phase: phase, message: phase,
      }
    } finally {
      if (accountTransitionEpoch >= 0) {
        NhAccountSessionService.finishBackupRestoreTransition(accountTransitionEpoch)
      }
      ReaderLayoutPresets.endRestore()
      PageBookmarkRepository.endRestore(context, committed)
      if (suspended) SyncScheduler.resumeAutomaticSync()
    }
  }
}
