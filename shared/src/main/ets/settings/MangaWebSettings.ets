import { common } from '@kit.AbilityKit'
import { preferences } from '@kit.ArkData'
import { TranslationKeys } from '../settings/TranslationKeys'

const RENDER_SERVICE_URL_MAX_CHARS: number = 2048
const RENDER_SERVICE_URL_PATTERN: RegExp = /^https?:\/\/[^\s/@?#\\]+(?:\/[^\s?#\\]*)?$/

export class MangaWebSettingsSnapshot {
  baseUrl: string = ''

  configured(): boolean {
    return this.baseUrl.length > 0
  }

  copy(): MangaWebSettingsSnapshot {
    const value: MangaWebSettingsSnapshot =
      new MangaWebSettingsSnapshot()
    value.baseUrl = this.baseUrl
    return value
  }

  assertValid(): void {
    if (this.baseUrl.length > RENDER_SERVICE_URL_MAX_CHARS ||
      (this.baseUrl.length > 0 && !RENDER_SERVICE_URL_PATTERN.test(this.baseUrl))) {
      throw new Error('Manga Translator UI address is invalid')
    }
  }
}

/** Persists the official Manga Translator UI service address (server picks default translator/model). */
export class MangaWebSettings {
  static async load(
    context: common.UIAbilityContext,
  ): Promise<MangaWebSettingsSnapshot> {
    const store: preferences.Preferences = await preferences.getPreferences(
      context,
      TranslationKeys.VISUAL_STORE,
    )
    const snapshot: MangaWebSettingsSnapshot =
      new MangaWebSettingsSnapshot()
    snapshot.baseUrl = MangaWebSettings.normalizeBaseUrl(
      store.getSync(TranslationKeys.COMIC_TRANSLATION_RENDER_SERVICE_URL, '') as string,
    )
    return snapshot
  }

  static async save(
    context: common.UIAbilityContext,
    snapshot: MangaWebSettingsSnapshot,
  ): Promise<void> {
    snapshot.assertValid()
    const baseUrl: string = MangaWebSettings.normalizeBaseUrl(snapshot.baseUrl)
    const stored: MangaWebSettingsSnapshot =
      new MangaWebSettingsSnapshot()
    stored.baseUrl = baseUrl
    stored.assertValid()
    const store: preferences.Preferences = await preferences.getPreferences(
      context,
      TranslationKeys.VISUAL_STORE,
    )
    if (baseUrl.length === 0) {
      store.deleteSync(TranslationKeys.COMIC_TRANSLATION_RENDER_SERVICE_URL)
    } else {
      store.putSync(TranslationKeys.COMIC_TRANSLATION_RENDER_SERVICE_URL, baseUrl)
    }
    store.flushSync()
  }

  private static normalizeBaseUrl(value: string): string {
    let output: string = typeof value === 'string' ? value.trim() : ''
    while (output.endsWith('/')) {
      output = output.substring(0, output.length - 1)
    }
    return output
  }
}
