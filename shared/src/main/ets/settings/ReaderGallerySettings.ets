import { ReaderPageCropDetector } from '../model/ReaderPageCropBounds'
import { NhReaderTapZoneResolver } from '../model/NhReaderTapZone'
import { NhReaderPresentation, normalizePageGap } from '../model/NhReaderSettings'
import { ReaderSettingsRepository } from '../storage/ReaderSettingsRepository'
import { connectReaderPresentation } from '../state/ReaderPresentationState'
import { ReaderLayoutPresets, commitReaderValues } from './ReaderLayoutPresets'
import { common } from '@kit.AbilityKit'
import { preferences } from '@kit.ArkData'
import { ReaderDisplayState } from '../state/ReaderDisplayState'
import { ReaderPresentationState } from '../state/ReaderPresentationState'

const STORE_NAME: string = 'nextn_settings'

const FAVORITE_KEY: string = 'reader.favoriteSettings.v1'
export const IMAGE_HOLD_KEY: string = 'reader.ext.v1.imageLongPressEnabled'

/** A route owns its effective settings. Only explicit edits create per-gallery keys. */
@ObservedV2
export class ReaderGallerySettings {
  // The sheet belongs to this route. Editing requires a live full-page source.
  openManualCrop: (() => void) | null = null
  onCropReset: (() => void) | null = null
  readonly mode: ReaderPresentationState = new ReaderPresentationState()
  readonly display: ReaderDisplayState
  readonly prefix: string
  @Trace hasOverrides: boolean = false
  @Trace favoriteKeys: string[] = []
  private loadTask: Promise<void> | null = null

  constructor(gid: string) {
    this.prefix = 'reader.gallery.v1.' + gid + '.'
    this.display = new ReaderDisplayState(this.prefix, (): void => { this.hasOverrides = true })
  }

  prepare(load: () => Promise<void>): Promise<void> {
    if (this.loadTask === null) this.loadTask = load()
    return this.loadTask
  }

  read(store: preferences.Preferences, key: string, fallback: preferences.ValueType): preferences.ValueType {
    return store.getSync(this.prefix + key, store.getSync(key, fallback))
  }

