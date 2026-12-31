import { preferences } from '@kit.ArkData'
import { IMAGE_HOLD_KEY, ReaderGallerySettings } from '../settings/ReaderGallerySettings'
import { ReaderLayoutPresets, commitReaderValues } from '../settings/ReaderLayoutPresets'
import { common } from '@kit.AbilityKit'
import {
  NhReaderBackgroundMode,
  NhReaderImplementation,
  NhReaderImageScalingQuality,
  NhReaderMode,
  isNhReaderHorizontalContinuousMode,
  NhReaderPresentation,
  NhReaderSpreadLayout,
  NhReaderSuperResolutionModel,
  READER_SUPER_RESOLUTION_MAX_SOURCE_HEIGHT,
  READER_SUPER_RESOLUTION_MAX_SOURCE_HEIGHT_CHOICES,
} from '../model/NhReaderSettings'
import {
  NhReaderTapZoneInvert,
  NhReaderTapZoneLayout,
  NhReaderTapZoneResolver,
} from '../model/NhReaderTapZone'
import { ReaderPageCropDetector } from '../model/ReaderPageCropBounds'
import { connectReaderPresentation, ReaderPresentationState } from '../state/ReaderPresentationState'
import { ReaderSettingsRepository } from '../storage/ReaderSettingsRepository'

/**
 * Keeps the durable Reader preference repository and the live presentation
 * signal in one order.  Publication intentionally happens before the queued
 * RDB write, so a sheet choice changes the currently open Reader instead of
 * waiting for that Reader to be reopened.
 */
export class ReaderPresentationService {
  private static restoreTask: Promise<void> | null = null
  private static restored: boolean = false

  static async restore(context: common.UIAbilityContext): Promise<void> {
    if (ReaderPresentationService.restored) {
      return
    }
    if (ReaderPresentationService.restoreTask !== null) {
      await ReaderPresentationService.restoreTask
      return
    }
    const task: Promise<void> = ReaderPresentationService.restoreInternal(context)
    ReaderPresentationService.restoreTask = task
    try {
      await task
      ReaderPresentationService.restored = true
    } finally {
      ReaderPresentationService.restoreTask = null
    }
  }

  static snapshot(): NhReaderPresentation {
    return ReaderPresentationService.state().snapshot()
  }

  static setMode(context: common.UIAbilityContext, mode: NhReaderMode, scope: ReaderGallerySettings | null = null): Promise<NhReaderPresentation> {
    return ReaderPresentationService.update(context, scope, (presentation: NhReaderPresentation): void => {
      presentation.mode = ReaderPresentationService.normalizeMode(mode)
    }, (presentation: NhReaderPresentation): Promise<void> => {
      return ReaderSettingsRepository.saveMode(context, presentation.mode)
    })
  }

  static setKeepScreenOn(context: common.UIAbilityContext, enabled: boolean, scope: ReaderGallerySettings | null = null): Promise<NhReaderPresentation> {
    return ReaderPresentationService.update(context, scope, (presentation: NhReaderPresentation): void => {
      presentation.keepScreenOn = enabled
    }, (presentation: NhReaderPresentation): Promise<void> => {
      return ReaderSettingsRepository.saveKeepScreenOn(context, presentation.keepScreenOn)
    })
  }

  static setPreloadPages(context: common.UIAbilityContext, pages: number, scope: ReaderGallerySettings | null = null): Promise<NhReaderPresentation> {
    return ReaderPresentationService.update(context, scope, (presentation: NhReaderPresentation): void => {
      presentation.preloadPages = ReaderSettingsRepository.normalizePreloadPages(pages)
    }, (presentation: NhReaderPresentation): Promise<void> => {
      return ReaderSettingsRepository.savePreloadPages(context, presentation.preloadPages)
    })
  }

  static setShowPageNumber(context: common.UIAbilityContext, enabled: boolean, scope: ReaderGallerySettings | null = null): Promise<NhReaderPresentation> {
    return ReaderPresentationService.update(context, scope, (presentation: NhReaderPresentation): void => {
      presentation.showPageNumber = enabled
    }, (presentation: NhReaderPresentation): Promise<void> => {
      return ReaderSettingsRepository.saveShowPageNumber(context, presentation.showPageNumber)
    })
  }

