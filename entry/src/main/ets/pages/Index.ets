import { ReaderArchiveSource, ReaderLayoutPresets } from 'shared'
import { ReaderContinuation, ReaderContinuationRuntime, connectReaderContinuationRuntime } from '../continuation/ReaderContinuation'
import { ReaderContinuationSettingsState, AppPrompt, DownloadQueueService, connectReaderContinuationSettings } from 'shared'
import { ReaderGallerySettings } from 'shared'
import { ReaderPresetPanel } from 'settings'
import { ReaderTrialLayoutCommit, ReaderRouteTransition } from '@reader-kit/ui'
import { HomePage, HomeSubtabManagerPage, PopularPage } from 'home'
import { NextNProductionReaderRequest, NextNReaderLabPage } from 'reader'
import { ReaderLabLaunchState, ReaderLabRequest, connectReaderLabLaunch, ReaderTrialWindow, ReaderSystemBarController,
  readerEntryWindowReady, readerEntryStatusBarStyle, writeReaderSystemBarVisibility, readerSourceStatusBarVisible } from '@reader-kit/ui'
import { ReaderEntryTransition, ReaderEntryPhase, ReaderEntryRect,
  ReaderLabVisibilityState, connectReaderLabVisibility, ReaderCloseContext } from '@reader-kit/ui'
import { ReaderDisplayPart, ReaderUnitKey } from '@reader-kit/core'
import { ReaderTrialEntryRelay, ReaderTrialEntrySource } from 'shared'
import {
  GalleryChromeState,
  GalleryCommentsPage,
  GalleryDetailPage,
  GalleryThumbnailsChromeState,
  GalleryThumbnailsPage,
} from 'gallery'
import {
  SearchChromeState,
  HomeSubtabEditPage,
  SearchPage,
} from 'search'
import { ReaderPage } from 'reader'
import {
  BrowserSessionPage,
  FAVORITES_TITLE_SEARCH_HEIGHT,
  FavoritesPage,
  FavoritesTitleSearchFieldCCBuilder,
  HistoryPage,
  HistoryPinnedDayHeaderCCBuilder,
  HistoryPinnedDayHeaderState,
  HISTORY_PINNED_DAY_HEADER_HEIGHT,
  connectHistoryPinnedDayHeader,
} from 'user'
import {
  DOWNLOAD_TITLE_SEARCH_HEIGHT,
  DownloadTitleBarCCBuilder,
  DownloadQueuePage,
  DownloadPinnedGroupHeaderState,
  DOWNLOAD_PINNED_GROUP_HEADER_HEIGHT,
  connectDownloadPinnedGroupHeader,
} from 'download'
import {
  AboutPage,
  AccountApiKeyPage,
  AccountPage,
  BrowseDensitySettingsPage,
  CommentTranslationSettingsPage,
  TextTranslationPromptProfilesPage,
  TextTranslationPromptProfileDetailPage,
  ComicTranslationSettingsPage,
  LlmSourceDetailPage,
  LlmModelPickerPage,
  LlmSourceModelsPage,
  LlmSourceManagerPage,
  MangaRenderingServiceSettingsPage,
  ContentFiltersPage,
  LocalUserTagsPage,
  ReaderSuperResolutionModelsPage,
  SettingsPage,
  SettingsSurface,
  SyncSettingsPage,
  TagTranslationSettingsPage,
  ToriiWholePageLiveEvaluationPage,
  WebDavSyncSettingsPage,
} from 'settings'
import { common } from '@kit.AbilityKit'
import {
  HdsNavDestination,
  HdsNavigation,
  HdsAnimationMode,
  HdsNavigationTitleMode,
  HdsTabs,
  HdsTabsController,
  BottomBuilderShowType,
  HideMode,
  HdsSnackBar,
  SnackBarIconOptions,
  SnackBarMessageOptions,
  SnackBarOperationOptions,
  SnackBarOperationType,
  SnackBarStyleOptions,
} from '@kit.UIDesignKit'
import { ColorMetrics, ComponentContent, curves, FrameCallback, UIUtils, window } from '@kit.ArkUI'
import { image } from '@kit.ImageKit'
import {
  nextNHdsTitle,
  nextNHdsTitleBar,
  AppStrings,
  AccountAuthNoticeState,
  AccountListState,
  AccountSessionState,
  GalleryDirectLaunchState,
  LayoutSafeAreaBridge,
  LayoutSafeAreaState,
  LoginRecoveryLaunchState,
  DownloadQueueAction,
  DownloadQueueActionBridge,
  BackGuardState,
  connectBackGuard,
  DownloadQueueActionState,
  FavoritesActionBridge,
  FavoritesActionState,
  HomeGallerySelectionState,
  HomeSourceBridge,
  HomeSourceState,
  HomeSubtabEditParams,
  HomeSubtabState,
  NhHomeSubtabKind,
  NhHomeSubtabProfile,
  HomeTabAutoHideState,
  LLM_CONSUMER_COMMENT_TRANSLATION,
  LLM_CONSUMER_MANGA_TRANSLATION,
  ImmersiveMaterialSettings,
  ImmersiveMaterialSettingsState,
  LlmConsumerBinding,
  LlmSourceProfilesState,
  HOME_SOURCE_SELECTOR_HEIGHT,
  TabletLayoutSettings,
  TabletLayoutState,
  ThemeDisplayState,
  connectGalleryDirectLaunch,
  connectAccountList,
  connectAccountSession,
  connectAccountAuthNotice,
  connectLayoutSafeArea,
  connectLoginRecoveryLaunch,
  connectDownloadQueueActions,
  connectFavoritesActions,
  connectHomeGallerySelection,
  connectHomeSource,
  connectHomeSubtabs,
  connectHomeTabAutoHide,
  connectImmersiveMaterialSettings,
  connectLlmSourceProfiles,
  connectTabletLayout,
  connectThemeDisplay,
  NhBrowserSessionBoundary,
  NhBrowsePresentation,
  NhComment,
  NhDownloadTaskStatus,
  NhApiClient,
  NhGalleryDetail,
  NhGalleryPage,
  NhGallerySummary,
  GalleryDetailTransitionPhase,
  GalleryDetailTransitionState,
  GalleryHeadingFlight,
  GalleryHeadingRun,
  appMotion,
  GalleryDetailTransitionCoordinator,
  ReaderThumbnailTransitionState,
  ReaderThumbnailTransitionCoordinator,
  ReaderOverlayNavigationState,
  SafeModeGate,
  SafeModeState,
  SettingsNavigationState,
  ReaderRouteParams,
  NhReaderImplementation,
  connectReaderPresentation,
  NextNReaderBackend,
  NextNReaderBackendSelectionState,
  connectNextNReaderBackendSelection,
  NhClipboardLinkState,
  RootRefreshRegistry,
  ThemeTokens,
  DiagnosticLogger,
  EhImageKnifeImage,
  connectGalleryDetailTransition,
  connectReaderThumbnailTransition,
  connectReaderOverlayNavigation,
  connectSafeMode,
  connectSettingsNavigation,
  clearNhClipboardGalleryCandidate,
  connectNhClipboardLink,
} from 'shared'
import { HomeSourceBarCCBuilder } from '../components/HomeSourceBar'
import { MainTabIcon } from '../components/MainTabIcon'
import { GalleryWebPage } from './GalleryWebPage'
import { NextNReaderEntryPreviewCapture } from './NextNReaderEntryPreviewCapture'

const ROUTE_SEARCH: string = 'search'
const ROUTE_HOME_SUBTAB_MANAGER: string = 'homeSubtabManager'
const ROUTE_HOME_SUBTAB_EDIT: string = 'homeSubtabEdit'
const ROUTE_POPULAR: string = 'popular'
const ROUTE_GALLERY: string = 'gallery'
const ROUTE_GALLERY_WEB: string = 'GalleryWeb'
const ROUTE_THUMBNAILS: string = 'thumbnails'
const ROUTE_COMMENTS: string = 'comments'
const ROUTE_READER: string = 'Reader'
const ROUTE_READER_OVERLAY_BACKDROP: string = 'ReaderOverlayBackdrop'
const ROUTE_BROWSER_SESSION: string = 'browserSession'
const ROUTE_ACCOUNT: string = 'account'
const ROUTE_ACCOUNT_API_KEY: string = 'accountApiKey'
const ROUTE_ACCOUNT_API_KEY_WEB: string = 'accountApiKeyWeb'
const ROUTE_SYNC_SETTINGS: string = 'syncSettings'
const ROUTE_WEBDAV_SYNC_SETTINGS: string = 'webDavSyncSettings'
const ROUTE_LAYOUT_SETTINGS: string = 'layoutSettings'
const ROUTE_BROWSE_SETTINGS: string = 'browseSettings'
const ROUTE_SEARCH_SETTINGS: string = 'searchSettings'
const ROUTE_BROWSE_DENSITY_SETTINGS: string = 'browseDensitySettings'
const ROUTE_CONTENT_FILTERS: string = 'contentFilters'
const ROUTE_LOCAL_USER_TAGS: string = 'localUserTags'
const ROUTE_HISTORY: string = 'history'
const ROUTE_READER_SETTINGS: string = 'readerSettings'
const ROUTE_READER_PRESETS: string = 'readerPresets'
const ROUTE_READER_SUPER_RESOLUTION_MODELS: string = 'readerSuperResolutionModels'
const ROUTE_LLM_SOURCE_MANAGER: string = 'llmSourceManager'
const ROUTE_LLM_MODEL_PICKER: string = 'llmModelPicker'
const ROUTE_LLM_SOURCE_MODELS: string = 'llmSourceModels'
const ROUTE_LLM_SOURCE_DETAIL: string = 'llmSourceDetail'
const ROUTE_MANGA_RENDERING_SERVICE: string = 'mangaRenderingService'
const ROUTE_DOWNLOAD_SETTINGS: string = 'downloadSettings'
const ROUTE_CACHE_SETTINGS: string = 'cacheSettings'
const ROUTE_ADVANCED_SETTINGS: string = 'advancedSettings'
const ROUTE_TAG_TRANSLATION_SETTINGS: string = 'tagTranslationSettings'
const ROUTE_COMMENT_TRANSLATION_SETTINGS: string = 'commentTranslationSettings'
const ROUTE_TEXT_TRANSLATION_PROMPT_PROFILES: string = 'textTranslationPromptProfiles'
const ROUTE_TEXT_TRANSLATION_PROMPT_PROFILE_DETAIL: string = 'textTranslationPromptProfileDetail'

const ROUTE_COMIC_TRANSLATION_SETTINGS: string = 'comicTranslationSettings'
const ROUTE_TORII_WHOLE_PAGE_LIVE_EVALUATION: string = 'toriiWholePageLiveEvaluation'
const ROUTE_ABOUT: string = 'about'
const STATUS_BAR_LIGHT_CONTENT: string = '#FFFFFFFF'
const STATUS_BAR_DARK_CONTENT: string = '#FF000000'
const READER_ENTRY_STATUS_BAR_HIDE_DELAY_MS: number = 500

const GALLERY_DETAIL_TRANSITION_DURATION_MS: number = 350
const GALLERY_DETAIL_OPEN_CURVE: curves.ICurve = curves.cubicBezierCurve(0.2, 0, 0, 1)
const GALLERY_DETAIL_CLOSE_CURVE: curves.ICurve = curves.cubicBezierCurve(0.3, 0, 0.2, 1)
// These thresholds are measured against visible geometry progress, not elapsed time. Changing a
// curve therefore cannot silently move the card/detail ownership handoff to a different window size.
const GALLERY_DETAIL_OPEN_CARD_EXIT_START_PROGRESS: number = 0
const GALLERY_DETAIL_OPEN_CARD_EXIT_END_PROGRESS: number = 0.55
const GALLERY_DETAIL_CLOSE_CARD_ENTRY_START_PROGRESS: number = 0.55
const GALLERY_DETAIL_CLOSE_CARD_ENTRY_END_PROGRESS: number = 0.9
const GALLERY_DETAIL_COVER_OPEN_CARD_EXIT_START_PROGRESS: number = 0.15
const GALLERY_DETAIL_COVER_OPEN_CARD_EXIT_END_PROGRESS: number = 0.5
const GALLERY_DETAIL_COVER_CLOSE_CARD_ENTRY_START_PROGRESS: number = 0.5
const GALLERY_DETAIL_COVER_CLOSE_CARD_ENTRY_END_PROGRESS: number = 0.75
const GALLERY_DETAIL_CURVE_INVERSE_ITERATIONS: number = 16

function galleryDetailTimeAtProgress(curve: curves.ICurve, targetProgress: number): number {
  const boundedTarget: number = Math.max(0, Math.min(1, targetProgress))
  let lower: number = 0
  let upper: number = 1
  for (let index: number = 0; index < GALLERY_DETAIL_CURVE_INVERSE_ITERATIONS; index += 1) {
    const candidate: number = (lower + upper) / 2
    if (curve.interpolate(candidate) < boundedTarget) {
      lower = candidate
    } else {
      upper = candidate
    }
  }
  return (lower + upper) / 2
}

const GALLERY_DETAIL_SOURCE_SCALE: number = 0.94
const GALLERY_DETAIL_SOURCE_BRIGHTNESS: number = 0.8
const GALLERY_DETAIL_OPEN_DIM_END_TIME: number = galleryDetailTimeAtProgress(GALLERY_DETAIL_OPEN_CURVE, 0.5)
const GALLERY_DETAIL_CLOSE_UNDIM_START_TIME: number = galleryDetailTimeAtProgress(GALLERY_DETAIL_CLOSE_CURVE, 0.7)
const GALLERY_DETAIL_CLOSE_UNDIM_END_TIME: number = galleryDetailTimeAtProgress(GALLERY_DETAIL_CLOSE_CURVE, 0.98)
const GALLERY_DETAIL_OPEN_CARD_EXIT_START_TIME: number = galleryDetailTimeAtProgress(
  GALLERY_DETAIL_OPEN_CURVE,
  GALLERY_DETAIL_OPEN_CARD_EXIT_START_PROGRESS,
)
const GALLERY_DETAIL_OPEN_CARD_EXIT_END_TIME: number = galleryDetailTimeAtProgress(
  GALLERY_DETAIL_OPEN_CURVE,
  GALLERY_DETAIL_OPEN_CARD_EXIT_END_PROGRESS,
)
const GALLERY_DETAIL_COVER_OPEN_CARD_EXIT_START_TIME: number = galleryDetailTimeAtProgress(
  GALLERY_DETAIL_OPEN_CURVE,
  GALLERY_DETAIL_COVER_OPEN_CARD_EXIT_START_PROGRESS,
)
const GALLERY_DETAIL_COVER_OPEN_CARD_EXIT_END_TIME: number = galleryDetailTimeAtProgress(
  GALLERY_DETAIL_OPEN_CURVE,
  GALLERY_DETAIL_COVER_OPEN_CARD_EXIT_END_PROGRESS,
)
const GALLERY_DETAIL_CLOSE_CARD_ENTRY_START_TIME: number = galleryDetailTimeAtProgress(
  GALLERY_DETAIL_CLOSE_CURVE,
  GALLERY_DETAIL_CLOSE_CARD_ENTRY_START_PROGRESS,
)
const GALLERY_DETAIL_CLOSE_CARD_ENTRY_END_TIME: number = galleryDetailTimeAtProgress(
  GALLERY_DETAIL_CLOSE_CURVE,
  GALLERY_DETAIL_CLOSE_CARD_ENTRY_END_PROGRESS,
)
const GALLERY_DETAIL_COVER_CLOSE_CARD_ENTRY_START_TIME: number = galleryDetailTimeAtProgress(
  GALLERY_DETAIL_CLOSE_CURVE,
  GALLERY_DETAIL_COVER_CLOSE_CARD_ENTRY_START_PROGRESS,
)
const GALLERY_DETAIL_COVER_CLOSE_CARD_ENTRY_END_TIME: number = galleryDetailTimeAtProgress(
  GALLERY_DETAIL_CLOSE_CURVE,
  GALLERY_DETAIL_COVER_CLOSE_CARD_ENTRY_END_PROGRESS,
)

/**
 * Typed params placed on the navigation stack. Keeping the route payload in the
 * entry shell prevents feature HARs from depending on one another.
 */
class GalleryRouteParams {
  galleryId: number = 0
  /** Runtime-only owner for this route instance's captured return transition. */
  transitionToken: string = ''
  /** Optional tapped-row snapshot; the detail paints it immediately before the verified response. */
  seed: NhGallerySummary | null = null
  /** Route-local scroll owner; stacked Gallery destinations must not overwrite each other's chrome offset. */
  scroller: Scroller = new Scroller()
  chrome: GalleryChromeState = new GalleryChromeState()
  commentSnapshot: NhComment[] = []
  commentSnapshotAvailable: boolean = false

  constructor(
    galleryId: number = 0,
    seed: NhGallerySummary | null = null,
    commentSnapshot: NhComment[] = [],
    commentSnapshotAvailable: boolean = false,
    transitionToken: string = '',
  ) {
    this.galleryId = galleryId
    this.seed = seed
    this.commentSnapshot = commentSnapshot
    this.commentSnapshotAvailable = commentSnapshotAvailable
    this.transitionToken = transitionToken
  }
}

class GalleryWebRouteParams {
  url: string = ''
  title: string = ''

  constructor(url: string = '', title: string = '') {
    this.url = url
    this.title = title
  }
}

class LlmSourceManagerRouteParams {
}

class TextTranslationPromptProfileDetailRouteParams {
  promptProfileId: string = ''

  constructor(promptProfileId: string = '') {
    this.promptProfileId = promptProfileId
  }
}

class SearchRouteParams {
  initialQuery: string = ''
  chrome: SearchChromeState = new SearchChromeState()

  constructor(initialQuery: string = '') {
    this.initialQuery = initialQuery
  }
}

class ThumbnailRouteParams {
  galleryId: number = 0
  pages: NhGalleryPage[] = []
  detailSeed: NhGalleryDetail = new NhGalleryDetail()
  chrome: GalleryThumbnailsChromeState = new GalleryThumbnailsChromeState()

  constructor(
    galleryId: number = 0,
    pages: NhGalleryPage[] = [],
    detailSeed: NhGalleryDetail = new NhGalleryDetail(),
  ) {
    this.galleryId = galleryId
    this.pages = pages
    this.detailSeed = detailSeed.copy()
  }
}

class BrowseDensityRouteParams {
  mode: NhBrowsePresentation = NhBrowsePresentation.COVER_GRID

  constructor(mode: NhBrowsePresentation = NhBrowsePresentation.COVER_GRID) {
    this.mode = mode
  }
}

/** Login-only Web destination; native account management stays in AccountPage. */
class BrowserSessionRouteParams {
  autoOpenVisibleLogin: boolean = false
  addAccountMode: boolean = false

  constructor(autoOpenVisibleLogin: boolean = false, addAccountMode: boolean = false) {
    this.autoOpenVisibleLogin = autoOpenVisibleLogin
    this.addAccountMode = addAccountMode
  }
}

/**
 * The detail pane is deliberately non-interactive while the root split stack
 * is empty. HDS owns that empty-state surface, so it cannot become a second
 * route or steal focus from the primary Browse/Favorites/History tabs.
 */
@ComponentV2
struct IndexSplitPlaceholder {
  // HDS caches ComponentContent. Read the display signal so the cached
  // placeholder remains tied to the active system/theme surface.
  @Local private themeDisplay: ThemeDisplayState = connectThemeDisplay()

  private themeTracked(color: ResourceColor): ResourceColor {
    return this.themeDisplay.effectiveDark ? color : color
  }

  build() {
    Column({ space: ThemeTokens.SPACE_MD }) {
      SymbolGlyph($r('sys.symbol.rectangle_split_1x2'))
        .fontSize(ThemeTokens.FONT_SIZE_H1)
        .fontColor([this.themeTracked(ThemeTokens.TEXT_TERTIARY)])
      Text(AppStrings.get('tablet_select_detail'))
        .fontSize(ThemeTokens.FONT_SIZE_BODY)
        .fontColor(this.themeTracked(ThemeTokens.TEXT_TERTIARY))
        .textAlign(TextAlign.Center)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .backgroundColor(this.themeTracked(ThemeTokens.SURFACE))
  }
}

@Builder
function IndexSplitPlaceholderCCBuilder(_state: Object) {
  IndexSplitPlaceholder()
}

class GalleryDetailPreparedPopFrameCallback extends FrameCallback {
  private action: () => void

  constructor(action: () => void) {
    super()
    this.action = action
  }

  onFrame(_frameTimeInNano: number): void {}

  onIdle(_timeLeftInNano: number): void {
    this.action()
  }
}

@ComponentV2
struct IndexReaderThumbnailTransitionProxy {
  @Require @Param state: ReaderThumbnailTransitionState;

  private buttonMaterialSource(): boolean {
    return ReaderThumbnailTransitionCoordinator.usesButtonMaterialSource(
      this.state.directSurfaceKind, this.state.directGeometryInset,
      this.state.directLabelWidth, this.state.directLabelHeight)
  }

  build() {
    if (this.state.rootProxyVisible()) {
      Stack({ alignContent: Alignment.Center }) {
        if (this.state.closingProxyVisible()) {
          if (this.state.readerSnapshot !== undefined) {
            Image(this.state.readerSnapshot)
              .width(this.state.closeOnLiveButton() ? '100%' : this.state.proxyContentWidth())
              .height(this.state.closeOnLiveButton() ? '100%' : this.state.proxyContentHeight())
              .objectFit(this.state.closeOnLiveButton() ? ImageFit.Cover : ImageFit.Fill)
              .syncLoad(true)
              .opacity(this.buttonMaterialSource() && this.state.closeTargetSnapshot !== undefined
                ? 1 - this.state.closeTargetSnapshotOpacity : 1)
          } else if (this.state.closeTargetSnapshot !== undefined && !this.buttonMaterialSource()) {
            Image(this.state.closeTargetSnapshot)
              .width(this.state.proxyContentWidth())
              .height(this.state.proxyContentHeight())
              .objectFit(ImageFit.Fill)
              .syncLoad(true)
          }
          if (this.buttonMaterialSource() && this.state.closeTargetSnapshot !== undefined &&
            !this.state.closeOnLiveButton()) {
            // The measured target may have a different resume label or height after reading.
            Image(this.state.closeTargetSnapshot)
              .width(this.state.sourceWidth)
              .height(this.state.sourceHeight)
              .objectFit(ImageFit.Contain)
              .syncLoad(true)
              .opacity(this.state.readerSnapshot === undefined ? 1 : this.state.closeTargetSnapshotOpacity)
          } else if (!this.buttonMaterialSource() && this.state.readerSnapshot !== undefined &&
            this.state.closeTargetSnapshot !== undefined) {
            Image(this.state.closeTargetSnapshot)
              .width('100%')
              .height('100%')
              .objectFit(ImageFit.Fill)
              .syncLoad(true)
              .opacity(this.state.closeTargetSnapshotOpacity)
          }
        } else if (this.buttonMaterialSource() && this.state.sourceSnapshot !== undefined) {
          // Only the material follows the changing aspect ratio. Keep the actual source
          // label at native size throughout the flight, including an interrupted reverse.
          if (this.state.openingReverse() && this.state.openingReverseSnapshot !== undefined) {
            Image(this.state.openingReverseSnapshot)
              .width('100%')
              .height('100%')
              .objectFit(ImageFit.Cover)
              .syncLoad(true)
              .opacity(this.state.overlayOpacity)
          }
          if (this.state.directMaterial !== undefined) {
            Image(this.state.directMaterial)
              .width('100%')
              .height('100%')
              .objectFit(ImageFit.Fill)
              .syncLoad(true)
              .opacity(1 - this.state.overlayOpacity)
          }
          Image(this.state.sourceSnapshot)
            .width(this.state.directLabelWidth)
            .height(this.state.directLabelHeight)
            .objectFit(ImageFit.Contain)
            .syncLoad(true)
            .opacity(1 - this.state.overlayOpacity)
        } else if (this.state.isDirectSurface()) {
          if (this.state.openingReverse() && this.state.openingReverseSnapshot !== undefined) {
            Image(this.state.openingReverseSnapshot)
              .width('100%')
              .height('100%')
              .objectFit(ImageFit.Cover)
              .syncLoad(true)
          } else if (
            this.state.directSurfaceKind === ReaderThumbnailTransitionCoordinator.DIRECT_KIND_CARD &&
            this.state.sourceSnapshot !== undefined
          ) {
            if (!this.state.liveCardPage || this.state.openingProxyOpacity > 0) {
              Image(this.state.sourceSnapshot)
                .width('100%')
                .height('100%')
                .objectFit(ImageFit.Cover)
                .syncLoad(true)
            }
          } else if (this.state.sourceSnapshot !== undefined) {
            // Mirror Koma's read-button surface: the measured capsule becomes a tinted plate whose
            // captured label scales with the expanding window, then hands off to the real page.
            Stack({ alignContent: Alignment.Center }) {
              Column() {}
                .width('100%')
                .height('100%')
                .backgroundColor(this.state.directTint)
              Image(this.state.sourceSnapshot)
                .width(this.state.directLabelWidth)
                .height(this.state.directLabelHeight)
                .objectFit(ImageFit.Contain)
                .syncLoad(true)
                .scale({
                  x: this.state.directLabelScaleX(),
                  y: this.state.directLabelScaleY(),
                })
            }
            .width('100%')
            .height('100%')
          }
        } else if (this.state.openingReverse() && this.state.openingReverseSnapshot !== undefined) {
          // Once the decoded Reader image has begun taking ownership, reverse from those exact
          // pixels instead of visibly dropping back to the click-time thumbnail at full size.
          Image(this.state.openingReverseSnapshot)
            .width('100%')
            .height('100%')
            .objectFit(ImageFit.Fill)
            .syncLoad(true)
        } else if (this.state.sourceSnapshot !== undefined) {
          // Preserve the exact click-time pixels for the whole flight. The measured proxy bounds are
          // the contained image bounds, so this never stretches a fixed thumbnail slot or reloads a
          // second sprite while the real source is hidden.
          Image(this.state.sourceSnapshot)
            .width('100%')
            .height('100%')
            .objectFit(ImageFit.Fill)
            .syncLoad(true)
        } else if (this.state.image.thumbnailUrl.length > 0) {
          Image(this.state.image.thumbnailUrl)
            .width('100%')
            .height('100%')
            .objectFit(ImageFit.Fill)
        }
      }
      .width(this.state.proxyWidth)
      .height(this.state.proxyHeight)
      .position({
        x: this.state.proxyX,
        y: this.state.proxyY,
      })
      .borderRadius(this.state.proxyRadius)
      .clip(true)
      .id('nextn-reader-opening-root-proxy')
      .opacity(this.state.closingProxyVisible() ? 1 : this.state.openingProxyOpacity)
      .hitTestBehavior(HitTestMode.None)
    }
  }
}

class ReaderEntryClaim {
  epoch: number
  navigation: number
  source: ReaderTrialEntrySource
  sourceRect: ReaderEntryRect
  viewport: ReaderEntryRect
  constructor(epoch: number, navigation: number, source: ReaderTrialEntrySource,
    sourceRect: ReaderEntryRect, viewport: ReaderEntryRect) {
    this.epoch = epoch; this.navigation = navigation; this.source = source
    this.sourceRect = sourceRect; this.viewport = viewport
  }
}

/**
 * Entry owns the one Navigation/`NavPathStack` pair and only passes callback
 * intents into feature HARs. Browse, Favorites, History, and Settings remain
 * the root tabs; Search and Gallery are root-stack destinations. Reader uses its
 * own full-window stack so closing it restores the exact tab/detail state below.
 */
@Entry
@ComponentV2
struct Index {
  @Local private readerLabLaunch: ReaderLabLaunchState = connectReaderLabLaunch()
  @Local private readerTrialRequest: ReaderLabRequest | null = null
  @Local private readerTrialEpoch: number = 0
  private readerSheetStack: NavPathStack = new NavPathStack()
  private readerSheetModelScroller: Scroller = new Scroller()
  private readerTrialStack: NavPathStack = new NavPathStack()
  private readerTrialWindow: ReaderTrialWindow | null = null
  private readerTrialWindowEpoch: number = -1
  private readerTrialWindowOpened: boolean = false
  private readerTrialDestinationShown: boolean = false
  private readerTrialClosing: Promise<void> | null = null
  @Local private readerTrialCloseRequested: boolean = false
  private readerTrialLaunchEpoch: number = 0
  private readerTrialHostAlive: boolean = true
  @Local private readerEntryTransition: ReaderEntryTransition | null = null
  private readerEntryToken: number = 0
  private readerEntryEpoch: number = 0
  @Local private readerEntryClaim: ReaderEntryClaim | null = null
  // The production overlay owns a separate entry lifecycle from the debug Lab.
  // Neither Gallery nor reader-kit can select a backend or navigate the app.
  @Local private productionReaderEntryTransition: ReaderEntryTransition | null = null
  private productionReaderEntryEpoch: number = 0
  @Local private productionReaderEntryClaim: ReaderEntryClaim | null = null
  private productionReaderEntryGalleryId: number = 0
  private productionReaderEntryPageIndex: number = -1
  private readerTrialEntryGuardToken: number = 0
  @Local private readerEntryVisibility: ReaderLabVisibilityState = connectReaderLabVisibility()
  @Local private readerBackendSelection: NextNReaderBackendSelectionState = connectNextNReaderBackendSelection()