  static async loadValues(context: common.UIAbilityContext, value: NhReaderPresentation, prefix: string,
    gallery: ReaderGallerySettings | null = null): Promise<void> {
    const store = await preferences.getPreferences(context, STORE_NAME)
    gallery?.inspectOverrides(store)
    const pageGapPaged = store.getSync(prefix + 'pageGapPaged', value.pageGapPaged)
    if (typeof pageGapPaged === 'string') value.pageGapPaged = normalizePageGap(pageGapPaged)
    const pageGapContinuous = store.getSync(prefix + 'pageGapContinuous', value.pageGapContinuous)
    if (typeof pageGapContinuous === 'string') value.pageGapContinuous = normalizePageGap(pageGapContinuous)
    const webtoonWidth = store.getSync(prefix + 'webtoonWidth', value.webtoonWidth)
    const webtoonTurnDistance = store.getSync(prefix + 'webtoonTurnDistance', value.webtoonTurnDistance)
    const superResolutionInputPercent = store.getSync(prefix + 'superResolutionInputPercent', value.superResolutionInputPercent)
    if (typeof webtoonWidth === 'number' && Number.isInteger(webtoonWidth) && webtoonWidth >= 20 && webtoonWidth <= 100 && webtoonWidth % 10 === 0) value.webtoonWidth = webtoonWidth
    if (typeof webtoonTurnDistance === 'number' && webtoonTurnDistance >= 30 && webtoonTurnDistance <= 100 &&
      webtoonTurnDistance % 5 === 0) value.webtoonTurnDistance = webtoonTurnDistance
    if (typeof superResolutionInputPercent === 'number' && [-1, 100, 90, 80, 70].includes(superResolutionInputPercent)) {
      value.superResolutionInputPercent = superResolutionInputPercent
    }
    const showReaderClock = store.getSync(prefix + 'showReaderClock', value.showReaderClock)
    if (typeof showReaderClock === 'boolean') value.showReaderClock = showReaderClock
    const showReaderBattery = store.getSync(prefix + 'showReaderBattery', value.showReaderBattery)
    if (typeof showReaderBattery === 'boolean') value.showReaderBattery = showReaderBattery
    const imageScaleType = store.getSync(prefix + 'imageScaleType', value.imageScaleType)
    if (typeof imageScaleType === 'number' && [1, 2, 3, 4, 5, 6].includes(imageScaleType)) value.imageScaleType = imageScaleType
    const zoomStart = store.getSync(prefix + 'zoomStart', value.zoomStart)
    if (typeof zoomStart === 'number' && [1, 2, 3, 4].includes(zoomStart)) value.zoomStart = zoomStart
    const doubleTapZoomEnabled = store.getSync(prefix + 'doubleTapZoomEnabled', value.doubleTapZoomEnabled)
    if (typeof doubleTapZoomEnabled === 'boolean') value.doubleTapZoomEnabled = doubleTapZoomEnabled
    try {
      const imageHold = store.getSync(gallery ? prefix + 'imageLongPressEnabled' : IMAGE_HOLD_KEY,
        value.imageLongPressEnabled)
      if (typeof imageHold === 'boolean') value.imageLongPressEnabled = imageHold
    } catch (error) {
      // A failed read is not a missing preference. Keep the previous presentation intact.
      throw new Error('Unable to read the image long press setting: ' + String(error))
    }
    const doubleTapIntervalMs = store.getSync(prefix + 'doubleTapIntervalMs', value.doubleTapIntervalMs)
    if (typeof doubleTapIntervalMs === 'number' && [150, 200, 250, 300, 400, 500].includes(doubleTapIntervalMs)) value.doubleTapIntervalMs = doubleTapIntervalMs
    const preloadWifiOnly = store.getSync(prefix + 'preloadWifiOnly', value.preloadWifiOnly)
    if (typeof preloadWifiOnly === 'boolean') value.preloadWifiOnly = preloadWifiOnly
    const volumeKeyReverse = store.getSync(prefix + 'volumeKeyReverse', value.volumeKeyReverse)
    if (typeof volumeKeyReverse === 'boolean') value.volumeKeyReverse = volumeKeyReverse
    const smartKeyPageTurn = store.getSync(prefix + 'smartKeyPageTurn', value.smartKeyPageTurn)
    if (typeof smartKeyPageTurn === 'boolean') value.smartKeyPageTurn = smartKeyPageTurn
    const eyeGazePageTurn = store.getSync(prefix + 'eyeGazePageTurn', value.eyeGazePageTurn)
    if (typeof eyeGazePageTurn === 'boolean') value.eyeGazePageTurn = eyeGazePageTurn
    const readerControlBlur = store.getSync(prefix + 'readerControlBlur', value.readerControlBlur)
    if (typeof readerControlBlur === 'boolean') value.readerControlBlur = readerControlBlur
    const showEnhancementIndicator = store.getSync(prefix + 'showEnhancementIndicator', value.showEnhancementIndicator)
    if (typeof showEnhancementIndicator === 'boolean') value.showEnhancementIndicator = showEnhancementIndicator
    // The global extension namespace owns only the fields above. Existing
    // mode, scaling and enhancement defaults still come from reader_settings.
    if (!gallery) return
    const mode = store.getSync(prefix + 'mode', value.mode)
    if (typeof mode === 'string') value.mode = ReaderSettingsRepository.normalizeMode(mode)
    const keepScreenOn = store.getSync(prefix + 'keepScreenOn', value.keepScreenOn)
    if (typeof keepScreenOn === 'boolean') value.keepScreenOn = keepScreenOn
    const preloadPages = store.getSync(prefix + 'preloadPages', value.preloadPages)
    if (typeof preloadPages === 'number') value.preloadPages = ReaderSettingsRepository.normalizePreloadPages(preloadPages)
    const showPageNumber = store.getSync(prefix + 'showPageNumber', value.showPageNumber)
    if (typeof showPageNumber === 'boolean') value.showPageNumber = showPageNumber
    const backgroundMode = store.getSync(prefix + 'backgroundMode', value.backgroundMode)
    if (typeof backgroundMode === 'string') value.backgroundMode = ReaderSettingsRepository.normalizeBackgroundMode(backgroundMode)
    const imageScalingQuality = store.getSync(prefix + 'imageScalingQuality', value.imageScalingQuality)
    if (typeof imageScalingQuality === 'string') value.imageScalingQuality = ReaderSettingsRepository.normalizeImageScalingQuality(imageScalingQuality)
    const fullscreen = store.getSync(prefix + 'fullscreen', value.fullscreen)
    if (typeof fullscreen === 'boolean') value.fullscreen = fullscreen
    const autoPageSeconds = store.getSync(prefix + 'autoPageSeconds', value.autoPageSeconds)
    if (typeof autoPageSeconds === 'number') value.autoPageSeconds = ReaderSettingsRepository.normalizeAutoPageSeconds(autoPageSeconds)
    const volumeKeyTurn = store.getSync(prefix + 'volumeKeyTurn', value.volumeKeyTurn)
    if (typeof volumeKeyTurn === 'boolean') value.volumeKeyTurn = volumeKeyTurn
    const doublePageEnabled = store.getSync(prefix + 'doublePageEnabled', value.doublePageEnabled)
    if (typeof doublePageEnabled === 'boolean') value.doublePageEnabled = doublePageEnabled
    const spreadLayoutMode = store.getSync(prefix + 'spreadLayoutMode', value.spreadLayoutMode)
    if (typeof spreadLayoutMode === 'string') value.spreadLayoutMode = ReaderSettingsRepository.normalizeSpreadLayout(spreadLayoutMode)
    const pageTurnAnimation = store.getSync(prefix + 'pageTurnAnimation', value.pageTurnAnimation)
    if (typeof pageTurnAnimation === 'boolean') value.pageTurnAnimation = pageTurnAnimation
    const tapZoneLayoutPaged = store.getSync(prefix + 'tapZoneLayoutPaged', value.tapZoneLayoutPaged)
    if (typeof tapZoneLayoutPaged === 'string') value.tapZoneLayoutPaged = NhReaderTapZoneResolver.normalizeLayout(tapZoneLayoutPaged)
    const tapZoneInvertPaged = store.getSync(prefix + 'tapZoneInvertPaged', value.tapZoneInvertPaged)
    if (typeof tapZoneInvertPaged === 'string') value.tapZoneInvertPaged = NhReaderTapZoneResolver.normalizeInvert(tapZoneInvertPaged)
    const tapZoneLayoutContinuous = store.getSync(prefix + 'tapZoneLayoutContinuous', value.tapZoneLayoutContinuous)
    if (typeof tapZoneLayoutContinuous === 'string') value.tapZoneLayoutContinuous = NhReaderTapZoneResolver.normalizeLayout(tapZoneLayoutContinuous)
    const tapZoneInvertContinuous = store.getSync(prefix + 'tapZoneInvertContinuous', value.tapZoneInvertContinuous)
    if (typeof tapZoneInvertContinuous === 'string') value.tapZoneInvertContinuous = NhReaderTapZoneResolver.normalizeInvert(tapZoneInvertContinuous)
    const cropBordersPaged = store.getSync(prefix + 'cropBordersPaged', value.cropBordersPaged)
    if (typeof cropBordersPaged === 'boolean') value.cropBordersPaged = cropBordersPaged
    const cropBordersContinuous = store.getSync(prefix + 'cropBordersContinuous', value.cropBordersContinuous)
    if (typeof cropBordersContinuous === 'boolean') value.cropBordersContinuous = cropBordersContinuous
    const cropStrengthPaged = store.getSync(prefix + 'cropStrengthPaged', value.cropStrengthPaged)
    if (typeof cropStrengthPaged === 'string') value.cropStrengthPaged = ReaderPageCropDetector.normalizeStrength(cropStrengthPaged)
    const cropStrengthContinuous = store.getSync(prefix + 'cropStrengthContinuous', value.cropStrengthContinuous)
    if (typeof cropStrengthContinuous === 'string') value.cropStrengthContinuous = ReaderPageCropDetector.normalizeStrength(cropStrengthContinuous)
    const superResolutionEnabled = store.getSync(prefix + 'superResolutionEnabled', value.superResolutionEnabled)
    if (typeof superResolutionEnabled === 'boolean') value.superResolutionEnabled = superResolutionEnabled
    const superResolutionModel = store.getSync(prefix + 'superResolutionModel', value.superResolutionModel)
    if (typeof superResolutionModel === 'string') value.superResolutionModel = ReaderSettingsRepository.normalizeSuperResolutionModel(superResolutionModel)
    const superResolutionMaxHeight = store.getSync(prefix + 'superResolutionMaxHeight', value.superResolutionMaxHeight)
    if (typeof superResolutionMaxHeight === 'number') value.superResolutionMaxHeight = ReaderSettingsRepository.normalizeSuperResolutionMaxHeight(superResolutionMaxHeight)
  }