  static setImageScalingQuality(
    context: common.UIAbilityContext,
    quality: NhReaderImageScalingQuality, scope: ReaderGallerySettings | null = null): Promise<NhReaderPresentation> {
    return ReaderPresentationService.update(context, scope, (presentation: NhReaderPresentation): void => {
      presentation.imageScalingQuality = ReaderPresentationService.normalizeImageScalingQuality(quality)
    }, (presentation: NhReaderPresentation): Promise<void> => {
      return ReaderSettingsRepository.saveImageScalingQuality(context, presentation.imageScalingQuality)
    })
  }

  static setBackgroundMode(
    context: common.UIAbilityContext,
    mode: NhReaderBackgroundMode, scope: ReaderGallerySettings | null = null): Promise<NhReaderPresentation> {
    return ReaderPresentationService.update(context, scope, (presentation: NhReaderPresentation): void => {
      presentation.backgroundMode = ReaderPresentationService.normalizeBackgroundMode(mode)
    }, (presentation: NhReaderPresentation): Promise<void> => {
      return ReaderSettingsRepository.saveBackgroundMode(context, presentation.backgroundMode)
    })
  }

  static setReaderImplementation(
    context: common.UIAbilityContext,
    implementation: NhReaderImplementation, scope: ReaderGallerySettings | null = null): Promise<NhReaderPresentation> {
    return ReaderPresentationService.update(context, scope, (presentation: NhReaderPresentation): void => {
      presentation.readerImplementation = implementation === NhReaderImplementation.LEGACY
        ? NhReaderImplementation.LEGACY
        : NhReaderImplementation.SHARED
    }, (presentation: NhReaderPresentation): Promise<void> => {
      return ReaderSettingsRepository.saveReaderImplementation(context, presentation.readerImplementation)
    })
  }

  static setFullscreen(context: common.UIAbilityContext, enabled: boolean, scope: ReaderGallerySettings | null = null): Promise<NhReaderPresentation> {
    return ReaderPresentationService.update(context, scope, (presentation: NhReaderPresentation): void => {
      presentation.fullscreen = enabled
    }, (presentation: NhReaderPresentation): Promise<void> => {
      return ReaderSettingsRepository.saveFullscreen(context, presentation.fullscreen)
    })
  }

  static setAutoPageSeconds(context: common.UIAbilityContext, seconds: number, scope: ReaderGallerySettings | null = null): Promise<NhReaderPresentation> {
    return ReaderPresentationService.update(context, scope, (presentation: NhReaderPresentation): void => {
      presentation.autoPageSeconds = ReaderPresentationService.normalizeAutoPageSeconds(seconds)
    }, (presentation: NhReaderPresentation): Promise<void> => {
      return ReaderSettingsRepository.saveAutoPageSeconds(context, presentation.autoPageSeconds)
    })
  }

  static setVolumeKeyTurn(context: common.UIAbilityContext, enabled: boolean, scope: ReaderGallerySettings | null = null): Promise<NhReaderPresentation> {
    return ReaderPresentationService.update(context, scope, (presentation: NhReaderPresentation): void => {
      presentation.volumeKeyTurn = enabled
    }, (presentation: NhReaderPresentation): Promise<void> => {
      return ReaderSettingsRepository.saveVolumeKeyTurn(context, presentation.volumeKeyTurn)
    })
  }

  static setDoublePageEnabled(context: common.UIAbilityContext, enabled: boolean, scope: ReaderGallerySettings | null = null): Promise<NhReaderPresentation> {
    return ReaderPresentationService.update(context, scope, (presentation: NhReaderPresentation): void => {
      presentation.doublePageEnabled = enabled
    }, (presentation: NhReaderPresentation): Promise<void> => {
      return ReaderSettingsRepository.saveDoublePageEnabled(context, presentation.doublePageEnabled)
    })
  }

  static setSpreadLayout(
    context: common.UIAbilityContext,
    layout: NhReaderSpreadLayout, scope: ReaderGallerySettings | null = null): Promise<NhReaderPresentation> {
    return ReaderPresentationService.update(context, scope, (presentation: NhReaderPresentation): void => {
      presentation.spreadLayoutMode = ReaderPresentationService.normalizeSpreadLayout(layout)
    }, (presentation: NhReaderPresentation): Promise<void> => {
      return ReaderSettingsRepository.saveSpreadLayout(context, presentation.spreadLayoutMode)
    })
  }