  @Computed
  private get readerEntryPhase(): ReaderEntryPhase { return this.readerEntryTransition?.phase ?? 'finished' }

  @Monitor('readerEntryVisibility.foreground')
  private onReaderEntryForeground(): void {
    if (!this.readerEntryVisibility.foreground) {
      // Background cancels motion, not this retained route's image identity.
      // Its terminal entry still owns loading handoff until route disappearance.
      this.productionReaderEntryTransition?.cancel()
      this.readerEntryEpoch += 1
      if (this.readerEntryClaim !== null || this.readerEntryTransition?.phase === 'layout') this.closeReaderTrial()
      else this.readerEntryTransition?.cancel()
    }
  }

  private finishProductionReaderEntry(): void {
    const transition = this.productionReaderEntryTransition
    if (transition === null || (transition.phase !== 'finished' && transition.phase !== 'cancelled')) return
    this.productionReaderEntryClaim = null
    // Motion settling does not retire content handoff or native image identity.
    // As in NextE, retain the terminal entry through this route; the existing
    // route/disappearance cleanup retires it with the Reader.
    this.applyRecordedReaderPresentation()
  }

  @Monitor('readerEntryPhase')
  private finishSourceEntryPending(): void {
    const phase = this.readerEntryPhase
    if (this.readerEntryTransition !== null && phase !== 'layout') {
      // Root already authorized before intentionally hiding this source.
      this.releaseReaderEntryClaim()
    }
  }

  private releaseReaderEntryClaim(): void {
    this.readerEntryClaim = null
  }

  private retireReaderTrialEntryGuard(): void {
    const token = this.readerTrialEntryGuardToken
    this.readerTrialEntryGuardToken = 0
    ReaderTrialEntryRelay.releasePending(token)
  }

  private cancelPendingReaderPresentation(): boolean {
    if (!this.readerOverlay.cancelPendingReader()) return false
    this.readerRouteWillHide()
    this.retireProductionReaderEntry()
    return true
  }

  private cancelSourceEntryPending(galleryId: number): boolean {
    if (this.productionReaderEntryClaim?.source.galleryId === galleryId) {
      if (!this.cancelPendingReaderPresentation()) this.retireProductionReaderEntry()
      return true
    }
    if (this.readerEntryClaim === null || this.readerEntryClaim.source.galleryId !== galleryId) return false
    this.closeReaderTrial()
    return true
  }

  private readerEntryRect(componentId: string): ReaderEntryRect {
    return NextNReaderEntryPreviewCapture.rect(this.getUIContext(), componentId)
  }

  private sameReaderEntryRect(left: ReaderEntryRect, right: ReaderEntryRect): boolean {
    return NextNReaderEntryPreviewCapture.sameRect(left, right)
  }

  private authorizeReaderEntryDeparture(claim: ReaderEntryClaim, entryId: number): boolean {
    if (this.readerEntryClaim !== claim || claim.epoch !== entryId || claim.epoch !== this.readerEntryEpoch) return false
    let valid = false
    try {
      valid = claim.navigation === this.rootNavigationEpoch && this.readerEntryVisibility.foreground &&
        !this.readerOverlay.visible && !this.safeMode.restricted() && claim.source.isCurrent() &&
        this.sameReaderEntryRect(claim.sourceRect, this.readerEntryRect(claim.source.snapshotComponentId)) &&
        this.sameReaderEntryRect(claim.viewport, this.readerEntryRect('nextn-reader-entry-host'))
    } catch (_) {}
    if (!valid) this.closeReaderTrial()
    return valid
  }

  private productionReaderEntryActive(): boolean {
    return this.productionReaderEntryClaim !== null || this.productionReaderEntryTransition !== null
  }

  private retireProductionReaderEntry(): void {
    this.productionReaderEntryEpoch += 1
    this.productionReaderEntryClaim = null
    this.productionReaderEntryGalleryId = 0
    this.productionReaderEntryPageIndex = -1
    this.productionReaderEntryTransition?.cancel()
    this.productionReaderEntryTransition = null
  }

  private authorizeProductionReaderEntryDeparture(claim: ReaderEntryClaim, entryId: number): boolean {
    if (this.productionReaderEntryClaim !== claim || claim.epoch !== entryId ||
      claim.epoch !== this.productionReaderEntryEpoch) return false
    let valid = false
    try {
      valid = claim.navigation === this.rootNavigationEpoch && this.readerEntryVisibility.foreground &&
        this.readerOverlay.visible && !this.safeMode.restricted() && claim.source.isCurrent() &&
        this.productionReaderEntryGalleryId === claim.source.galleryId &&
        this.productionReaderEntryPageIndex === claim.source.pageIndex &&
        this.sameReaderEntryRect(claim.sourceRect, this.readerEntryRect(claim.source.snapshotComponentId)) &&
        this.sameReaderEntryRect(claim.viewport, this.readerEntryRect('nextn-reader-entry-host'))
    } catch (_) {}
    if (!valid) this.retireProductionReaderEntry()
    return valid
  }

  private productionReaderEntryMatches(params: ReaderRouteParams): boolean {
    return params.backend === NextNReaderBackend.SHARED && this.productionReaderEntryTransition !== null &&
      this.productionReaderEntryGalleryId === params.galleryId &&
      this.productionReaderEntryPageIndex === params.initialPageIndex
  }

  private tryOpenProductionThumbnail(detailSeed: NhGalleryDetail, source: ReaderTrialEntrySource): boolean {
    const backend = this.readerBackendSelection.current()
    const accepted = backend === NextNReaderBackend.SHARED && this.readerTrialHostAlive &&
      this.readerEntryVisibility.foreground && !this.safeMode.restricted() && !this.readerOverlay.visible &&
      this.readerTrialRequest === null && this.readerTrialClosing === null && this.readerEntryClaim === null &&
      detailSeed.id > 0 && detailSeed.id === source.galleryId && source.pageIndex >= 0 &&
      source.pageIndex < detailSeed.pages.length && source.isCurrent()
    if (!accepted) {
      console.info(`[ProductionThumbnailEntry] rejected backend=${backend} alive=${this.readerTrialHostAlive} ` +
        `foreground=${this.readerEntryVisibility.foreground} safe=${this.safeMode.restricted()} ` +
        `overlay=${this.readerOverlay.visible} trial=${this.readerTrialRequest !== null} ` +
        `closing=${this.readerTrialClosing !== null} debugClaim=${this.readerEntryClaim !== null} ` +
        `detail=${detailSeed.id} source=${source.galleryId}:${source.pageIndex} pages=${detailSeed.pages.length}`)
      return false
    }
    // Consume subsequent taps until this live source has handed off to the root.
    if (this.productionReaderEntryActive()) return true
    this.openProductionThumbnail(detailSeed.copy(), source)
    return true
  }

  private openProductionThumbnail(detailSeed: NhGalleryDetail, source: ReaderTrialEntrySource): void {
    const epoch = ++this.productionReaderEntryEpoch
    const navigation = this.rootNavigationEpoch
    if (!source.isCurrent()) { this.retireProductionReaderEntry(); return }
    let sourceRect: ReaderEntryRect = new ReaderEntryRect()
    let viewport: ReaderEntryRect = new ReaderEntryRect()
    try {
      sourceRect = this.readerEntryRect(source.snapshotComponentId)
      viewport = this.readerEntryRect('nextn-reader-entry-host')
    } catch (_) {}
    if (!sourceRect.valid() || !viewport.valid()) {
      this.presentProductionThumbnail(detailSeed, source, epoch)
      return
    }
    const claim = new ReaderEntryClaim(epoch, navigation, source, sourceRect, viewport)
    this.productionReaderEntryClaim = claim
    // The root proxy captures the displayed source. Its live claim is the
    // departure authority; a second PixelMap must never delay production entry.
    this.presentProductionThumbnail(detailSeed, source, epoch)
  }

  private presentProductionThumbnail(detailSeed: NhGalleryDetail, source: ReaderTrialEntrySource,
    epoch: number): void {
    if (epoch !== this.productionReaderEntryEpoch || !source.isCurrent() || this.readerOverlay.visible ||
      this.safeMode.restricted()) {
      this.retireProductionReaderEntry()
      return
    }
    this.productionReaderEntryGalleryId = source.galleryId
    this.productionReaderEntryPageIndex = source.pageIndex
    this.productionReaderEntryTransition = this.productionReaderEntryClaim === null ? null : new ReaderEntryTransition(epoch,
      new ReaderDisplayPart(new ReaderUnitKey('nh', source.galleryId.toString(), source.galleryId.toString()), null,
        source.pageIndex))
    ReaderThumbnailTransitionCoordinator.open(
      this.getUIContext(),
      source.sourceScope(),
      source.galleryId.toString(),
      source.pageIndex,
      detailSeed.pages[source.pageIndex],
      (animated: boolean): void => {
        this.readerOverlay.stageDetailSeed(detailSeed)
        try {
          this.openReaderOverlay(new ReaderRouteParams(
            source.galleryId,
            source.pageIndex,
            0,
            NextNReaderBackend.SHARED,
          ), animated)
        } finally {
          this.readerOverlay.discardStagedDetailSeed(source.galleryId)
        }
      },
    )
    // A disabled or failed root snapshot uses the existing system push. It
    // must not leave a thumbnail-entry claim blocking that ordinary route.
    if (!this.readerThumbnailTransition.waitingReader()) this.retireProductionReaderEntry()
  }

  private openReaderOverlay(params: ReaderRouteParams, animated: boolean = true): void {
    GalleryDetailTransitionCoordinator.cancelPendingOpen()
    // Adopted ordinary entry: thumbnail flights retain their existing route owner.
    if (params.backend === NextNReaderBackend.SHARED && animated &&
      !this.productionReaderEntryMatches(params) && !this.readerThumbnailTransition.active()) {
      this.readerRouteTransition.begin()
    } else this.readerRouteTransition.skip()
    if (params.backend === NextNReaderBackend.SHARED && this.readerThumbnailTransition.waitingReader()) {
      this.readerThumbnailTransition.adoptRootCloseProxy()
    }
    const mountEpoch: number = this.readerOverlay.open(params, animated)
    if (params.backend === NextNReaderBackend.SHARED) {
      // A direct child's aboutToAppear precedes its container's onAppear.
      // Prime the host contract synchronously so a new session never observes
      // the previous session's closing flag and cancels initialization.
      this.readerDestinationVisible = true
      this.readerDestinationClosing = false
      this.readerDestinationCloseDispatched = false
      this.readerDestinationRouteEpoch = mountEpoch
    }
    this.readerOverlayMountEpoch = mountEpoch
  }

  @Monitor('readerEntryPhase', 'readerEntryVisibility.foreground', 'readerThumbnailTransition.presentationEpoch')
  private syncReaderTrialWindow(): void {
    const phase = this.readerEntryPhase
    if (!this.readerTrialHostAlive || this.readerTrialClosing !== null) return
    const claim = this.readerEntryClaim
    if (claim !== null && phase === 'cancelled' &&
      !this.authorizeReaderEntryDeparture(claim, claim.epoch)) return
    const lease = this.readerTrialWindow
    if (lease === null || this.readerTrialWindowOpened || this.readerTrialWindowEpoch !== this.readerTrialEpoch ||
      this.readerTrialRequest === null || !this.readerTrialRequest.readingChrome ||
      !this.readerEntryVisibility.foreground ||
      !readerEntryWindowReady(this.readerEntryTransition, this.readerTrialRootPresentationSettled())) return
    if (this.readerEntryTransition === null && !this.readerTrialDestinationShown) return
    const context = this.context()
    if (!context.applicationInfo.debug) return
    this.readerTrialWindowOpened = true
    lease.open(context)
  }

  private retireReaderTrialWindow(beforeRestoreColors: (() => Promise<boolean>) | null = null): Promise<void> | null {
    const lease = this.readerTrialWindow
    // Retire ownership before cancel changes layout to cancelled and notifies the phase monitor.
    this.readerTrialWindowEpoch = -1
    this.readerTrialWindow = null
    this.readerTrialWindowOpened = false
    return lease === null ? null : lease.close(beforeRestoreColors)
  }

  private readerTrialRootPresentationSettled(): boolean {
    const request = this.readerTrialRequest
    if (!this.readerTrialHostAlive || this.readerTrialCloseRequested || this.readerTrialClosing !== null ||
      request === null || !request.readingChrome || !this.readerEntryVisibility.foreground ||
      (this.readerEntryTransition === null && !this.readerTrialDestinationShown)) return false
    const root = this.readerThumbnailTransition
    return root.galleryId !== request.work || !root.active() || root.presentationSettledFor(request.work)
  }

  private prepareReaderTrialWindow(): void {
    this.readerTrialCloseRequested = false
    this.readerTrialWindow = new ReaderTrialWindow(null, true,
      (): ReaderEntryTransition | null => this.readerEntryTransition,
      (): boolean => this.readerTrialRootPresentationSettled())
    this.readerTrialWindowEpoch = this.readerTrialEpoch
    this.readerTrialWindowOpened = false
    this.readerTrialDestinationShown = false
    const request = this.readerTrialRequest
    const epoch = this.readerTrialEpoch
    this.readerTrialWindow.setStatusBarVisible(!connectReaderPresentation().fullscreen, (): boolean =>
      this.readerTrialHostAlive && !this.readerTrialCloseRequested &&
      this.readerTrialRequest === request && this.readerTrialEpoch === epoch)
    // A pending entry captures colors only; presentation is fenced inside the lease.
    this.readerTrialWindow.open(this.context())
    this.syncReaderTrialWindow()
  }

  private closeReaderTrial(context: ReaderCloseContext | null = null,
    image: NhGalleryPage | null = null): Promise<void> | null {
    if (this.readerTrialClosing !== null) return this.readerTrialClosing
    this.readerTrialCloseRequested = true
    const opened = this.readerTrialWindowOpened
    const request = this.readerTrialRequest
    const trialEpoch = this.readerTrialEpoch
    const windowLease = this.readerTrialWindow
    const galleryId = request?.work ?? ''
    if (context !== null && image !== null && context.unit.work === galleryId) {
      this.readerThumbnailTransition.updateCurrent(galleryId, context.part.sourceIndex, image)
    }
    const sourceId = request?.thumbnailEntry === true && context !== null && image !== null
      ? ReaderThumbnailTransitionCoordinator.sourceId(this.readerThumbnailTransition.sourceScope, context.part.sourceIndex)
      : this.readerEntryClaim?.source.snapshotComponentId ?? 'nextn-reader-entry-host'
    let targetReady = true
    const restoration = this.retireReaderTrialWindow(async (): Promise<boolean> => {
      if (windowLease?.getCloseSystemAvoidAreaResult() !== 'ready') return true
      const layoutReady = await ReaderTrialLayoutCommit.wait(this.getUIContext(), (): string => {
        if (this.layoutSafeArea.topAvoidHeight <= 0) return ''
        const rect = this.readerEntryRect(sourceId)
        return rect.valid() ? `${this.layoutSafeArea.topAvoidHeight}:${rect.x},${rect.y},${rect.width},${rect.height}` : ''
      }, (): boolean => this.readerTrialHostAlive && this.readerTrialRequest === request &&
        this.readerTrialEpoch === trialEpoch)
      console.info('[ReaderTrialHost] close_layout_ready=' + layoutReady)
      targetReady = layoutReady
      return layoutReady
    })
    this.releaseReaderEntryClaim()
    this.retireReaderTrialEntryGuard()
    this.readerEntryEpoch += 1
    if (!opened || restoration === null || request === null) {
      this.clearReaderTrial()
      return null
    }
    // Retain the actual body until system area/colors and current root return settle.
    const closing = restoration.then((): Promise<void> => new Promise<void>((resolve: () => void): void => {
      if (!this.readerTrialHostAlive || this.readerTrialClosing !== closing ||
        this.readerTrialRequest !== request || this.readerTrialEpoch !== trialEpoch) {
        resolve()
        return
      }
      const finish = (): void => {
        if (this.readerTrialHostAlive && this.readerTrialClosing === closing &&
          this.readerTrialRequest === request && this.readerTrialEpoch === trialEpoch) this.clearReaderTrial()
        resolve()
      }
      if (targetReady && request.thumbnailEntry && context !== null && image !== null &&
        context.unit.scope === 'nh' && context.unit.work === galleryId && context.contentAspectRatio > 0 &&
        ReaderThumbnailTransitionCoordinator.close(this.getUIContext(), galleryId, context.part.sourceIndex,
          image, true, context.captureComponentId, context.contentAspectRatio, 1,
          (_animated: boolean): void => finish())) return
      finish()
    })).finally((): void => {
      if (this.readerTrialClosing === closing) this.readerTrialClosing = null
    })
    this.readerTrialClosing = closing
    return closing
  }


  private clearReaderTrial(): void {
    this.readerTrialRequest = null
    this.readerEntryTransition?.cancel()
    this.readerTrialStack.clear(false)
    this.readerEntryTransition = null
    this.readerThumbnailTransition.reset()
  }

  private openThumbnailTrial(request: ReaderLabRequest, source: ReaderTrialEntrySource): void {
    const epoch = ++this.readerEntryEpoch
    if (!source.isCurrent()) return
    this.readerTrialEntryGuardToken = ReaderTrialEntryRelay.holdPending(source.galleryId)
    let sourceRect: ReaderEntryRect = new ReaderEntryRect()
    let viewport: ReaderEntryRect = new ReaderEntryRect()
    try {
      sourceRect = this.readerEntryRect(source.snapshotComponentId)
      viewport = this.readerEntryRect('nextn-reader-entry-host')
    } catch (_) {}
    if (sourceRect.valid() && viewport.valid()) {
      this.readerEntryClaim = new ReaderEntryClaim(epoch, this.rootNavigationEpoch, source, sourceRect, viewport)
    }
    this.presentThumbnailTrial(request, source, epoch)
  }

  private presentThumbnailTrial(request: ReaderLabRequest, source: ReaderTrialEntrySource, epoch: number): void {
    this.retireReaderTrialWindow()
    request.pageIndex = source.pageIndex
    this.readerEntryTransition = this.readerEntryClaim === null ? null : new ReaderEntryTransition(epoch,
      new ReaderDisplayPart(new ReaderUnitKey('nh', request.work, request.work), null, source.pageIndex))
    // Reuse ordinary root snapshot/flight; never await a second preview in Reader.
    ReaderThumbnailTransitionCoordinator.open(this.getUIContext(), source.sourceScope(), request.work,
      source.pageIndex, source.page, (_animated: boolean): void => {
        if (this.readerThumbnailTransition.waitingReader()) {
          // Shared trials have no legacy-reader-surface. Adopt only an armed
          // root snapshot, leaving ordinary and failed-capture pushes untouched.
          this.readerThumbnailTransition.adoptRootCloseProxy()
        } else {
          this.readerEntryTransition = null
          this.releaseReaderEntryClaim()
        }
        this.readerTrialStack.clear(false)
        this.readerTrialRequest = request
        this.readerTrialEpoch += 1
        this.prepareReaderTrialWindow()
      })
  }

  @Builder
  private readerTrialRouter(_name: string, _param: Object) {
    if (this.readerTrialRequest !== null) {
      // The destination owns its launch request through teardown; the host clears its active pointer first.
      NextNReaderLabPage({ request: _param as ReaderLabRequest, labRequest: _param as ReaderLabRequest,
        managesTrialWindow: false,
        delegatedSystemBarStyle: this.readerTrialNavigationSystemBarStyle(),
        onShown: (): void => {
          if (this.readerTrialRequest !== _param) return
          this.readerTrialDestinationShown = true
          if (this.readerEntryTransition === null) {
            ReaderThumbnailTransitionCoordinator.startOpening(this.getUIContext(), (_param as ReaderLabRequest).work)
          }
          this.syncReaderTrialWindow()
        },
        hostClosing: this.readerTrialCloseRequested,
        windowPresentation: this.readerTrialWindow?.presentation ?? null,
        entryTransition: this.readerEntryTransition,
        rootOwnedEntryTarget: this.readerEntryTransition !== null,
        entryDepartureGuard: (entryId: number): boolean => this.readerEntryClaim !== null &&
          this.authorizeReaderEntryDeparture(this.readerEntryClaim, entryId),
        entryPhase: this.readerEntryTransition?.phase ?? 'finished',
        onClose: (context: ReaderCloseContext | null, image: NhGalleryPage | null): void => {
          this.closeReaderTrial(context, image)
        } })
    }
  }

  @Monitor('readerLabLaunch.version')
  private handleReaderLabLaunch(): void {
    const request = this.readerLabLaunch.consume()
    const launchEpoch = ++this.readerTrialLaunchEpoch
    if (request !== null && !connectSafeMode().restricted()) {
      if (this.productionReaderEntryActive()) this.retireProductionReaderEntry()
      ReaderTrialEntryRelay.clear(this.readerEntryToken)
      const closing = this.readerEntryClaim !== null || this.readerTrialRequest !== null ||
        this.readerTrialClosing !== null ? this.closeReaderTrial() : null
      if (closing !== null) {
        void closing.then((): void => this.applyReaderLabLaunch(request, launchEpoch, true))
      } else this.applyReaderLabLaunch(request, launchEpoch)
    }
  }

  private applyReaderLabLaunch(request: ReaderLabRequest, launchEpoch: number, resumedAfterClose: boolean = false): void {
    if (!this.readerTrialHostAlive || launchEpoch !== this.readerTrialLaunchEpoch ||
      (resumedAfterClose && !this.readerEntryVisibility.foreground) || connectSafeMode().restricted()) return
    this.readerEntryEpoch += 1
    if (request.thumbnailEntry) {
      const host = this.getUIContext().getHostContext() as common.UIAbilityContext
      if (!host.applicationInfo.debug || this.readerOverlay.visible || this.readerTrialRequest !== null) return
      this.readerEntryToken = ReaderTrialEntryRelay.install(request.work, (source: ReaderTrialEntrySource): boolean => {
        if (!this.readerTrialHostAlive || launchEpoch !== this.readerTrialLaunchEpoch ||
          this.readerOverlay.visible || this.readerTrialRequest !== null || this.safeMode.restricted()) return false
        this.openThumbnailTrial(request, source)
        return true
      })
      this.pushGallery(Number(request.work))
      return
    }
    if (request.readingChrome) {
      if (this.readerOverlay.visible) return
      this.retireReaderTrialWindow()
      this.readerTrialStack.clear(false)
      this.readerTrialRequest = request
      this.readerTrialEpoch += 1
      this.prepareReaderTrialWindow()
    } else this.stack.pushPathByName('ReaderLab', request)
  }
  private stack: NavPathStack = new NavPathStack()
  private tabsController: HdsTabsController = new HdsTabsController()
  private readonly HOME_TAB_SCROLL_DELTA_PX: number = 6
  private readonly HOME_TAB_ANIMATION_GUARD_MS: number = 180
  private splitPlaceholderContent: ComponentContent<Object> | null = null
  private homeSourceBarContent: ComponentContent<Object> | null = null
  private historyPinnedDayHeaderContent: ComponentContent<HistoryPinnedDayHeaderState> | null = null
  private favoritesTitleSearchContent: ComponentContent<FavoritesActionState> | null = null
  private downloadTitleBarContent: ComponentContent<Object> | null = null
  private rootTabScrollers: Scroller[] = [new Scroller(), new Scroller(), new Scroller(), new Scroller()]
  // Retained Home sources own stable scrollers; this fallback is only used
  // before RetainedSubtabHost publishes its initial active source.
  private homeActiveScroller: Scroller = this.rootTabScrollers[0]
  private homeTabLastScrollOffsets: number[] = [0, 0, 0, 0]
  private homeTabAnimationGuardTimerId: number = -1
  private homeTabVisibleByScroll: boolean = true
  private searchScroller: Scroller = new Scroller()
  private homeSubtabManagerScroller: Scroller = new Scroller()
  private homeSubtabEditScroller: Scroller = new Scroller()
  private popularScroller: Scroller = new Scroller()
  private thumbnailScroller: Scroller = new Scroller()
  private commentsScroller: Scroller = new Scroller()
  private contentFiltersScroller: Scroller = new Scroller()
  private localUserTagsScroller: Scroller = new Scroller()
  private layoutSettingsScroller: Scroller = new Scroller()
  private browseSettingsScroller: Scroller = new Scroller()
  private searchSettingsScroller: Scroller = new Scroller()
  private browseDensitySettingsScroller: Scroller = new Scroller()
  @Local private readerPresetCount: number = -1
  private presetLoadRevision: number = 0
  private readerSettingsScroller: Scroller = new Scroller()
  private readerSuperResolutionModelsScroller: Scroller = new Scroller()
  private mangaRenderingServiceScroller: Scroller = new Scroller()
  private downloadSettingsScroller: Scroller = new Scroller()
  private cacheSettingsScroller: Scroller = new Scroller()
  private advancedSettingsScroller: Scroller = new Scroller()
  private tagTranslationSettingsScroller: Scroller = new Scroller()
  private promptProfilesScroller: Scroller = new Scroller()
  private promptProfileDetailScroller: Scroller = new Scroller()
  private aboutScroller: Scroller = new Scroller()
  private historyScroller: Scroller = new Scroller()
  private syncSettingsScroller: Scroller = new Scroller()
  private webDavSyncSettingsScroller: Scroller = new Scroller()
  private accountScroller: Scroller = new Scroller()
  @Local private activeTab: number = 0
  @Local private accountList: AccountListState = connectAccountList()
  @Local private accountSession: AccountSessionState = connectAccountSession()
  @Local private accountAuthNotice: AccountAuthNoticeState = connectAccountAuthNotice()
  @Local private themeDisplay: ThemeDisplayState = connectThemeDisplay()
  @Local private tabletLayout: TabletLayoutState = connectTabletLayout()
  @Local private layoutSafeArea: LayoutSafeAreaState = connectLayoutSafeArea()
  @Local private downloadQueueActions: DownloadQueueActionState = connectDownloadQueueActions()
  @Local private backGuard: BackGuardState = connectBackGuard()
  private lastBackPressAt: number = 0
  private readonly BACK_GUARD_BLOCK_WINDOW_MS: number = 1000
  @Local private homeGallerySelection: HomeGallerySelectionState = connectHomeGallerySelection()
  @Local private homeSource: HomeSourceState = connectHomeSource()
  @Local private homeSubtabs: HomeSubtabState = connectHomeSubtabs()
  @Local private historyPinnedDayHeader: HistoryPinnedDayHeaderState = connectHistoryPinnedDayHeader()
  @Local private downloadPinnedGroupHeader: DownloadPinnedGroupHeaderState = connectDownloadPinnedGroupHeader()
  @Local private homeTab: HomeTabAutoHideState = connectHomeTabAutoHide()
  @Local private safeMode: SafeModeState = connectSafeMode()
  @Local private immersiveMaterial: ImmersiveMaterialSettingsState = connectImmersiveMaterialSettings()
  @Local private galleryDetailTransition: GalleryDetailTransitionState = connectGalleryDetailTransition()
  @Local private readerThumbnailTransition: ReaderThumbnailTransitionState = connectReaderThumbnailTransition()
  @Local private continuation: ReaderContinuationRuntime = connectReaderContinuationRuntime()
  @Local private continuationSettings: ReaderContinuationSettingsState = connectReaderContinuationSettings()
  private preparingContinuation: number = -1
  private preparedRevision: number = -1
  private preparedDetail: NhGalleryDetail | null = null

