import { ReaderIndicatorValues } from '../settings/ReaderIndicatorSettings'
import { NhReaderTapZoneInvert, NhReaderTapZoneLayout } from './NhReaderTapZone'
import { ReaderPageCropStrength } from './ReaderPageCropBounds'

/**
 * Reader presentation stays wholly on-device. These modes change only how
 * already-authorized reader pages are navigated; they never affect requests,
 * caching policy, history semantics, or remote state.
 */
export enum NhReaderMode {
  VERTICAL = 'vertical',
  /** Legacy persisted value retained as the left-to-right paged default. */
  PAGED = 'paged',
  PAGED_RTL = 'paged_rtl',
  PAGED_VERTICAL = 'paged_vertical',
  HORIZONTAL_CONTINUOUS_LTR = 'horizontal_continuous_ltr',
  HORIZONTAL_CONTINUOUS_RTL = 'horizontal_continuous_rtl',
}

export function isNhReaderHorizontalContinuousMode(mode: string): boolean {
  return mode === NhReaderMode.HORIZONTAL_CONTINUOUS_LTR || mode === NhReaderMode.HORIZONTAL_CONTINUOUS_RTL
}

export function isNhReaderContinuousMode(mode: string): boolean {
  return mode === NhReaderMode.VERTICAL || isNhReaderHorizontalContinuousMode(mode)
}

/** Per-gallery page pairing parity for horizontal double-page reading. */
/** Which reader implementation opens the ordinary production Reader route. */
export enum NhReaderImplementation {
  /** The shared reader-kit surface; the production default. */
  SHARED = 'shared',
  /** The pre-migration host reader; a user-visible temporary fallback. */
  LEGACY = 'legacy',
}

export enum NhReaderColumnMode {
  /** Page 1, 3, 5... starts a two-page spread. */
  ODD_LEFT = 'odd_left',
  /** Page 1 is a cover singleton; page 2, 4, 6... starts a spread. */
  EVEN_LEFT = 'even_left',
}

/** Geometry of an eligible two-page Reader spread; page pairing remains separate. */
export enum NhReaderSpreadLayout {
  JOINED = 'joined',
  SPLIT = 'split',
}

/** Final Reader image sampling only; it never changes source or cache identity. */
export enum NhReaderImageScalingQuality {
  LOW = 'low',
  MEDIUM = 'medium',
  HIGH = 'high',
}

/** Local Reader canvas palette; Auto follows the effective app theme. */
export enum NhReaderBackgroundMode {
  BLACK = 'black',
  GRAY = 'gray',
  WHITE = 'white',
  AUTO = 'auto',
}

/**
 * The user-selected local enhancement model. The identifiers are durable
 * reader preferences, never model-file paths or a network selection.
 */
export enum NhReaderSuperResolutionModel {
  QUICKSRNET_MEDIUM_2X = 'quickSrNetMedium2x',
  WAIFU2X_FAST_NOISE2 = 'waifu2x-fast-upconv7-noise2',
  WAIFU2X_CUNET_NOISE2 = 'waifu2x-cunet-noise2',
  REAL_CUGAN_SE = 'realcugan-se-no-denoise',
  REAL_CUGAN_PRO = 'realcugan-pro-no-denoise',
  REAL_CUGAN_NOSE = 'realcugan-nose-no-denoise',
  MANGAJANAI_8 = 'mangajanai-8-176x240',
  MANGAJANAI_12 = 'mangajanai-12-176x240',
  WAIFU2X_ART_NOISE0_2X = 'waifu2x_art_noise0_2x',
  WAIFU2X_PHOTO_NOISE0_2X = 'waifu2x_photo_noise0_2x',
  REAL_ESRGAN_X2PLUS = 'realesrgan_x2plus',
  SYSTEM_CORE_VISION = 'system_core_vision',
}

