import { commitReaderValues } from '../settings/ReaderLayoutPresets'
import { common } from '@kit.AbilityKit'
import { preferences } from '@kit.ArkData'
import { AppStorageV2 } from '@kit.ArkUI'
import { ReaderImageEffects } from '@reader-kit/ui'
import { ReaderDisplaySettings, normalizeReaderDisplaySettings, parseReaderDisplaySettings,
  ReaderFilterBlendMode, readerDisplayDimOpacity, ReaderPaperTexturePreset,
  READER_PAPER_TEXTURE_MAX_STRENGTH } from '../model/ReaderDisplaySettings'
import { READER_PAPER_TEXTURES, ReaderPaperTextureOption } from '../model/ReaderPaperTextures'

const STORE_NAME: string = 'nextn_settings'
const KEY_DISPLAY_SETTINGS: string = 'reader.displaySettings'

/** Display preferences are device-local during use and included in manual settings backup.
 * A slider draft and the current sheet geometry are never written to disk. */
@ObservedV2
export class ReaderDisplayState {
  @Trace settings: ReaderDisplaySettings = new ReaderDisplaySettings()
  @Trace preview: ReaderDisplaySettings | null = null
  @Trace filterTabActive: boolean = false
  @Trace filterSheetHeight: number = 0
  private pendingWrite: Promise<void> = Promise.resolve()
  private revision: number = 0
  private loadEpoch: number = 0

  private readonly galleryPrefix: string
  private readonly onGalleryWrite: () => void

  constructor(galleryPrefix: string = '', onGalleryWrite: () => void = () => {}) {
    this.galleryPrefix = galleryPrefix
    this.onGalleryWrite = onGalleryWrite
  }

  async finishWrites(): Promise<void> { await this.pendingWrite }

  effective(): ReaderDisplaySettings { return this.preview ?? this.settings }

  async load(context: common.UIAbilityContext): Promise<void> {
    const epoch = ++this.loadEpoch
    const revision = this.revision
    try {
      await this.pendingWrite
      const store = await preferences.getPreferences(context, STORE_NAME)
      const value = store.getSync(KEY_DISPLAY_SETTINGS, '') as string
      const defaults = parseReaderDisplaySettings(value)
      const next = this.galleryPrefix.length > 0 ? this.loadGallerySettings(store, defaults) : defaults
      if (epoch === this.loadEpoch && revision === this.revision) this.settings = next
    } catch (_) {
      console.warn('[ReaderDisplay] preferences load failed')
    }
  }

  save(context: common.UIAbilityContext, settings: ReaderDisplaySettings): Promise<void> {
    const previous = this.settings
    const next = normalizeReaderDisplaySettings(settings)
    this.settings = next
    const revision = ++this.revision
    const write = this.pendingWrite.then(async (): Promise<void> => {
      const store = await preferences.getPreferences(context, STORE_NAME)
      const values: Record<string, preferences.ValueType> = {}
      if (this.galleryPrefix.length > 0) {
        this.collectGalleryChanges(values, previous, next)
      } else {
        values[KEY_DISPLAY_SETTINGS] = JSON.stringify(next)
      }
      if (Object.keys(values).length === 0) return
      commitReaderValues(store, values)
      if (this.galleryPrefix.length > 0) this.onGalleryWrite()
    })
    // The queue remains usable after failure. Reload once pending edits settle,
    // so a failed color channel cannot survive in the preview or the next backup.
    this.pendingWrite = write.catch((): void => {})
    return write.catch(async (error: Error): Promise<void> => {
      if (revision === this.revision) this.settings = previous
      await this.load(context)
      throw error
    })
  }

  private loadGallerySettings(store: preferences.Preferences, next: ReaderDisplaySettings): ReaderDisplaySettings {
    const key = this.galleryPrefix + KEY_DISPLAY_SETTINGS + '.'
    next.brightnessEnabled = store.getSync(key + 'brightnessEnabled', next.brightnessEnabled) as boolean
    next.brightness = store.getSync(key + 'brightness', next.brightness) as number
    next.filterEnabled = store.getSync(key + 'filterEnabled', next.filterEnabled) as boolean
    next.red = store.getSync(key + 'red', next.red) as number
    next.green = store.getSync(key + 'green', next.green) as number
    next.blue = store.getSync(key + 'blue', next.blue) as number
    next.alpha = store.getSync(key + 'alpha', next.alpha) as number
    next.blendMode = store.getSync(key + 'blendMode', next.blendMode) as ReaderFilterBlendMode
    next.grayscale = store.getSync(key + 'grayscale', next.grayscale) as boolean
    next.inverted = store.getSync(key + 'inverted', next.inverted) as boolean
    next.hdrBrightness = store.getSync(key + 'hdrBrightness', next.hdrBrightness) as boolean
    next.paperTexture = store.getSync(key + 'paperTexture', next.paperTexture) as ReaderPaperTexturePreset
    next.paperTextureStrength = store.getSync(key + 'paperTextureStrength', next.paperTextureStrength) as number
    return normalizeReaderDisplaySettings(next)
  }