  static setPageTurnAnimation(context: common.UIAbilityContext, enabled: boolean, scope: ReaderGallerySettings | null = null): Promise<NhReaderPresentation> {
    return ReaderPresentationService.update(context, scope, (presentation: NhReaderPresentation): void => {
      presentation.pageTurnAnimation = enabled
    }, (presentation: NhReaderPresentation): Promise<void> => {
      return ReaderSettingsRepository.savePageTurnAnimation(context, presentation.pageTurnAnimation)
    })
  }

  static setTapZoneLayoutPaged(
    context: common.UIAbilityContext,
    layout: NhReaderTapZoneLayout, scope: ReaderGallerySettings | null = null): Promise<NhReaderPresentation> {
    return ReaderPresentationService.update(context, scope, (presentation: NhReaderPresentation): void => {
      presentation.tapZoneLayoutPaged = NhReaderTapZoneResolver.normalizeLayout(layout)
    }, (presentation: NhReaderPresentation): Promise<void> => {
      return ReaderSettingsRepository.saveTapZoneLayoutPaged(
        context,
        presentation.tapZoneLayoutPaged,
      )
    })
  }

  static setTapZoneInvertPaged(
    context: common.UIAbilityContext,
    invert: NhReaderTapZoneInvert, scope: ReaderGallerySettings | null = null): Promise<NhReaderPresentation> {
    return ReaderPresentationService.update(context, scope, (presentation: NhReaderPresentation): void => {
      presentation.tapZoneInvertPaged = NhReaderTapZoneResolver.normalizeInvert(invert)
    }, (presentation: NhReaderPresentation): Promise<void> => {
      return ReaderSettingsRepository.saveTapZoneInvertPaged(
        context,
        presentation.tapZoneInvertPaged,
      )
    })
  }

  static setTapZoneLayoutContinuous(
    context: common.UIAbilityContext,
    layout: NhReaderTapZoneLayout, scope: ReaderGallerySettings | null = null): Promise<NhReaderPresentation> {
    return ReaderPresentationService.update(context, scope, (presentation: NhReaderPresentation): void => {
      presentation.tapZoneLayoutContinuous = NhReaderTapZoneResolver.normalizeLayout(layout)
    }, (presentation: NhReaderPresentation): Promise<void> => {
      return ReaderSettingsRepository.saveTapZoneLayoutContinuous(
        context,
        presentation.tapZoneLayoutContinuous,
      )
    })
  }

  static setTapZoneInvertContinuous(
    context: common.UIAbilityContext,
    invert: NhReaderTapZoneInvert, scope: ReaderGallerySettings | null = null): Promise<NhReaderPresentation> {
    return ReaderPresentationService.update(context, scope, (presentation: NhReaderPresentation): void => {
      presentation.tapZoneInvertContinuous = NhReaderTapZoneResolver.normalizeInvert(invert)
    }, (presentation: NhReaderPresentation): Promise<void> => {
      return ReaderSettingsRepository.saveTapZoneInvertContinuous(
        context,
        presentation.tapZoneInvertContinuous,
      )
    })
  }

  static setCropBordersPaged(
    context: common.UIAbilityContext,
    enabled: boolean, scope: ReaderGallerySettings | null = null): Promise<NhReaderPresentation> {
    return ReaderPresentationService.update(context, scope, (presentation: NhReaderPresentation): void => {
      presentation.cropBordersPaged = enabled
    }, (presentation: NhReaderPresentation): Promise<void> => {
      return ReaderSettingsRepository.saveCropBordersPaged(context, presentation.cropBordersPaged)
    })
  }

  static setCropBordersContinuous(
    context: common.UIAbilityContext,
    enabled: boolean, scope: ReaderGallerySettings | null = null): Promise<NhReaderPresentation> {
    return ReaderPresentationService.update(context, scope, (presentation: NhReaderPresentation): void => {
      presentation.cropBordersContinuous = enabled
    }, (presentation: NhReaderPresentation): Promise<void> => {
      return ReaderSettingsRepository.saveCropBordersContinuous(context, presentation.cropBordersContinuous)
    })
  }