  async refresh(context: common.UIAbilityContext): Promise<void> {
    const value = connectReaderPresentation().snapshot()
    await ReaderGallerySettings.loadValues(context, value, this.prefix, this)
    this.mode.replace(value)
    await this.display.load(context)
    await this.loadFavorites(context)
  }

  // Native switch callbacks can echo a reset. Only deliberate edits create overrides.
  update(context: common.UIAbilityContext, mutate: (value: NhReaderPresentation) => void): Promise<NhReaderPresentation> {
    return ReaderLayoutPresets.ordered(async (): Promise<NhReaderPresentation> => {
      const before = this.mode.snapshot()
      const next = before.copy()
      mutate(next)
      const values: Record<string, preferences.ValueType> = {}
      if (before.pageGapPaged !== next.pageGapPaged) values[this.prefix + 'pageGapPaged'] = next.pageGapPaged
      if (before.pageGapContinuous !== next.pageGapContinuous) values[this.prefix + 'pageGapContinuous'] = next.pageGapContinuous
      if (before.webtoonWidth !== next.webtoonWidth) values[this.prefix + 'webtoonWidth'] = next.webtoonWidth
      if (before.webtoonTurnDistance !== next.webtoonTurnDistance) values[this.prefix + 'webtoonTurnDistance'] = next.webtoonTurnDistance
      if (before.superResolutionInputPercent !== next.superResolutionInputPercent) values[this.prefix + 'superResolutionInputPercent'] = next.superResolutionInputPercent
      if (before.showReaderClock !== next.showReaderClock) values[this.prefix + 'showReaderClock'] = next.showReaderClock
      if (before.showReaderBattery !== next.showReaderBattery) values[this.prefix + 'showReaderBattery'] = next.showReaderBattery
      if (before.imageScaleType !== next.imageScaleType) values[this.prefix + 'imageScaleType'] = next.imageScaleType
      if (before.zoomStart !== next.zoomStart) values[this.prefix + 'zoomStart'] = next.zoomStart
      if (before.doubleTapZoomEnabled !== next.doubleTapZoomEnabled) values[this.prefix + 'doubleTapZoomEnabled'] = next.doubleTapZoomEnabled
      if (before.imageLongPressEnabled !== next.imageLongPressEnabled) {
        values[this.prefix + 'imageLongPressEnabled'] = next.imageLongPressEnabled
      }
      if (before.doubleTapIntervalMs !== next.doubleTapIntervalMs) values[this.prefix + 'doubleTapIntervalMs'] = next.doubleTapIntervalMs
      if (before.preloadWifiOnly !== next.preloadWifiOnly) values[this.prefix + 'preloadWifiOnly'] = next.preloadWifiOnly
      if (before.volumeKeyReverse !== next.volumeKeyReverse) values[this.prefix + 'volumeKeyReverse'] = next.volumeKeyReverse
      if (before.smartKeyPageTurn !== next.smartKeyPageTurn) values[this.prefix + 'smartKeyPageTurn'] = next.smartKeyPageTurn
      if (before.eyeGazePageTurn !== next.eyeGazePageTurn) values[this.prefix + 'eyeGazePageTurn'] = next.eyeGazePageTurn
      if (before.readerControlBlur !== next.readerControlBlur) values[this.prefix + 'readerControlBlur'] = next.readerControlBlur
      if (before.showEnhancementIndicator !== next.showEnhancementIndicator) values[this.prefix + 'showEnhancementIndicator'] = next.showEnhancementIndicator
      if (before.mode !== next.mode) values[this.prefix + 'mode'] = next.mode
      if (before.keepScreenOn !== next.keepScreenOn) values[this.prefix + 'keepScreenOn'] = next.keepScreenOn
      if (before.preloadPages !== next.preloadPages) values[this.prefix + 'preloadPages'] = next.preloadPages
      if (before.showPageNumber !== next.showPageNumber) values[this.prefix + 'showPageNumber'] = next.showPageNumber
      if (before.backgroundMode !== next.backgroundMode) values[this.prefix + 'backgroundMode'] = next.backgroundMode
      if (before.imageScalingQuality !== next.imageScalingQuality) values[this.prefix + 'imageScalingQuality'] = next.imageScalingQuality
      if (before.fullscreen !== next.fullscreen) values[this.prefix + 'fullscreen'] = next.fullscreen
      if (before.autoPageSeconds !== next.autoPageSeconds) values[this.prefix + 'autoPageSeconds'] = next.autoPageSeconds
      if (before.volumeKeyTurn !== next.volumeKeyTurn) values[this.prefix + 'volumeKeyTurn'] = next.volumeKeyTurn
      if (before.doublePageEnabled !== next.doublePageEnabled) values[this.prefix + 'doublePageEnabled'] = next.doublePageEnabled
      if (before.spreadLayoutMode !== next.spreadLayoutMode) values[this.prefix + 'spreadLayoutMode'] = next.spreadLayoutMode
      if (before.pageTurnAnimation !== next.pageTurnAnimation) values[this.prefix + 'pageTurnAnimation'] = next.pageTurnAnimation
      if (before.tapZoneLayoutPaged !== next.tapZoneLayoutPaged) values[this.prefix + 'tapZoneLayoutPaged'] = next.tapZoneLayoutPaged
      if (before.tapZoneInvertPaged !== next.tapZoneInvertPaged) values[this.prefix + 'tapZoneInvertPaged'] = next.tapZoneInvertPaged
      if (before.tapZoneLayoutContinuous !== next.tapZoneLayoutContinuous) values[this.prefix + 'tapZoneLayoutContinuous'] = next.tapZoneLayoutContinuous
      if (before.tapZoneInvertContinuous !== next.tapZoneInvertContinuous) values[this.prefix + 'tapZoneInvertContinuous'] = next.tapZoneInvertContinuous
      if (before.cropBordersPaged !== next.cropBordersPaged) values[this.prefix + 'cropBordersPaged'] = next.cropBordersPaged
      if (before.cropBordersContinuous !== next.cropBordersContinuous) values[this.prefix + 'cropBordersContinuous'] = next.cropBordersContinuous
      if (before.cropStrengthPaged !== next.cropStrengthPaged) values[this.prefix + 'cropStrengthPaged'] = next.cropStrengthPaged
      if (before.cropStrengthContinuous !== next.cropStrengthContinuous) values[this.prefix + 'cropStrengthContinuous'] = next.cropStrengthContinuous
      if (before.superResolutionEnabled !== next.superResolutionEnabled) values[this.prefix + 'superResolutionEnabled'] = next.superResolutionEnabled
      if (before.superResolutionModel !== next.superResolutionModel) values[this.prefix + 'superResolutionModel'] = next.superResolutionModel
      if (before.superResolutionMaxHeight !== next.superResolutionMaxHeight) values[this.prefix + 'superResolutionMaxHeight'] = next.superResolutionMaxHeight
      if (Object.keys(values).length > 0) {
        commitReaderValues(await preferences.getPreferences(context, STORE_NAME), values)
        this.hasOverrides = true
        this.mode.replace(next)
      }
      return next
    })
  }