  @Monitor('readerOverlay.visible', 'readerOverlay.closing', 'readerOverlay.activeReader', 'readerOverlay.observedPage',
    'readerEntryVisibility.foreground', 'safeMode.unlocked', 'safeMode.buildEnabled',
    'continuationSettings.enabled', 'continuation.revision', 'continuation.ready')
  private updateContinuation(): void {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext
    const ready = this.continuation.ready && this.readerEntryVisibility.foreground
    ReaderContinuation.syncMission(context, ready)
    const incoming = this.continuation.pending
    if (!incoming || !ready || this.safeMode.restricted()) return
    if (!this.continuationSettings.enabled) {
      this.continuation.pending = null
      this.preparedDetail = null
      return
    }
    const revision = this.continuation.revision
    const id = Number(incoming.gid)
    if (this.preparedRevision === revision && this.preparedDetail !== null) {
      if (this.readerOverlay.visible) {
        if (!this.readerOverlay.closing && !this.readerDestinationClosing) this.closeReaderDestination(false)
        return
      }
      this.continuation.pending = null
      // The sending gallery may have been longer. Only clamp an explicit continuation,
      // after its nonempty catalog is prepared. Ordinary -1 still means resume locally.
      const index = Math.min(incoming.index, this.preparedDetail.pages.length - 1)
      this.readerOverlay.stageDetailSeed(this.preparedDetail)
      this.preparedDetail = null
      this.openReaderOverlay(new ReaderRouteParams(id, index, 0, this.resolveProductionReaderBackend()), false)
      return
    }
    if (this.preparingContinuation === revision) return
    this.preparingContinuation = revision
    void this.prepareContinuation(context, revision, id)
  }

  private async prepareContinuation(context: common.UIAbilityContext, revision: number, id: number): Promise<void> {
    try {
      // Keep the current Reader until the requested page has a usable local or NH catalog.
      const local = await DownloadQueueService.localReaderDetail(context, id)
      if (!this.continuation.pending || revision !== this.continuation.revision || this.safeMode.restricted() ||
        !this.continuationSettings.enabled || !this.continuation.ready) return
      const detail = local ?? await NhApiClient.detail(id)
      if (revision !== this.continuation.revision || !this.continuation.pending) return
      if (detail.id !== id || detail.pages.length === 0) throw new Error('continuation_page_missing')
      this.preparedRevision = revision
      this.preparedDetail = detail
      this.updateContinuation()
    } catch (_) {
      if (revision !== this.continuation.revision || !this.continuation.pending) return
      this.continuation.pending = null
      AppPrompt.showToast(this.getUIContext(), AppStrings.get('reader_continuation_unavailable'))
    } finally {
      if (this.preparingContinuation === revision) this.preparingContinuation = -1
    }
  }

  @Local private readerOverlay: ReaderOverlayNavigationState = connectReaderOverlayNavigation()
  @Local private readerOverlayMountEpoch: number = 0
  @Local private readerRouteTransition: ReaderRouteTransition = new ReaderRouteTransition()
  @Local private settingsNavigation: SettingsNavigationState = connectSettingsNavigation()
  @Local private clipboardLink: NhClipboardLinkState = connectNhClipboardLink()
  @Local private galleryDirectLaunch: GalleryDirectLaunchState = connectGalleryDirectLaunch()
  @Local private loginRecoveryLaunch: LoginRecoveryLaunchState = connectLoginRecoveryLaunch()
  /** Reactive chrome owner for the sole route in HDS's current secondary branch. */
  @Local private rootTabsVisible: boolean = true
  @Local private rootFirstSecondaryRoute: string = ''
  // HDS keeps the scrollable reference it is bound to.  Rebind it explicitly
  // on every root-tab switch, as NextE does, rather than deriving a temporary
  // array value during build.
  @Local private titleScroller: Scroller = this.rootTabScrollers[0]
  @Local private historyClearVersion: number = 0
  @Local private historyShown: boolean = false
  @Local private localUserTagsAddRequestVersion: number = 0
  @Local private accountApiKeyManualBindRequestVersion: number = 0
  @Local private favoritesActions: FavoritesActionState = connectFavoritesActions()
  @Local private galleryChromeVersion: number = 0
  @Local private readerDestinationVisible: boolean = false
  @Local private readerDestinationClosing: boolean = false
  /** Route identity keeps a late closing Reader callback from becoming the next Reader's pending state. */
  private readerDestinationRouteEpoch: number = 0
  /** Reader settings can restore before this HDS destination reaches onShown. */
  private readerPresentationPending: boolean = false
  private readerPresentationRouteEpoch: number = 0
  private readerPresentationChromeVisible: boolean = false
  private readerPresentationFullscreen: boolean = true
  private readerPresentationCanvasDark: boolean = true
  private readerDestinationShownAtMs: number = 0
  private readerStatusBarHideTimerId: number = -1
  private readerSystemBars: ReaderSystemBarController = new ReaderSystemBarController(
    (): Promise<window.Window> => window.getLastWindow(this.context()),
    (visible: boolean, restoring: boolean): boolean => this.readerWindowWriteAllowed(restoring || visible),
    (win: window.Window, visible: boolean, restoring: boolean, current: () => boolean): Promise<void> =>
      writeReaderSystemBarVisibility(win, visible, !restoring, current))
  private lastHandledClipboardCandidateRevision: number = 0
  private clipboardSnackBar: HdsSnackBar = new HdsSnackBar(this.getUIContext())
  private lastHandledAccountVerificationRevision: number = -1
  private displayedAccountVerificationRevision: number = -1
  private accountVerificationSnackBarVisible: boolean = false
  private accountVerificationSnackBar: HdsSnackBar = new HdsSnackBar(this.getUIContext())
  private lastHandledAccountAuthNoticeRevision: number = 0
  private accountAuthNoticeSnackBar: HdsSnackBar = new HdsSnackBar(this.getUIContext())
  @Local private randomGalleryBusy: boolean = false
  private randomGalleryActionEpoch: number = 0
  private rootNavigationEpoch: number = 0
  private galleryDetailTransitionSerial: number = 0
  private preparedGalleryPop: GalleryRouteParams | null = null
  private readerBackRequest: (() => boolean) | null = null
  private readerDestinationCloseDispatched: boolean = false

  aboutToAppear(): void {
    this.updateContinuation()
    this.readerTrialHostAlive = true
    this.handleReaderLabLaunch()
    this.installRootNavigationStateTracking()
    this.readerOverlay.reset()
    this.handleGalleryDirectLaunch()
    this.handleClipboardGalleryCandidate()
    this.handleLoginRecoveryLaunch()
    this.handleAccountVerificationRequired()
    this.handleAccountAuthNotice()
  }

  @Monitor('accountSession.revision')
  onAccountSessionChanged(): void {
    this.handleAccountVerificationRequired()
  }

  @Monitor('accountAuthNotice.revision')
  onAccountAuthNoticeChanged(): void {
    this.handleAccountAuthNotice()
  }

  /**
   * Publish the settled secondary branch into V2 state. Settings rows consume
   * this state instead of inspecting NavPathStack while building.
   */
  private installRootNavigationStateTracking(): void {
    this.settingsNavigation.syncSecondaryBranch(this.stack)
    this.syncHomeGallerySelection(this.stack)
    this.syncRootSecondaryBranch(this.stack)
    this.stack.setInterception({
      willShow: (_from, to, _operation, _animated): void => {
        GalleryDetailTransitionCoordinator.cancelPendingOpen()
        if (this.productionReaderEntryActive()) this.retireProductionReaderEntry()
        this.readerEntryEpoch += 1
        if (this.readerEntryClaim !== null || this.readerEntryTransition?.phase === 'layout') this.closeReaderTrial()
        this.cancelRandomGalleryRequest()
        const secondaryBranch: NavPathStack | null = typeof to === 'string' ? null : to.pathStack
        this.syncRootSecondaryBranch(secondaryBranch)
      },
      didShow: (_from, to, _operation, _animated): void => {
        this.rootNavigationEpoch += 1
        const secondaryBranch: NavPathStack | null = typeof to === 'string' ? null : to.pathStack
        this.settingsNavigation.syncSecondaryBranch(secondaryBranch)
        this.syncHomeGallerySelection(secondaryBranch)
        this.syncRootSecondaryBranch(secondaryBranch)
        // A verification event can arrive while the first-party login route
        // owns the foreground. Re-evaluate it after every settled route so a
        // temporarily suppressed root notice cannot disappear permanently.
        this.handleAccountVerificationRequired()
        this.handleAccountAuthNotice()
      },
    })
  }

  /**
   * Publish route depth into V2 state. NavPathStack is an imperative command
   * target, so reading it directly from a destination builder is not reactive.
   */
  private syncRootSecondaryBranch(pathStack: NavPathStack | null): void {
    const pathNames: string[] = pathStack === null ? [] : pathStack.getAllPathName()
    const nextRoute: string = pathNames.length === 1 ? pathNames[0] : ''
    if (this.rootFirstSecondaryRoute !== nextRoute) {
      this.rootFirstSecondaryRoute = nextRoute
    }
  }

  /** NextE rule: the sole destination in a physical secondary pane has no parent. */
  private rootDestinationBackButtonHidden(name: string): boolean {
    return this.layoutSafeArea.rootNavigationSplit && this.rootFirstSecondaryRoute === name
  }

  aboutToDisappear(): void {
    this.readerTrialHostAlive = false
    this.readerTrialLaunchEpoch += 1
    this.readerTrialClosing = null
    this.retireReaderTrialWindow()
    this.releaseReaderEntryClaim()
    this.retireReaderTrialEntryGuard()
    ReaderTrialEntryRelay.clear(this.readerEntryToken)
    this.readerEntryEpoch += 1
    if (this.productionReaderEntryActive()) this.retireProductionReaderEntry()
    this.cancelRandomGalleryRequest()
    this.clearHomeTabAnimationGuardTimer()
  }

  @Monitor('homeTab.autoHide')
  onHomeTabAutoHideChanged(): void {
    this.applyHomeTabAutoHide()
  }

  @Monitor('safeMode.unlocked')
  onSafeModeChanged(): void {
    let target: number = this.activeTab
    if (this.safeMode.restricted()) {
      if (this.productionReaderEntryActive()) this.retireProductionReaderEntry()
      if (this.activeTab === 2) {
        target = 1
      } else if (this.activeTab === 3) {
        target = 2
      } else if (this.activeTab === 1) {
        target = 0
      }
    } else if (this.activeTab === 1 || this.activeTab === 2) {
      target = this.activeTab === 1 ? 2 : 3
    }
    this.cancelRandomGalleryRequest()
    if (this.activeTab !== target) GalleryDetailTransitionCoordinator.cancelPendingOpen()
    this.activeTab = target
    this.titleScroller = this.rootTabScroller(target)
    this.applyHomeTabAutoHide()
    setTimeout((): void => {
      this.tabsController.changeIndex(target)
    }, 0)
    this.handleClipboardGalleryCandidate()
    // Safe Mode suppresses NH account surfaces, but it must not consume a
    // pending verification event. Re-evaluate the retained root notice when
    // the restriction changes in either direction.
    this.handleAccountVerificationRequired()
    this.handleAccountAuthNotice()
  }

  /** HDS alone resolves whether the root is physically in its wide split. */
  @Monitor('layoutSafeArea.rootNavigationSplit')
  onRootNavigationSplitChanged(): void {
    this.syncHomeGallerySelection(this.stack)
  }

  @Monitor('homeSource.selectedKey')
  onHomeSourceSelectionChanged(): void {
    this.cancelRandomGalleryRequest()
  }

  @Monitor('homeSource.manageSubtabsRequestSeq')
  onManageHomeSubtabsRequested(): void {
    if (this.homeSource.manageSubtabsRequestSeq > 0) {
      this.pushHomeSubtabManager()
    }
  }

  @Monitor('homeSource.editSubtabRequestSeq')
  onEditHomeSubtabRequested(): void {
    if (this.homeSource.editSubtabRequestSeq > 0 && this.homeSource.editSubtabUuid.length > 0) {
      this.pushHomeSubtabEdit(new HomeSubtabEditParams(this.homeSource.editSubtabUuid))
    }
  }

  @Monitor('clipboardLink.candidateRevision', 'readerOverlay.visible')
  onClipboardGalleryCandidateChanged(): void {
    this.handleClipboardGalleryCandidate()
  }

  @Monitor('loginRecoveryLaunch.requestVersion')
  onLoginRecoveryLaunchRequested(): void {
    this.handleLoginRecoveryLaunch()
  }

  @Monitor('galleryDirectLaunch.requestVersion')
  onGalleryDirectLaunchRequested(): void {
    this.handleGalleryDirectLaunch()
  }

  /** Opens one explicit numeric Gallery route without a Browse-card detour. */
  private handleGalleryDirectLaunch(): void {
    const request = this.galleryDirectLaunch.consume()
    if (this.safeMode.restricted()) {
      return
    }
    const galleryId: number = request.galleryId
    if (!Number.isSafeInteger(galleryId) || galleryId <= 0) {
      return
    }
    this.readerOverlay.reset()
    if (this.stack.getAllPathName().length > 0) {
      this.clearGalleryDetailTransitionOwnership()
      this.stack.clear(false)
    }
    this.settingsNavigation.clearRootLocation()
    this.clearHomeGallerySelection()
    if (request.openComments) {
      this.pushComments(galleryId)
      return
    }
    this.pushGallery(galleryId)
  }

  /** Consumes the one-shot cold-start recovery Want without opening Settings. */
  private handleLoginRecoveryLaunch(): void {
    if (!this.loginRecoveryLaunch.consume()) {
      return
    }
    if (this.safeMode.restricted()) {
      return
    }
    if (this.stack.getAllPathName().length > 0) {
      this.clearGalleryDetailTransitionOwnership()
      this.stack.clear(false)
    }
    this.settingsNavigation.clearRootLocation()
    this.stack.pushPathByName(ROUTE_BROWSER_SESSION, new BrowserSessionRouteParams(true))
  }

  private handleClipboardGalleryCandidate(): void {
    const revision = this.clipboardLink.candidateRevision
    if (
      revision <= 0 ||
      revision === this.lastHandledClipboardCandidateRevision ||
      this.safeMode.restricted() ||
      this.readerOverlay.visible
    ) {
      return
    }
    this.lastHandledClipboardCandidateRevision = revision
    const galleryId = this.clipboardLink.candidateGalleryId
    clearNhClipboardGalleryCandidate()
    if (!Number.isSafeInteger(galleryId) || galleryId <= 0) {
      return
    }
    const icon: SnackBarIconOptions = {
      icon: $r('sys.symbol.link'),
    }
    const message: SnackBarMessageOptions = {
      title: AppStrings.get('clipboard_link_prompt_title'),
      content: AppStrings.get('clipboard_link_prompt_message'),
    }
    const operation: SnackBarOperationOptions = {
      operationType: SnackBarOperationType.TEXT_WITH_CLOSE,
      content: AppStrings.get('clipboard_link_open'),
      contentAccessibilityText: AppStrings.get('clipboard_link_open'),
      closeButtonAccessibilityText: AppStrings.get('common_cancel'),
      onContentClick: (): void => {
        this.clipboardSnackBar.dismiss()
        this.pushGallery(galleryId)
      },
      onCloseButtonClick: (): void => {
        this.clipboardSnackBar.dismiss()
      },
    }
    const style: SnackBarStyleOptions = {
      duration: 0,
    }
    this.clipboardSnackBar.dismiss()
    this.clipboardSnackBar.show(icon, message, operation, style)
  }

  /**
   * Terminal account authentication is one root-owned event. Feature pages
   * keep their cached content mounted and never invent local error banners;
   * this HDS surface is the sole visible request to re-verify the account.
   */
  private handleAccountVerificationRequired(): void {
    if (!this.accountSession.initialized || !this.accountSession.verificationRequired) {
      if (this.accountVerificationSnackBarVisible) {
        this.accountVerificationSnackBar.dismiss()
      }
      this.accountVerificationSnackBarVisible = false
      this.displayedAccountVerificationRevision = -1
      return
    }
    if (this.safeMode.restricted() || this.browserSessionRouteActive()) {
      if (this.accountVerificationSnackBarVisible) {
        this.accountVerificationSnackBar.dismiss()
      }
      // Suppression is not user handling. Keep the terminal revision pending
      // so it can be offered again after the root route becomes eligible.
      this.accountVerificationSnackBarVisible = false
      this.displayedAccountVerificationRevision = -1
      return
    }
    if (this.lastHandledAccountVerificationRevision === this.accountSession.revision) {
      return
    }
    if (this.accountVerificationSnackBarVisible &&
      this.displayedAccountVerificationRevision === this.accountSession.revision) {
      return
    }
    const verificationRevision: number = this.accountSession.revision
    const icon: SnackBarIconOptions = {
      icon: $r('sys.symbol.security_shield'),
    }
    const apiKeyRecovery: boolean = this.accountSession.verificationRecoveryKind === 'api_key'
    const message: SnackBarMessageOptions = {
      title: AppStrings.get(apiKeyRecovery
        ? 'account_api_key_verification_required'
        : 'account_status_verification_required'),
      content: AppStrings.get(apiKeyRecovery
        ? 'account_api_key_verification_required_hint'
        : 'account_subtitle_verification_required'),
    }
    const operation: SnackBarOperationOptions = {
      operationType: SnackBarOperationType.TEXT_WITH_CLOSE,
      content: AppStrings.get(apiKeyRecovery
        ? 'account_api_key_update'
        : 'account_verify_sign_in'),
      contentAccessibilityText: AppStrings.get(apiKeyRecovery
        ? 'account_api_key_update'
        : 'account_verify_sign_in_subtitle'),
      closeButtonAccessibilityText: AppStrings.get('common_cancel'),
      onContentClick: (): void => {
        this.lastHandledAccountVerificationRevision = verificationRevision
        this.accountVerificationSnackBarVisible = false
        this.displayedAccountVerificationRevision = -1
        this.accountVerificationSnackBar.dismiss()
        if (apiKeyRecovery) {
          this.pushAccountApiKey()
        } else {
          this.pushVisibleLoginSession()
        }
      },
      onCloseButtonClick: (): void => {
        this.lastHandledAccountVerificationRevision = verificationRevision
        this.accountVerificationSnackBarVisible = false
        this.displayedAccountVerificationRevision = -1
        this.accountVerificationSnackBar.dismiss()
      },
    }
    const style: SnackBarStyleOptions = {
      duration: 0,
    }
    this.accountVerificationSnackBar.dismiss()
    this.displayedAccountVerificationRevision = verificationRevision
    this.accountVerificationSnackBarVisible = true
    this.accountVerificationSnackBar.show(icon, message, operation, style)
  }

  /** Explicit login failures are one root HDS event, never an inline list row. */
  private handleAccountAuthNotice(): void {
    if (this.browserSessionRouteActive()) {
      this.accountAuthNoticeSnackBar.dismiss()
      return
    }
    if (this.accountAuthNotice.revision <= 0 ||
      this.accountAuthNotice.revision === this.lastHandledAccountAuthNoticeRevision ||
      this.accountAuthNotice.code.length === 0 || this.safeMode.restricted()) {
      return
    }
    this.lastHandledAccountAuthNoticeRevision = this.accountAuthNotice.revision
    const apiKeyNotice: boolean = this.accountAuthNotice.code.startsWith('api_key_')
    const specificKey: string = this.accountAuthNotice.code === 'api_key_invalid_input'
      ? 'account_api_key_invalid_input'
      : this.accountAuthNotice.code === 'api_key_rejected'
        ? 'account_api_key_rejected'
        : this.accountAuthNotice.code === 'api_key_save_failed'
          ? 'account_api_key_save_failed'
          : this.accountAuthNotice.code === 'api_key_profile_failed'
            ? 'account_api_key_profile_failed'
            : this.accountAuthNotice.code === 'api_key_unavailable'
              ? 'account_api_key_unavailable'
              : this.accountAuthNotice.code === 'rate_limited'
      ? 'account_api_login_rate_limited'
      : this.accountAuthNotice.code === 'challenge_unavailable' ||
          this.accountAuthNotice.code === 'challenge_invalid'
        ? 'account_api_login_challenge_unavailable'
      : this.accountAuthNotice.code === 'rejected' ||
          this.accountAuthNotice.code === 'verification_rejected'
        ? 'account_api_login_rejected'
        : this.accountAuthNotice.code === 'persistence_failed'
          ? 'account_api_login_save_failed'
          : 'account_api_login_failed'
    const icon: SnackBarIconOptions = {
      icon: $r('sys.symbol.security_shield'),
    }
    const message: SnackBarMessageOptions = {
      title: AppStrings.get(apiKeyNotice ? 'account_api_key_title' : 'account_api_login_failed_title'),
      content: AppStrings.get(specificKey),
    }
    const operation: SnackBarOperationOptions = {
      operationType: SnackBarOperationType.TEXT_WITH_CLOSE,
      content: AppStrings.get(apiKeyNotice ? 'account_api_key_update' : 'account_verify_sign_in'),
      contentAccessibilityText: AppStrings.get(apiKeyNotice
        ? 'account_api_key_subtitle'
        : 'account_verify_sign_in_subtitle'),
      closeButtonAccessibilityText: AppStrings.get('common_cancel'),
      onContentClick: (): void => {
        this.accountAuthNoticeSnackBar.dismiss()
        this.accountAuthNotice.clear()
        if (apiKeyNotice) {
          this.openAccountApiKeyRecovery()
        } else {
          this.pushVisibleLoginSession()
        }
      },
      onCloseButtonClick: (): void => {
        this.accountAuthNoticeSnackBar.dismiss()
        this.accountAuthNotice.clear()
      },
    }
    const style: SnackBarStyleOptions = { duration: 0 }
    this.accountAuthNoticeSnackBar.dismiss()
    this.accountAuthNoticeSnackBar.show(icon, message, operation, style)
  }

  private pushSearch(initialQuery: string = ''): void {
    if (this.safeMode.restricted()) {
      return
    }
    this.stack.pushPathByName(ROUTE_SEARCH, new SearchRouteParams(initialQuery.trim()))
  }

  private pushHomeSubtabManager(): void {
    if (this.safeMode.restricted()) {
      return
    }
    this.stack.pushPathByName(ROUTE_HOME_SUBTAB_MANAGER, '')
  }

  private pushHomeSubtabEdit(params: HomeSubtabEditParams): void {
    if (this.safeMode.restricted()) {
      return
    }
    this.stack.pushPathByName(ROUTE_HOME_SUBTAB_EDIT, params)
  }

  private pushPopular(): void {
    if (this.safeMode.restricted()) {
      return
    }
    this.stack.pushPathByName(ROUTE_POPULAR, '')
  }

  private pushGallery(galleryId: number, seed?: NhGallerySummary): void {
    if (galleryId <= 0) {
      return
    }
    this.stack.pushPathByName(
      ROUTE_GALLERY,
      new GalleryRouteParams(
        galleryId,
        seed ?? null,
        [],
        false,
        GalleryDetailTransitionCoordinator.activeRouteToken(galleryId.toString()),
      ),
    )
  }

  private pushGalleryWeb(route: GalleryRouteParams): void {
    if (route.galleryId <= 0 || this.safeMode.restricted()) {
      return
    }
    this.stack.pushPathByName(
      ROUTE_GALLERY_WEB,
      new GalleryWebRouteParams(
        NhBrowserSessionBoundary.canonicalGalleryUrl(route.galleryId),
        route.chrome.title,
      ),
    )
  }

  private pushNhSettings(): void {
    this.stack.pushPathByName(
      ROUTE_GALLERY_WEB,
      new GalleryWebRouteParams(
        NhBrowserSessionBoundary.userSettingsUrl(),
        AppStrings.get('nh_settings_title'),
      ),
    )
  }

  private pushApiKeySettings(): void {
    this.stack.pushPathByName(ROUTE_ACCOUNT_API_KEY_WEB, '')
  }

  private cancelRandomGalleryRequest(): void {
    this.randomGalleryActionEpoch += 1
    this.randomGalleryBusy = false
  }

  private rootRouteSignature(): string {
    return this.stack.getAllPathName().join('\u001f')
  }

  private isRandomGalleryRequestCurrent(
    actionEpoch: number,
    navigationEpoch: number,
    sourceKey: string,
    routeSignature: string,
  ): boolean {
    return actionEpoch === this.randomGalleryActionEpoch &&
      navigationEpoch === this.rootNavigationEpoch &&
      this.activeTab === 0 &&
      this.homeSource.selectedKey === sourceKey &&
      routeSignature === this.rootRouteSignature() &&
      !this.readerOverlay.visible
  }

  private async requestRandomGallery(): Promise<void> {
    if (this.randomGalleryBusy || this.activeTab !== 0 || this.safeMode.restricted()) {
      return
    }
    const actionEpoch: number = this.randomGalleryActionEpoch + 1
    this.randomGalleryActionEpoch = actionEpoch
    const navigationEpoch: number = this.rootNavigationEpoch
    const sourceKey: string = this.homeSource.selectedKey
    const routeSignature: string = this.rootRouteSignature()
    this.randomGalleryBusy = true
    try {
      const galleryId: number = await NhApiClient.randomGalleryId()
      if (!this.isRandomGalleryRequestCurrent(actionEpoch, navigationEpoch, sourceKey, routeSignature)) {
        return
      }
      this.selectHomeGalleryDetail(galleryId)
    } catch (_error) {
      if (this.isRandomGalleryRequestCurrent(actionEpoch, navigationEpoch, sourceKey, routeSignature)) {
        this.showRandomGalleryFailureDialog()
      }
    } finally {
      if (actionEpoch === this.randomGalleryActionEpoch) {
        this.randomGalleryBusy = false
      }
    }
  }

  private showRandomGalleryFailureDialog(): void {
    try {
      this.getUIContext().showAlertDialog({
        title: AppStrings.get('random_gallery_error_title'),
        message: AppStrings.get('random_gallery_error_message'),
        primaryButton: {
          value: AppStrings.get('common_cancel'),
          action: (): void => {},
        },
        secondaryButton: {
          value: AppStrings.get('common_retry'),
          action: (): void => {
            this.requestRandomGallery()
          },
        },
      })
    } catch (_error) {}
  }

  /**
   * Match NextE's primary-list rule without changing ordinary Gallery pushes:
   * the visible peer Detail is replaced, a different visible route is left in
   * its real back stack, and a same-gallery selection is a no-op.
   */
  private selectHomeGalleryDetail(galleryId: number, seed?: NhGallerySummary): void {
    if (galleryId <= 0) {
      return
    }
    if (this.activeTab !== 0 || !this.layoutSafeArea.rootNavigationSplit) {
      this.pushGallery(galleryId, seed)
      return
    }
    const pathNames: string[] = this.stack.getAllPathName()
    const topIndex: number = pathNames.length - 1
    if (topIndex >= 0 && pathNames[topIndex] === ROUTE_GALLERY) {
      const current: GalleryRouteParams | null = this.galleryParamsAt(this.stack, topIndex)
      if (current !== null && current.galleryId === galleryId) {
        return
      }
      if (current !== null) {
        GalleryDetailTransitionCoordinator.discardRouteTransition(current.transitionToken)
      }
      this.stack.replacePathByName(
        ROUTE_GALLERY,
        new GalleryRouteParams(
          galleryId,
          seed ?? null,
          [],
          false,
          GalleryDetailTransitionCoordinator.activeRouteToken(galleryId.toString()),
        ),
        true,
      )
      return
    }
    this.pushGallery(galleryId, seed)
  }

  /** The selected card follows the secondary branch entry, not a nested leaf. */
  private syncHomeGallerySelection(pathStack: NavPathStack | null): void {
    if (this.activeTab !== 0 || !this.layoutSafeArea.rootNavigationSplit || pathStack === null) {
      this.homeGallerySelection.clear()
      return
    }
    const pathNames: string[] = pathStack.getAllPathName()
    if (pathNames[0] !== ROUTE_GALLERY) {
      this.homeGallerySelection.clear()
      return
    }
    const params: GalleryRouteParams | null = this.galleryParamsAt(pathStack, 0)
    this.homeGallerySelection.setSelectedGalleryId(params === null ? 0 : params.galleryId)
  }

  private galleryParamsAt(pathStack: NavPathStack, index: number): GalleryRouteParams | null {
    const value: Object | null | undefined = pathStack.getParamByIndex(index) as Object | null | undefined
    if (value instanceof GalleryRouteParams && value.galleryId > 0) {
      return value
    }
    return null
  }

  private clearHomeGallerySelection(): void {
    this.homeGallerySelection.clear()
  }

  private pushThumbnails(
    galleryId: number,
    pages: NhGalleryPage[],
    detailSeed: NhGalleryDetail,
  ): void {
    if (galleryId <= 0 || pages.length === 0) {
      return
    }
    this.stack.pushPathByName(
      ROUTE_THUMBNAILS,
      new ThumbnailRouteParams(galleryId, pages, detailSeed),
    )
  }