  static setCropStrengthPaged(
    context: common.UIAbilityContext,
    strength: string, scope: ReaderGallerySettings | null = null): Promise<NhReaderPresentation> {
    return ReaderPresentationService.update(context, scope, (presentation: NhReaderPresentation): void => {
      presentation.cropStrengthPaged = ReaderPageCropDetector.normalizeStrength(strength)
    }, (presentation: NhReaderPresentation): Promise<void> => {
      return ReaderSettingsRepository.saveCropStrengthPaged(context, presentation.cropStrengthPaged)
    })
  }

  static setCropStrengthContinuous(
    context: common.UIAbilityContext,
    strength: string, scope: ReaderGallerySettings | null = null): Promise<NhReaderPresentation> {
    return ReaderPresentationService.update(context, scope, (presentation: NhReaderPresentation): void => {
      presentation.cropStrengthContinuous = ReaderPageCropDetector.normalizeStrength(strength)
    }, (presentation: NhReaderPresentation): Promise<void> => {
      return ReaderSettingsRepository.saveCropStrengthContinuous(context, presentation.cropStrengthContinuous)
    })
  }

  static setSuperResolutionEnabled(
    context: common.UIAbilityContext,
    enabled: boolean, scope: ReaderGallerySettings | null = null): Promise<NhReaderPresentation> {
    return ReaderPresentationService.update(context, scope, (presentation: NhReaderPresentation): void => {
      presentation.superResolutionEnabled = enabled
    }, (presentation: NhReaderPresentation): Promise<void> => {
      return ReaderSettingsRepository.saveSuperResolutionEnabled(
        context,
        presentation.superResolutionEnabled,
      )
    })
  }

  static setSuperResolutionModel(
    context: common.UIAbilityContext,
    model: NhReaderSuperResolutionModel, scope: ReaderGallerySettings | null = null): Promise<NhReaderPresentation> {
    return ReaderPresentationService.update(context, scope, (presentation: NhReaderPresentation): void => {
      presentation.superResolutionModel = ReaderPresentationService.normalizeSuperResolutionModel(model)
    }, (presentation: NhReaderPresentation): Promise<void> => {
      return ReaderSettingsRepository.saveSuperResolutionModel(
        context,
        presentation.superResolutionModel,
      )
    })
  }

  static setSuperResolutionMaxHeight(
    context: common.UIAbilityContext,
    height: number, scope: ReaderGallerySettings | null = null): Promise<NhReaderPresentation> {
    return ReaderPresentationService.update(context, scope, (presentation: NhReaderPresentation): void => {
      presentation.superResolutionMaxHeight = ReaderPresentationService.normalizeSuperResolutionMaxHeight(height)
    }, (presentation: NhReaderPresentation): Promise<void> => {
      return ReaderSettingsRepository.saveSuperResolutionMaxHeight(
        context,
        presentation.superResolutionMaxHeight,
      )
    })
  }

  static async restoreFromBackup(context: common.UIAbilityContext): Promise<void> {
    if (ReaderPresentationService.restoreTask !== null) {
      await ReaderPresentationService.restoreTask
    }
    ReaderPresentationService.restored = false
    await ReaderPresentationService.restore(context)
  }