  async applyPreset(context: common.UIAbilityContext, id: string): Promise<void> {
    await ReaderLayoutPresets.ordered(async (): Promise<void> => {
      const store = await preferences.getPreferences(context, STORE_NAME)
      const item = ReaderLayoutPresets.decode(store.getAllSync() as Record<string, preferences.ValueType>)
        .find((candidate): boolean => candidate.id === id)
      if (!item) throw new Error('Missing preset')
      // Applying a named layout pins every field, including values currently inherited.
      const values: Record<string, preferences.ValueType> = {}
      values[this.prefix + 'mode'] = item.layout.mode
      values[this.prefix + 'doublePageEnabled'] = item.layout.doublePageEnabled
      values[this.prefix + 'spreadLayoutMode'] = item.layout.spreadLayoutMode
      values[this.prefix + 'pageGapPaged'] = item.layout.pageGapPaged
      values[this.prefix + 'pageGapContinuous'] = item.layout.pageGapContinuous
      // Older presets predate these choices. Leave the effective scale and origin intact.
      if (item.layout.imageScaleType !== undefined) values[this.prefix + 'imageScaleType'] = item.layout.imageScaleType
      if (item.layout.zoomStart !== undefined) values[this.prefix + 'zoomStart'] = item.layout.zoomStart
      values[this.prefix + 'webtoonWidth'] = item.layout.webtoonWidth
      values[this.prefix + 'cropBordersPaged'] = item.layout.cropBordersPaged
      values[this.prefix + 'cropBordersContinuous'] = item.layout.cropBordersContinuous
      values[this.prefix + 'cropStrengthPaged'] = item.layout.cropStrengthPaged
      values[this.prefix + 'cropStrengthContinuous'] = item.layout.cropStrengthContinuous
      commitReaderValues(store, values)
      await this.refresh(context)
    })
  }