  /**
   * The persisted user choice is the production authority: the shared reader is
   * the default, and an explicit Legacy choice routes the ordinary entry to the
   * pre-migration host reader. A Debug-only rehearsal selection (process-local)
   * can override it for QA; release builds have no such override.
   */
  private resolveProductionReaderBackend(): NextNReaderBackend {
    const rehearsal = this.readerBackendSelection.current()
    if (this.readerBackendSelection.version > 0) {
      return rehearsal
    }
    return connectReaderPresentation().readerImplementation === NhReaderImplementation.LEGACY
      ? NextNReaderBackend.LEGACY
      : NextNReaderBackend.SHARED
  }

  private galleryIsOnTop(route: GalleryRouteParams): boolean {
    const paths = this.stack.getAllPathName()
    const top = paths.length - 1
    return top >= 0 && paths[top] === ROUTE_GALLERY && this.galleryParamsAt(this.stack, top) === route
  }

  // A bookmark has an explicit page but no thumbnail snapshot or proxy. Use
  // the selected production backend just like Continue, without its -1 marker.
  private openGalleryBookmark(route: GalleryRouteParams, galleryId: number, page: number): void {
    if (this.safeMode.restricted() || this.readerOverlay.visible || !this.readerEntryVisibility.foreground ||
      this.readerTrialRequest !== null || this.readerTrialClosing !== null || this.readerEntryClaim !== null ||
      !this.galleryIsOnTop(route) || galleryId !== route.galleryId || page < 0) return
    if (this.productionReaderEntryActive()) this.retireProductionReaderEntry()
    this.openReaderOverlay(new ReaderRouteParams(galleryId, page, 0, this.resolveProductionReaderBackend()))
  }

  private pushReader(galleryId: number, initialPageIndex: number = -1, animated: boolean = true): void {
    if (galleryId <= 0) {
      return
    }
    if (this.productionReaderEntryActive()) this.retireProductionReaderEntry()
    const selectedBackend = initialPageIndex < 0
      ? this.resolveProductionReaderBackend()
      : NextNReaderBackend.LEGACY
    this.openReaderOverlay(new ReaderRouteParams(
      galleryId,
      initialPageIndex,
      0,
      selectedBackend,
    ), animated)
  }

  private pushComments(
    galleryId: number,
    commentSnapshot: NhComment[] = [],
    commentSnapshotAvailable: boolean = false,
  ): void {
    if (galleryId <= 0 || this.safeMode.restricted()) {
      return
    }
    this.stack.pushPathByName(
      ROUTE_COMMENTS,
      new GalleryRouteParams(galleryId, null, commentSnapshot, commentSnapshotAvailable),
    )
  }

  /** Leaves a detail route for the one durable Downloads root, matching NextE's task handoff. */
  private openDownloads(): void {
    const target: number = this.physicalTabForLogical(2)
    if (this.activeTab === target) {
      this.triggerRootRefresh(target)
      return
    }
    if (this.stack.getAllPathName().length > 0) {
      this.clearGalleryDetailTransitionOwnership()
      this.stack.clear(false)
    }
    this.settingsNavigation.clearRootLocation()
    this.clearHomeGallerySelection()
    GalleryDetailTransitionCoordinator.cancelPendingOpen()
    this.activeTab = target
    this.titleScroller = this.rootTabScrollers[2]
    if (this.homeTab.autoHide) {
      this.restoreHomeTabIfHidden()
    }
    // Official HDS controller transition keeps root-tab selection and its
    // `onChange` lifecycle coherent; the stack was already explicitly closed.
    setTimeout((): void => {
      this.tabsController.changeIndex(target)
    }, 0)
  }

  private pushBrowserSession(addAccountMode: boolean = false): void {
    if (this.safeMode.restricted()) {
      return
    }
    this.stack.pushPathByName(ROUTE_BROWSER_SESSION, new BrowserSessionRouteParams(true, addAccountMode))
  }

  /** Empty ownership has no native choice to present; enter the visible login directly. */
  private pushVisibleLoginSession(): void {
    if (this.safeMode.restricted()) {
      return
    }
    // A root-owned account notice must never cover or intercept the visible
    // first-party login form. It may be offered again only after this route
    // leaves the stack and a later state transition asks for it.
    this.accountVerificationSnackBar.dismiss()
    this.accountVerificationSnackBarVisible = false
    this.displayedAccountVerificationRevision = -1
    this.accountAuthNoticeSnackBar.dismiss()
    this.stack.pushPathByName(ROUTE_BROWSER_SESSION, new BrowserSessionRouteParams(true))
  }

  private browserSessionRouteActive(): boolean {
    const pathNames: string[] = this.stack.getAllPathName()
    return pathNames.length > 0 && pathNames[pathNames.length - 1] === ROUTE_BROWSER_SESSION
  }

  /**
   * NextE closeLoginFlowToAccount parity: after a promoted visible login,
   * leave the login route and land on the Account page unless it is already
   * directly underneath (Account + add-account flow).
   */
  private closeBrowserSessionToAccount(): void {
    const pathNames: string[] = this.stack.getAllPathName()
    if (pathNames.length > 0 && pathNames[pathNames.length - 1] === ROUTE_BROWSER_SESSION) {
      this.stack.pop()
    }
    const updated: string[] = this.stack.getAllPathName()
    if (updated.length === 0 || updated[updated.length - 1] !== ROUTE_ACCOUNT) {
      this.pushAccount()
      this.settingsNavigation.publishRootLocation(ROUTE_ACCOUNT)
    }
  }

  private pushLayoutSettings(): void {
    this.openSettingsRootDestination(ROUTE_LAYOUT_SETTINGS)
  }

  private pushBrowseSettings(): void {
    this.openSettingsRootDestination(ROUTE_BROWSE_SETTINGS)
  }

  private pushSearchSettings(): void {
    this.openSettingsRootDestination(ROUTE_SEARCH_SETTINGS)
  }

  private pushBrowseDensitySettings(mode: NhBrowsePresentation): void {
    this.stack.pushPathByName(ROUTE_BROWSE_DENSITY_SETTINGS, new BrowseDensityRouteParams(mode))
  }

  private pushContentFilters(): void {
    this.stack.pushPathByName(ROUTE_CONTENT_FILTERS, '')
  }

  private pushLocalUserTags(): void {
    this.stack.pushPathByName(ROUTE_LOCAL_USER_TAGS, '')
  }

  private pushReaderSettings(): void {
    this.openSettingsRootDestination(ROUTE_READER_SETTINGS)
  }

  private pushReaderSuperResolutionModels(): void {
    this.stack.pushPathByName(ROUTE_READER_SUPER_RESOLUTION_MODELS, '')
  }

  private pushLlmSourceManager(): void {
    if (this.safeMode.restricted()) {
      return
    }
    this.stack.pushPathByName(ROUTE_LLM_SOURCE_MANAGER, new LlmSourceManagerRouteParams())
  }

  private pushTagTranslationSettings(): void {
    if (this.safeMode.restricted()) {
      return
    }
    this.stack.pushPathByName(ROUTE_TAG_TRANSLATION_SETTINGS, '')
  }

  private pushTextTranslationPromptProfileDetail(promptProfileId: string): void {
    if (this.safeMode.restricted()) {
      return
    }
    this.stack.pushPathByName(
      ROUTE_TEXT_TRANSLATION_PROMPT_PROFILE_DETAIL,
      new TextTranslationPromptProfileDetailRouteParams(promptProfileId),
    )
  }

  private pushCommentTranslationSettings(): void {
    if (this.safeMode.restricted()) {
      return
    }
    this.stack.pushPathByName(ROUTE_COMMENT_TRANSLATION_SETTINGS, '')
  }

  private pushComicTranslationSettings(): void {
    if (this.safeMode.restricted()) {
      return
    }
    this.stack.pushPathByName(ROUTE_COMIC_TRANSLATION_SETTINGS, '')
  }

  private pushDownloadSettings(): void {
    this.openSettingsRootDestination(ROUTE_DOWNLOAD_SETTINGS)
  }

  private pushCacheSettings(): void {
    this.openSettingsRootDestination(ROUTE_CACHE_SETTINGS)
  }

  private pushAdvancedSettings(): void {
    this.openSettingsRootDestination(ROUTE_ADVANCED_SETTINGS)
  }

  private pushAbout(): void {
    this.openSettingsRootDestination(ROUTE_ABOUT)
  }

  private pushHistory(): void {
    this.openSettingsRootDestination(ROUTE_HISTORY)
  }

  private pushAccount(): void {
    if (this.safeMode.restricted()) {
      return
    }
    this.stack.pushPathByName(ROUTE_ACCOUNT, '')
  }

  private pushAccountApiKey(): void {
    if (this.safeMode.restricted()) {
      return
    }
    this.stack.pushPathByName(ROUTE_ACCOUNT_API_KEY, '')
  }

  /** Reuse the existing API-key destination without stacking duplicate routes. */
  private openAccountApiKeyRecovery(): void {
    const pathNames: string[] = this.stack.getAllPathName()
    if (pathNames.length > 0 && pathNames[pathNames.length - 1] === ROUTE_ACCOUNT_API_KEY_WEB) {
      this.stack.pop()
      return
    }
    if (pathNames.length > 0 && pathNames[pathNames.length - 1] === ROUTE_ACCOUNT_API_KEY) {
      return
    }
    this.pushAccountApiKey()
  }

  /** Account always exposes both API-key onboarding and the explicit Web fallback. */
  private openAccountEntry(): void {
    this.pushAccount()
  }

  private pushSyncSettings(): void {
    if (this.safeMode.restricted()) {
      return
    }
    this.stack.pushPathByName(ROUTE_SYNC_SETTINGS, '')
  }

  private pushWebDavSyncSettings(): void {
    if (this.safeMode.restricted()) {
      return
    }
    this.stack.pushPathByName(ROUTE_WEBDAV_SYNC_SETTINGS, '')
  }

  /** Root Settings choices are siblings, unlike their real nested subpages. */
  private isSettingsRoute(name: string): boolean {
    return name === ROUTE_BROWSER_SESSION ||
      name === ROUTE_ACCOUNT ||
      name === ROUTE_SYNC_SETTINGS ||
      name === ROUTE_WEBDAV_SYNC_SETTINGS ||
      name === ROUTE_LAYOUT_SETTINGS ||
      name === ROUTE_BROWSE_SETTINGS ||
      name === ROUTE_SEARCH_SETTINGS ||
      name === ROUTE_BROWSE_DENSITY_SETTINGS ||
      name === ROUTE_READER_SETTINGS ||
      name === ROUTE_READER_PRESETS ||
      name === ROUTE_DOWNLOAD_SETTINGS ||
      name === ROUTE_CACHE_SETTINGS ||
      name === ROUTE_ADVANCED_SETTINGS ||
      name === ROUTE_CONTENT_FILTERS ||
      name === ROUTE_LOCAL_USER_TAGS ||
      name === ROUTE_HISTORY ||
      name === ROUTE_ABOUT
  }

  /**
   * Match NextE's settings-root contract: selecting a peer from the primary
   * Settings list replaces the current secondary detail rather than stacking
   * stale siblings behind it. A true nested subpage is discarded with its
   * parent before the new root choice opens, so Back returns to Settings.
   */
  private openSettingsRootDestination(name: string, param: Object = ''): void {
    if (!SafeModeGate.routeAllowed(name)) {
      return
    }
    const pathNames: string[] = this.stack.getAllPathName()
    const topIndex: number = pathNames.length - 1
    if (topIndex >= 0 && pathNames[topIndex] === name) {
      return
    }
    if (topIndex < 0) {
      this.stack.pushPathByName(name, param)
      // Publish immediately so the primary Settings row highlights on tap
      // instead of waiting for HDS didShow after the transition settles.
      this.settingsNavigation.publishRootLocation(name)
      return
    }
    if (!this.isSettingsRoute(pathNames[topIndex])) {
      this.stack.pushPathByName(name, param)
      this.settingsNavigation.publishRootLocation(name)
      return
    }
    if (pathNames.length === 1) {
      this.stack.replacePathByName(name, param, true)
      this.settingsNavigation.publishRootLocation(name)
      return
    }
    this.clearGalleryDetailTransitionOwnership()
    this.stack.clear(false)
    this.settingsNavigation.clearRootLocation()
    this.stack.pushPathByName(name, param)
    this.settingsNavigation.publishRootLocation(name)
  }

  private context(): common.UIAbilityContext {
    return this.getUIContext().getHostContext() as common.UIAbilityContext
  }

  private appUsesDarkIcons(): boolean {
    return !this.themeDisplay.effectiveDark
  }

  private currentWindowEntry(): ReaderEntryTransition | null {
    if (!this.readerDestinationVisible || this.readerDestinationClosing) return null
    const params = this.readerOverlay.activeReader
    return params !== null && params.backend === NextNReaderBackend.SHARED && this.productionReaderEntryMatches(params)
      ? this.productionReaderEntryTransition : null
  }

  private readerWindowRootSettled(visible: boolean): boolean {
    if (!this.readerDestinationVisible || this.readerDestinationClosing) return visible
    const params = this.readerOverlay.activeReader
    if (params === null || params.backend !== NextNReaderBackend.SHARED) return true
    if (!this.readerRouteTransition.ready()) return false
    const galleryId = params.galleryId.toString()
    // The source owns system chrome until the root proxy has handed off.
    // Reader cancellation alone can still start a fallback root flight.
    if (this.readerThumbnailTransition.galleryId === galleryId && this.readerThumbnailTransition.active() &&
      !this.readerThumbnailTransition.presentationSettledFor(galleryId)) return false
    return true
  }

  private readerWindowWriteAllowed(visible: boolean): boolean {
    return readerEntryWindowReady(this.currentWindowEntry(), this.readerWindowRootSettled(visible))
  }

  private readerNavigationSystemBarStyle(): window.SystemBarStyle | undefined {
    if (this.readerOverlay.activeReader === null) return undefined // Preserve Legacy native defaults.
    return readerEntryStatusBarStyle(this.currentWindowEntry(),
      this.readerDestinationVisible && !this.readerDestinationClosing && this.readerWindowRootSettled(false),
      this.appUsesDarkIcons() ? STATUS_BAR_DARK_CONTENT : STATUS_BAR_LIGHT_CONTENT,
      this.readerPresentationChromeVisible || this.readerPresentationCanvasDark
        ? STATUS_BAR_LIGHT_CONTENT : STATUS_BAR_DARK_CONTENT,
      this.readerOverlay.activeReader.backend !== NextNReaderBackend.SHARED ||
        !this.readerPresentationFullscreen || this.readerPresentationChromeVisible)
  }

  private readerTrialNavigationSystemBarStyle(): window.SystemBarStyle {
    return readerEntryStatusBarStyle(this.readerEntryTransition,
      this.readerTrialHostAlive && !this.readerTrialCloseRequested && this.readerTrialRootPresentationSettled(),
      this.appUsesDarkIcons() ? STATUS_BAR_DARK_CONTENT : STATUS_BAR_LIGHT_CONTENT, STATUS_BAR_LIGHT_CONTENT,
      this.readerTrialWindow?.statusBarVisible() ?? true)
  }

  @Monitor('readerThumbnailTransition.presentationEpoch')
  private replayReaderEntryPresentation(): void {
    this.applyRecordedReaderPresentation()
  }

  /**
   * Serializing the Window calls prevents a late hide from winning over a
   * later chrome reveal or route close. This is the lifecycle boundary the
   * child Reader cannot own because Index owns its private overlay stack.
   */
  private requestReaderStatusBar(visible: boolean, lightIcons: boolean, restoringSource: boolean = false): Promise<void> {
    return this.readerSystemBars.requestVisible(visible, lightIcons, (): boolean => true, restoringSource)
  }

  private restoreAppStatusBar(): Promise<void> {
    return this.requestReaderStatusBar(readerSourceStatusBarVisible(), !this.appUsesDarkIcons(), true)
  }

  /**
   * Reader owns its restored presentation state, while Index alone owns Window
   * calls. Retain a pre-onShown state and replay it once the destination is
   * actually visible instead of replacing it with a default.
   */
  private recordReaderPresentation(
    routeEpoch: number,
    chromeVisible: boolean,
    fullscreen: boolean,
    canvasDark: boolean = true,
  ): void {
    if (this.readerDestinationClosing && routeEpoch === this.readerDestinationRouteEpoch) {
      return
    }
    if (this.readerDestinationVisible && routeEpoch !== this.readerDestinationRouteEpoch) {
      return
    }
    this.readerPresentationPending = true
    this.readerPresentationRouteEpoch = routeEpoch
    this.readerPresentationChromeVisible = chromeVisible
    this.readerPresentationFullscreen = fullscreen
    this.readerPresentationCanvasDark = canvasDark
    if (!this.readerDestinationVisible) {
      return
    }
    this.applyRecordedReaderPresentation()
  }

  private applyRecordedReaderPresentation(): void {
    if (!this.readerPresentationPending ||
      this.readerPresentationRouteEpoch !== this.readerDestinationRouteEpoch ||
      !this.readerDestinationVisible || this.readerDestinationClosing) {
      return
    }
    this.clearPendingReaderStatusBarHide()
    if (this.readerOverlay.activeReader?.backend === NextNReaderBackend.SHARED) {
      void this.readerSystemBars.replay()
      return
    }
    const visible: boolean = !this.readerPresentationFullscreen || this.readerPresentationChromeVisible
    if (!this.readerWindowWriteAllowed(visible)) return
    const lightIcons: boolean = this.readerPresentationChromeVisible || this.readerPresentationCanvasDark
    if (visible) {
      this.requestReaderStatusBar(true, lightIcons)
      return
    }
    const elapsedMs: number = this.readerDestinationShownAtMs > 0
      ? Math.max(0, Date.now() - this.readerDestinationShownAtMs)
      : 0
    const delayMs: number = Math.max(0, READER_ENTRY_STATUS_BAR_HIDE_DELAY_MS - elapsedMs)
    if (delayMs === 0) {
      this.requestReaderStatusBar(false, lightIcons)
      return
    }
    const routeEpoch: number = this.readerDestinationRouteEpoch
    this.readerStatusBarHideTimerId = setTimeout((): void => {
      this.readerStatusBarHideTimerId = -1
      if (!this.readerDestinationVisible || this.readerDestinationClosing ||
        routeEpoch !== this.readerDestinationRouteEpoch || !this.readerPresentationPending ||
        this.readerPresentationRouteEpoch !== routeEpoch || !this.readerPresentationFullscreen ||
        this.readerPresentationChromeVisible) {
        return
      }
      this.requestReaderStatusBar(false, this.readerPresentationCanvasDark)
    }, delayMs)
  }

  private clearPendingReaderStatusBarHide(): void {
    if (this.readerStatusBarHideTimerId < 0) {
      return
    }
    clearTimeout(this.readerStatusBarHideTimerId)
    this.readerStatusBarHideTimerId = -1
  }

  private clearRecordedReaderPresentation(): void {
    this.clearPendingReaderStatusBarHide()
    this.readerPresentationPending = false
    this.readerPresentationRouteEpoch = 0
    this.readerPresentationChromeVisible = false
    this.readerPresentationFullscreen = true
    this.readerPresentationCanvasDark = true
  }

  private prepareReaderDestinationClose(galleryId: number, context: ReaderCloseContext | null = null,
    image: NhGalleryPage | null = null): Promise<boolean> {
    const readerGalleryId: string = galleryId > 0 ? galleryId.toString() : ''
    if (context !== null && image !== null && context.unit.work === readerGalleryId) {
      this.readerThumbnailTransition.updateCurrent(readerGalleryId, context.part.sourceIndex, image)
    }
    const requireVisibleStatusBarInset: boolean = readerSourceStatusBarVisible() && this.readerPresentationPending &&
      this.readerPresentationFullscreen && !this.readerPresentationChromeVisible
    this.readerDestinationClosing = true
    this.clearRecordedReaderPresentation()
    return this.restoreAppStatusBar()
      .then((): Promise<boolean> => {
        if (this.readerThumbnailTransition.galleryId === readerGalleryId &&
          this.readerThumbnailTransition.openingCanReverse()) {
          return Promise.resolve(true)
        }
        if (!this.readerThumbnailTransition.closeAllowedFor(readerGalleryId)) {
          return Promise.resolve(false)
        }
        return ReaderThumbnailTransitionCoordinator.waitForTargetLayoutCommit(
          this.getUIContext(),
          requireVisibleStatusBarInset,
        )
      })
  }

  private finishSharedReaderDestinationClose(params: ReaderRouteParams, context: ReaderCloseContext | null,
    image: NhGalleryPage | null, targetReady: boolean): void {
    const galleryId = params.galleryId.toString()
    if (targetReady && ReaderThumbnailTransitionCoordinator.reverseOpening(
      this.getUIContext(), galleryId, context?.captureComponentId ?? '', context?.contentAspectRatio ?? 0, 1,
      (animated: boolean): void => this.finishReaderDestinationClose(animated),
    )) return
    if (targetReady && context !== null && image !== null && context.unit.scope === 'nh' &&
      context.unit.work === galleryId && context.contentAspectRatio > 0 &&
      ReaderThumbnailTransitionCoordinator.close(
        this.getUIContext(), galleryId, context.part.sourceIndex, image, true,
        context.captureComponentId, context.contentAspectRatio, 1,
        (animated: boolean): void => this.finishReaderDestinationClose(animated),
      )) return
    this.finishReaderDestinationClose(true)
  }

  private finishReaderDestinationClose(animated: boolean): void {
    if (this.readerDestinationCloseDispatched) {
      return
    }
    this.readerDestinationClosing = true
    this.readerDestinationCloseDispatched = true
    this.clearRecordedReaderPresentation()
    this.readerOverlay.close(animated)
  }

  private closeReaderDestination(animated: boolean = true): void {
    if (this.readerDestinationCloseDispatched) {
      return
    }
    this.readerDestinationClosing = true
    this.clearRecordedReaderPresentation()
    this.restoreAppStatusBar().then((): void => {
      this.finishReaderDestinationClose(animated)
    })
  }


  /**
   * NextE keeps the root destinations few, stable, and visually legible.  NextN
   * has only the genuinely available roots today. Favorites has a real
   * account-bound read path; Downloads remains absent until its queue exists.
   */
  private rootTitle(): string {
    const logicalTab: number = this.logicalTabForPhysical(this.activeTab)
    if (logicalTab === 1) {
      return AppStrings.get('tab_favorites')
    }
    if (logicalTab === 2) {
      return AppStrings.get('tab_downloads')
    }
    if (logicalTab === 3) {
      return AppStrings.get('tab_me')
    }
    return AppStrings.get('tab_browse')
  }

  /** Cached once: recreating HDS ComponentContent remounts a selector mid-swipe. */
  private homeSourceBottomBuilder(): Record<string, Object> {
    if (this.homeSourceBarContent === null) {
      this.homeSourceBarContent = new ComponentContent<Object>(
        this.getUIContext(),
        wrapBuilder<[Object]>(HomeSourceBarCCBuilder),
        new Object(),
      )
    }
    return {
      'builderComponent': this.homeSourceBarContent,
      'height': HOME_SOURCE_SELECTOR_HEIGHT,
      'showType': BottomBuilderShowType.DIRECTLY_SHOW,
    }
  }

  /**
   * Cached once like the Browse source selector: HDS may reissue title options
   * while scrolling, and recreating the content would reset its geometry just
   * as a History ListItemGroup is crossing the fixed title surface.
   */
  private historyPinnedDayBottomBuilder(): Record<string, Object> {
    if (this.historyPinnedDayHeaderContent === null) {
      this.historyPinnedDayHeaderContent = new ComponentContent<HistoryPinnedDayHeaderState>(
        this.getUIContext(),
        wrapBuilder<[HistoryPinnedDayHeaderState]>(HistoryPinnedDayHeaderCCBuilder),
        this.historyPinnedDayHeader,
      )
    }
    return {
      'builderComponent': this.historyPinnedDayHeaderContent,
      'height': HISTORY_PINNED_DAY_HEADER_HEIGHT,
      'showType': BottomBuilderShowType.DIRECTLY_SHOW,
    }
  }

  /** Destination title for the History page moved out of the root tab bar. */
  private historyDestinationTitleBar(): Record<string, Object> {
    const title: Record<string, Object> = { 'mainTitle': AppStrings.get('tab_history') }
    const clearAction: Record<string, Object> = {
      'label': AppStrings.get('action_clear'),
      'icon': $r('sys.symbol.trash'),
      'isEnabled': true,
      'action': (): void => {
        this.historyClearVersion += 1
      },
    }
    const clearMenuItem: Record<string, Object> = { 'content': clearAction }
    const historyMenu: Record<string, Object> = { 'value': [clearMenuItem], 'maxCount': 1 }
    return nextNHdsTitleBar({
      'title': title,
      'menu': historyMenu,
      'bottomBuilder': this.historyPinnedDayBottomBuilder(),
    })
  }

  /** Remote Favorites draft hosted by HDS; request ownership stays in the retained page. */
  private favoritesSearchBottomBuilder(): Record<string, Object> {
    if (this.favoritesTitleSearchContent === null) {
      this.favoritesTitleSearchContent = new ComponentContent<FavoritesActionState>(
        this.getUIContext(),
        wrapBuilder<[FavoritesActionState]>(FavoritesTitleSearchFieldCCBuilder),
        this.favoritesActions,
      )
    }
    return {
      'builderComponent': this.favoritesTitleSearchContent,
      'height': FAVORITES_TITLE_SEARCH_HEIGHT,
      'showType': BottomBuilderShowType.DIRECTLY_SHOW,
    }
  }

  /** NextE-shaped title owner for local Download search plus lifecycle mirror. */
  private downloadTitleBottomBuilder(): Record<string, Object> {
    if (this.downloadTitleBarContent === null) {
      this.downloadTitleBarContent = new ComponentContent<Object>(
        this.getUIContext(),
        wrapBuilder<[Object]>(DownloadTitleBarCCBuilder),
        new Object(),
      )
    }
    return {
      'builderComponent': this.downloadTitleBarContent,
      'height': (this.downloadQueueActions.searchActive ? DOWNLOAD_TITLE_SEARCH_HEIGHT : 0) +
        (this.downloadPinnedGroupHeader.visible ? DOWNLOAD_PINNED_GROUP_HEADER_HEIGHT : 0),
      'showType': BottomBuilderShowType.DIRECTLY_SHOW,
    }
  }

  private rootTabScroller(index: number): Scroller {
    const logicalTab: number = this.logicalTabForPhysical(index)
    return logicalTab === 0 ? this.homeActiveScroller : this.rootTabScrollers[logicalTab]
  }

  private logicalTabForPhysical(index: number): number {
    if (!this.safeMode.restricted()) {
      return index
    }
    if (index === 1) {
      return 2
    }
    if (index === 2) {
      return 3
    }
    return 0
  }

  private physicalTabForLogical(index: number): number {
    if (!this.safeMode.restricted()) {
      return index
    }
    if (index === 2) {
      return 1
    }
    if (index === 3) {
      return 2
    }
    return 0
  }

  private rootTabCount(): number {
    return this.safeMode.restricted() ? 3 : 4
  }

  private rootMaterialEffect(): Record<string, Object> {
    const effect = ImmersiveMaterialSettings.effect(this.immersiveMaterial.level)
    return {
      'materialType': effect.materialType,
      'materialLevel': effect.materialLevel,
    }
  }

  /** The HDS title, floating-tab animation, and Browse re-tap follow the settled retained source. */
  private onHomeSourceScrollerReady(scroller: Scroller): void {
    const oldScroller: Scroller = this.homeActiveScroller
    if (oldScroller === scroller) {
      if (this.homeTab.autoHide) {
        this.tabsController.bindScroller(0, scroller)
      }
      return
    }
    this.tabsController.unbindScroller(oldScroller)
    this.homeActiveScroller = scroller
    if (this.activeTab === 0) {
      this.titleScroller = scroller
    }
    if (this.homeTab.autoHide) {
      this.tabsController.bindScroller(0, scroller)
      this.restoreHomeTabIfHidden()
    }
  }

  private applyHomeTabAutoHide(): void {
    this.tabsController.unbindScroller(this.homeActiveScroller)
    for (let index = 1; index < this.rootTabScrollers.length; index += 1) {
      this.tabsController.unbindScroller(this.rootTabScrollers[index])
    }
    for (let index = 0; index < this.rootTabCount(); index += 1) {
      const scroller: Scroller = this.rootTabScroller(index)
      if (this.homeTab.autoHide) {
        this.tabsController.bindScroller(index, scroller)
      }
    }
    this.restoreHomeTabIfHidden()
  }

  private restoreHomeTabIfHidden(): void {
    if (this.homeTabVisibleByScroll) {
      return
    }
    this.homeTabVisibleByScroll = true
    this.tabsController.applyShowAnimation(HdsAnimationMode.SCROLL_ANIMATION)
  }