  private static async restoreInternal(context: common.UIAbilityContext): Promise<void> {
    const values: [
      NhReaderMode,
      boolean,
      number,
      boolean,
      NhReaderBackgroundMode,
      NhReaderImageScalingQuality,
      boolean,
      number,
      boolean,
      boolean,
      NhReaderSpreadLayout,
      boolean,
      NhReaderTapZoneLayout,
      NhReaderTapZoneInvert,
      NhReaderTapZoneLayout,
      NhReaderTapZoneInvert,
      boolean,
      boolean,
      string,
      string,
      boolean,
      NhReaderSuperResolutionModel,
      number,
      string,
    ] = await Promise.all([
      ReaderSettingsRepository.mode(context),
      ReaderSettingsRepository.keepScreenOn(context),
      ReaderSettingsRepository.preloadPages(context),
      ReaderSettingsRepository.showPageNumber(context),
      ReaderSettingsRepository.backgroundMode(context),
      ReaderSettingsRepository.imageScalingQuality(context),
      ReaderSettingsRepository.fullscreen(context),
      ReaderSettingsRepository.autoPageSeconds(context),
      ReaderSettingsRepository.volumeKeyTurn(context),
      ReaderSettingsRepository.doublePageEnabled(context),
      ReaderSettingsRepository.spreadLayout(context),
      ReaderSettingsRepository.pageTurnAnimation(context),
      ReaderSettingsRepository.tapZoneLayoutPaged(context),
      ReaderSettingsRepository.tapZoneInvertPaged(context),
      ReaderSettingsRepository.tapZoneLayoutContinuous(context),
      ReaderSettingsRepository.tapZoneInvertContinuous(context),
      ReaderSettingsRepository.cropBordersPaged(context),
      ReaderSettingsRepository.cropBordersContinuous(context),
      ReaderSettingsRepository.cropStrengthPaged(context),
      ReaderSettingsRepository.cropStrengthContinuous(context),
      ReaderSettingsRepository.superResolutionEnabled(context),
      ReaderSettingsRepository.superResolutionModel(context),
      ReaderSettingsRepository.superResolutionMaxHeight(context),
      ReaderSettingsRepository.readerImplementation(context),
    ])
    const presentation: NhReaderPresentation = new NhReaderPresentation()
    presentation.mode = values[0]
    presentation.keepScreenOn = values[1]
    presentation.preloadPages = values[2]
    presentation.showPageNumber = values[3]
    presentation.backgroundMode = values[4]
    presentation.imageScalingQuality = values[5]
    presentation.fullscreen = values[6]
    presentation.autoPageSeconds = values[7]
    presentation.volumeKeyTurn = values[8]
    presentation.doublePageEnabled = values[9]
    presentation.spreadLayoutMode = values[10]
    presentation.pageTurnAnimation = values[11]
    presentation.tapZoneLayoutPaged = values[12]
    presentation.tapZoneInvertPaged = values[13]
    presentation.tapZoneLayoutContinuous = values[14]
    presentation.tapZoneInvertContinuous = values[15]
    presentation.cropBordersPaged = values[16]
    presentation.cropBordersContinuous = values[17]
    presentation.cropStrengthPaged = values[18]
    presentation.cropStrengthContinuous = values[19]
    presentation.superResolutionEnabled = values[20]
    presentation.superResolutionModel = values[21]
    presentation.superResolutionMaxHeight = values[22]
    presentation.readerImplementation = values[23] === 'legacy'
      ? NhReaderImplementation.LEGACY
      : NhReaderImplementation.SHARED
    await ReaderGallerySettings.loadValues(context, presentation, 'reader.ext.v1.')
    ReaderPresentationService.state().replace(presentation)
  }

  static async setExtra(context: common.UIAbilityContext, scope: ReaderGallerySettings | null,
    change: (value: NhReaderPresentation) => void): Promise<void> {
    if (scope) {
      await scope.update(context, change)
      return
    }
    await ReaderPresentationService.restore(context)
    await ReaderLayoutPresets.ordered(async (): Promise<void> => {
      const next = ReaderPresentationService.snapshot()
      change(next)
      const values: Record<string, preferences.ValueType> = {}
      values['reader.ext.v1.pageGapPaged'] = next.pageGapPaged
      values['reader.ext.v1.pageGapContinuous'] = next.pageGapContinuous
      values['reader.ext.v1.webtoonWidth'] = next.webtoonWidth
      values['reader.ext.v1.webtoonTurnDistance'] = next.webtoonTurnDistance
      values['reader.ext.v1.superResolutionInputPercent'] = next.superResolutionInputPercent
      values['reader.ext.v1.showReaderClock'] = next.showReaderClock
      values['reader.ext.v1.showReaderBattery'] = next.showReaderBattery
      values['reader.ext.v1.imageScaleType'] = next.imageScaleType
      values['reader.ext.v1.zoomStart'] = next.zoomStart
      values['reader.ext.v1.doubleTapZoomEnabled'] = next.doubleTapZoomEnabled
      values['reader.ext.v1.doubleTapIntervalMs'] = next.doubleTapIntervalMs
      values[IMAGE_HOLD_KEY] = next.imageLongPressEnabled
      values['reader.ext.v1.preloadWifiOnly'] = next.preloadWifiOnly
      values['reader.ext.v1.volumeKeyReverse'] = next.volumeKeyReverse
      values['reader.ext.v1.smartKeyPageTurn'] = next.smartKeyPageTurn
      values['reader.ext.v1.eyeGazePageTurn'] = next.eyeGazePageTurn
      values['reader.ext.v1.readerControlBlur'] = next.readerControlBlur
      values['reader.ext.v1.showEnhancementIndicator'] = next.showEnhancementIndicator
      commitReaderValues(await preferences.getPreferences(context, 'nextn_settings'), values)
      ReaderPresentationService.state().replace(next)
    })
  }