/** Bounded local decode choices shared by Settings, persistence, and Reader. */
export const READER_SUPER_RESOLUTION_MAX_SOURCE_HEIGHT: number = 2000
export const READER_SUPER_RESOLUTION_MAX_SOURCE_HEIGHT_CHOICES: number[] = [1000, 1500, 2000]

/**
 * One local Reader presentation snapshot.  It is deliberately separate from
 * gallery data and request state: changing one of these values must preserve
 * the current Reader route, source-page index, cache, and history boundary.
 */
export class NhReaderPresentation implements ReaderIndicatorValues {
  pageGapPaged: ReaderPageGap = 'none'
  pageGapContinuous: ReaderPageGap = 'none'
  webtoonWidth: number = 100
  webtoonTurnDistance: number = 75
  superResolutionInputPercent: number = -1
  showReaderClock: boolean = false
  showReaderBattery: boolean = false
  imageScaleType: number = 1
  zoomStart: number = 1
  doubleTapZoomEnabled: boolean = true
  doubleTapIntervalMs: number = 300
  imageLongPressEnabled: boolean = true
  preloadWifiOnly: boolean = false
  volumeKeyReverse: boolean = false
  smartKeyPageTurn: boolean = true
  eyeGazePageTurn: boolean = false
  readerControlBlur: boolean = true
  showEnhancementIndicator: boolean = true
  mode: NhReaderMode = NhReaderMode.PAGED
  keepScreenOn: boolean = true
  preloadPages: number = 2
  /** Keep the canonical page range visible while Reader chrome is hidden. */
  showPageNumber: boolean = true
  /** Preserve the existing black Reader canvas for installations without this key. */
  backgroundMode: NhReaderBackgroundMode = NhReaderBackgroundMode.BLACK
  /** Explicitly use Mipmap instead of ArkUI Image's default low sampling. */
  imageScalingQuality: NhReaderImageScalingQuality = NhReaderImageScalingQuality.MEDIUM
  fullscreen: boolean = true
  autoPageSeconds: number = 3
  volumeKeyTurn: boolean = false
  /**
   * This remains a request rather than an effective-layout flag.  A narrow
   * Reader canvas falls back to one page without overwriting the user's
   * preference, so rotating or moving to a wide window can restore spreads.
  */
  doublePageEnabled: boolean = false
  /** Preserve existing ratio-sized spreads unless the user explicitly chooses equal panes. */
  spreadLayoutMode: NhReaderSpreadLayout = NhReaderSpreadLayout.JOINED
  /** Animate only adjacent programmatic Pager moves; direct Swipe stays component-owned. */
  pageTurnAnimation: boolean = true
  tapZoneLayoutPaged: NhReaderTapZoneLayout = NhReaderTapZoneLayout.RIGHT_LEFT
  tapZoneInvertPaged: NhReaderTapZoneInvert = NhReaderTapZoneInvert.NONE
  tapZoneLayoutContinuous: NhReaderTapZoneLayout = NhReaderTapZoneLayout.RIGHT_LEFT
  tapZoneInvertContinuous: NhReaderTapZoneInvert = NhReaderTapZoneInvert.NONE
  /** Disabled by default; detection failure always falls back to the untouched page. */
  cropBordersPaged: boolean = false
  cropBordersContinuous: boolean = false
  cropStrengthPaged: string = ReaderPageCropStrength.STANDARD
  cropStrengthContinuous: string = ReaderPageCropStrength.STANDARD
  /** Explicit opt-in; the original Reader image always remains available. */
  superResolutionEnabled: boolean = false
  /** Existing installations resolve to the original art model without a migration download. */
  superResolutionModel: NhReaderSuperResolutionModel = NhReaderSuperResolutionModel.WAIFU2X_ART_NOISE0_2X
  /** The largest source edge accepted for local enhancement decoding. */
  superResolutionMaxHeight: number = READER_SUPER_RESOLUTION_MAX_SOURCE_HEIGHT
  /** Which implementation opens next; defaults to the shared reader for production. */
  readerImplementation: NhReaderImplementation = NhReaderImplementation.SHARED