  private clearHomeTabAnimationGuardTimer(): void {
    if (this.homeTabAnimationGuardTimerId === -1) {
      return
    }
    clearTimeout(this.homeTabAnimationGuardTimerId)
    this.homeTabAnimationGuardTimerId = -1
  }

  private startHomeTabAnimationGuardTimer(): void {
    this.clearHomeTabAnimationGuardTimer()
    this.homeTabAnimationGuardTimerId = setTimeout((): void => {
      this.homeTabAnimationGuardTimerId = -1
    }, this.HOME_TAB_ANIMATION_GUARD_MS)
  }

  private applyHomeTabScrollAnimation(visible: boolean): void {
    if (
      !this.homeTab.autoHide ||
      this.homeTabAnimationGuardTimerId !== -1 ||
      this.homeTabVisibleByScroll === visible
    ) {
      return
    }
    this.homeTabVisibleByScroll = visible
    if (visible) {
      this.tabsController.applyShowAnimation(HdsAnimationMode.SCROLL_ANIMATION)
    } else {
      this.tabsController.applyHideAnimation(HdsAnimationMode.SCROLL_ANIMATION)
    }
    this.startHomeTabAnimationGuardTimer()
  }

  private onHomeTabDidScroll(index: number, offset: number, state: ScrollState): void {
    const offsetIndex: number = this.logicalTabForPhysical(index)
    if (index !== this.activeTab || !this.homeTab.autoHide) {
      this.homeTabLastScrollOffsets[offsetIndex] = offset
      return
    }
    if (offset <= this.HOME_TAB_SCROLL_DELTA_PX) {
      this.homeTabLastScrollOffsets[offsetIndex] = offset
      this.restoreHomeTabIfHidden()
      return
    }
    if (state === ScrollState.Idle) {
      this.homeTabLastScrollOffsets[offsetIndex] = offset
      return
    }
    const lastOffset: number = this.homeTabLastScrollOffsets[offsetIndex]
    this.homeTabLastScrollOffsets[offsetIndex] = offset
    const delta: number = offset - lastOffset
    if (delta < -this.HOME_TAB_SCROLL_DELTA_PX) {
      this.applyHomeTabScrollAnimation(true)
      return
    }
    if (delta > this.HOME_TAB_SCROLL_DELTA_PX) {
      this.applyHomeTabScrollAnimation(false)
    }
  }

  /**
   * HDS keeps the last bound title-bar menu if a destination omits `menu`.
   * Use the same explicit empty-menu shape as NextE and the Settings root
   * whenever a root surface has no permitted trailing action.
   */
  private emptyHdsMenu(): Record<string, Object> {
    const emptyMenuItems: Record<string, Object>[] = []
    return { 'value': emptyMenuItems, 'maxCount': 0 }
  }

  private activeHomeSubtabKind(): NhHomeSubtabKind {
    const profile: NhHomeSubtabProfile | null = this.homeSubtabs.find(this.homeSubtabs.selectedUuid)
    return profile === null ? NhHomeSubtabKind.LATEST : profile.kind
  }

  private rootTitleBar(): Record<string, Object> {
    const title: Record<string, Object> = { 'mainTitle': this.rootTitle() }
    const content: Record<string, Object> = { 'title': title }
    const logicalTab: number = this.logicalTabForPhysical(this.activeTab)
    if (logicalTab === 0 && this.safeMode.restricted()) {
      content['bottomBuilder'] = this.homeSourceBottomBuilder()
      content['menu'] = this.emptyHdsMenu()
    } else if (logicalTab === 0) {
      content['bottomBuilder'] = this.homeSourceBottomBuilder()
      const searchAction: Record<string, Object> = {
        'label': AppStrings.get('action_search'),
        'icon': $r('sys.symbol.magnifyingglass'),
        'isEnabled': true,
        'action': (): void => {
          this.pushSearch()
        },
      }
      const searchMenuItem: Record<string, Object> = { 'content': searchAction }
      const randomGalleryAction: Record<string, Object> = {
        'label': AppStrings.get('action_random_gallery'),
        'icon': $r('sys.symbol.shuffle'),
        'isEnabled': !this.randomGalleryBusy,
        'action': (): void => {
          this.requestRandomGallery()
        },
      }
      const randomGalleryMenuItem: Record<string, Object> = { 'content': randomGalleryAction }
      const browseOptionsAction: Record<string, Object> = {
        'label': AppStrings.get('action_browse_options'),
        'icon': $r('sys.symbol.slider_horizontal_2'),
        'isEnabled': true,
        'action': (): void => {
          HomeSourceBridge.requestBrowseOptions()
        },
      }
      const browseOptionsMenuItem: Record<string, Object> = { 'content': browseOptionsAction }
      const layoutAction: Record<string, Object> = {
        'label': AppStrings.get('browse_presentation'),
        'icon': $r('sys.symbol.square_grid_2x2'),
        'isEnabled': true,
        'action': (): void => {
          HomeSourceBridge.requestLayoutMenu()
        },
      }
      const layoutMenuItem: Record<string, Object> = { 'content': layoutAction }
      const jumpAction: Record<string, Object> = {
        'label': AppStrings.get('action_jump_page'),
        'icon': $r('sys.symbol.chevron_right_circle'),
        'isEnabled': true,
        'action': (): void => {
          HomeSourceBridge.requestJumpDialog()
        },
      }
      const jumpMenuItem: Record<string, Object> = { 'content': jumpAction }
      const editSubtabAction: Record<string, Object> = {
        'label': AppStrings.get('action_edit_home_subtab'),
        'icon': $r('sys.symbol.pencil_line'),
        'isEnabled': true,
        'action': (): void => {
          HomeSourceBridge.requestEditSubtab(this.homeSubtabs.selectedUuid)
        },
      }
      const editSubtabMenuItem: Record<string, Object> = { 'content': editSubtabAction }
      // Popular is already a retained Browse source. Keep its old route only
      // for compatibility, but never present a duplicate title-bar entry.
      // Query controls belong only to Latest; the shared layout switcher is
      // intentionally available from either source.
      const kind: NhHomeSubtabKind = this.activeHomeSubtabKind()
      const browseMenuItems: Record<string, Object>[] = kind === NhHomeSubtabKind.LATEST
        ? [searchMenuItem, browseOptionsMenuItem, layoutMenuItem, jumpMenuItem, randomGalleryMenuItem]
        : kind === NhHomeSubtabKind.SEARCH
          ? [searchMenuItem, editSubtabMenuItem, layoutMenuItem, jumpMenuItem, randomGalleryMenuItem]
          : [searchMenuItem, layoutMenuItem, randomGalleryMenuItem]
      const searchMenu: Record<string, Object> = { 'value': browseMenuItems, 'maxCount': 3 }
      content['menu'] = searchMenu
    } else if (logicalTab === 1) {
      if (this.favoritesActions.actionsAvailable) {
        if (this.favoritesActions.searchActive) {
          content['bottomBuilder'] = this.favoritesSearchBottomBuilder()
        }
        const searchAction: Record<string, Object> = {
          'label': this.favoritesActions.searchActive
            ? AppStrings.get('favorites_search_close')
            : AppStrings.get('action_search'),
          'icon': this.favoritesActions.searchActive
            ? $r('sys.symbol.xmark')
            : $r('sys.symbol.magnifyingglass'),
          'isEnabled': this.favoritesActions.actionsAvailable,
          'action': (): void => {
            FavoritesActionBridge.requestToggleSearch()
          },
        }
        const layoutAction: Record<string, Object> = {
          'label': AppStrings.get('browse_presentation'),
          'icon': $r('sys.symbol.square_grid_2x2'),
          'isEnabled': this.favoritesActions.actionsAvailable,
          'action': (): void => {
            FavoritesActionBridge.requestLayoutMenu()
          },
        }
        const searchMenuItem: Record<string, Object> = { 'content': searchAction }
        const layoutMenuItem: Record<string, Object> = { 'content': layoutAction }
        const jumpAction: Record<string, Object> = {
          'label': AppStrings.get('action_jump_page'),
          'icon': $r('sys.symbol.chevron_right_circle'),
          'isEnabled': this.favoritesActions.actionsAvailable,
          'action': (): void => {
            FavoritesActionBridge.requestJumpDialog()
          },
        }
        const jumpMenuItem: Record<string, Object> = { 'content': jumpAction }
        const favoritesMenuItems: Record<string, Object>[] = [searchMenuItem, layoutMenuItem, jumpMenuItem]
        const favoritesMenu: Record<string, Object> = { 'value': favoritesMenuItems, 'maxCount': 3 }
        content['menu'] = favoritesMenu
      } else {
        content['menu'] = this.emptyHdsMenu()
      }
    } else if (logicalTab === 2) {
      // Root HDS owns only command intent. DownloadQueuePage owns all local
      // query, ordering, and menu state through the narrow action bridge.
      // Never leave HDS holding a cached zero-height Download builder. During
      // a Favorites -> Downloads transition that host can remain visually
      // collapsed even after the nested Search subtree becomes active.
      if (this.downloadQueueActions.searchActive || this.downloadPinnedGroupHeader.visible) {
        content['bottomBuilder'] = this.downloadTitleBottomBuilder()
      }
      const searchAction: Record<string, Object> = {
        'label': this.downloadQueueActions.searchActive
          ? AppStrings.get('download_search_close')
          : AppStrings.get('action_search'),
        'icon': this.downloadQueueActions.searchActive
          ? $r('sys.symbol.xmark')
          : $r('sys.symbol.magnifyingglass'),
        'isEnabled': true,
        'action': (): void => {
          DownloadQueueActionBridge.requestToggleSearch()
        },
      }
      const sortAction: Record<string, Object> = {
        'label': AppStrings.get('download_sort'),
        'icon': $r('sys.symbol.sort'),
        'isEnabled': true,
        'action': (): void => {
          DownloadQueueActionBridge.requestOpenSortMenu()
        },
      }
      const pauseVisibleAction: Record<string, Object> = {
        'label': AppStrings.get('download_action_pause_all'),
        'icon': $r('sys.symbol.pause'),
        'isEnabled': this.downloadQueueActions.pausableVisibleCount > 0,
        'action': (): void => {
          DownloadQueueActionBridge.requestPauseVisible()
        },
      }
      const resumeVisibleAction: Record<string, Object> = {
        'label': AppStrings.get('download_action_resume_all'),
        'icon': $r('sys.symbol.play_fill'),
        'isEnabled': this.downloadQueueActions.resumableVisibleCount > 0,
        'action': (): void => {
          DownloadQueueActionBridge.requestResumeVisible()
        },
      }
      const searchMenuItem: Record<string, Object> = { 'content': searchAction }
      const sortMenuItem: Record<string, Object> = { 'content': sortAction }
      const pauseVisibleMenuItem: Record<string, Object> = { 'content': pauseVisibleAction }
      const resumeVisibleMenuItem: Record<string, Object> = { 'content': resumeVisibleAction }
      const downloadMenuItems: Record<string, Object>[] = [searchMenuItem, sortMenuItem,
        this.downloadSelectionItem(AppStrings.get('download_select'), $r('sys.symbol.checkmark_square'),
          DownloadQueueAction.SELECT, this.downloadQueueActions.visibleCount > 0)]
      if (this.downloadQueueActions.resumableVisibleCount > 0) {
        downloadMenuItems.push(resumeVisibleMenuItem)
      }
      if (this.downloadQueueActions.pausableVisibleCount > 0) {
        downloadMenuItems.push(pauseVisibleMenuItem)
      }
      const downloadMenu: Record<string, Object> = {
        'value': downloadMenuItems,
        'maxCount': downloadMenuItems.length,
      }
      content['menu'] = downloadMenu
      if (this.downloadQueueActions.selectionMode) {
        title['mainTitle'] = this.downloadQueueActions.batchProgress.length > 0 ? this.downloadQueueActions.batchProgress :
          AppStrings.get('download_selected_count').replace('%s', `${this.downloadQueueActions.selectedCount}`)
        const cancel: Record<string, Object> = { 'label': AppStrings.get('common_cancel'), 'icon': $r('sys.symbol.xmark'),
          'action': (): void => { DownloadQueueActionBridge.request(DownloadQueueAction.CANCEL_SELECTION) } }
        content['backIcon'] = cancel
        content['menu'] = this.downloadSelectionMenu()
      }
    }
    if (logicalTab === 3) {
      content['menu'] = this.emptyHdsMenu()
    }
    return nextNHdsTitleBar(content)
  }

  private downloadSelectionItem(label: string, icon: Resource, command: string, enabled: boolean): Record<string, Object> {
    const content: Record<string, Object> = { 'label': label, 'icon': icon,
      'isEnabled': enabled && !this.downloadQueueActions.batchBusy,
      'action': (): void => { DownloadQueueActionBridge.request(command) } }
    return { 'content': content }
  }

  private downloadSelectionMenu(): Record<string, Object> {
    const items: Record<string, Object>[] = [
      this.downloadSelectionItem(AppStrings.get(this.downloadQueueActions.allSelected ? 'download_deselect_all' : 'download_select_all'),
        $r('sys.symbol.checkmark_square'), DownloadQueueAction.SELECT_ALL, this.downloadQueueActions.visibleCount > 0),
      this.downloadSelectionItem(AppStrings.get('download_pause_selected').replace('%s', `${this.downloadQueueActions.selectedPausable}`),
        $r('sys.symbol.pause'), DownloadQueueAction.PAUSE_SELECTED, this.downloadQueueActions.selectedPausable > 0),
      this.downloadSelectionItem(AppStrings.get('download_resume_selected').replace('%s', `${this.downloadQueueActions.selectedResumable}`),
        $r('sys.symbol.play_fill'), DownloadQueueAction.RESUME_SELECTED, this.downloadQueueActions.selectedResumable > 0),
      this.downloadSelectionItem(AppStrings.get('download_export_selected'), $r('sys.symbol.arrow_up_circle'),
        DownloadQueueAction.EXPORT_SELECTED, this.downloadQueueActions.selectedExportable > 0),
      this.downloadSelectionItem(AppStrings.get('download_delete_task'), $r('sys.symbol.trash'),
        DownloadQueueAction.DELETE_SELECTED, this.downloadQueueActions.selectedCount > 0),
    ]
    return { 'value': items, 'maxCount': 3 }
  }

  onBackPress(): boolean {
    if (this.cancelPendingReaderPresentation()) return true
    // Both backends own a real HDS destination, and that destination's own
    // onBackPressed already forwards to the same controller. This shell guard
    // is the same owner, not a second one: it keeps a Back delivered to the
    // shell (rather than consumed by the nested overlay navigation) from
    // closing the route under a live Reader.
    if (this.readerOverlay.visible && this.readerOverlay.activeReader !== null) {
      if (this.readerBackRequest !== null) return this.readerBackRequest()
      this.closeReaderDestination(true)
      return true
    }
    if (this.logicalTabForPhysical(this.activeTab) === 2 && this.stack.getAllPathName().length === 0 &&
      this.downloadQueueActions.selectionMode) {
      DownloadQueueActionBridge.request(DownloadQueueAction.CANCEL_SELECTION)
      return true
    }
    // Back on a home root (empty route stack): first press shows a toast, a second within
    // 1s passes through so the system exits the app (port of NextE back-guard / eros_fe
    // doubleClickBack). Guarded by settings; deeper routes own their own back handling.
    if (this.backGuard.enabled && this.stack.getAllPathName().length === 0) {
      const now: number = Date.now()
      if (now - this.lastBackPressAt < this.BACK_GUARD_BLOCK_WINDOW_MS) {
        this.lastBackPressAt = 0
        return false
      }
      this.lastBackPressAt = now
      this.getUIContext().getPromptAction()
        .openToast({ message: AppStrings.get('navigation_back_guard_toast') })
        .catch((_toastError: Error) => {})
      return true
    }
    return false
  }

  private thumbnailsTitleBar(route: ThumbnailRouteParams): Record<string, Object> {
    const title: Record<string, Object> = { 'mainTitle': AppStrings.get('title_pages') }
    const firstPageAction: Record<string, Object> = {
      'label': AppStrings.get('thumbnails_first_page'),
      'icon': $r('sys.symbol.arrow_up_circle'),
      'isEnabled': route.pages.length > 0,
      'action': (): void => {
        route.chrome.firstPageRequestVersion += 1
      },
    }
    const jumpPageAction: Record<string, Object> = {
      'label': AppStrings.get('thumbnails_jump_page'),
      'icon': $r('sys.symbol.arrow_right'),
      'isEnabled': route.pages.length > 0,
      'action': (): void => {
        route.chrome.jumpPageRequestVersion += 1
      },
    }
    const menuItems: Record<string, Object>[] = [
      { 'content': firstPageAction },
      { 'content': jumpPageAction },
    ]
    const menu: Record<string, Object> = { 'value': menuItems, 'maxCount': 2 }
    return nextNHdsTitleBar({ 'title': title, 'menu': menu })
  }

  private galleryTitleBar(route: GalleryRouteParams): Record<string, Object> {
    // The version is advanced by the page only when the header/title handoff
    // changes, so HDS can re-evaluate this route-local title without a
    // page-local duplicate toolbar.
    const revealedTitle: string = this.galleryChromeVersion >= 0 && route.chrome.showTitle
      ? route.chrome.title
      : ''
    const title: Record<string, Object> = { 'mainTitle': revealedTitle }
    const externalOpenAction: Record<string, Object> = {
      'label': AppStrings.get('action_open_externally'),
      'icon': $r('sys.symbol.link'),
      'isEnabled': true,
      'action': (): void => {
        route.chrome.externalOpenRequestVersion += 1
      },
    }
    const internalWebAction: Record<string, Object> = {
      'label': AppStrings.get('action_open_internal_web'),
      'icon': $r('sys.symbol.house_fill'),
      'isEnabled': true,
      'action': (): void => {
        this.pushGalleryWeb(route)
      },
    }
    const shareAction: Record<string, Object> = {
      'label': AppStrings.get('action_share'),
      'icon': $r('sys.symbol.share'),
      'isEnabled': true,
      'action': (): void => {
        route.chrome.shareRequestVersion += 1
      },
    }
    const commentsAction: Record<string, Object> = {
      'label': AppStrings.get('gallery_action_comments'),
      'icon': $r('sys.symbol.topic_message'),
      'isEnabled': route.galleryId > 0,
      'action': (): void => {
        route.chrome.commentsRequestVersion += 1
      },
    }
    const copyLinkAction: Record<string, Object> = {
      'label': AppStrings.get('detail_copy_link'),
      'icon': $r('sys.symbol.doc_text_on_doc_text'),
      'isEnabled': route.galleryId > 0,
      'action': (): void => {
        route.chrome.copyLinkRequestVersion += 1
      },
    }
    const reloadAction: Record<string, Object> = {
      'label': AppStrings.get('action_reload'),
      'icon': $r('sys.symbol.arrow_clockwise'),
      'isEnabled': !route.chrome.refreshInFlight,
      'action': (): void => {
        route.chrome.reloadVersion += 1
      },
    }
    const wideThumbnailFirstPageAction: Record<string, Object> = {
      'label': AppStrings.get('thumbnails_first_page'),
      'icon': $r('sys.symbol.arrow_up_circle'),
      'isEnabled': route.chrome.wideThumbnailActionsAvailable,
      'action': (): void => {
        if (route.chrome.wideThumbnailActionsAvailable) {
          route.chrome.wideThumbnailFirstPageRequestVersion += 1
        }
      },
    }
    const wideThumbnailJumpPageAction: Record<string, Object> = {
      'label': AppStrings.get('thumbnails_jump_page'),
      'icon': $r('sys.symbol.arrow_right'),
      'isEnabled': route.chrome.wideThumbnailActionsAvailable,
      'action': (): void => {
        if (route.chrome.wideThumbnailActionsAvailable) {
          route.chrome.wideThumbnailJumpPageRequestVersion += 1
        }
      },
    }
    const externalOpenMenuItem: Record<string, Object> = { 'content': externalOpenAction }
    const internalWebMenuItem: Record<string, Object> = { 'content': internalWebAction }
    const shareMenuItem: Record<string, Object> = { 'content': shareAction }
    const commentsMenuItem: Record<string, Object> = { 'content': commentsAction }
    const reloadMenuItem: Record<string, Object> = { 'content': reloadAction }
    const copyLinkMenuItem: Record<string, Object> = { 'content': copyLinkAction }
    const menuItems: Record<string, Object>[] = [
      shareMenuItem,
      commentsMenuItem,
      reloadMenuItem,
      copyLinkMenuItem,
      externalOpenMenuItem,
      internalWebMenuItem,
    ]
    if (route.chrome.wideThumbnailActionsAvailable) {
      // Wide thumbnail commands remain contextual overflow actions.
      menuItems.push(
        { 'content': wideThumbnailFirstPageAction },
        { 'content': wideThumbnailJumpPageAction },
      )
    }
    const menu: Record<string, Object> = {
      // Favorite is adjacent to Read; Share and Comments remain title actions.
      'value': menuItems,
      'maxCount': 3,
    }
    return nextNHdsTitleBar({ 'title': title, 'menu': menu })
  }

  @Builder
  private tabBar(label: string, index: number, iconIndex: number) {
    MainTabIcon({
      title: label,
      idx: index,
      iconIdx: iconIndex,
      currentIndex: this.activeTab,
      onSelectedClick: (selectedIndex: number): void => {
        this.triggerRootRefresh(selectedIndex)
      },
    })
  }

  /** Matches NextE: a re-tap is routed to the currently registered root list. */
  private triggerRootRefresh(index: number): void {
    if (index < 0 || index >= this.rootTabCount()) {
      return
    }
    RootRefreshRegistry.trigger(this.rootTabScroller(index))
  }

  private galleryParams(param: Object): GalleryRouteParams {
    if (param instanceof GalleryRouteParams && param.galleryId > 0) {
      return param
    }
    return new GalleryRouteParams()
  }

  private galleryWebParams(param: Object): GalleryWebRouteParams {
    if (param instanceof GalleryWebRouteParams) {
      return param
    }
    return new GalleryWebRouteParams()
  }

  private searchParams(param: Object): SearchRouteParams {
    if (param instanceof SearchRouteParams) {
      return param
    }
    return new SearchRouteParams()
  }

  private homeSubtabEditParams(param: Object): HomeSubtabEditParams {
    if (param instanceof HomeSubtabEditParams) {
      return param
    }
    return new HomeSubtabEditParams()
  }

  private readerParams(param: Object): ReaderRouteParams {
    if (param instanceof ReaderRouteParams && param.galleryId > 0) {
      return param
    }
    return new ReaderRouteParams()
  }

  private textTranslationPromptProfileDetailParams(param: Object): TextTranslationPromptProfileDetailRouteParams {
    if (param instanceof TextTranslationPromptProfileDetailRouteParams) {
      return new TextTranslationPromptProfileDetailRouteParams(param.promptProfileId)
    }
    return new TextTranslationPromptProfileDetailRouteParams()
  }

  private thumbnailParams(param: Object): ThumbnailRouteParams {
    if (param instanceof ThumbnailRouteParams && param.galleryId > 0) {
      return param
    }
    return new ThumbnailRouteParams()
  }

  private browseDensityParams(param: Object): BrowseDensityRouteParams {
    if (param instanceof BrowseDensityRouteParams) {
      return param
    }
    return new BrowseDensityRouteParams()
  }

  private browserSessionParams(param: Object): BrowserSessionRouteParams {
    if (param instanceof BrowserSessionRouteParams) {
      return param
    }
    return new BrowserSessionRouteParams()
  }

  @Builder
  private searchDestination(param: Object) {
    SearchPage({
      initialQuery: this.searchParams(param).initialQuery,
      chrome: this.searchParams(param).chrome,
      scroller: this.searchScroller,
      hideBackButton: this.rootDestinationBackButtonHidden(ROUTE_SEARCH),
      onOpenGallery: (galleryId: number, seed?: NhGallerySummary): void => {
        this.pushGallery(galleryId, seed)
      },
      onCreateSubtab: (params: HomeSubtabEditParams): void => {
        this.pushHomeSubtabEdit(params)
      },
    })
  }

  @Builder
  private homeSubtabManagerDestination() {
    HomeSubtabManagerPage({
      scroller: this.homeSubtabManagerScroller,
      hideBackButton: this.rootDestinationBackButtonHidden(ROUTE_HOME_SUBTAB_MANAGER),
      onCreate: (): void => {
        this.pushHomeSubtabEdit(new HomeSubtabEditParams())
      },
      onEdit: (uuid: string): void => {
        this.pushHomeSubtabEdit(new HomeSubtabEditParams(uuid))
      },
    })
  }

  @Builder
  private homeSubtabEditDestination(param: Object) {
    HomeSubtabEditPage({
      edit: this.homeSubtabEditParams(param),
      scroller: this.homeSubtabEditScroller,
      hideBackButton: this.rootDestinationBackButtonHidden(ROUTE_HOME_SUBTAB_EDIT),
      onDone: (): void => {
        this.stack.pop()
      },
    })
  }

  @Builder
  private popularDestination() {
    HdsNavDestination() {
      PopularPage({
        scroller: this.popularScroller,
        onOpenGallery: (galleryId: number, seed?: NhGallerySummary): void => {
          this.pushGallery(galleryId, seed)
        },
      })
    }
    .titleBar(nextNHdsTitle(AppStrings.get('title_popular')))
    .hideBackButton(this.rootDestinationBackButtonHidden(ROUTE_POPULAR))
    .bindToScrollable([this.popularScroller])
  }

  @Builder
  private GalleryHeading(flight: GalleryHeadingFlight) {
    if (flight.runs.length > 0) {
      ForEach(flight.runs, (part: GalleryHeadingRun) => {
        this.HeadingText(flight, part)
      })
    } else {
      this.HeadingText(flight, undefined)
    }
  }

  @Builder
  private HeadingText(flight: GalleryHeadingFlight, run: GalleryHeadingRun | undefined) {
    Text(run ? run.value : flight.wrapped || flight.text)
      .fontSize(flight.size)
      .fontWeight(flight.bold ? FontWeight.Medium : FontWeight.Normal)
      .fontColor(flight.onCover ? ThemeTokens.TEXT_ON_BRAND :
        flight.secondary ? $r('sys.color.font_secondary') : $r('sys.color.font_primary'))
      .lineHeight(flight.line || undefined)
      .maxLines(run ? 1 : flight.lines)
      .textOverflow({ overflow: TextOverflow.Ellipsis })
      .width(run || flight.wrapped ? undefined : flight.width)
      .position({ x: flight.x + (run ? (flight.atDetail ? run.tx : run.sx) : 0),
        y: flight.y + (run ? (flight.atDetail ? run.ty : run.sy) : 0) })
      .opacity(run && (flight.atDetail ? run.sourceOnly : run.targetOnly) ? 0 :
        (flight.active && this.galleryDetailTransition.heading.active) ||
        this.galleryDetailTransition.phase === GalleryDetailTransitionPhase.PREPARING ?
        1 : this.galleryDetailTransition.cardOpacity)
      .zIndex(5)
      .accessibilityLevel('no')
      .hitTestBehavior(HitTestMode.None)
  }

  private beginGalleryHeading(returning: boolean): void {
    const heading = this.galleryDetailTransition.heading
    if (!heading.ready || (returning && heading.active)) return
    try {
      UIUtils.applySync((): void => {
        heading.begin(this.getUIContext(), this.galleryDetailTransition.targetCoverComponentId, returning)
      })
    } catch (_error) {
      heading.active = false
    }
  }

  private syncGalleryDetailCoverTarget(): boolean {
    return GalleryDetailTransitionCoordinator.syncDetailCoverTarget(this.getUIContext())
  }

  private coverExpandSurfaceActive(): boolean {
    return this.galleryDetailTransition.eligible &&
      this.galleryDetailTransition.isCoverExpand() &&
      !this.galleryDetailTransition.independentPopSurfaceActive &&
      (this.galleryDetailTransition.phase === GalleryDetailTransitionPhase.OPENING ||
        this.galleryDetailTransition.phase === GalleryDetailTransitionPhase.CLOSING)
  }