  private static async update(
    context: common.UIAbilityContext,
    scope: ReaderGallerySettings | null,
    mutate: (presentation: NhReaderPresentation) => void,
    persist: (presentation: NhReaderPresentation) => Promise<void>,
  ): Promise<NhReaderPresentation> {
    await ReaderPresentationService.restore(context)
    if (scope) return scope.update(context, mutate)
    const presentation: NhReaderPresentation = ReaderPresentationService.snapshot()
    mutate(presentation)
    ReaderPresentationService.state().replace(presentation)
    await persist(presentation)
    return presentation.copy()
  }

  private static state(): ReaderPresentationState {
    return connectReaderPresentation()
  }

  private static normalizeMode(mode: NhReaderMode): NhReaderMode {
    if (mode === NhReaderMode.VERTICAL || isNhReaderHorizontalContinuousMode(mode) || mode === NhReaderMode.PAGED ||
      mode === NhReaderMode.PAGED_RTL || mode === NhReaderMode.PAGED_VERTICAL) {
      return mode
    }
    return NhReaderMode.PAGED
  }

  private static normalizeImageScalingQuality(value: NhReaderImageScalingQuality): NhReaderImageScalingQuality {
    if (value === NhReaderImageScalingQuality.LOW || value === NhReaderImageScalingQuality.HIGH) {
      return value
    }
    return NhReaderImageScalingQuality.MEDIUM
  }

  private static normalizeBackgroundMode(value: NhReaderBackgroundMode): NhReaderBackgroundMode {
    if (value === NhReaderBackgroundMode.GRAY ||
      value === NhReaderBackgroundMode.WHITE ||
      value === NhReaderBackgroundMode.AUTO) {
      return value
    }
    return NhReaderBackgroundMode.BLACK
  }

  private static normalizeSpreadLayout(value: NhReaderSpreadLayout): NhReaderSpreadLayout {
    return value === NhReaderSpreadLayout.SPLIT ? NhReaderSpreadLayout.SPLIT : NhReaderSpreadLayout.JOINED
  }

  private static normalizeAutoPageSeconds(value: number): number {
    if (!Number.isFinite(value)) {
      return 3
    }
    return Math.max(1, Math.min(60, Math.round(value)))
  }

  private static normalizeSuperResolutionMaxHeight(value: number): number {
    const normalized: number = Math.round(value)
    for (let index: number = 0; index < READER_SUPER_RESOLUTION_MAX_SOURCE_HEIGHT_CHOICES.length; index++) {
      if (normalized === READER_SUPER_RESOLUTION_MAX_SOURCE_HEIGHT_CHOICES[index]) {
        return normalized
      }
    }
    return READER_SUPER_RESOLUTION_MAX_SOURCE_HEIGHT
  }

  private static normalizeSuperResolutionModel(value: NhReaderSuperResolutionModel): NhReaderSuperResolutionModel {
    if (value === NhReaderSuperResolutionModel.QUICKSRNET_MEDIUM_2X ||
      value === NhReaderSuperResolutionModel.WAIFU2X_FAST_NOISE2 ||
      value === NhReaderSuperResolutionModel.WAIFU2X_CUNET_NOISE2 ||
      value === NhReaderSuperResolutionModel.REAL_CUGAN_SE ||
      value === NhReaderSuperResolutionModel.REAL_CUGAN_PRO ||
      value === NhReaderSuperResolutionModel.REAL_CUGAN_NOSE ||
      value === NhReaderSuperResolutionModel.MANGAJANAI_8 ||
      value === NhReaderSuperResolutionModel.MANGAJANAI_12 ||
      value === NhReaderSuperResolutionModel.WAIFU2X_PHOTO_NOISE0_2X ||
      value === NhReaderSuperResolutionModel.WAIFU2X_ART_NOISE0_2X ||
      value === NhReaderSuperResolutionModel.REAL_ESRGAN_X2PLUS ||
      value === NhReaderSuperResolutionModel.SYSTEM_CORE_VISION) {
      return value
    }
    return NhReaderSuperResolutionModel.WAIFU2X_ART_NOISE0_2X
  }
}