  copy(): NhReaderPresentation {
    const result: NhReaderPresentation = new NhReaderPresentation()
    result.pageGapPaged = this.pageGapPaged
    result.pageGapContinuous = this.pageGapContinuous
    result.webtoonWidth = this.webtoonWidth
    result.webtoonTurnDistance = this.webtoonTurnDistance
    result.superResolutionInputPercent = this.superResolutionInputPercent
    result.showReaderClock = this.showReaderClock
    result.showReaderBattery = this.showReaderBattery
    result.imageScaleType = this.imageScaleType
    result.zoomStart = this.zoomStart
    result.doubleTapZoomEnabled = this.doubleTapZoomEnabled
    result.doubleTapIntervalMs = this.doubleTapIntervalMs
    result.imageLongPressEnabled = this.imageLongPressEnabled
    result.preloadWifiOnly = this.preloadWifiOnly
    result.volumeKeyReverse = this.volumeKeyReverse
    result.smartKeyPageTurn = this.smartKeyPageTurn
    result.eyeGazePageTurn = this.eyeGazePageTurn
    result.readerControlBlur = this.readerControlBlur
    result.showEnhancementIndicator = this.showEnhancementIndicator
    result.mode = this.mode
    result.keepScreenOn = this.keepScreenOn
    result.preloadPages = this.preloadPages
    result.showPageNumber = this.showPageNumber
    result.backgroundMode = this.backgroundMode
    result.imageScalingQuality = this.imageScalingQuality
    result.fullscreen = this.fullscreen
    result.autoPageSeconds = this.autoPageSeconds
    result.volumeKeyTurn = this.volumeKeyTurn
    result.doublePageEnabled = this.doublePageEnabled
    result.spreadLayoutMode = this.spreadLayoutMode
    result.pageTurnAnimation = this.pageTurnAnimation
    result.tapZoneLayoutPaged = this.tapZoneLayoutPaged
    result.tapZoneInvertPaged = this.tapZoneInvertPaged
    result.tapZoneLayoutContinuous = this.tapZoneLayoutContinuous
    result.tapZoneInvertContinuous = this.tapZoneInvertContinuous
    result.cropBordersPaged = this.cropBordersPaged
    result.cropBordersContinuous = this.cropBordersContinuous
    result.cropStrengthPaged = this.cropStrengthPaged
    result.cropStrengthContinuous = this.cropStrengthContinuous
    result.superResolutionEnabled = this.superResolutionEnabled
    result.superResolutionModel = this.superResolutionModel
    result.superResolutionMaxHeight = this.superResolutionMaxHeight
    return result
  }

  activeTapZoneLayout(): NhReaderTapZoneLayout {
    return isNhReaderContinuousMode(this.mode) ? this.tapZoneLayoutContinuous : this.tapZoneLayoutPaged
  }

  activeTapZoneInvert(): NhReaderTapZoneInvert {
    return isNhReaderContinuousMode(this.mode) ? this.tapZoneInvertContinuous : this.tapZoneInvertPaged
  }
}

export type ReaderPageGap = 'none' | 'compact' | 'normal' | 'wide'

// Both preferences keep NextN's seamless layout when upgrading or reading an older backup.
export function normalizePageGap(value: string): ReaderPageGap {
  if (value === 'compact' || value === 'normal' || value === 'wide') return value
  return 'none'
}

export function pagedPageGapVp(gap: ReaderPageGap): number {
  return gap === 'compact' ? 2 : gap === 'normal' ? 8 : gap === 'wide' ? 18 : 0
}

export function continuousPageGapVp(gap: ReaderPageGap): number {
  return gap === 'compact' ? 4 : gap === 'normal' ? 10 : gap === 'wide' ? 18 : 0
}