  private handleGalleryDetailBackPressed(route: GalleryRouteParams): boolean {
    if (this.cancelSourceEntryPending(route.galleryId)) return true
    // The Reader overlay is a sibling surface above this Gallery destination in
    // the root stack, so a Back delivered to this destination while a shared
    // Reader is live must close the Reader through its registered controller
    // instead of popping the Gallery beneath it. Legacy Reader keeps
    // `activeReader === null`, so this stays inert for that backend.
    if (this.readerOverlay.visible && this.readerOverlay.activeReader !== null) {
      if (this.readerBackRequest !== null) return this.readerBackRequest()
      this.closeReaderDestination(true)
      return true
    }
    // An explicit pop waits for a rendered frame. Another Back during this
    // interval must not allow HDS to pop the underlying destination.
    if (this.preparedGalleryPop === route) return true
    const alreadyActive: boolean = this.galleryDetailTransition.eligible &&
      route.transitionToken === this.galleryDetailTransition.routeToken
    // A Gallery opened in Stack keeps its transition token when Auto later
    // resolves to Split. HDS treats the sole secondary destination as a root,
    // so consume Back explicitly for that migrated route instead of allowing
    // the UIAbility to leave the foreground. A Gallery opened in Split has no
    // token and retains the existing first-secondary behavior.
    if (this.layoutSafeArea.rootNavigationSplit) {
      if (route.transitionToken.length === 0) {
        return false
      }
      GalleryDetailTransitionCoordinator.discardRouteTransition(route.transitionToken)
      this.stack.pop()
      return true
    }
    if (
      route.transitionToken.length === 0 ||
      !GalleryDetailTransitionCoordinator.activateRouteTransition(route.transitionToken) ||
      !this.galleryDetailTransition.eligible ||
      route.transitionToken !== this.galleryDetailTransition.routeToken
    ) {
      return false
    }
    if (alreadyActive && !this.galleryDetailTransition.isCoverExpand()) return false
    this.preparedGalleryPop = route
    const valid = (): boolean => {
      if (this.preparedGalleryPop !== route) return false
      if (this.galleryIsOnTop(route) && !this.readerOverlay.visible &&
        route.transitionToken === this.galleryDetailTransition.routeToken) return true
      this.preparedGalleryPop = null
      return false
    }
    const dispatch = (): void => {
      if (!valid()) return
      this.preparedGalleryPop = null
      this.stack.pop()
    }
    const afterFrame = (run: () => void): void => {
      this.getUIContext().postFrameCallback(new GalleryDetailPreparedPopFrameCallback((): void => {
        if (valid()) run()
      }))
    }
    if (!this.galleryDetailTransition.isCoverExpand()) {
      afterFrame(dispatch)
      return true
    }
    const captureAndDispatch: () => void = (): void => {
      if (!valid()) return
      const coverTargetVisible: boolean = this.syncGalleryDetailCoverTarget()
      let detailSnapshot: image.PixelMap | undefined = undefined
      if (coverTargetVisible) {
        try {
          detailSnapshot = this.getUIContext().getComponentSnapshot()
            .getSync('nextn-root-navigation', { waitUntilRenderFinished: true })
        } catch (error) {
          DiagnosticLogger.info(
            'gallery-detail-transition',
            'detail_pop_snapshot_failed',
            `gallery=${this.galleryDetailTransition.galleryId} error=${error}`,
          )
        }
      }
      this.galleryDetailTransition.prepareCoverPop(coverTargetVisible, detailSnapshot)
      afterFrame(dispatch)
    }
    const prepareAndDispatchPop = (): void => {
      this.beginGalleryHeading(true)
      if (this.galleryDetailTransition.heading.active) {
        // Snapshot only after the live heading has handed its pixels to the root.
        afterFrame(captureAndDispatch)
      } else {
        captureAndDispatch()
      }
    }
    if (!alreadyActive) {
      afterFrame(prepareAndDispatchPop)
      return true
    }
    prepareAndDispatchPop()
    return true
  }

  @Builder
  private galleryDestination(param: Object) {
    HdsNavDestination() {
      Stack() {
        Column() {}
          .width('100%')
          .height('100%')
          .backgroundColor(ThemeTokens.SURFACE)
        if (
          !this.galleryDetailTransition.isCoverExpand() &&
          this.galleryDetailTransition.cardSnapshot !== undefined
        ) {
          Image(this.galleryDetailTransition.cardSnapshot)
            .width('100%')
            .height('100%')
            .objectFit(ImageFit.Fill)
            .syncLoad(true)
            .opacity(this.galleryDetailTransition.cardOpacity)
            .hitTestBehavior(HitTestMode.None)
        }
        GalleryDetailPage({
          bookmarkAccess: !this.safeMode.restricted(),
          onOpenBookmark: (galleryId: number, page: number): void => {
            this.openGalleryBookmark(this.galleryParams(param), galleryId, page)
          },
          galleryId: this.galleryParams(param).galleryId,
          seed: this.galleryParams(param).seed,
          chrome: this.galleryParams(param).chrome,
          scroller: this.galleryParams(param).scroller,
          onOpenGallery: (galleryId: number, seed?: NhGallerySummary): void => {
            this.pushGallery(galleryId, seed)
          },
          onOpenThumbnails: (
            galleryId: number,
            pages: NhGalleryPage[],
            detailSeed: NhGalleryDetail,
          ): void => {
            this.pushThumbnails(galleryId, pages, detailSeed)
          },
          onOpenReader: (galleryId: number, initialPageIndex: number, animated: boolean): void => {
            this.pushReader(galleryId, initialPageIndex, animated)
          },
          onOpenSharedReader: (detailSeed: NhGalleryDetail, source: ReaderTrialEntrySource): boolean => {
            return this.tryOpenProductionThumbnail(detailSeed, source)
          },
          onOpenComments: (
            galleryId: number,
            commentSnapshot: NhComment[],
            commentSnapshotAvailable: boolean,
          ): void => {
            this.pushComments(galleryId, commentSnapshot, commentSnapshotAvailable)
          },
          onOpenDownloads: (): void => {
            this.openDownloads()
          },
          onSearchQuery: (query: string): void => {
            this.pushSearch(query)
          },
          onChromeChanged: (): void => {
            this.galleryChromeVersion += 1
          },
        })
          .opacity(this.galleryDetailTransition.contentOpacity)
      }
      .width('100%')
      .height('100%')
    }
    // Gallery's semantic title lives in its header first, then hands off to
    // HDS after the header scrolls away.
    .titleBar(this.galleryTitleBar(this.galleryParams(param)))
    .hideTitleBar(
      this.galleryDetailTransition.eligible && !this.galleryDetailTransition.chromeVisible,
      false,
    )
    .hideBackButton(
      this.rootDestinationBackButtonHidden(ROUTE_GALLERY) &&
        this.galleryParams(param).transitionToken.length === 0,
    )
    .onBackPressed((): boolean => this.handleGalleryDetailBackPressed(this.galleryParams(param)))
    .backgroundColor(this.galleryDetailTransition.eligible ? Color.Transparent : ThemeTokens.SURFACE)
    .scale({
      x: this.galleryDetailTransition.isCoverExpand() ? 1 : this.galleryDetailTransition.scaleX,
      y: this.galleryDetailTransition.isCoverExpand() ? 1 : this.galleryDetailTransition.scaleY,
      centerX: '50%',
      centerY: '50%',
    })
    .translate({
      x: this.galleryDetailTransition.isCoverExpand() ? 0 : this.galleryDetailTransition.translateX,
      y: this.galleryDetailTransition.isCoverExpand() ? 0 : this.galleryDetailTransition.translateY,
    })
    .borderRadius(this.galleryDetailTransition.isCoverExpand() ? 0 : this.galleryDetailTransition.radius)
    .clip(this.galleryDetailTransition.eligible && !this.galleryDetailTransition.isCoverExpand())
    .bindToScrollable([this.galleryParams(param).scroller])
  }

  @Builder
  private galleryWebDestination(param: Object) {
    // The destination's title bar lives inside GalleryWebPage (NextE
    // GalleryWebPage parity): it carries the live page title plus the
    // back/forward/refresh menu, so the shell must not wrap a second bar.
    GalleryWebPage({
      url: this.galleryWebParams(param).url,
      title: this.galleryWebParams(param).title,
      hideBackButton: this.rootDestinationBackButtonHidden(ROUTE_GALLERY_WEB),
    })
  }

  @Builder
  private readerOverlayBackdropDestination() {
    HdsNavDestination() {
      Column() {}
        .id('reader-overlay-backdrop')
        .width('100%')
        .height('100%')
        .backgroundColor(Color.Transparent)
    }
    .hideTitleBar(true)
    .systemBarStyle(this.readerNavigationSystemBarStyle(), this.readerNavigationSystemBarStyle())
    .onBackPressed((): boolean => this.cancelPendingReaderPresentation())
    .backgroundColor(Color.Transparent)
  }

  /**
   * Shared Reader content is independent of the shell's navigation adapter.
   * Both the direct production host and any compatibility destination consume
   * the same route contract and callbacks here.
   */
  @Builder
  private sharedReaderBody(params: ReaderRouteParams) {
    ForEach([params.routeEpoch], (_routeEpoch: number) => {
      NextNReaderLabPage({
        request: new NextNProductionReaderRequest(
          params.galleryId,
          params.initialPageIndex,
          params.routeEpoch,
          params.archive,
        ),
        embedded: true,
        managesTrialWindow: false,
        entryTransition: this.productionReaderEntryMatches(params) ?
          this.productionReaderEntryTransition : null,
        // Root proxy owns the sole source snapshot. Authorize against the live
        // claim directly, without capturing a second image or mounting a flight.
        entryDepartureGuard: this.productionReaderEntryMatches(params) ?
          (entryId: number): boolean => this.productionReaderEntryClaim !== null &&
            this.authorizeProductionReaderEntryDeparture(this.productionReaderEntryClaim, entryId) : null,
        rootOwnedEntryTarget: this.productionReaderEntryMatches(params),
        entryPhase: this.productionReaderEntryMatches(params) ?
          this.productionReaderEntryTransition?.phase ?? 'finished' : 'finished',
        onEntrySettled: (): void => { this.finishProductionReaderEntry() },
        externalRouteActive: this.readerDestinationVisible,
        hostClosing: this.readerDestinationClosing,
        windowPresentation: this.readerSystemBars,
        hostSettingsAvailable: true,
        onSettingsSheetBack: (): boolean => this.popReaderSheetDestination(),
        settingsSheetContent: (scope: ReaderGallerySettings | null): void => {
          this.ReaderSettingsSheet(NextNReaderBackend.SHARED, scope)
        },
        onReaderPresentationChanged: (
          chromeVisible: boolean,
          fullscreen: boolean,
          canvasDark: boolean,
        ): void => {
          this.recordReaderPresentation(params.routeEpoch, chromeVisible, fullscreen, canvasDark)
        },
        onRegisterBackRequest: (request: (() => boolean) | null): void => {
          this.readerBackRequest = request
        },
        onPrepareClose: (context: ReaderCloseContext | null, image: NhGalleryPage | null): Promise<boolean> => {
          return this.prepareReaderDestinationClose(params.galleryId, context, image)
        },
        onPreparedClose: (context: ReaderCloseContext | null, image: NhGalleryPage | null,
          targetReady: boolean): void => {
          this.finishSharedReaderDestinationClose(params, context, image, targetReady)
        },
      })
    }, (routeEpoch: number): string => `shared-reader-${routeEpoch}`)
  }

  private readerRouteShown(params: ReaderRouteParams): void {
    this.readerDestinationVisible = true
    this.readerDestinationClosing = false
    this.readerDestinationCloseDispatched = false
    this.readerDestinationRouteEpoch = params.routeEpoch
    this.readerDestinationShownAtMs = Date.now()
    // A production entry with a captured source first obtains reader-kit's
    // selected part. Its child starts this same root proxy at that real target.
    if (!this.productionReaderEntryMatches(params)) {
      ReaderThumbnailTransitionCoordinator.startOpening(this.getUIContext(), params.galleryId.toString())
    }
    if (this.readerPresentationPending &&
      this.readerPresentationRouteEpoch === this.readerDestinationRouteEpoch) {
      this.applyRecordedReaderPresentation()
      return
    }
    this.clearRecordedReaderPresentation()
  }

  private readerRouteWillHide(): void {
    this.readerRouteTransition.cancel()
    this.readerBackRequest = null
    this.readerDestinationVisible = false
    this.readerDestinationClosing = true
    this.readerDestinationShownAtMs = 0
    this.clearRecordedReaderPresentation()
    this.restoreAppStatusBar()
  }

  private readerRouteDisappeared(params: ReaderRouteParams): void {
    this.readerBackRequest = null
    this.readerDestinationVisible = false
    this.readerDestinationShownAtMs = 0
    this.clearRecordedReaderPresentation()
    if (this.productionReaderEntryGalleryId === params.galleryId &&
      this.productionReaderEntryPageIndex === params.initialPageIndex) {
      this.retireProductionReaderEntry()
    }
    this.readerOverlay.finishClose()
  }

  private readerOrdinaryNavTransition(from: NavContentInfo, to: NavContentInfo,
    operation: NavigationOperation): NavigationAnimatedTransition | undefined {
    if (operation !== NavigationOperation.PUSH || from.name !== ROUTE_READER_OVERLAY_BACKDROP ||
      !to.name?.startsWith('Reader:') || !this.readerRouteTransition.pending()) return undefined
    return this.readerRouteTransition.transition(this.getUIContext(), (_success: boolean): void => {
      this.applyRecordedReaderPresentation()
    })
  }

  @Builder
  private readerDestination(param: Object) {
    HdsNavDestination() {
      if (this.readerParams(param).backend === NextNReaderBackend.SHARED) {
        this.sharedReaderBody(this.readerParams(param))
      } else {
        ReaderPage({
        galleryId: this.readerParams(param).galleryId,
        initialPageIndex: this.readerParams(param).initialPageIndex,
        readerRouteEpoch: this.readerParams(param).routeEpoch,
        onSettingsSheetBack: (): boolean => this.popReaderSheetDestination(),
        settingsSheetContent: (): void => {
          this.ReaderSettingsSheet(NextNReaderBackend.LEGACY)
        },
        onBack: (animated: boolean): void => {
          this.finishReaderDestinationClose(animated)
        },
        onPrepareClose: (): Promise<boolean> => {
          return this.prepareReaderDestinationClose(this.readerParams(param).galleryId)
        },
        onRegisterBackRequest: (request: () => boolean): void => {
          this.readerBackRequest = request
        },
        onReaderPresentationChanged: (chromeVisible: boolean, fullscreen: boolean, canvasDark: boolean): void => {
          this.recordReaderPresentation(
            this.readerParams(param).routeEpoch,
            chromeVisible,
            fullscreen,
            canvasDark,
          )
        },
        })
      }
    }
    .hideTitleBar(true)
    .translate({ x: this.readerRouteTransition.offset() })
    .systemBarStyle(this.readerParams(param).backend === NextNReaderBackend.SHARED
      ? this.readerNavigationSystemBarStyle() : undefined,
      this.readerParams(param).backend === NextNReaderBackend.SHARED
        ? this.readerNavigationSystemBarStyle() : undefined)
    .onBackPressed((): boolean => {
      if (this.readerBackRequest !== null) {
        return this.readerBackRequest()
      }
      this.closeReaderDestination(true)
      return true
    })
    .onShown((): void => {
      this.readerRouteShown(this.readerParams(param))
    })
    .onWillHide((): void => {
      this.readerRouteWillHide()
    })
    .onDisAppear((): void => {
      this.readerRouteDisappeared(this.readerParams(param))
    })
  }

  /** The private Reader overlay injects the shared Settings semantic surface as a modal sheet. */
  private popReaderSheetDestination(): boolean {
    if (this.readerSheetStack.size() === 0) return false
    this.readerSheetStack.pop()
    return true
  }

  @Builder
  private readerSheetDestination(name: string, param: Object) {
    if (name === ROUTE_READER_SUPER_RESOLUTION_MODELS) {
      HdsNavDestination() {
        ReaderSuperResolutionModelsPage({ scroller: this.readerSheetModelScroller, manageFilesOnly: param === true })
      }
      .titleBar(nextNHdsTitle(AppStrings.get('settings_reader_enhancement_models')))
      .bindToScrollable([this.readerSheetModelScroller])
      .backgroundColor(ThemeTokens.SURFACE)
    }
  }

  @Builder
  private ReaderSettingsSheet(backend: NextNReaderBackend, scope: ReaderGallerySettings | null = null) {
    // Keep the settings lists mounted beneath the native destination. The parent
    // sheet alone owns drag/mask dismissal, and the reader owns its outer route.
    HdsNavigation(this.readerSheetStack) {
      SettingsPage({
        surface: SettingsSurface.READER,
        sheetPresentation: true,
        readerSettingsBackend: backend,
        gallerySettings: scope,
        onOpenReaderEnhancementModels: (): void => {
          if (this.readerSheetStack.size() === 0) {
            this.readerSheetStack.pushPathByName(ROUTE_READER_SUPER_RESOLUTION_MODELS, scope !== null)
          }
        },
      })
    }
    .mode(NavigationMode.Stack)
    .hideTitleBar(true)
    .navDestination(this.readerSheetDestination)
    .width('100%')
    .height('100%')
    .onDisAppear((): void => { this.readerSheetStack.clear(false) })
  }

  @Builder
  private thumbnailsDestination(param: Object) {
    HdsNavDestination() {
      GalleryThumbnailsPage({
        galleryId: this.thumbnailParams(param).galleryId,
        pages: this.thumbnailParams(param).pages,
        detailSeed: this.thumbnailParams(param).detailSeed,
        chrome: this.thumbnailParams(param).chrome,
        scroller: this.thumbnailScroller,
        onOpenReader: (galleryId: number, pageIndex: number, animated: boolean): void => {
          this.pushReader(galleryId, pageIndex, animated)
        },
        onOpenSharedReader: (detailSeed: NhGalleryDetail, source: ReaderTrialEntrySource): boolean => {
          return this.tryOpenProductionThumbnail(detailSeed, source)
        },
      })
    }
    .titleBar(this.thumbnailsTitleBar(this.thumbnailParams(param)))
    .hideBackButton(this.rootDestinationBackButtonHidden(ROUTE_THUMBNAILS))
    .onBackPressed((): boolean => this.cancelSourceEntryPending(this.thumbnailParams(param).galleryId))
    .bindToScrollable([this.thumbnailScroller])
  }

  @Builder
  private commentsDestination(param: Object) {
    GalleryCommentsPage({
      galleryId: this.galleryParams(param).galleryId,
      scroller: this.commentsScroller,
      commentSnapshot: this.galleryParams(param).commentSnapshot,
      commentSnapshotAvailable: this.galleryParams(param).commentSnapshotAvailable,
      hideBackButton: this.rootDestinationBackButtonHidden(ROUTE_COMMENTS),
    })
  }

  @Builder
  private browserSessionDestination(param: Object) {
    BrowserSessionPage({
      title: AppStrings.get('settings_account'),
      hideBackButton: this.rootDestinationBackButtonHidden(ROUTE_BROWSER_SESSION),
      autoOpenVisibleLogin: this.browserSessionParams(param).autoOpenVisibleLogin,
      addAccountMode: this.browserSessionParams(param).addAccountMode,
      onLoginFlowFinished: (): void => {
        this.closeBrowserSessionToAccount()
      },
    })
  }

  @Builder
  private accountDestination() {
    HdsNavDestination() {
      AccountPage({
        onOpenApiKeySetup: (): void => {
          this.pushAccountApiKey()
        },
        onOpenNhSettings: (): void => {
          this.pushNhSettings()
        },
      })
    }
    .titleBar(this.accountTitleBar())
    .hideBackButton(this.rootDestinationBackButtonHidden(ROUTE_ACCOUNT))
  }

  @Builder
  private accountApiKeyDestination() {
    HdsNavDestination() {
      AccountApiKeyPage({
        manualBindRequestVersion: this.accountApiKeyManualBindRequestVersion,
        onOpenOfficialSettings: (): void => {
          this.pushApiKeySettings()
        },
      })
    }
    .titleBar(this.accountApiKeyTitleBar())
    .hideBackButton(this.rootDestinationBackButtonHidden(ROUTE_ACCOUNT_API_KEY))
  }

  private accountApiKeyTitleBar(): Record<string, Object> {
    const manualBindAction: Record<string, Object> = {
      'label': AppStrings.get('account_api_key_bind_existing'),
      'icon': $r('sys.symbol.square_and_pencil'),
      'isEnabled': true,
      'action': (): void => {
        this.accountApiKeyManualBindRequestVersion += 1
      },
    }
    const menuItems: Record<string, Object>[] = [{ 'content': manualBindAction }]
    const menu: Record<string, Object> = { 'value': menuItems, 'maxCount': 1 }
    const title: Record<string, Object> = { 'mainTitle': AppStrings.get('account_api_key_title') }
    return nextNHdsTitleBar({ 'title': title, 'menu': menu })
  }

  @Builder
  private accountApiKeyWebDestination() {
    BrowserSessionPage({
      title: AppStrings.get('account_api_key_open_settings'),
      hideBackButton: this.rootDestinationBackButtonHidden(ROUTE_ACCOUNT_API_KEY_WEB),
      apiKeySetupMode: true,
      onLoginFlowFinished: (): void => {
        const paths: string[] = this.stack.getAllPathName()
        if (paths.length > 0 && paths[paths.length - 1] === ROUTE_ACCOUNT_API_KEY_WEB) {
          this.stack.pop()
        }
      },
    })
  }

  /**
   * NextE AccountPage title-bar contract: the top-right person_badge_plus
   * opens the login/session leaf to add another account; the account list
   * itself stays a Radio-marked switcher without an inline add row.
   */
  private accountTitleBar(): Record<string, Object> {
    const addAccountAction: Record<string, Object> = {
      'label': AppStrings.get('settings_add_account'),
      'icon': $r('sys.symbol.person_badge_plus'),
      'isEnabled': true,
      'action': (): void => {
        this.pushBrowserSession(true)
      },
    }
    const menuItems: Record<string, Object>[] = [{ 'content': addAccountAction }]
    const menu: Record<string, Object> = { 'value': menuItems, 'maxCount': 1 }
    const title: Record<string, Object> = { 'mainTitle': AppStrings.get('settings_account') }
    return nextNHdsTitleBar({
      'title': title,
      'menu': menu,
    })
  }

  @Builder
  private contentFiltersDestination() {
    HdsNavDestination() {
      ContentFiltersPage({ scroller: this.contentFiltersScroller })
    }
    .titleBar(nextNHdsTitle(AppStrings.get('title_content_filters')))
    .hideBackButton(this.rootDestinationBackButtonHidden(ROUTE_CONTENT_FILTERS))
    .bindToScrollable([this.contentFiltersScroller])
  }

  @Builder
  private localUserTagsDestination() {
    HdsNavDestination() {
      LocalUserTagsPage({
        scroller: this.localUserTagsScroller,
        addRequestVersion: this.localUserTagsAddRequestVersion,
      })
    }
    .titleBar(this.localUserTagsTitleBar())
    .hideBackButton(this.rootDestinationBackButtonHidden(ROUTE_LOCAL_USER_TAGS))
    .bindToScrollable([this.localUserTagsScroller])
  }

  private localUserTagsTitleBar(): Record<string, Object> {
    const title: Record<string, Object> = { 'mainTitle': AppStrings.get('title_local_user_tags') }
    const addAction: Record<string, Object> = {
      'label': AppStrings.get('local_user_tag_add'),
      'icon': $r('sys.symbol.plus'),
      'isEnabled': true,
      'action': (): void => { this.localUserTagsAddRequestVersion += 1 },
    }
    const addMenuItem: Record<string, Object> = { 'content': addAction }
    const menuItems: Record<string, Object>[] = [addMenuItem]
    const menu: Record<string, Object> = {
      'value': menuItems,
      'maxCount': 1,
    }
    return nextNHdsTitleBar({ 'title': title, 'menu': menu })
  }

  @Builder
  private layoutSettingsDestination() {
    HdsNavDestination() {
      SettingsPage({
        surface: SettingsSurface.LAYOUT,
        scroller: this.layoutSettingsScroller,
        onOpenBrowseDensity: (mode: NhBrowsePresentation): void => {
          this.pushBrowseDensitySettings(mode)
        },
      })
    }
    .titleBar(nextNHdsTitle(AppStrings.get('settings_layout')))
    .hideBackButton(this.rootDestinationBackButtonHidden(ROUTE_LAYOUT_SETTINGS))
    .bindToScrollable([this.layoutSettingsScroller])
  }

  @Builder
  private browseSettingsDestination() {
    HdsNavDestination() {
      SettingsPage({
        surface: SettingsSurface.BROWSE,
        scroller: this.browseSettingsScroller,
      })
    }
    .titleBar(nextNHdsTitle(AppStrings.get('settings_browse')))
    .hideBackButton(this.rootDestinationBackButtonHidden(ROUTE_BROWSE_SETTINGS))
    .bindToScrollable([this.browseSettingsScroller])
  }

  @Builder
  private searchSettingsDestination() {
    HdsNavDestination() {
      SettingsPage({
        surface: SettingsSurface.SEARCH,
        scroller: this.searchSettingsScroller,
      })
    }
    .titleBar(nextNHdsTitle(AppStrings.get('settings_search')))
    .hideBackButton(this.rootDestinationBackButtonHidden(ROUTE_SEARCH_SETTINGS))
    .bindToScrollable([this.searchSettingsScroller])
  }

  @Builder
  private browseDensitySettingsDestination(param: Object) {
    HdsNavDestination() {
      BrowseDensitySettingsPage({
        targetPresentation: this.browseDensityParams(param).mode,
        scroller: this.browseDensitySettingsScroller,
      })
    }
    .titleBar(nextNHdsTitle(AppStrings.get('settings_browse_column_width')))
    .hideBackButton(this.rootDestinationBackButtonHidden(ROUTE_BROWSE_DENSITY_SETTINGS))
    .bindToScrollable([this.browseDensitySettingsScroller])
  }

  @Builder
  private readerSettingsDestination() {
    HdsNavDestination() {
      SettingsPage({
        surface: SettingsSurface.READER,
        scroller: this.readerSettingsScroller,
        presetCount: this.readerPresetCount,
        onOpenPresets: (): void => {
          // A child preserves the Reading branch and its split-pane selection.
          if (SafeModeGate.routeAllowed(ROUTE_READER_PRESETS)) {
            this.stack.pushPathByName(ROUTE_READER_PRESETS, '')
          }
        },
        onOpenReaderEnhancementModels: (): void => {
          this.pushReaderSuperResolutionModels()
        },
      })
    }
    .titleBar(nextNHdsTitle(AppStrings.get('settings_reader')))
    .hideBackButton(this.rootDestinationBackButtonHidden(ROUTE_READER_SETTINGS))
    .bindToScrollable([this.readerSettingsScroller])
    .onShown((): void => {
      const request = ++this.presetLoadRevision
      ReaderLayoutPresets.list(this.context()).then((items): void => {
        if (request === this.presetLoadRevision) this.readerPresetCount = items.length
      }).catch((): void => {
        if (request === this.presetLoadRevision) this.readerPresetCount = -1
      })
    })
  }

  @Builder
  private readerSuperResolutionModelsDestination() {
    HdsNavDestination() {
      ReaderSuperResolutionModelsPage({ scroller: this.readerSuperResolutionModelsScroller })
    }
    .titleBar(nextNHdsTitle(AppStrings.get('settings_reader_enhancement_models')))
    .hideBackButton(this.rootDestinationBackButtonHidden(ROUTE_READER_SUPER_RESOLUTION_MODELS))
    .bindToScrollable([this.readerSuperResolutionModelsScroller])
    .backgroundColor(ThemeTokens.SURFACE)
  }

  @Builder
  private mangaRenderingServiceDestination() {
    HdsNavDestination() {
      MangaRenderingServiceSettingsPage({ scroller: this.mangaRenderingServiceScroller })
    }
    .titleBar(nextNHdsTitle(AppStrings.get('settings_manga_rendering_service')))
    .hideBackButton(this.rootDestinationBackButtonHidden(ROUTE_MANGA_RENDERING_SERVICE))
    .bindToScrollable([this.mangaRenderingServiceScroller])
  }

  @Builder
  private downloadSettingsDestination() {
    HdsNavDestination() {
      SettingsPage({ surface: SettingsSurface.DOWNLOAD, scroller: this.downloadSettingsScroller })
    }
    .titleBar(nextNHdsTitle(AppStrings.get('settings_download')))
    .hideBackButton(this.rootDestinationBackButtonHidden(ROUTE_DOWNLOAD_SETTINGS))
    .bindToScrollable([this.downloadSettingsScroller])
  }

  @Builder
  private cacheSettingsDestination() {
    HdsNavDestination() {
      SettingsPage({
        surface: SettingsSurface.CACHE,
        scroller: this.cacheSettingsScroller,
        onOpenSyncSettings: (): void => {
          this.pushSyncSettings()
        },
      })
    }
    .titleBar(nextNHdsTitle(AppStrings.get('settings_cache')))
    .hideBackButton(this.rootDestinationBackButtonHidden(ROUTE_CACHE_SETTINGS))
    .bindToScrollable([this.cacheSettingsScroller])
  }