  /** Sliders preview in memory. Only values changed by a committed edit become overrides. */
  private collectGalleryChanges(values: Record<string, preferences.ValueType>, previous: ReaderDisplaySettings,
    next: ReaderDisplaySettings): void {
    const key = this.galleryPrefix + KEY_DISPLAY_SETTINGS + '.'
    if (previous.brightnessEnabled !== next.brightnessEnabled) {
      values[key + 'brightnessEnabled'] = next.brightnessEnabled
    }
    if (previous.brightness !== next.brightness) {
      values[key + 'brightness'] = next.brightness
    }
    if (previous.filterEnabled !== next.filterEnabled) {
      values[key + 'filterEnabled'] = next.filterEnabled
    }
    if (previous.red !== next.red) {
      values[key + 'red'] = next.red
    }
    if (previous.green !== next.green) {
      values[key + 'green'] = next.green
    }
    if (previous.blue !== next.blue) {
      values[key + 'blue'] = next.blue
    }
    if (previous.alpha !== next.alpha) {
      values[key + 'alpha'] = next.alpha
    }
    if (previous.blendMode !== next.blendMode) {
      values[key + 'blendMode'] = next.blendMode
    }
    if (previous.grayscale !== next.grayscale) {
      values[key + 'grayscale'] = next.grayscale
    }
    if (previous.inverted !== next.inverted) {
      values[key + 'inverted'] = next.inverted
    }
    if (previous.hdrBrightness !== next.hdrBrightness) {
      values[key + 'hdrBrightness'] = next.hdrBrightness
    }
    if (previous.paperTexture !== next.paperTexture) {
      values[key + 'paperTexture'] = next.paperTexture
    }
    if (previous.paperTextureStrength !== next.paperTextureStrength) {
      values[key + 'paperTextureStrength'] = next.paperTextureStrength
    }
  }

  closePreview(): void {
    this.preview = null
    this.filterTabActive = false
    this.filterSheetHeight = 0
  }
}

export function connectReaderDisplay(): ReaderDisplayState {
  // Process-local ArkUI identity follows the valid-alias contract (68a4494d).
  // Persisted preferences remain STORE_NAME / KEY_DISPLAY_SETTINGS above.
  return AppStorageV2.connect(ReaderDisplayState, 'nextn_settings_readerDisplay',
    (): ReaderDisplayState => new ReaderDisplayState())!
}

export function readerImageEffects(settings: ReaderDisplaySettings): ReaderImageEffects {
  const effects = new ReaderImageEffects()
  effects.grayscale = settings.grayscale
  effects.inverted = settings.inverted
  effects.hdrBrightness = settings.hdrBrightness
  effects.tint = settings.filterEnabled && settings.alpha > 0
  effects.tintColor = `rgba(${settings.red},${settings.green},${settings.blue},${settings.alpha / 255})`
  effects.blendMode = settings.blendMode === 'multiply' ? BlendMode.MODULATE :
    settings.blendMode === 'screen' ? BlendMode.SCREEN : settings.blendMode === 'overlay' ? BlendMode.OVERLAY :
      settings.blendMode === 'lighten' ? BlendMode.LIGHTEN : settings.blendMode === 'darken' ? BlendMode.DARKEN :
        BlendMode.SRC_OVER
  effects.dimOpacity = readerDisplayDimOpacity(settings)
  const paper: ReaderPaperTextureOption | undefined =
    READER_PAPER_TEXTURES.find((option: ReaderPaperTextureOption): boolean => option.preset === settings.paperTexture)
  const strength: number = settings.paperTextureStrength / READER_PAPER_TEXTURE_MAX_STRENGTH
  effects.paperTexture = paper?.texture
  effects.paperTextureOpacity = strength
  if (paper?.tone !== undefined && strength > 0) {
    // Multiplying each channel makes white read as paper without adding light to ink.
    const red: number = 1 - strength * (1 - paper.tone[0] / 255)
    const green: number = 1 - strength * (1 - paper.tone[1] / 255)
    const blue: number = 1 - strength * (1 - paper.tone[2] / 255)
    effects.paperColorFilter = new ColorFilter([
      red, 0, 0, 0, 0,
      0, green, 0, 0, 0,
      0, 0, blue, 0, 0,
      0, 0, 0, 1, 0,
    ])
  }
  return effects
}