  async write(context: common.UIAbilityContext, key: string, value: preferences.ValueType): Promise<void> {
    const store = await preferences.getPreferences(context, STORE_NAME)
    const values: Record<string, preferences.ValueType> = {}
    values[this.prefix + key] = value
    commitReaderValues(store, values)
    this.hasOverrides = true
  }

  inspectOverrides(store: preferences.Preferences): void {
    this.hasOverrides = Object.keys(store.getAllSync()).some((key: string): boolean => key.startsWith(this.prefix))
  }

  async reset(context: common.UIAbilityContext): Promise<void> {
    await ReaderLayoutPresets.ordered(async (): Promise<void> => {
      await this.display.finishWrites()
      const store = await preferences.getPreferences(context, STORE_NAME)
      const keys = Object.keys(store.getAllSync()).filter((key: string): boolean => key.startsWith(this.prefix))
      commitReaderValues(store, {}, keys)
      this.hasOverrides = false
      this.onCropReset?.()
      await this.refresh(context)
    })
  }

  async loadFavorites(context: common.UIAbilityContext): Promise<void> {
    const store = await preferences.getPreferences(context, STORE_NAME)
    this.favoriteKeys = ReaderGallerySettings.readFavoriteKeys(store)
  }

  toggleFavorite(context: common.UIAbilityContext, key: string): Promise<void> {
    return ReaderLayoutPresets.ordered(async (): Promise<void> => {
      const store = await preferences.getPreferences(context, STORE_NAME)
      const keys = ReaderGallerySettings.readFavoriteKeys(store)
      const next = keys.includes(key) ? keys.filter((value: string): boolean => value !== key) : keys.concat([key])
      const values: Record<string, preferences.ValueType> = {}
      values[FAVORITE_KEY] = JSON.stringify(next)
      commitReaderValues(store, values)
      this.favoriteKeys = next
    })
  }

  private static readFavoriteKeys(store: preferences.Preferences): string[] {
    try {
      const value = JSON.parse(store.getSync(FAVORITE_KEY, '[]') as string) as string[]
      return Array.isArray(value) ? value.filter((key: string): boolean => typeof key === 'string') : []
    } catch (_) {
      return []
    }
  }
}