  @Builder
  private syncSettingsDestination() {
    HdsNavDestination() {
      SyncSettingsPage({
        scroller: this.syncSettingsScroller,
        onOpenWebDavSyncSettings: (): void => {
          this.pushWebDavSyncSettings()
        },
      })
    }
    .titleBar(nextNHdsTitle(AppStrings.get('settings_sync')))
    .hideBackButton(this.rootDestinationBackButtonHidden(ROUTE_SYNC_SETTINGS))
    .bindToScrollable([this.syncSettingsScroller])
  }

  @Builder
  private webDavSyncSettingsDestination() {
    HdsNavDestination() {
      WebDavSyncSettingsPage({ scroller: this.webDavSyncSettingsScroller })
    }
    .titleBar(nextNHdsTitle(AppStrings.get('sync_webdav')))
    .hideBackButton(this.rootDestinationBackButtonHidden(ROUTE_WEBDAV_SYNC_SETTINGS))
    .bindToScrollable([this.webDavSyncSettingsScroller])
  }

  @Builder
  private advancedSettingsDestination() {
    HdsNavDestination() {
      SettingsPage({
        surface: SettingsSurface.ADVANCED,
        scroller: this.advancedSettingsScroller,
        onOpenCommentTranslation: (): void => {
          this.pushCommentTranslationSettings()
        },
        onOpenComicTranslation: (): void => {
          this.pushComicTranslationSettings()
        },
        onOpenTagTranslation: (): void => {
          this.pushTagTranslationSettings()
        },
        onOpenContentFilters: (): void => {
          this.pushContentFilters()
        },
        onOpenLocalUserTags: (): void => {
          this.pushLocalUserTags()
        },
        onOpenTranslationSource: (): void => {
          this.pushLlmSourceManager()
        },
      })
    }
    .titleBar(nextNHdsTitle(AppStrings.get('settings_advanced')))
    .hideBackButton(this.rootDestinationBackButtonHidden(ROUTE_ADVANCED_SETTINGS))
    .bindToScrollable([this.advancedSettingsScroller])
  }

  @Builder
  private tagTranslationSettingsDestination() {
    HdsNavDestination() {
      TagTranslationSettingsPage({ scroller: this.tagTranslationSettingsScroller })
    }
    .titleBar(nextNHdsTitle(AppStrings.get('settings_tag_translation_title')))
    .hideBackButton(this.rootDestinationBackButtonHidden(ROUTE_TAG_TRANSLATION_SETTINGS))
    .bindToScrollable([this.tagTranslationSettingsScroller])
  }

  @Builder
  private textTranslationPromptProfilesDestination() {
    HdsNavDestination() {
      TextTranslationPromptProfilesPage({
        scroller: this.promptProfilesScroller,
        onOpenDetail: (promptProfileId: string): void => {
          this.pushTextTranslationPromptProfileDetail(promptProfileId)
        },
        onOpenNew: (): void => {
          this.pushTextTranslationPromptProfileDetail('')
        },
      })
    }
    .titleBar(nextNHdsTitle(AppStrings.get('text_translation_prompt_profiles_title')))
    .hideBackButton(this.rootDestinationBackButtonHidden(ROUTE_TEXT_TRANSLATION_PROMPT_PROFILES))
    .bindToScrollable([this.promptProfilesScroller])
  }

  @Builder
  private textTranslationPromptProfileDetailDestination(param: Object) {
    HdsNavDestination() {
      TextTranslationPromptProfileDetailPage({
        scroller: this.promptProfileDetailScroller,
        requestedPromptProfileId: this.textTranslationPromptProfileDetailParams(param).promptProfileId,
        onSaved: (): void => {
          this.stack.pop()
        },
        onDeleted: (): void => {
          this.stack.pop()
        },
      })
    }
    .titleBar(nextNHdsTitle(AppStrings.get('text_translation_prompt_profiles_title')))
    .hideBackButton(this.rootDestinationBackButtonHidden(ROUTE_TEXT_TRANSLATION_PROMPT_PROFILE_DETAIL))
    .bindToScrollable([this.promptProfileDetailScroller])
  }

    @Builder
  private toriiWholePageLiveEvaluationDestination(_param: Object) {
    ToriiWholePageLiveEvaluationPage({
      hideBackButton: this.rootDestinationBackButtonHidden(ROUTE_TORII_WHOLE_PAGE_LIVE_EVALUATION),
    })
  }

  @Builder
  private aboutDestination() {
    HdsNavDestination() {
      AboutPage({ scroller: this.aboutScroller })
    }
    .titleBar(nextNHdsTitle(AppStrings.get('settings_about')))
    .hideBackButton(this.rootDestinationBackButtonHidden(ROUTE_ABOUT))
    .bindToScrollable([this.aboutScroller])
  }

  @Builder
  private historyDestination() {
    HdsNavDestination() {
      HistoryPage({
        scroller: this.historyScroller,
        clearVersion: this.historyClearVersion,
        destinationShown: this.historyShown,
        onOpenGallery: (galleryId: number, seed?: NhGallerySummary): void => {
          this.pushGallery(galleryId, seed)
        },
      })
    }
    .titleBar(this.historyDestinationTitleBar())
    .hideBackButton(this.rootDestinationBackButtonHidden(ROUTE_HISTORY))
    .bindToScrollable([this.historyScroller])
    .onShown((): void => { this.historyShown = true })
    .onHidden((): void => { this.historyShown = false })
    .backgroundColor(ThemeTokens.SURFACE)
  }

  private splitPlaceholder(): ComponentContent<Object> {
    if (this.splitPlaceholderContent === null) {
      this.splitPlaceholderContent = new ComponentContent<Object>(
        this.getUIContext(),
        wrapBuilder<[Object]>(IndexSplitPlaceholderCCBuilder),
        new Object(),
      )
    }
    return this.splitPlaceholderContent
  }

  /**
   * Policy gates only whether HDS may choose its adaptive wide split. AUTO
   * deliberately leaves HDS in charge of its width breakpoint; OFF and a
   * portrait landscape-only window retain the current Stack behaviour.
   */
  private rootNavigationMode(): NavigationMode {
    return TabletLayoutSettings.allowsSplit(
      this.tabletLayout.mode,
      this.layoutSafeArea.mainWindowWidthPx,
      this.layoutSafeArea.mainWindowHeightPx,
    )
      ? NavigationMode.Auto
      : NavigationMode.Stack
  }

  /** Static route map; entry is allowed to statically import feature HAR pages. */
  @Builder
  private routerMap(name: string, param: Object) {
    if (!SafeModeGate.routeAllowed(name)) {
      HdsNavDestination() {
        Column() {}
      }
      .hideTitleBar(true)
    } else if (name === 'ReaderLab') {
      NextNReaderLabPage({ request: param as ReaderLabRequest, labRequest: param as ReaderLabRequest,
        onClose: (): void => { this.stack.pop() } })
    } else if (name === ROUTE_SEARCH) {
      this.searchDestination(param)
    } else if (name === ROUTE_HOME_SUBTAB_MANAGER) {
      this.homeSubtabManagerDestination()
    } else if (name === ROUTE_HOME_SUBTAB_EDIT) {
      this.homeSubtabEditDestination(param)
    } else if (name === ROUTE_POPULAR) {
      this.popularDestination()
    } else if (name === ROUTE_GALLERY) {
      this.galleryDestination(param)
    } else if (name === ROUTE_GALLERY_WEB) {
      this.galleryWebDestination(param)
    } else if (name === ROUTE_ACCOUNT_API_KEY_WEB) {
      this.accountApiKeyWebDestination()
    } else if (name === ROUTE_THUMBNAILS) {
      this.thumbnailsDestination(param)
    } else if (name === ROUTE_COMMENTS) {
      this.commentsDestination(param)
    } else if (name === ROUTE_BROWSER_SESSION) {
      this.browserSessionDestination(param)
    } else if (name === ROUTE_ACCOUNT) {
      this.accountDestination()
    } else if (name === ROUTE_ACCOUNT_API_KEY) {
      this.accountApiKeyDestination()
    } else if (name === ROUTE_SYNC_SETTINGS) {
      this.syncSettingsDestination()
    } else if (name === ROUTE_WEBDAV_SYNC_SETTINGS) {
      this.webDavSyncSettingsDestination()
    } else if (name === ROUTE_LAYOUT_SETTINGS) {
      this.layoutSettingsDestination()
    } else if (name === ROUTE_BROWSE_SETTINGS) {
      this.browseSettingsDestination()
    } else if (name === ROUTE_SEARCH_SETTINGS) {
      this.searchSettingsDestination()
    } else if (name === ROUTE_BROWSE_DENSITY_SETTINGS) {
      this.browseDensitySettingsDestination(param)
    } else if (name === ROUTE_CONTENT_FILTERS) {
      this.contentFiltersDestination()
    } else if (name === ROUTE_LOCAL_USER_TAGS) {
      this.localUserTagsDestination()
    } else if (name === ROUTE_READER_PRESETS) {
      ReaderPresetPanel({ hideBackButton: this.rootDestinationBackButtonHidden(ROUTE_READER_PRESETS) })
    } else if (name === ROUTE_READER_SETTINGS) {
      this.readerSettingsDestination()
    } else if (name === ROUTE_READER_SUPER_RESOLUTION_MODELS) {
      this.readerSuperResolutionModelsDestination()
    } else if (name === ROUTE_LLM_SOURCE_MANAGER) {
      LlmSourceManagerPage({
        stack: this.stack,
        hideBackButton: this.rootDestinationBackButtonHidden(ROUTE_LLM_SOURCE_MANAGER),
      })
    } else if (name === ROUTE_LLM_MODEL_PICKER) {
      LlmModelPickerPage({
        stack: this.stack,
        hideBackButton: this.rootDestinationBackButtonHidden(ROUTE_LLM_MODEL_PICKER),
      })
    } else if (name === ROUTE_LLM_SOURCE_MODELS) {
      LlmSourceModelsPage({
        hideBackButton: this.rootDestinationBackButtonHidden(ROUTE_LLM_SOURCE_MODELS),
      })
    } else if (name === ROUTE_LLM_SOURCE_DETAIL) {
      LlmSourceDetailPage({
        stack: this.stack,
        hideBackButton: this.rootDestinationBackButtonHidden(ROUTE_LLM_SOURCE_DETAIL),
      })
    } else if (name === ROUTE_MANGA_RENDERING_SERVICE) {
      this.mangaRenderingServiceDestination()
    } else if (name === ROUTE_DOWNLOAD_SETTINGS) {
      this.downloadSettingsDestination()
    } else if (name === ROUTE_CACHE_SETTINGS) {
      this.cacheSettingsDestination()
    } else if (name === ROUTE_ADVANCED_SETTINGS) {
      this.advancedSettingsDestination()
    } else if (name === ROUTE_TAG_TRANSLATION_SETTINGS) {
      this.tagTranslationSettingsDestination()
    } else if (name === ROUTE_TEXT_TRANSLATION_PROMPT_PROFILES) {
      this.textTranslationPromptProfilesDestination()
    } else if (name === ROUTE_TEXT_TRANSLATION_PROMPT_PROFILE_DETAIL) {
      this.textTranslationPromptProfileDetailDestination(param)
    } else if (name === ROUTE_COMMENT_TRANSLATION_SETTINGS) {
      CommentTranslationSettingsPage({
        stack: this.stack,
        hideBackButton: this.rootDestinationBackButtonHidden(ROUTE_COMMENT_TRANSLATION_SETTINGS),
      })
    } else if (name === ROUTE_COMIC_TRANSLATION_SETTINGS) {
      ComicTranslationSettingsPage({
        stack: this.stack,
        hideBackButton: this.rootDestinationBackButtonHidden(ROUTE_COMIC_TRANSLATION_SETTINGS),
      })
    } else if (name === ROUTE_TORII_WHOLE_PAGE_LIVE_EVALUATION) {
      this.toriiWholePageLiveEvaluationDestination(param)
    } else if (name === ROUTE_HISTORY) {
      this.historyDestination()
    } else if (name === ROUTE_ABOUT) {
      this.aboutDestination()
    } else {
      HdsNavDestination() {
        Column() {}
      }
      .hideTitleBar(true)
    }
  }

  /** The Reader's router deliberately has no root-tab routes. */
  @Builder
  private readerOverlayNavigation() {
    HdsNavigation(this.readerOverlay.stack) {
      Column() {}
    }
    .navDestination(this.readerOverlayRouterMap)
    .customNavContentTransition((from: NavContentInfo, to: NavContentInfo,
      operation: NavigationOperation): NavigationAnimatedTransition | undefined =>
      this.readerOrdinaryNavTransition(from, to, operation))
    .systemBarStyle(this.readerNavigationSystemBarStyle(), this.readerNavigationSystemBarStyle())
    .hideNavBar(true)
    .width(this.readerThumbnailTransition.directReaderClip() ? this.readerThumbnailTransition.rootWidth : '100%')
    .height(this.readerThumbnailTransition.directReaderClip() ? this.readerThumbnailTransition.rootHeight : '100%')
    .scale({ x: this.readerThumbnailTransition.cardScale, y: this.readerThumbnailTransition.cardScale,
      centerX: 0, centerY: 0 })
    .position({
      x: this.readerThumbnailTransition.liveCardPage && this.readerThumbnailTransition.opening() ?
        this.readerThumbnailTransition.cardOffsetX :
        this.readerThumbnailTransition.directReaderClip() ? -this.readerThumbnailTransition.proxyX : 0,
      y: this.readerThumbnailTransition.liveCardPage && this.readerThumbnailTransition.opening() ?
        this.readerThumbnailTransition.cardOffsetY :
        this.readerThumbnailTransition.directReaderClip() ? -this.readerThumbnailTransition.proxyY : 0,
    })
    .backgroundColor(Color.Transparent)
    .renderGroup(this.readerThumbnailTransition.buttonWindowComposed())
    // The production thumbnail entry arms the forward flight before the
    // reader content has laid out. While that entry is still in its layout
    // phase the destination must neither paint over the still-visible
    // Detail nor take input; the flight proxy owns both until handoff. The
    // ordinary entry carries no entry transition and is unaffected.
    .opacity(this.productionReaderEntryTransition?.phase === 'layout' ? 0 :
      this.readerThumbnailTransition.overlayOpacity)
    .hitTestBehavior(this.productionReaderEntryTransition?.phase === 'layout' ?
      HitTestMode.None : HitTestMode.Default)
    .onAppear((): void => {
      this.readerOverlay.presentPendingReader(this.readerOverlayMountEpoch)
    })
    .id('reader-overlay-navigation')
  }

  @Builder
  private readerOverlayRouterMap(name: string, param: Object) {
    if (name === ROUTE_READER_OVERLAY_BACKDROP) {
      this.readerOverlayBackdropDestination()
    } else if (name === ROUTE_READER || name.startsWith(`${ROUTE_READER}:`)) {
      this.readerDestination(param)
    } else {
      HdsNavDestination() {
        Column() {}
      }
      .hideTitleBar(true)
    }
  }

  private sourceCoverLeftInCard(): number {
    return Math.max(0, Math.min(
      this.galleryDetailTransition.handoffWidth,
      this.galleryDetailTransition.sourceCoverX - this.galleryDetailTransition.handoffX,
    ))
  }

  private sourceCoverTopInCard(): number {
    return Math.max(0, Math.min(
      this.galleryDetailTransition.handoffHeight,
      this.galleryDetailTransition.sourceCoverY - this.galleryDetailTransition.handoffY,
    ))
  }

  private sourceCoverRightInCard(): number {
    return Math.max(this.sourceCoverLeftInCard(), Math.min(
      this.galleryDetailTransition.handoffWidth,
      this.galleryDetailTransition.sourceCoverX + this.galleryDetailTransition.sourceCoverWidth -
        this.galleryDetailTransition.handoffX,
    ))
  }

  private sourceCoverBottomInCard(): number {
    return Math.max(this.sourceCoverTopInCard(), Math.min(
      this.galleryDetailTransition.handoffHeight,
      this.galleryDetailTransition.sourceCoverY + this.galleryDetailTransition.sourceCoverHeight -
        this.galleryDetailTransition.handoffY,
    ))
  }

  private targetCoverLeftInDetail(): number {
    return Math.max(0, Math.min(
      this.galleryDetailTransition.rootWidth,
      this.galleryDetailTransition.targetCoverX,
    ))
  }

  private targetCoverTopInDetail(): number {
    return Math.max(0, Math.min(
      this.galleryDetailTransition.rootHeight,
      this.galleryDetailTransition.targetCoverY,
    ))
  }

  private targetCoverRightInDetail(): number {
    return Math.max(this.targetCoverLeftInDetail(), Math.min(
      this.galleryDetailTransition.rootWidth,
      this.galleryDetailTransition.targetCoverX + this.galleryDetailTransition.targetCoverWidth,
    ))
  }

  private targetCoverBottomInDetail(): number {
    return Math.max(this.targetCoverTopInDetail(), Math.min(
      this.galleryDetailTransition.rootHeight,
      this.galleryDetailTransition.targetCoverY + this.galleryDetailTransition.targetCoverHeight,
    ))
  }

  @Builder
  private GalleryDetailSnapshotSlice(
    sliceX: number,
    sliceY: number,
    sliceWidth: number,
    sliceHeight: number,
  ) {
    if (this.galleryDetailTransition.detailSnapshot !== undefined && sliceWidth > 0 && sliceHeight > 0) {
      Stack({ alignContent: Alignment.TopStart }) {
        Image(this.galleryDetailTransition.detailSnapshot)
          .width(this.galleryDetailTransition.rootWidth)
          .height(this.galleryDetailTransition.rootHeight)
          .objectFit(ImageFit.Fill)
          .syncLoad(true)
          .position({ x: -sliceX, y: -sliceY })
          .hitTestBehavior(HitTestMode.None)
      }
      .width(sliceWidth)
      .height(sliceHeight)
      .position({ x: sliceX, y: sliceY })
      .clip(true)
      .hitTestBehavior(HitTestMode.None)
    }
  }

  @Builder
  private GalleryDetailSnapshotRemainder() {
    Stack({ alignContent: Alignment.TopStart }) {
      this.GalleryDetailSnapshotSlice(
        0,
        0,
        this.galleryDetailTransition.rootWidth,
        this.targetCoverTopInDetail(),
      )
      this.GalleryDetailSnapshotSlice(
        0,
        this.targetCoverTopInDetail(),
        this.targetCoverLeftInDetail(),
        this.targetCoverBottomInDetail() - this.targetCoverTopInDetail(),
      )
      this.GalleryDetailSnapshotSlice(
        this.targetCoverRightInDetail(),
        this.targetCoverTopInDetail(),
        this.galleryDetailTransition.rootWidth - this.targetCoverRightInDetail(),
        this.targetCoverBottomInDetail() - this.targetCoverTopInDetail(),
      )
      this.GalleryDetailSnapshotSlice(
        0,
        this.targetCoverBottomInDetail(),
        this.galleryDetailTransition.rootWidth,
        this.galleryDetailTransition.rootHeight - this.targetCoverBottomInDetail(),
      )
    }
    .width(this.galleryDetailTransition.rootWidth)
    .height(this.galleryDetailTransition.rootHeight)
    .position({
      x: -this.galleryDetailTransition.clipX,
      y: this.galleryDetailTransition.heading.active
        ? this.galleryDetailTransition.heading.contentOffsetY(this.galleryDetailTransition.clipY)
        : -this.galleryDetailTransition.clipY,
    })
    .hitTestBehavior(HitTestMode.None)
  }

  @Builder
  private GalleryDetailCardSnapshotSlice(
    sliceX: number,
    sliceY: number,
    sliceWidth: number,
    sliceHeight: number,
  ) {
    if (this.galleryDetailTransition.cardSnapshot !== undefined && sliceWidth > 0 && sliceHeight > 0) {
      Stack({ alignContent: Alignment.TopStart }) {
        Image(this.galleryDetailTransition.cardSnapshot)
          .width(this.galleryDetailTransition.handoffWidth)
          .height(this.galleryDetailTransition.handoffHeight)
          .objectFit(ImageFit.Fill)
          .syncLoad(true)
          .position({ x: -sliceX, y: -sliceY })
          .hitTestBehavior(HitTestMode.None)
      }
      .width(sliceWidth)
      .height(sliceHeight)
      .position({ x: sliceX, y: sliceY })
      .clip(true)
      .hitTestBehavior(HitTestMode.None)
    }
  }

  @Builder
  private GalleryDetailSourceCardRemainder() {
    Stack({ alignContent: Alignment.TopStart }) {
      this.GalleryDetailCardSnapshotSlice(
        0,
        0,
        this.galleryDetailTransition.handoffWidth,
        this.sourceCoverTopInCard(),
      )
      this.GalleryDetailCardSnapshotSlice(
        0,
        this.sourceCoverTopInCard(),
        this.sourceCoverLeftInCard(),
        this.sourceCoverBottomInCard() - this.sourceCoverTopInCard(),
      )
      this.GalleryDetailCardSnapshotSlice(
        this.sourceCoverRightInCard(),
        this.sourceCoverTopInCard(),
        this.galleryDetailTransition.handoffWidth - this.sourceCoverRightInCard(),
        this.sourceCoverBottomInCard() - this.sourceCoverTopInCard(),
      )
      this.GalleryDetailCardSnapshotSlice(
        0,
        this.sourceCoverBottomInCard(),
        this.galleryDetailTransition.handoffWidth,
        this.galleryDetailTransition.handoffHeight - this.sourceCoverBottomInCard(),
      )
    }
    .width(this.galleryDetailTransition.handoffWidth)
    .height(this.galleryDetailTransition.handoffHeight)
    .position({
      x: this.galleryDetailTransition.handoffX,
      y: this.galleryDetailTransition.handoffY,
    })
    .borderRadius(this.galleryDetailTransition.sourceCardRadius)
    .clip(true)
    .opacity(this.galleryDetailTransition.cardOpacity)
    .zIndex(2)
    .hitTestBehavior(HitTestMode.None)
  }

  private galleryDetailBackdropColor(): ResourceColor {
    const background: Resource = $r('sys.color.ohos_id_color_sub_background')
    const brightness: number = this.galleryDetailTransition.sourceSurfaceBrightness
    if (brightness === 1) {
      return background
    }
    try {
      return ColorMetrics.resourceColor(background).blendColor(ColorMetrics.rgba(0, 0, 0, 1 - brightness)).color
    } catch {
      return background
    }
  }

  @Builder
  private GalleryDetailSourceSurfaceSnapshot() {
    if (this.galleryDetailTransition.sourceSnapshot !== undefined) {
      Image(this.galleryDetailTransition.sourceSnapshot)
        .width(this.galleryDetailTransition.sourceSnapshotWidth)
        .height(this.galleryDetailTransition.sourceSnapshotHeight)
        .objectFit(ImageFit.Fill)
        .syncLoad(true)
        .position({
          x: this.galleryDetailTransition.sourceSnapshotX,
          y: this.galleryDetailTransition.sourceSnapshotY,
        })
        .scale({
          x: this.galleryDetailTransition.sourceSurfaceScale,
          y: this.galleryDetailTransition.sourceSurfaceScale,
          centerX: this.galleryDetailTransition.rootWidth / 2 - this.galleryDetailTransition.sourceSnapshotX,
          centerY: this.galleryDetailTransition.rootHeight / 2 - this.galleryDetailTransition.sourceSnapshotY,
        })
        .brightness(this.galleryDetailTransition.sourceSurfaceBrightness)
        .transition(TransitionEffect.IDENTITY)
        .hitTestBehavior(HitTestMode.None)
    }
  }

  private galleryDetailNavTransition(
    from: NavContentInfo,
    to: NavContentInfo,
    operation: NavigationOperation,
  ): NavigationAnimatedTransition | undefined {
    if (this.layoutSafeArea.rootNavigationSplit) {
      return undefined
    }
    const fromTransitionToken: string = this.galleryTransitionToken(from)
    const toTransitionToken: string = this.galleryTransitionToken(to)
    if (operation === NavigationOperation.POP && fromTransitionToken.length > 0) {
      GalleryDetailTransitionCoordinator.activateRouteTransition(fromTransitionToken)
    }
    if (!this.galleryDetailTransition.eligible) {
      return undefined
    }
    const isPush: boolean = operation === NavigationOperation.PUSH &&
      toTransitionToken === this.galleryDetailTransition.routeToken
    const isPop: boolean = operation === NavigationOperation.POP &&
      fromTransitionToken === this.galleryDetailTransition.routeToken
    if (!isPush && !isPop) {
      return undefined
    }
    this.galleryDetailTransitionSerial += 1
    const duration: number = appMotion().duration(GALLERY_DETAIL_TRANSITION_DURATION_MS)
    const transitionSerial: number = this.galleryDetailTransitionSerial
    const routeToken = isPush ? toTransitionToken : fromTransitionToken
    let ended = false
    // Hand the rendered final pose to Navigation. Cancellation or a newer route
    // invalidates an already posted frame, including a second visit to the same work.
    const finishAfterFrame = (proxy: NavigationTransitionProxy): void => {
      const current = (): boolean => !ended && transitionSerial === this.galleryDetailTransitionSerial &&
        routeToken === this.galleryDetailTransition.routeToken
      if (!current()) return
      this.getUIContext().postFrameCallback(new GalleryDetailPreparedPopFrameCallback((): void => {
        if (!current()) return
        if (isPush) {
          UIUtils.applySync((): void => { this.galleryDetailTransition.markPushSettled(true) })
        }
        proxy.finishTransition()
      }))
    }
    return {
      timeout: duration * 12,
      transition: (proxy: NavigationTransitionProxy): void => {
        if (isPush) {
          if (this.galleryDetailTransition.isCoverExpand() && !this.syncGalleryDetailCoverTarget()) {
            DiagnosticLogger.info(
              'gallery-detail-transition',
              'cover_target_fallback',
              `gid=${this.galleryDetailTransition.galleryId}`,
            )
            this.galleryDetailTransition.useSeamlessFallback()
          }
          this.beginGalleryHeading(false)
          const coverExpand: boolean = this.galleryDetailTransition.isCoverExpand()
          this.getUIContext().animateTo({
            duration: duration,
            curve: GALLERY_DETAIL_OPEN_CURVE,
            onFinish: (): void => {
              finishAfterFrame(proxy)
            },
          }, (): void => {
            UIUtils.applySync((): void => {
              this.galleryDetailTransition.sourceSurfaceScale = GALLERY_DETAIL_SOURCE_SCALE
              this.galleryDetailTransition.expandWindow()
            })
          })
          this.getUIContext().animateTo({
            duration: duration * GALLERY_DETAIL_OPEN_DIM_END_TIME, curve: Curve.Linear,
          }, (): void => {
            UIUtils.applySync((): void => {
              this.galleryDetailTransition.sourceSurfaceBrightness = GALLERY_DETAIL_SOURCE_BRIGHTNESS
            })
          })
          if (!coverExpand) {
            this.getUIContext().animateTo({
              delay: duration * GALLERY_DETAIL_OPEN_CARD_EXIT_START_TIME,
              duration: duration * (
                GALLERY_DETAIL_OPEN_CARD_EXIT_END_TIME - GALLERY_DETAIL_OPEN_CARD_EXIT_START_TIME
              ),
              curve: Curve.Linear,
            }, (): void => {
              this.galleryDetailTransition.crossfadeToDetail()
            })
          } else {
            this.getUIContext().animateTo({
              delay: duration * GALLERY_DETAIL_COVER_OPEN_CARD_EXIT_START_TIME,
              duration: duration * (
                GALLERY_DETAIL_COVER_OPEN_CARD_EXIT_END_TIME - GALLERY_DETAIL_COVER_OPEN_CARD_EXIT_START_TIME
              ),
              curve: Curve.Linear,
            }, (): void => {
              this.galleryDetailTransition.hideSourceCard()
            })
          }
          return
        }
        const animatePopSurface: (onFinish: () => void) => void = (onFinish: () => void): void => {
          if (transitionSerial !== this.galleryDetailTransitionSerial) {
            return
          }
          if (this.galleryDetailTransition.isCoverExpand() && !this.syncGalleryDetailCoverTarget()) {
            DiagnosticLogger.info(
              'gallery-detail-transition',
              'cover_pop_fallback',
              `gallery=${this.galleryDetailTransition.galleryId} reason=target_not_visible`,
            )
            this.galleryDetailTransition.useCoverFadePopFallback()
          }
          // An independent pop is already showing live navigation behind the
          // detail snapshot. Apply the same pose to just that surface.
          UIUtils.applySync((): void => {
            this.galleryDetailTransition.sourceSurfaceScale = GALLERY_DETAIL_SOURCE_SCALE
            this.galleryDetailTransition.sourceSurfaceBrightness = GALLERY_DETAIL_SOURCE_BRIGHTNESS
          })
          const coverExpand: boolean = this.galleryDetailTransition.isCoverExpand()
          this.getUIContext().animateTo({
            duration: duration,
            curve: GALLERY_DETAIL_CLOSE_CURVE,
            onFinish: (): void => {
              if (transitionSerial === this.galleryDetailTransitionSerial) {
                onFinish()
              }
            },
          }, (): void => {
            UIUtils.applySync((): void => {
              this.galleryDetailTransition.sourceSurfaceScale = 1
              this.galleryDetailTransition.collapseWindow(ThemeTokens.RADIUS_CARD)
            })
          })
          this.getUIContext().animateTo({
            delay: duration * GALLERY_DETAIL_CLOSE_UNDIM_START_TIME,
            duration: duration * (GALLERY_DETAIL_CLOSE_UNDIM_END_TIME - GALLERY_DETAIL_CLOSE_UNDIM_START_TIME),
            curve: Curve.Linear,
          }, (): void => {
            UIUtils.applySync((): void => { this.galleryDetailTransition.sourceSurfaceBrightness = 1 })
          })
          if (!coverExpand) {
            this.getUIContext().animateTo({
              delay: duration * GALLERY_DETAIL_CLOSE_CARD_ENTRY_START_TIME,
              duration: duration * (
                GALLERY_DETAIL_CLOSE_CARD_ENTRY_END_TIME - GALLERY_DETAIL_CLOSE_CARD_ENTRY_START_TIME
              ),
              curve: Curve.Linear,
            }, (): void => {
              this.galleryDetailTransition.crossfadeToCard()
            })
          } else {
            this.getUIContext().animateTo({
              delay: duration * GALLERY_DETAIL_COVER_CLOSE_CARD_ENTRY_START_TIME,
              duration: duration * (
                GALLERY_DETAIL_COVER_CLOSE_CARD_ENTRY_END_TIME -
                  GALLERY_DETAIL_COVER_CLOSE_CARD_ENTRY_START_TIME
              ),
              curve: Curve.Linear,
            }, (): void => {
              this.galleryDetailTransition.revealSourceCard()
            })
          }
        }
        const startPopAnimation: () => void = (): void => {
          this.galleryDetailTransition.beginPop()
          animatePopSurface((): void => { finishAfterFrame(proxy) })
        }
        const startIndependentPopAnimation: () => void = (): void => {
          this.galleryDetailTransition.beginPop()
          GalleryDetailTransitionCoordinator.finishNavigationBeforeIndependentPop(
            this.getUIContext(),
            (): void => {
              proxy.finishTransition()
            },
            (): void => {
              if (transitionSerial !== this.galleryDetailTransitionSerial) {
                return
              }
              animatePopSurface((): void => {
                const handoffStarted: boolean =
                  GalleryDetailTransitionCoordinator.finishPostPopHandoff(
                    this.getUIContext(),
                    (): void => {
                      if (transitionSerial === this.galleryDetailTransitionSerial) {
                        GalleryDetailTransitionCoordinator.discardRouteTransition(fromTransitionToken)
                      }
                    },
                  )
                if (!handoffStarted) {
                  GalleryDetailTransitionCoordinator.discardRouteTransition(fromTransitionToken)
                }
              })
            },
          )
        }
        this.beginGalleryHeading(true)
        const sourceGeometryNeedsRefresh: boolean =
          GalleryDetailTransitionCoordinator.sourceGeometryNeedsRefresh(this.getUIContext())
        if (sourceGeometryNeedsRefresh) {
          const useIndependentPopSurface: boolean = this.galleryDetailTransition.isCoverExpand()
          if (
            useIndependentPopSurface &&
            !GalleryDetailTransitionCoordinator.prepareIndependentPopSurface(this.getUIContext())
          ) {
            GalleryDetailTransitionCoordinator.discardRouteTransition(fromTransitionToken)
            proxy.finishTransition()
            return
          }
          // The destination list is now the real POP target. Measure it only after its current
          // orientation constraints have rendered; entry-time geometry is deliberately discarded.
          GalleryDetailTransitionCoordinator.refreshSourceGeometryForPop(
            this.getUIContext(),
            (success: boolean): void => {
              if (transitionSerial !== this.galleryDetailTransitionSerial) {
                return
              }
              if (!success) {
                GalleryDetailTransitionCoordinator.discardRouteTransition(fromTransitionToken)
                proxy.finishTransition()
                return
              }
              if (useIndependentPopSurface) {
                startIndependentPopAnimation()
              } else {
                startPopAnimation()
              }
            },
          )
          return
        }
        startPopAnimation()
      },
      onTransitionEnd: (success: boolean): void => {
        ended = true
        if (transitionSerial !== this.galleryDetailTransitionSerial) {
          return
        }
        if (isPush) {
          this.galleryDetailTransition.markPushSettled(success)
          if (!success) {
            GalleryDetailTransitionCoordinator.discardRouteTransition(toTransitionToken)
          }
        } else if (this.galleryDetailTransition.independentPopSurfaceActive) {
          if (!success) {
            GalleryDetailTransitionCoordinator.discardRouteTransition(fromTransitionToken)
          }
        } else if (success && this.galleryDetailTransition.isCoverExpand()) {
          const handoffStarted: boolean = GalleryDetailTransitionCoordinator.finishPostPopHandoff(
            this.getUIContext(),
            (): void => {
              if (transitionSerial === this.galleryDetailTransitionSerial) {
                GalleryDetailTransitionCoordinator.discardRouteTransition(fromTransitionToken)
              }
            },
          )
          if (!handoffStarted) {
            this.galleryDetailTransition.markPopSettled(true)
            GalleryDetailTransitionCoordinator.discardRouteTransition(fromTransitionToken)
          }
        } else {
          this.galleryDetailTransition.markPopSettled(success)
          if (success) {
            GalleryDetailTransitionCoordinator.discardRouteTransition(fromTransitionToken)
          }
        }
      },
    }
  }

  private galleryTransitionToken(content: NavContentInfo): string {
    if (content.name !== ROUTE_GALLERY || !(content.param instanceof GalleryRouteParams)) {
      return ''
    }
    return content.param.transitionToken
  }

  private clearGalleryDetailTransitionOwnership(): void {
    this.preparedGalleryPop = null
    GalleryDetailTransitionCoordinator.cancelPendingOpen()
    this.galleryDetailTransition.reset()
    GalleryDetailTransitionCoordinator.clearRetainedTransitions()
  }

  build() {
    Stack() {
      if (
        this.galleryDetailTransition.eligible &&
        this.galleryDetailTransition.sourceSnapshot !== undefined &&
        !this.galleryDetailTransition.independentPopSurfaceActive &&
        (
          !this.galleryDetailTransition.isCoverExpand() ||
          this.galleryDetailTransition.phase === GalleryDetailTransitionPhase.OPENING ||
          this.galleryDetailTransition.phase === GalleryDetailTransitionPhase.CLOSING ||
          this.galleryDetailTransition.phase === GalleryDetailTransitionPhase.POST_POP_HANDOFF
        )
      ) {
        this.GalleryDetailSourceSurfaceSnapshot()
      }
      Stack() {
        HdsNavigation(this.stack) {
      HdsTabs({ controller: this.tabsController }) {
        TabContent() {
          HomePage({
            onOpenGallery: (galleryId: number, seed?: NhGallerySummary): void => {
              this.selectHomeGalleryDetail(galleryId, seed)
            },
            onScrollerReady: (scroller: Scroller): void => {
              this.onHomeSourceScrollerReady(scroller)
            },
            onDidScroll: (offset: number, state: ScrollState): void => {
              this.onHomeTabDidScroll(0, offset, state)
            },
          })
        }
        .tabBar(this.tabBar(AppStrings.get('tab_browse'), 0, 0))
        if (!this.safeMode.restricted()) {
          TabContent() {
            FavoritesPage({
              active: this.rootTabsVisible && this.activeTab === this.physicalTabForLogical(1),
              scroller: this.rootTabScrollers[1],
              onOpenGallery: (galleryId: number, seed?: NhGallerySummary): void => {
                this.pushGallery(galleryId, seed)
              },
              onDidScroll: (offset: number, state: ScrollState): void => {
                this.onHomeTabDidScroll(1, offset, state)
              },
            })
          }
          .tabBar(this.tabBar(AppStrings.get('tab_favorites'), 1, 1))
        }
        TabContent() {
          DownloadQueuePage({
            active: this.activeTab === this.physicalTabForLogical(2),
            scroller: this.rootTabScrollers[2],
            onOpenGallery: (galleryId: number, seed?: NhGallerySummary): void => {
              this.pushGallery(galleryId, seed)
            },
            onOpenArchive: (galleryId: number, archive: ReaderArchiveSource): void => {
              if (this.safeMode.restricted() || this.readerOverlay.visible) return
              this.openReaderOverlay(new ReaderRouteParams(galleryId, -1, 0, NextNReaderBackend.SHARED, archive))
            },
            onOpenReader: (galleryId: number, animated: boolean): void => {
              this.pushReader(galleryId, -1, animated)
            },
            onDidScroll: (offset: number, state: ScrollState): void => {
              this.onHomeTabDidScroll(this.physicalTabForLogical(2), offset, state)
            },
          })
        }
        .tabBar(this.tabBar(
          AppStrings.get('tab_downloads'),
          this.physicalTabForLogical(2),
          2,
        ))
        TabContent() {
          SettingsPage({
            scroller: this.rootTabScrollers[3],
            onOpenHistory: (): void => {
              this.pushHistory()
            },
            onOpenBrowserSession: (): void => {
              this.pushBrowserSession()
            },
            onOpenAccount: (): void => {
              this.openAccountEntry()
            },
            onOpenLayoutSettings: (): void => {
              this.pushLayoutSettings()
            },
            onOpenBrowseSettings: (): void => {
              this.pushBrowseSettings()
            },
            onOpenSearchSettings: (): void => {
              this.pushSearchSettings()
            },
            onOpenReaderSettings: (): void => {
              this.pushReaderSettings()
            },
            onOpenDownloadSettings: (): void => {
              this.pushDownloadSettings()
            },
            onOpenCacheSettings: (): void => {
              this.pushCacheSettings()
            },
            onOpenSyncSettings: (): void => {
              this.pushSyncSettings()
            },
            onOpenAdvancedSettings: (): void => {
              this.pushAdvancedSettings()
            },
            onOpenAbout: (): void => {
              this.pushAbout()
            },
            onOpenContentFilters: (): void => {
              this.pushContentFilters()
            },
            onOpenLocalUserTags: (): void => {
              this.pushLocalUserTags()
            },
            onDidScroll: (offset: number, state: ScrollState): void => {
              this.onHomeTabDidScroll(this.physicalTabForLogical(3), offset, state)
            },
          })
        }
        .tabBar(this.tabBar(AppStrings.get('tab_me'), this.physicalTabForLogical(3), 3))
      }
      .width('100%')
      .height('100%')
      .enabled(!this.downloadQueueActions.batchBusy)
      .barOverlap(true)
      .barPosition(BarPosition.End)
      .barMode(BarMode.Fixed)
      .scrollable(false)
      .animationDuration(0)
      .barFloatingStyle({
        barBottomMargin: ThemeTokens.SPACE_XL,
        adaptToHandedness: true,
        systemMaterialEffect: this.rootMaterialEffect(),
      })
      .onAppear((): void => {
        this.applyHomeTabAutoHide()
      })
      .onChange((index: number): void => {
        // Match NextE's root-shell ownership: a different root tab ends the
        // current secondary navigation context instead of retaining a detail
        // page behind unrelated tab content.
        const changed: boolean = index !== this.activeTab
        if (changed) {
          this.downloadQueueActions.selectionMode = false
          this.cancelRandomGalleryRequest()
          this.clearGalleryDetailTransitionOwnership()
          if (this.stack.getAllPathName().length > 0) {
            this.stack.clear(false)
          }
          this.settingsNavigation.clearRootLocation()
          this.clearHomeGallerySelection()
          this.syncRootSecondaryBranch(this.stack)
        }
        this.activeTab = index
        this.titleScroller = this.rootTabScroller(index)
        if (this.homeTab.autoHide) {
          this.restoreHomeTabIfHidden()
        }
      })
      }
      .navDestination(this.routerMap)
      .customNavContentTransition((
        from: NavContentInfo,
        to: NavContentInfo,
        operation: NavigationOperation,
      ): NavigationAnimatedTransition | undefined => {
        return this.galleryDetailNavTransition(from, to, operation)
      })
      // The root shell owns the optional large-screen split. Root tabs remain
      // the primary pane; detail routes stay on this existing root stack.
      .mode(this.rootNavigationMode())
      // In split mode the root tab can remain visible beside a destination.
      .onNavBarStateChange((visible: boolean): void => { this.rootTabsVisible = visible })
      // NavigationMode.Auto is a policy request, not proof of a physical
      // split. Publish the HDS-resolved result for destination layout caches.
      .onNavigationModeChange((mode: NavigationMode): void => {
        LayoutSafeAreaBridge.publishRootNavigationSplit(mode === NavigationMode.Split)
      })
      .splitPlaceholder(this.splitPlaceholder())
      .navBarWidth(ThemeTokens.TABLET_PRIMARY_PANE_WIDTH)
      // Use NextE's fixed readable floor while allowing the native HDS drag
      // divider to expand the primary pane until the detail pane reaches its
      // own minimum width.
      .navBarWidthRange({
        minWidth: ThemeTokens.TABLET_PRIMARY_PANE_MIN_WIDTH,
        maxWidth: '100%',
      })
      .minContentWidth(ThemeTokens.TABLET_DETAIL_MIN_WIDTH)
      .enableDragBar(true)
      .titleBar(this.rootTitleBar())
      .titleMode(HdsNavigationTitleMode.MINI)
      .hideBackButton(this.logicalTabForPhysical(this.activeTab) !== 2 || !this.downloadQueueActions.selectionMode)
      .dynamicHideTitleBar({
        hideTitleArea: !this.downloadQueueActions.selectionMode,
        hideBottomBuilder: false,
        hideStatusBar: false,
        mode: HideMode.SCROLL_UP,
      })
      .bindToScrollable([this.titleScroller])
      .width(
        this.coverExpandSurfaceActive()
          ? Math.max(1, this.galleryDetailTransition.rootWidth)
          : '100%',
      )
      .height(
        this.coverExpandSurfaceActive()
          ? Math.max(1, this.galleryDetailTransition.rootHeight)
          : '100%',
      )
      .position({
        x: this.coverExpandSurfaceActive() ? -this.galleryDetailTransition.clipX : 0,
        y: !this.coverExpandSurfaceActive() ? 0 : this.galleryDetailTransition.heading.active
          ? this.galleryDetailTransition.heading.contentOffsetY(this.galleryDetailTransition.clipY)
          : -this.galleryDetailTransition.clipY,
      })
      .backgroundColor(this.galleryDetailTransition.eligible ? Color.Transparent : ThemeTokens.SURFACE)
      .id('nextn-root-navigation')
      }
      .width(
        this.coverExpandSurfaceActive()
          ? Math.max(1, this.galleryDetailTransition.clipWidth)
          : '100%',
      )
      .height(
        this.coverExpandSurfaceActive()
          ? Math.max(1, this.galleryDetailTransition.clipHeight)
          : '100%',
      )
      .position({
        x: this.coverExpandSurfaceActive() ? this.galleryDetailTransition.clipX : 0,
        y: this.coverExpandSurfaceActive() ? this.galleryDetailTransition.clipY : 0,
      })
      .backgroundColor(ThemeTokens.SURFACE)
      .scale({
        x: this.galleryDetailTransition.independentPopSurfaceActive ? this.galleryDetailTransition.sourceSurfaceScale : 1,
        y: this.galleryDetailTransition.independentPopSurfaceActive ? this.galleryDetailTransition.sourceSurfaceScale : 1,
        centerX: '50%', centerY: '50%',
      })
      .brightness(this.galleryDetailTransition.independentPopSurfaceActive ?
        this.galleryDetailTransition.sourceSurfaceBrightness : 1)
      .shadow(ShadowStyle.OUTER_DEFAULT_MD)
      .borderRadius(this.coverExpandSurfaceActive() ? this.galleryDetailTransition.radius : 0)
      .clip(this.coverExpandSurfaceActive())

      if (this.galleryDetailTransition.independentPopSurfaceVisible()) {
        Stack({ alignContent: Alignment.TopStart }) {
          Image(this.galleryDetailTransition.detailSnapshot)
            .width(this.galleryDetailTransition.rootWidth)
            .height(this.galleryDetailTransition.rootHeight)
            .objectFit(ImageFit.Fill)
            .syncLoad(true)
            .position({
              x: -this.galleryDetailTransition.clipX,
              y: this.galleryDetailTransition.heading.active
                ? this.galleryDetailTransition.heading.contentOffsetY(this.galleryDetailTransition.clipY)
                : -this.galleryDetailTransition.clipY,
            })
            .hitTestBehavior(HitTestMode.None)
        }
        .width(Math.max(1, this.galleryDetailTransition.clipWidth))
        .height(Math.max(1, this.galleryDetailTransition.clipHeight))
        .position({
          x: this.galleryDetailTransition.clipX,
          y: this.galleryDetailTransition.clipY,
        })
        .backgroundColor(ThemeTokens.SURFACE)
        .shadow(ShadowStyle.OUTER_DEFAULT_MD)
        .borderRadius(this.galleryDetailTransition.radius)
        .clip(true)
        .zIndex(1)
        .hitTestBehavior(HitTestMode.None)
      }

      if (this.galleryDetailTransition.detailSnapshotVisible()) {
        Stack({ alignContent: Alignment.TopStart }) {
          this.GalleryDetailSnapshotRemainder()
        }
        .width(Math.max(1, this.galleryDetailTransition.clipWidth))
        .height(Math.max(1, this.galleryDetailTransition.clipHeight))
        .position({
          x: this.galleryDetailTransition.clipX,
          y: this.galleryDetailTransition.clipY,
        })
        .borderRadius(this.galleryDetailTransition.radius)
        .clip(true)
        .opacity(this.galleryDetailTransition.contentOpacity)
        .zIndex(1)
        .hitTestBehavior(HitTestMode.None)
      }

      if (
        this.galleryDetailTransition.phase === GalleryDetailTransitionPhase.PREPARING &&
        this.galleryDetailTransition.cardSnapshot !== undefined
      ) {
        Image(this.galleryDetailTransition.cardSnapshot)
          .width(this.galleryDetailTransition.handoffWidth)
          .height(this.galleryDetailTransition.handoffHeight)
          .objectFit(ImageFit.Fill)
          .syncLoad(true)
          .position({
            x: this.galleryDetailTransition.handoffX,
            y: this.galleryDetailTransition.handoffY,
          })
          .hitTestBehavior(HitTestMode.None)
      }
      if (
        this.galleryDetailTransition.eligible &&
        this.galleryDetailTransition.isCoverExpand() &&
        this.galleryDetailTransition.cardSnapshot !== undefined
      ) {
        if (this.galleryDetailTransition.preserveSourceCoverBackground) {
          // This replacement card was captured with only the foreground cover hidden, so the real
          // blur/gradient, badges and metadata remain one image without a separately composited seam.
          Image(this.galleryDetailTransition.cardSnapshot)
            .width(this.galleryDetailTransition.handoffWidth)
            .height(this.galleryDetailTransition.handoffHeight)
            .objectFit(ImageFit.Fill)
            .syncLoad(true)
            .position({
              x: this.galleryDetailTransition.handoffX,
              y: this.galleryDetailTransition.handoffY,
            })
            .borderRadius(this.galleryDetailTransition.sourceCardRadius)
            .clip(true)
            .opacity(this.galleryDetailTransition.cardOpacity)
            .zIndex(2)
            .hitTestBehavior(HitTestMode.None)
        } else {
          this.GalleryDetailSourceCardRemainder()
        }
      }
      if (
        this.galleryDetailTransition.coverFlightVisible() &&
        this.galleryDetailTransition.coverSnapshot !== undefined
      ) {
        Stack({ alignContent: Alignment.TopStart }) {
          Stack() {
            if (this.galleryDetailTransition.coverUrl.length > 0) {
              EhImageKnifeImage({
                src: this.galleryDetailTransition.coverUrl,
                widthValue: '100%',
                heightValue: '100%',
                objectFit: ImageFit.Cover,
                radius: this.galleryDetailTransition.flightCoverRadius,
                onComplete: (): void => {
                  this.galleryDetailTransition.markCoverResourceReady()
                },
              })
            }
            if (!this.galleryDetailTransition.coverResourceReady) {
              Image(this.galleryDetailTransition.coverSnapshot)
                .width('100%')
                .height('100%')
                .objectFit(ImageFit.Cover)
                .syncLoad(true)
            }
          }
          .width(this.galleryDetailTransition.flightCoverWidth)
          .height(this.galleryDetailTransition.flightCoverHeight)
          .position({
            x: this.galleryDetailTransition.flightCoverX - this.galleryDetailTransition.clipX,
            y: this.galleryDetailTransition.flightCoverY - this.galleryDetailTransition.clipY,
          })
          .borderRadius(this.galleryDetailTransition.flightCoverRadius)
          .clip(true)
          .renderGroup(true)
          .hitTestBehavior(HitTestMode.None)
        }
        .width(Math.max(1, this.galleryDetailTransition.clipWidth))
        .height(Math.max(1, this.galleryDetailTransition.clipHeight))
        .position({
          x: this.galleryDetailTransition.clipX,
          y: this.galleryDetailTransition.clipY,
        })
        .borderRadius(this.galleryDetailTransition.radius)
        .clip(true)
        .zIndex(3)
        .hitTestBehavior(HitTestMode.None)
      }
      if (
        this.galleryDetailTransition.fallbackCoverVisible() &&
        this.galleryDetailTransition.coverSnapshot !== undefined
      ) {
        Image(this.galleryDetailTransition.coverSnapshot)
          .width(this.galleryDetailTransition.sourceCoverWidth)
          .height(this.galleryDetailTransition.sourceCoverHeight)
          .objectFit(ImageFit.Fill)
          .syncLoad(true)
          .position({
            x: this.galleryDetailTransition.sourceCoverX,
            y: this.galleryDetailTransition.sourceCoverY,
          })
          .borderRadius(this.galleryDetailTransition.sourceCoverRadius)
          .clip(true)
          .opacity(this.galleryDetailTransition.fallbackCoverOpacity)
          .zIndex(3)
          .hitTestBehavior(HitTestMode.None)
      }

      if (this.galleryDetailTransition.heading.ready && (this.galleryDetailTransition.heading.active ||
        this.galleryDetailTransition.phase === GalleryDetailTransitionPhase.PREPARING ||
        this.galleryDetailTransition.phase === GalleryDetailTransitionPhase.OPENING ||
        this.galleryDetailTransition.phase === GalleryDetailTransitionPhase.CLOSING ||
        this.galleryDetailTransition.phase === GalleryDetailTransitionPhase.POST_POP_HANDOFF)) {
        this.GalleryHeading(this.galleryDetailTransition.heading)
      }

      // Both backends are admitted by the same checked HDS push, so the shared
      // Reader keeps the host's own destination transition instead of appearing
      // in a single hard-cut frame. Each session still gets its own Reader
      // destination because the route name carries the mount epoch.
      if (this.readerOverlay.visible) {
        if (this.readerThumbnailTransition.directSurfaceKind === ReaderThumbnailTransitionCoordinator.DIRECT_KIND_BUTTON ||
          this.readerThumbnailTransition.directSurfaceKind === ReaderThumbnailTransitionCoordinator.DIRECT_KIND_CARD ||
          ReaderThumbnailTransitionCoordinator.usesButtonMaterialSource(
          this.readerThumbnailTransition.directSurfaceKind, this.readerThumbnailTransition.directGeometryInset,
          this.readerThumbnailTransition.directLabelWidth, this.readerThumbnailTransition.directLabelHeight)) {
          // Clip the live route too. Its viewport stays in window coordinates, so the bitmap
          // never scales with the capsule or paints outside the moving proxy.
          Stack({ alignContent: Alignment.TopStart }) {
            if (this.readerThumbnailTransition.buttonWindowComposed()) {
              Stack() {
                if (this.readerThumbnailTransition.directGeometryInset <= 0) {
                  Column() {}
                    .width('100%')
                    .height('100%')
                    .backgroundColor(this.readerThumbnailTransition.directTint)
                } else if (this.readerThumbnailTransition.directMaterial !== undefined) {
                  Image(this.readerThumbnailTransition.directMaterial)
                    .width('100%')
                    .height('100%')
                    .objectFit(ImageFit.Fill)
                    .syncLoad(true)
                    .opacity(this.readerThumbnailTransition.buttonPlateOpacity)
                }
                if (this.readerThumbnailTransition.buttonArtworkVisible()) {
                  Image(this.readerThumbnailTransition.buttonCloseMorph() ?
                    this.readerThumbnailTransition.closeButtonArtwork : this.readerThumbnailTransition.sourceSnapshot)
                    .width(this.readerThumbnailTransition.sourceWidth)
                    .height(this.readerThumbnailTransition.sourceHeight)
                    .objectFit(ImageFit.Contain)
                    .syncLoad(true)
                    .scale({
                      x: this.readerThumbnailTransition.buttonArtworkScaleX(),
                      y: this.readerThumbnailTransition.buttonArtworkScaleY(),
                    })
                    .opacity(this.readerThumbnailTransition.buttonArtworkOpacity)
                }
              }
              .width('100%')
              .height('100%')
              .hitTestBehavior(HitTestMode.None)
            }
            this.readerOverlayNavigation()
          }
          .width(this.readerThumbnailTransition.directReaderClip() ? this.readerThumbnailTransition.proxyWidth : '100%')
          .height(this.readerThumbnailTransition.directReaderClip() ? this.readerThumbnailTransition.proxyHeight : '100%')
          .position({
            x: this.readerThumbnailTransition.directReaderClip() ? this.readerThumbnailTransition.proxyX : 0,
            y: this.readerThumbnailTransition.directReaderClip() ? this.readerThumbnailTransition.proxyY : 0,
          })
          .borderRadius(this.readerThumbnailTransition.directReaderClip() ? this.readerThumbnailTransition.proxyRadius : 0)
          .clip(this.readerThumbnailTransition.directReaderClip())
          // A component snapshot cannot carry HDS's live backdrop filter. Blur only the
          // detail behind this moving clip while the real glass button is hidden. Keep
          // the live page at window scale and draw the moving label above the filter.
          .backdropBlur(this.readerThumbnailTransition.buttonWindowComposed() &&
            this.readerThumbnailTransition.directGeometryInset > 0 && this.readerThumbnailTransition.buttonArtworkVisible() ?
            ThemeTokens.FROSTED_SURFACE_BLUR_RADIUS * this.readerThumbnailTransition.buttonPlateOpacity *
              (1 - this.readerThumbnailTransition.overlayOpacity) :
            this.readerThumbnailTransition.materialButtonClip() && (this.readerThumbnailTransition.targetVisible() ||
            (this.readerThumbnailTransition.closingProxyVisible() && !this.readerThumbnailTransition.closeHandoff() &&
              !this.readerThumbnailTransition.closeOnLiveButton())) ?
            ThemeTokens.FROSTED_SURFACE_BLUR_RADIUS : 0)
        } else {
          this.readerOverlayNavigation()
        }
      }
      if (this.readerTrialRequest !== null) {
        ForEach([this.readerTrialEpoch], (_epoch: number) => {
          HdsNavigation(this.readerTrialStack) { Column() {} }
            .navDestination(this.readerTrialRouter).hideNavBar(true)
            .systemBarStyle(this.readerTrialNavigationSystemBarStyle(), this.readerTrialNavigationSystemBarStyle())
            .width('100%').height('100%').backgroundColor(Color.Transparent)
            .opacity(this.readerThumbnailTransition.overlayOpacity)
            .hitTestBehavior(this.readerEntryTransition?.phase === 'layout' ? HitTestMode.None : HitTestMode.Default)
            .onAppear((): void => { this.readerTrialStack.pushPathByName('ReaderTrial', this.readerTrialRequest as ReaderLabRequest, false) })
            .id('rkit-trial-navigation')
        }, (epoch: number): string => `${epoch}`)
      }
      IndexReaderThumbnailTransitionProxy({ state: this.readerThumbnailTransition })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.galleryDetailBackdropColor())
    .id('nextn-reader-entry-host')
  }
}
