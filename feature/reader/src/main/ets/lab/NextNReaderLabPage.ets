import { fileIo } from '@kit.CoreFileKit'
import { image } from '@kit.ImageKit'
import { pasteboard } from '@kit.BasicServicesKit'
import { ReaderImageSaveChoice, ReaderImageSaveTarget, ReaderUnit, ReaderImageCropSource,
  readerPolicyRotatesPage } from '@reader-kit/core'
import { ReaderAutoReadControlParams } from '@reader-kit/ui'
import { ReaderSmartKeyNavigation, ReaderPreloadNetworkMonitor, readerRemotePreloadAllowed } from 'shared'
import { GazePageTurnController, GazeTurnUiState } from '../readerGaze/GazePageTurnController'
import { GazePageTurnIndicator } from '../readerGaze/GazePageTurnIndicator'
import { GazePhase } from '../readerGaze/GazePageTurnEngine'
import { ReaderTurnAssist, ReaderTurnAssistControl } from '../components/ReaderTurnAssistControl'
import { applyReaderMaterial, applyReaderInformationMaterial, readerMenuOptions } from '../components/ReaderMenuOptions'
import { ReaderManualCrop, ReaderCropEdits, ReaderCropPreview } from './ReaderManualCrop'
import { ReaderCropEditor } from './ReaderCropEditor'
import { ReaderEnhancementModelsState, ReaderSuperResolutionModelService, connectReaderEnhancementModels } from 'shared'
import { NextNReaderSuperResolutionViewport } from './NextNReaderSuperResolutionViewport'
import { NextNReaderStatusBarContrast, sampleReaderStatusBarLightIcons } from './NextNReaderStatusBarContrast'
import { BusinessError } from '@kit.BasicServicesKit'
import { SafeModeState, connectSafeMode, PageBookmark, PageBookmarkChanges, pageBookmarkChanges, PageBookmarkRepository, PageBookmarkThumbnail,
  PageBookmarkGallery } from 'shared'
import { ReaderChromeAppearance, DEFAULT_READER_CHROME_APPEARANCE } from '@reader-kit/ui'
import { ReaderImageMenuTarget, ReaderPagedSnapshot } from '@reader-kit/core'
import { ReaderGallerySettings, isNhReaderHorizontalContinuousMode, pagedPageGapVp, continuousPageGapVp } from 'shared'
import { ReaderCornerIndicators, NextNReaderStatusFontSize, NextNReaderStatusHeightVp } from './ReaderCornerIndicators'
import { connectReaderDisplay, ReaderDisplayState, readerImageEffects, ReaderBrightnessController } from 'shared'
import { ReaderTrialLayoutCommit, ReaderKeepScreenOn, ReaderTapAction, ReaderTapPolicy, ReaderTapZonePreviewRegion, ReaderRuntimePolicyIntent,
  ReaderCloseContext, ReaderModeControlParams } from '@reader-kit/ui'
import { common } from '@kit.AbilityKit'
import { window } from '@kit.ArkUI'
import { HdsNavDestination } from '@kit.UIDesignKit'
import { ReaderPagedSession, ReaderPagedFrame, ReaderUnitKey, ReaderInputPort, ReaderImageShareHost, ReaderLayout,
  ReaderObservedPosition, ReaderDisplayPolicy, ReaderPage, ReaderVariantPreference, ReaderAssetProvider, ReaderAsset, ReaderCancellation } from '@reader-kit/core'
import { ReaderEntryTransition, ReaderEntryTarget, ReaderEntryPhase, ReaderEntryRect, ReaderOpeningPreview,
  ReaderRootEntryHandoff, ReaderRootEntryHandoffHost } from '@reader-kit/ui'
import { ReaderLabSurface, ReaderSurface, ReaderTrialWindow, ReaderSystemBarController, readerEntryWindowReady, readerEntryStatusBarStyle, ReaderLabVisibilityState, connectReaderLabVisibility,
  ReaderLabAssetProbe, ReaderLabRequest, ReaderVolumeKeys, ReaderHostAction, ReaderMediaActions,
  ReaderHostStatus, ReaderObservationSink, ReaderPreferenceSink, ReaderActivitySink,
  ReaderHostSettings, ReaderExternalOpen, ReaderHostActions, ReaderVariantPolicy, ReaderCropPolicy,
  ReaderAutoReadPolicy, ReaderTemporaryVariantControl } from '@reader-kit/ui'
import { ReaderModeControl } from '../components/ReaderModeControl'
import { NextNReaderLabAdapter } from './NextNReaderLabAdapter'
import { ReaderLabShareProbe } from '@reader-kit/ui'
import { connectReaderPresentation, ReaderPresentationService, ReaderPresentationState, connectLayoutSafeArea,
  LayoutSafeAreaState, ThemeDisplayState, ThemeTokens, nextNHdsTitle, ReaderTrialOriginalProbe,
  ReaderTrialOriginalFacts, appSheetOptions, AppStrings, NhGalleryExternalOpenService,
  ReaderSuperResolutionService, CommentTranslationService, ComicVisualProviderSettings,
  ComicVisualProviderSettingsSnapshot, COMIC_VISUAL_ROUTE_LOCAL, COMIC_VISUAL_ROUTE_SELF_HOSTED,
  COMIC_VISUAL_ROUTE_KOHARU, COMIC_VISUAL_ROUTE_MANGA_WEB,
  COMIC_VISUAL_ROUTE_TORII, connectLanguageState, LanguageState, connectLlmSourceProfiles,
  LlmSourceProfilesState, connectMangaRenderingService, MangaRenderingServiceState, ComicTranslationRuntimeService,
  ReaderSelfHostedRehearsal,
  supportsMangaTranslation, ToriiFontCatalog, ToriiWholePageConfig, ToriiWholePageSecretStore,
  TORII_WHOLE_PAGE_SOURCE_REVISION, NhGalleryDetail, NhGalleryPage, NhTag } from 'shared'
import { NextNReaderOriginalProbeProvider } from './NextNReaderOriginalProbeProvider'
import { NextNReaderOriginalProbeCatalog } from './NextNReaderOriginalProbeCatalog'
import { ReaderSystemImageSaveHost } from '@reader-kit/ui'
import { NextNReaderImageFile, NextNReaderImageSaveDownload } from './NextNReaderImageSaveDownload'
import { connectThemeDisplay, NhReaderBackgroundMode, NhReaderMode, NhReaderSpreadLayout, ReaderSettingsRepository,
  NhReaderTapZoneResolver, isNhReaderContinuousMode, showNhReaderEntryDirection } from 'shared'
import { NextNReaderInitialPolicy } from './NextNReaderInitialPolicy'
import { connectNextNReaderLabContextProbe } from './NextNReaderLabContextProbe'
import { NextNReaderObservedProgress } from './NextNReaderObservedProgress'
import { connectNextNReaderObservedProgressProbe } from './NextNReaderObservedProgressProbe'
import { NextNReaderProgressWriteGate } from './NextNReaderProgressWriteGate'
import { NextNReaderProgressPersistence } from './NextNReaderProgressPersistence'
import { NextNReaderAutoReadSourceProbe } from './NextNReaderAutoReadSourceProbe'
import { NextNReaderHostRequest } from './NextNReaderHostRequest'
import { NextNProductionReaderDataSource } from './NextNReaderDataSource'
import { connectReaderOverlayNavigation, connectReaderThumbnailTransition, ReaderThumbnailTransitionState } from 'shared'
import {
  NextNReaderProductionFailureProbe,
  NextNReaderProductionFailureProbeProvider,
} from './NextNReaderProductionFailureProbe'
import { NextNReaderImageShareHost } from './NextNReaderImageShareHost'
import { NextNReaderRuntimePreferences } from './NextNReaderRuntimePreferences'
import {
  NextNReaderSuperResolutionConfiguration,
  NextNReaderSuperResolutionProvider,
} from './NextNReaderSuperResolutionProvider'
import {
  NextNReaderTranslationConfiguration,
  NextNReaderTranslationProvider,
} from './NextNReaderTranslationProvider'
import { connectNextNReaderTranslationProbe } from './NextNReaderTranslationProbe'
import { ReaderThumbnailTransitionCoordinator } from 'shared'

class NextNRootEntryHandoffHost implements ReaderRootEntryHandoffHost {
  private authorize: (entry: ReaderEntryTransition) => boolean
  private setTarget: (target: ReaderEntryTarget) => boolean
  private start: (arrived: (() => void) | null) => void
  private reveal: (commitReveal: () => void, finished: () => void) => void
  private notify: (page: number) => void

  constructor(authorize: (entry: ReaderEntryTransition) => boolean,
    setTarget: (target: ReaderEntryTarget) => boolean,
    start: (arrived: (() => void) | null) => void,
    reveal: (commitReveal: () => void, finished: () => void) => void,
    notify: (page: number) => void) {
    this.authorize = authorize
    this.setTarget = setTarget
    this.start = start
    this.reveal = reveal
    this.notify = notify
  }

  authorizeDeparture(entry: ReaderEntryTransition): boolean { return this.authorize(entry) }
  setOpeningTarget(target: ReaderEntryTarget): boolean { return this.setTarget(target) }
  startOpening(arrived: (() => void) | null): void { this.start(arrived) }
  revealOriginal(commitReveal: () => void, finished: () => void): void { this.reveal(commitReveal, finished) }
  notifyReaderImageReady(page: number): void { this.notify(page) }
}

// A continuous long press can address a visible neighbour without moving the reading anchor.
// Keep validation side-effect free for ArkUI. Only menu opening publishes its label target.
class NextNBookmarkSession extends ReaderPagedSession {
  pressedPage: number = -1
  private openOptions: MenuOptions | null = null
  private menuLabel: string = ''
  private menuItem: ReaderHostAction | undefined = undefined

  // ReaderChrome opens the native menu synchronously. A parent @Local update reaches
  // it too late. Bind both the current action copy and any refresh while it is open.
  bindItem(item: ReaderHostAction | undefined): void {
    this.menuItem = item
    if (item && this.openOptions) item.label = this.menuLabel
  }

  bindMenu(options: MenuOptions, label: string): void {
    this.openOptions = options
    this.menuLabel = label
    if (this.menuItem) this.menuItem.label = label
    const dismiss = options.onDisappear
    options.onDisappear = (): void => {
      // A previous menu may finish dismissing after another press on the same page.
      if (this.openOptions === options) {
        this.openOptions = null
        this.pressedPage = -1
      }
      dismiss?.()
    }
  }

  imageMenuSnapshot(target: ReaderImageMenuTarget): ReaderPagedSnapshot | null {
    const state = super.imageMenuSnapshot(target)
    this.pressedPage = state?.anchor?.sourceIndexHint ?? -1
    return state
  }
}

// ReaderHostActions.items() returns copies. Only the bookmark label in NextN's
// own menu needs the pressed target, which can differ from the progress anchor.
class NextNHostActions extends ReaderHostActions {
  private readonly session: ReaderPagedSession | null

  constructor(session: ReaderPagedSession | null, actions: ReaderHostAction[],
    request: (id: string, source: ReaderUnitKey, navigation: number, sourceIndex: number,
      target?: ReaderImageMenuTarget) => void) {
    super(actions, request)
    this.session = session
  }

  items(): ReaderHostAction[] {
    const items = super.items()
    if (this.session instanceof NextNBookmarkSession) {
      this.session.bindItem(items.find((item: ReaderHostAction): boolean => item.id === 'bookmark-page'))
    }
    return items
  }
}

@ComponentV2
export struct NextNReaderLabPage {
  @Local private safeMode: SafeModeState = connectSafeMode()
  @Local private bookmarkSheetShown: boolean = false
  @Local private bookmarkChanges: PageBookmarkChanges = pageBookmarkChanges
  @Local private pageBookmarks: PageBookmark[] = []
  @Local private bookmarkBusy: boolean = false
  @Local private bookmarksLoaded: boolean = false
  @Local private indicatorChromeVisible: boolean = false
  private statusBarContrast: NextNReaderStatusBarContrast = new NextNReaderStatusBarContrast()
  @Local private statusBarLightIcons: boolean | null = null
  private statusBarInteractionBusy: boolean = false
  @Local private gallerySettings: ReaderGallerySettings | null = null
  @Local private readerDisplay: ReaderDisplayState = connectReaderDisplay()
  private readerBrightness: ReaderBrightnessController = new ReaderBrightnessController()
  @Require @Param request: NextNReaderHostRequest
  /** Present only for an explicit Debug Lab route; production requests never carry probe fields. */
  @Param labRequest: ReaderLabRequest | null = null
  @Param entryTransition: ReaderEntryTransition | null = null
  @Param entryPhase: string = 'finished'
  /** Root departure is authorized by the host's current live claim. */
  @Param entryDepartureGuard: ((entryId: number) => boolean) | null = null
  /** Root proxy lands on reader-kit's actual selected image part. */
  @Param rootOwnedEntryTarget: boolean = false
  @Param managesTrialWindow: boolean = true
  /** Non-owned destination reads its sole parent Window owner. */
  @Param delegatedSystemBarStyle: window.SystemBarStyle | undefined = undefined
  /** The production overlay already owns HdsNavDestination and its lifecycle. */
  @Param embedded: boolean = false
  @Param externalRouteActive: boolean = false
  @Param hostClosing: boolean = false
  @Param windowPresentation: ReaderSystemBarController | null = null
  @Param hostSettingsAvailable: boolean = false
  @Event onSettingsSheetBack: () => boolean = (): boolean => false
  @BuilderParam settingsSheetContent: (scope: ReaderGallerySettings | null) => void = this.EmptySettingsSheetContent
  @Event onClose: (context: ReaderCloseContext | null, image: NhGalleryPage | null) => void = () => {}
  @Event onShown: () => void = () => {}
  @Event onReaderPresentationChanged: (chromeVisible: boolean, fullscreen: boolean, canvasDark: boolean) => void =
    () => {}
  @Event onRegisterBackRequest: (request: (() => boolean) | null) => void = () => {}
  @Event onPrepareClose: (context: ReaderCloseContext | null, image: NhGalleryPage | null) => Promise<boolean> =
    (): Promise<boolean> => Promise.resolve(true)
  @Event onPreparedClose: (context: ReaderCloseContext | null, image: NhGalleryPage | null,
    targetReady: boolean) => void = () => {}
  /** Host-neutral lifecycle notification; the embedding shell owns preview disposal. */
  @Event onEntrySettled: () => void = () => {}
  @Local private session: ReaderPagedSession | null = null
  private mediaActions: ReaderMediaActions = new ReaderMediaActions()
  @Local private labVisibility: ReaderLabVisibilityState = connectReaderLabVisibility()
  @Local private readerPresentation: ReaderPresentationState = connectReaderPresentation()
  @Local private readerThumbnailTransition: ReaderThumbnailTransitionState = connectReaderThumbnailTransition()
  @Local private chromeRepublishToken: number = 0
  @Local private tapZonePreviewRevision: number = 0
  @Local private themeDisplay: ThemeDisplayState = connectThemeDisplay()
  @Local private routeActive: boolean = false
  @Local private safeArea: LayoutSafeAreaState = connectLayoutSafeArea()
  private unitKey: ReaderUnitKey = new ReaderUnitKey('', '', '')
  private trialWindow: ReaderTrialWindow = new ReaderTrialWindow(null, true,
    (): ReaderEntryTransition | null => this.entryTransition,
    (): boolean => this.ownsTrialWindow() && this.rootWindowPresentationSettled())
  private keepScreenOn: ReaderKeepScreenOn | null = null
  @Local private closeRequested: boolean = false
  @Local private readerSettingsSheetShown: boolean = false
  @Local private presentationReady: boolean = false
  /** Exact Debug F2 rehearsal only; never enabled by normal Reader entries. */
  @Local private superResolutionRehearsalDiagnostic: boolean = false
  private volumeDisposed: boolean = false
  private input: ReaderInputPort = new ReaderInputPort()
  private volumeKeys: ReaderVolumeKeys = new ReaderVolumeKeys(this.input)
  private originalProbeEpoch: number = 0
  private originalProbe: NextNReaderOriginalProbeProvider | null = null
  private originalProbeHostClosed: boolean = false
  private observedProgress: NextNReaderObservedProgress = new NextNReaderObservedProgress()
  private progressWrites: NextNReaderProgressWriteGate = new NextNReaderProgressWriteGate()
  private progressEpoch: number = 0
  private progressPersistence: NextNReaderProgressPersistence | null = null
  private progressFlush: Promise<boolean> | null = null
  private entrySettledNotified: boolean = false
  private entryDirectionShown: boolean = false
  private rootEntryHandoff: ReaderRootEntryHandoff = new ReaderRootEntryHandoff()
  private enhancementInteractionTimer: number = -1
  private adapter: NextNReaderLabAdapter | null = null
  @Local private currentSourceIndex: number = -1
  @Local private translationRequestedPages: number[] = []
  @Local private translationReadyPages: number[] = []
  @Local private translationHiddenPages: number[] = []
  @Local private translationAutoFailedPages: number[] = []
  @Local private translationAutoEnabled: boolean = false
  @Local private translationBusyPage: number = -1
  @Local private translationErrorPage: number = -1
  @Local private translationPreferenceRevision: number = 0
  @Local private comicSourceLanguage: string = 'auto'
  @Local private comicTargetLanguage: string = ''
  @Local private comicRequireImage: boolean = true
  @Local private remotePageProfile: string = ''
  @Local private comicVisualRoute: string = COMIC_VISUAL_ROUTE_LOCAL
  @Local private toriiRuntimeProfileId: string = ''
  @Local private toriiRuntimeModelId: string = ''
  @Local private language: LanguageState = connectLanguageState()
  @Local private llmSources: LlmSourceProfilesState = connectLlmSourceProfiles()
  @Local private mangaRenderingService: MangaRenderingServiceState = connectMangaRenderingService()

  aboutToAppear(): void {
    if (this.request.productionSources && this.request.progressReadWrite && /^[1-9]\d*$/.test(this.request.work)) {
      this.gallerySettings = new ReaderGallerySettings(this.request.work)
      this.gallerySettings.openManualCrop = (): void => { this.openManualCrop() }
      this.gallerySettings.onCropReset = (): void => { this.resetManualCrop() }
      this.readerDisplay = this.gallerySettings.display
      this.readerPresentation = this.gallerySettings.mode
    } else {
      void this.readerDisplay.load(this.getUIContext().getHostContext() as common.UIAbilityContext)
    }
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext
    const production = this.request.productionSources === true
    const lab = this.labRequest
    // Mirror NextEReaderLabPage: release + production sources must build the
    // session (2026-09-22 197 defect: the release early-return left the reader
    // destination mounted with a null session and an empty body).
    if ((!context.applicationInfo.debug && !production) || (!production && lab === null)) return
    this.notifyEntrySettled()
    if (this.embedded) {
      this.onRegisterBackRequest((): boolean => {
        this.closeTrial()
        return true
      })
    }
    connectNextNReaderLabContextProbe().deliver(this.request.work, context)
    this.volumeDisposed = false
    this.rootEntryHandoff.reset()
    if (!this.request.readingChrome) void this.restorePresentation(context)
    this.keepScreenOn = new ReaderKeepScreenOn(context)
    if (this.request.readingChrome && this.ownsTrialWindow()) this.trialWindow.open(context)
    const adapter = this.request.productionSources === true
      ? new NextNReaderLabAdapter(context, new NextNProductionReaderDataSource(
        context,
        connectReaderOverlayNavigation().consumeDetailSeed(
          Number(this.request.work),
          this.request.routeEpoch ?? 0,
        ),
        this.request.archive ?? null,
      ), (): string => this.cropStrength())
      : new NextNReaderLabAdapter(context, undefined, (): string => this.cropStrength())
    this.adapter = adapter
    adapter.remotePreloadAllowed = (): boolean => readerRemotePreloadAllowed(this.readerPresentation.preloadWifiOnly)
    adapter.onLocalGallery = (downloaded: boolean): void => { this.localGallery = downloaded }
    adapter.manualCropRule = (page: ReaderPage) => this.manualCropMode() && !this.manualCropPaused ?
      this.manualCrop.rule(page.key) : undefined
    adapter.automaticCropEnabled = (): boolean => this.initialCropBorders()
    this.gazePageTurn.onStateChange((state: GazeTurnUiState): void => { this.gazeUiState = state })
    if (this.request.productionSources === true) this.restoreComicVisualRouteIdentity()
    const productionFailurePage: number = this.request.productionSources === true && context.applicationInfo.debug
      ? NextNReaderProductionFailureProbe.consume(this.request.work)
      : -1
    const productionProvider = productionFailurePage >= 0
      ? new NextNReaderProductionFailureProbeProvider(adapter, this.request.work, productionFailurePage)
      : adapter
    this.progressPersistence = new NextNReaderProgressPersistence(context, adapter)
    this.progressFlush = null
    this.progressEpoch = this.progressWrites.open(this.request.work, (pageIndex: number): Promise<void> => {
      const operation = this.progressPersistence?.save(
        this.request.work,
        this.request.progressReadWrite,
        pageIndex,
      ) ?? Promise.resolve()
      connectNextNReaderObservedProgressProbe().deliver(this.request.work, pageIndex)
      return operation
    })
    const imageShare = new NextNReaderImageShareHost(context, adapter)
    this.mediaActions = new ReaderMediaActions(
      lab === null ? imageShare : new ReaderLabShareProbe(imageShare, lab.shareProbe),
      new ReaderSystemImageSaveHost(context,
        (uri: string, path: string): Promise<void> => NextNReaderImageSaveDownload.download(uri, path)),
    )
    this.unitKey = new ReaderUnitKey('nh', this.request.work, this.request.work)
    // The probe observes the actual optional entry lifecycle, whether the host
    // labels the request as a Lab thumbnail trial or supplies a production entry.
    this.originalProbeEpoch = this.entryTransition !== null ?
      ReaderTrialOriginalProbe.consume(this.request.work, this.request.pageIndex) : 0
    if (this.originalProbeEpoch !== 0) {
      this.originalProbe = new NextNReaderOriginalProbeProvider(adapter, this.originalProbeEpoch,
        this.request.work, this.request.pageIndex)
      ReaderTrialOriginalProbe.bindFacts(this.originalProbeEpoch, (): ReaderTrialOriginalFacts => this.originalProbeFacts())
    }
    const catalog = this.originalProbeEpoch !== 0 && ReaderTrialOriginalProbe.read().unknownMetrics ?
      new NextNReaderOriginalProbeCatalog(adapter, this.request.work, this.request.pageIndex) : adapter
    const variantProvider = new NextNReaderSuperResolutionProvider(context, this.originalProbe ?? productionProvider,
      (): NextNReaderSuperResolutionConfiguration => this.superResolutionConfiguration(),
      (): string => this.cropStrength(),
      (page: ReaderPage, cancellation: ReaderCancellation): Promise<ReaderAsset> => adapter.preloadAsset(page, cancellation),
      (page: ReaderPage): number => this.enhancementTargetWidth(page))
    const translationProvider = new NextNReaderTranslationProvider(context, variantProvider,
      (page: ReaderPage): NextNReaderTranslationConfiguration => this.translationConfiguration(page),
      (): string => this.cropStrength(),
      (page: ReaderPage, cancellation: ReaderCancellation): Promise<ReaderAsset> => adapter.preloadAsset(page, cancellation))
    variantProvider.cropSource = (page: ReaderPage, path: string): ReaderImageCropSource => adapter.cropSource(page, path)
    translationProvider.cropSource = variantProvider.cropSource
    const assetProvider: ReaderAssetProvider = lab === null ? translationProvider :
      new ReaderLabAssetProbe(translationProvider, lab.thumbnailFailurePage,
        lab.informationProbe, this.request.readingChrome ? lab.failurePage : -1,
        lab.originalVariantProbe, lab.assetFailureMessage)
    const autoReadSourceHost = lab?.autoReadSourceProbe === 'delay-once'
      ? new NextNReaderAutoReadSourceProbe(adapter, lab.autoReadSourceProbe) : adapter
    const session = new NextNBookmarkSession(catalog, assetProvider, adapter, adapter, autoReadSourceHost)
    connectNextNReaderTranslationProbe().bindAction(context, this.request.work, (id: string): boolean => {
      const state = this.session?.snapshot()
      const source = state?.unit?.key
      const sourceIndex = state?.anchor?.sourceIndexHint ?? -1
      if (source === null || source === undefined || sourceIndex < 0) return false
      const revision = this.translationPreferenceRevision
      this.handleTranslationAction(id, source, state?.navigationRevision ?? -1, sourceIndex)
      return this.translationPreferenceRevision !== revision
    })
    if (this.request.readingChrome) void this.initializeSession(context, session)
    else this.session = session
  }

  private async initializeSession(context: common.UIAbilityContext, session: ReaderPagedSession): Promise<void> {
    try {
      await ReaderPresentationService.restore(context)
      if (this.volumeDisposed || this.closeRequested || this.hostClosing) return
      if (this.gallerySettings) {
        await this.gallerySettings.refresh(context)
        this.manualCrop = await ReaderManualCrop.load(context, this.gallerySettings)
          .catch((): ReaderManualCrop => new ReaderManualCrop())
        if (this.manualCrop.hasRules()) this.manualCropRevision += 1
      }
      const galleryId = Number(this.request.work)
      const initialPageIndex = await (this.progressPersistence?.restore(
        this.request.work,
        this.request.pageIndex,
        this.request.restoreSavedProgress ?? !(this.labRequest?.thumbnailEntry ?? false),
        this.request.progressReadWrite,
      ) ?? Promise.resolve(this.request.pageIndex))
      if (this.volumeDisposed || this.closeRequested || this.hostClosing) return
      const column = await ReaderSettingsRepository.columnMode(context,
        Number.isSafeInteger(galleryId) && galleryId > 0 ? galleryId : 0)
      if (this.volumeDisposed || this.closeRequested || this.hostClosing) return
      const policy = NextNReaderInitialPolicy.resolve(
        this.readerPresentation.snapshot(),
        column,
        this.labRequest?.entryLayoutOverride ?? null,
        this.labRequest?.entryDirectionOverride ?? null,
      )
      session.setPolicy(policy)
      this.request.pageIndex = initialPageIndex
      console.info(`[NextNReaderLab] initial_policy gallery=${galleryId} database=${context.databaseDir} column=${column} cover=${policy.firstPageAlone} layout=${policy.layout} axis=${policy.pagingAxis} direction=${policy.direction} spread=${policy.spreadLayout}`)
      this.presentationReady = true
      if (this.embedded) {
        // Pre-mount record must match the chrome the surface actually opens with
        // (initialChromeVisible below); the surface publishes its own initial value
        // on mount, so the host never keeps a contrary default here.
        this.onReaderPresentationChanged(false, this.readerPresentation.fullscreen, this.readerCanvasDark())
      }
      const superResolutionRecording = ReaderSelfHostedRehearsal.consumeSuperResolutionRecording()
      this.superResolutionRehearsalDiagnostic = superResolutionRecording
      // ReaderSurface opens on mount: never publish a default session and change it after first open.
      this.session = session
      // The load captures this session before awaiting RDB. Before publication it
      // would see null and leave both bookmark menus permanently disabled.
      void this.loadPageBookmarks()
      this.syncReaderActivity()
      if (superResolutionRecording) {
        void this.runSuperResolutionRecordingRehearsal(context)
      }
    } catch (_error) {
      console.warn('[NextNReaderLab] initial_reader_policy_unavailable')
      if (!this.volumeDisposed && !this.closeRequested && !this.hostClosing) this.closeTrial(true)
    }
  }

  /** Settings publish the authoritative host choice into the retained reader session. */
  @Monitor('readerPresentation.mode', 'readerPresentation.doublePageEnabled',
    'readerPresentation.spreadLayoutMode')
  private syncHostModePreferences(): void {
    if (!this.request.productionSources || this.session === null || this.closeRequested || this.hostClosing ||
      this.labRequest?.entryLayoutOverride || this.labRequest?.entryDirectionOverride) return
    const current = this.session.snapshot().policy
    const next = current.copy()
    NextNReaderInitialPolicy.applyMode(next, this.readerPresentation.mode, this.readerPresentation.doublePageEnabled)
    next.spreadLayout = this.readerPresentation.spreadLayoutMode === NhReaderSpreadLayout.SPLIT ? 'split' : 'joined'
    if (!current.equals(next)) this.session.setPolicy(next)
  }

  /** Debug-only, bounded snapshot evidence for the restricted F2 rehearsal. */
  private async logSuperResolutionRehearsalWindow(window: string): Promise<void> {
    for (let sample = 0; sample < 13; sample++) {
      if (this.volumeDisposed || this.closeRequested || this.hostClosing) return
      const snapshot = this.session?.snapshot()
      const frame = snapshot?.frames.find((candidate: ReaderPagedFrame): boolean =>
        candidate.part.sourceIndex === 2)
      const asset = frame?.asset
      console.info('[NextNReaderLab] super_resolution_rehearsal frame ' +
        `window=${window} sample=${sample} session_phase=${snapshot?.phase ?? 'none'} ` +
        `source=${frame?.part.sourceIndex ?? -1} slot=${frame?.slotId ?? -1} ` +
        `asset_phase=${asset?.phase ?? 'none'} variant=${asset?.variant ?? 'none'} ` +
        `asset_request=${asset?.assetRequestId ?? 0} retained_uri_length=${asset?.retainedUri.length ?? 0} ` +
        `retained_request=${asset?.retainedAssetRequestId ?? 0}`)
      if (sample < 12) {
        await new Promise<void>((resolve: () => void): void => { setTimeout(resolve, 125) })
      }
    }
  }

  private async runSuperResolutionRecordingRehearsal(context: common.UIAbilityContext): Promise<void> {
    const initialEnabled = ReaderPresentationService.snapshot().superResolutionEnabled
    const sourceIndex = this.request.pageIndex
    if (!initialEnabled || sourceIndex !== 2) {
      console.warn(`[NextNReaderLab] super_resolution_rehearsal skipped enabled=${initialEnabled} source=${sourceIndex}`)
      return
    }
    let enhancedDisplayed = false
    for (let attempt = 0; attempt < 60; attempt++) {
      const snapshot = this.session?.snapshot()
      enhancedDisplayed = snapshot?.phase === 'ready' && snapshot.anchor?.sourceIndexHint === 2 &&
        snapshot.frames.some((frame: ReaderPagedFrame): boolean => frame.part.sourceIndex === 2 &&
          frame.asset.variant === 'enhanced' && frame.asset.phase === 'displayed') === true
      if (enhancedDisplayed) break
      await new Promise<void>((resolve: () => void): void => { setTimeout(resolve, 500) })
    }
    if (!enhancedDisplayed) {
      console.warn('[NextNReaderLab] super_resolution_rehearsal precondition_not_met source=2 variant=enhanced')
      return
    }
    let disabled = false
    try {
      console.info('[NextNReaderLab] super_resolution_rehearsal precondition=enhanced source=2 enabled=true')
      await new Promise<void>((resolve: () => void): void => { setTimeout(resolve, 8500) })
      if (this.volumeDisposed || this.closeRequested || this.hostClosing) return
      await ReaderPresentationService.setSuperResolutionEnabled(context, false)
      disabled = true
      console.info('[NextNReaderLab] super_resolution_rehearsal phase=off source=2 enabled=false')
      await this.logSuperResolutionRehearsalWindow('off')
      await new Promise<void>((resolve: () => void): void => { setTimeout(resolve, 7000) })
    } catch (_error) {
      console.warn('[NextNReaderLab] super_resolution_rehearsal failed')
    } finally {
      if (!disabled) return
      try {
        await ReaderPresentationService.setSuperResolutionEnabled(context, true)
        console.info('[NextNReaderLab] super_resolution_rehearsal phase=on source=2 enabled=true')
        await this.logSuperResolutionRehearsalWindow('on')
        console.info('[NextNReaderLab] super_resolution_rehearsal gate precondition=enhanced source=2 enabled=true; ' +
          'phase=off source=2 enabled=false; phase=on source=2 enabled=true')
      } catch (_error) {
        console.warn('[NextNReaderLab] super_resolution_rehearsal restore_failed')
      }
    }
  }

  private openingPreview(): ReaderOpeningPreview | null {
    const pixels = this.readerThumbnailTransition.sourceSnapshot
    if ((this.readerThumbnailTransition.readerOpeningProxyVisible() ||
      (this.rootOwnedEntryTarget && this.readerThumbnailTransition.opening())) && pixels !== undefined) {
      return new ReaderOpeningPreview(pixels,
        new ReaderEntryRect(this.readerThumbnailTransition.proxyX, this.readerThumbnailTransition.proxyY,
          this.readerThumbnailTransition.proxyWidth, this.readerThumbnailTransition.proxyHeight),
        this.readerThumbnailTransition.openingProxyOpacity)
    }
    return null
  }

  private openingContentOpacity(): number {
    // After the root flight, shared entry opacity owns the selected-image reveal.
    // Suppressing that fade here would require a second, independent handoff.
    if (this.rootOwnedEntryTarget && (this.readerThumbnailTransition.waitingReaderContent() ||
      this.readerThumbnailTransition.openingHandoff())) return 1
    return this.readerThumbnailTransition.readerImageOpacity(this.request.pageIndex + 1)
  }

  private resolveTapZone(x: number, y: number, layout: ReaderLayout): ReaderTapAction {
    if (!this.presentationReady || this.volumeDisposed || this.closeRequested || this.hostClosing ||
      !this.hostRouteActive() || !this.labVisibility.foreground || this.session === null) return 'none'
    // The trial can change layout without changing the saved production mode.
    const continuous = layout === 'continuous'
    return NhReaderTapZoneResolver.resolve(
      continuous ? this.readerPresentation.tapZoneLayoutContinuous : this.readerPresentation.tapZoneLayoutPaged,
      continuous ? this.readerPresentation.tapZoneInvertContinuous : this.readerPresentation.tapZoneInvertPaged,
      x, y, 1, 1)
  }

  private tapZonePreviewRegions(): ReaderTapZonePreviewRegion[] {
    const continuous = this.session?.snapshot().policy.layout === 'continuous'
    return NhReaderTapZoneResolver.regions(
      continuous ? this.readerPresentation.tapZoneLayoutContinuous : this.readerPresentation.tapZoneLayoutPaged,
      continuous ? this.readerPresentation.tapZoneInvertContinuous : this.readerPresentation.tapZoneInvertPaged,
    ).map((region): ReaderTapZonePreviewRegion => new ReaderTapZonePreviewRegion(
      region.action, region.left, region.top, region.right, region.bottom))
  }

  @Monitor('readerPresentation.tapZoneLayoutPaged', 'readerPresentation.tapZoneInvertPaged',
    'readerPresentation.tapZoneLayoutContinuous', 'readerPresentation.tapZoneInvertContinuous')
  private onTapZoneSettingsChanged(): void {
    if (this.volumeDisposed || this.closeRequested || this.hostClosing ||
      this.session?.snapshot().phase !== 'ready') return
    this.tapZonePreviewRevision += 1
  }

  @Monitor('entryPhase', 'labVisibility.foreground')
  private notifyEntrySettled(): void {
    if (!this.labVisibility.foreground || this.entrySettledNotified ||
      (this.entryPhase !== 'finished' && this.entryPhase !== 'cancelled')) return
    if (this.entryPhase === 'cancelled' && this.rootOwnedEntryTarget && this.hostRouteActive() &&
      !this.closeRequested && !this.hostClosing) {
      // reader-kit can cancel after a deferred layout/asset check. Keep the
      // existing root flight alive, but never turn that cancellation into an
      // image-ready signal: only Reader's real visible-content observation may
      // release the opening placeholder.
      this.rootEntryHandoff.startCancelledFlight(this.entryTransition, this.hostRouteActive() && !this.closeRequested &&
        !this.hostClosing, this.rootEntryHandoffHost())
    }
    this.entrySettledNotified = true
    this.onEntrySettled()
  }

  @Computed
  private get rootEntryTarget(): ReaderEntryTarget | null { return this.entryTransition?.target ?? null }

  @Computed
  private get rootEntryPhase(): ReaderEntryPhase { return this.entryTransition?.phase ?? 'finished' }

  private rootEntryHandoffHost(): ReaderRootEntryHandoffHost {
    return new NextNRootEntryHandoffHost((entry: ReaderEntryTransition): boolean => this.entryDepartureGuard !== null &&
        this.entryDepartureGuard(entry.entryId),
      (target: ReaderEntryTarget): boolean => ReaderThumbnailTransitionCoordinator.setOpeningTarget(
        this.getUIContext(), this.request.work, target.contentRect.x, target.contentRect.y,
        target.contentRect.width, target.contentRect.height,
      ),
      (arrived: (() => void) | null): void => {
        ReaderThumbnailTransitionCoordinator.startOpening(this.getUIContext(), this.request.work, arrived ?? undefined)
      },
      (commitReveal: () => void, finished: () => void): void => {
        if (this.rootOwnedEntryTarget) {
          ReaderThumbnailTransitionCoordinator.revealRootOwnedOriginal(this.getUIContext(), commitReveal, finished)
        } else {
          this.getUIContext().animateTo({ duration: 140, curve: Curve.Linear, onFinish: finished }, commitReveal)
        }
      },
      (page: number): void => {
        ReaderThumbnailTransitionCoordinator.notifyReaderImageReady(this.getUIContext(), this.request.work, page)
      },
    )
  }

  @Monitor('rootEntryTarget', 'rootEntryPhase', 'readerThumbnailTransition.phase', 'labVisibility.foreground',
    'externalRouteActive', 'routeActive')
  private syncRootOwnedEntryTarget(): void {
    const entry = this.entryTransition
    if (this.rootOwnedEntryTarget && entry !== null) {
      const state = this.session?.snapshot()
      const frame = state?.frames.find((value): boolean => entry.matches(value.part))
      console.info(`[NextNReaderEntry] handoff id=${entry.entryId} phase=${entry.phase} ` +
        `root=${this.readerThumbnailTransition.phase} foreground=${this.labVisibility.foreground} ` +
        `active=${this.hostRouteActive()} selected=${state?.selectionId ?? -1} ` +
        `slot=${frame?.slotId ?? -1} request=${frame?.asset.requestId ?? -1} ` +
        `asset=${frame?.asset.assetRequestId ?? -1} assetPhase=${frame?.asset.phase ?? 'none'} ` +
        `observed=${state?.observedSelectionId ?? -1}`)
    }
    if (!this.labVisibility.foreground || !this.rootOwnedEntryTarget || entry === null || !this.hostRouteActive() ||
      this.closeRequested || this.hostClosing) {
      return
    }
    this.rootEntryHandoff.sync(entry, this.hostRouteActive() && !this.closeRequested && !this.hostClosing,
      this.readerThumbnailTransition.waitingReaderContent(), this.rootEntryHandoffHost(), this.session?.snapshot() ?? null)
  }


  private filterPreviewActive(): boolean {
    return this.readerSettingsSheetShown && this.readerDisplay.filterTabActive
  }

  private filterSheetDetent(): number | SheetSize {
    return this.filterPreviewActive() && this.readerDisplay.filterSheetHeight > 0
      ? this.readerDisplay.filterSheetHeight : SheetSize.MEDIUM
  }

  @Monitor('readerDisplay.settings', 'readerDisplay.preview', 'routeActive', 'labVisibility.foreground', 'closeRequested', 'hostClosing', 'externalRouteActive')
  private syncReaderBrightness(): void {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext
    this.readerBrightness.update(context, this.hostRouteActive() && this.labVisibility.foreground && this.request.readingChrome && !this.closeRequested && !this.hostClosing, this.readerDisplay.effective())
  }

  private restoreReaderBrightness(): void {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext
    this.readerBrightness.update(context, false, this.readerDisplay.settings)
  }
  aboutToDisappear(): void {
    this.statusBarContrast.cancel()
    if (this.readerSettingsSheetShown) this.readerDisplay.closePreview()
    this.restoreReaderBrightness()
    this.volumeDisposed = true
    this.smartKey.close()
    this.gazePageTurn.dispose()
    this.preloadMonitor?.dispose()
    this.preloadMonitor = null
    if (this.gallerySettings) {
      this.gallerySettings.openManualCrop = null
      this.gallerySettings.onCropReset = null
    }
    this.translationPreferenceRevision += 1
    this.translationBusyPage = -1
    this.adapter = null
    if (this.enhancementInteractionTimer >= 0) clearTimeout(this.enhancementInteractionTimer)
    this.enhancementInteractionTimer = -1
    ReaderSuperResolutionService.setInteractionPaused(false)
    if (this.embedded) this.onRegisterBackRequest(null)
    void this.finishProgressWrites()
    this.keepScreenOn?.close()
    this.entryTransition?.cancel()
    this.originalProbeHostClosed = true
    this.originalProbe?.close()
    if (this.originalProbeEpoch !== 0) ReaderTrialOriginalProbe.detachFacts(this.originalProbeEpoch)
    this.volumeKeys.close()
    if (this.ownsTrialWindow()) this.trialWindow.close()
  }

  private ownsTrialWindow(): boolean { return this.managesTrialWindow && !this.embedded }

  private rootWindowPresentationSettled(): boolean {
    if (this.volumeDisposed || this.closeRequested || this.hostClosing ||
      !this.hostRouteActive() || !this.labVisibility.foreground) return false
    const root = this.readerThumbnailTransition
    return root.galleryId !== this.request.work || !root.active() || root.presentationSettledFor(this.request.work)
  }

  @Monitor('entryPhase', 'readerThumbnailTransition.presentationEpoch', 'externalRouteActive', 'routeActive')
  private replayEntryWindowPresentation(): void {
    if (!this.ownsTrialWindow() || !this.request.readingChrome || !this.hostRouteActive() ||
      !readerEntryWindowReady(this.entryTransition, this.rootWindowPresentationSettled())) return
    this.trialWindow.open(this.getUIContext().getHostContext() as common.UIAbilityContext)
    this.chromeRepublishToken += 1
  }

  @Monitor('entryPhase', 'readerThumbnailTransition.presentationEpoch', 'externalRouteActive', 'routeActive',
    'labVisibility.foreground', 'session')
  private showEntryDirection(): void {
    if (!this.request.productionSources || !this.request.readingChrome || this.entryDirectionShown ||
      this.session === null || !readerEntryWindowReady(this.entryTransition, this.rootWindowPresentationSettled())) return
    this.entryDirectionShown = true
    const mode = NextNReaderInitialPolicy.modeForPolicy(this.session.snapshot().policy)
    showNhReaderEntryDirection(this.getUIContext(), mode)
  }

  private syncChromeVisible(visible: boolean): void {
    this.indicatorChromeVisible = visible
    if (this.embedded) this.onReaderPresentationChanged(visible, this.readerPresentation.fullscreen, this.windowCanvasDark())
  }


  private closeTrial(initializationFailed: boolean = false, suppliedContext: ReaderCloseContext | null = null): void {
    if (this.manualCropTarget) {
      this.closeManualCrop()
      return
    }
    if (this.closeRequested) return
    this.closeRequested = true
    const context: ReaderCloseContext | null = suppliedContext ?? (initializationFailed || this.session === null
      ? null : ReaderCloseContext.from(this.session.snapshot()))
    const image: NhGalleryPage | null = context === null ? null : this.adapter?.transitionPage(this.request.work,
      context.part.sourceIndex) ?? null
    const progressFlush = this.finishProgressWrites()
    if (this.embedded) {
      void this.onPrepareClose(context, image).then(async (targetReady: boolean): Promise<void> => {
        const saved = await progressFlush
        if (!saved) console.warn(`[NextNReaderLab] progress_flush_failed gallery=${this.request.work}`)
        if (this.hostRouteActive() || (initializationFailed && !this.volumeDisposed)) {
          this.onPreparedClose(context, image, targetReady)
        }
      })
      return
    }
    if (this.ownsTrialWindow()) this.trialWindow.close(async (): Promise<boolean> => {
      if (this.trialWindow.getCloseSystemAvoidAreaResult() === 'ready') {
        const ready = await ReaderTrialLayoutCommit.wait(this.getUIContext(), (): string =>
          this.safeArea.topAvoidHeight > 0 ? `${this.safeArea.topAvoidHeight}:${this.safeArea.bottomAvoidHeight}` : '',
          (): boolean => this.hostRouteActive() && this.labVisibility.foreground)
        console.info(`[ReaderTrialHost] standalone_close_layout_ready=${ready}`)
        return ready
      }
      return true
    }).then(async (): Promise<void> => {
      const saved = await progressFlush
      if (!saved) console.warn(`[NextNReaderLab] progress_flush_failed gallery=${this.request.work}`)
      if (this.hostRouteActive() || (initializationFailed && !this.volumeDisposed)) this.onClose(context, image)
    })
    else void progressFlush.then((saved: boolean): void => {
      if (!saved) console.warn(`[NextNReaderLab] progress_flush_failed gallery=${this.request.work}`)
      this.onClose(context, image)
    })
  }

  private finishProgressWrites(): Promise<boolean> {
    if (this.progressFlush !== null) return this.progressFlush
    this.progressWrites.seal(this.progressEpoch)
    this.progressFlush = this.progressWrites.flush(this.progressEpoch)
    return this.progressFlush
  }

  private originalProbeFacts(): ReaderTrialOriginalFacts {
    const facts = new ReaderTrialOriginalFacts()
    const entry = this.entryTransition
    facts.entryId = entry?.entryId ?? 0
    facts.entryPhase = entry?.phase ?? 'none'
    facts.layoutReady = entry?.target?.geometryReady ?? false
    facts.decodedReady = entry?.target?.decodedReady ?? false
    facts.hostActive = !this.originalProbeHostClosed && this.hostRouteActive() && this.labVisibility.foreground
    const state = this.session?.snapshot()
    if (state !== undefined) {
      facts.sessionPhase = state.phase
      facts.anchor = state.anchor?.sourceIndexHint ?? -1
      facts.navigationRevision = state.navigationRevision
      facts.selectionId = state.selectionId
      const frame = state.frames.find((value: ReaderPagedFrame): boolean => value.part.sourceIndex === facts.anchor)
      facts.slotId = frame?.slotId ?? 0
      facts.assetRequestId = frame?.asset.assetRequestId ?? 0
      facts.assetPhase = frame?.asset.phase ?? 'idle'
      facts.originalWidth = frame?.asset.page?.width ?? 0
      facts.originalHeight = frame?.asset.page?.height ?? 0
    }
    // layout/target facts do not assert that Index has revealed its trial overlay to the user.
    return facts
  }

  private readerCanvasDark(): boolean {
    if (this.readerPresentation.backgroundMode === NhReaderBackgroundMode.WHITE) return false
    if (this.readerPresentation.backgroundMode === NhReaderBackgroundMode.AUTO) return this.themeDisplay.effectiveDark
    return true
  }

  // Keep the navigation style and ReaderSurface on the same color. Index owns
  // the controller, including chrome visibility and entry/return ordering.
  private windowCanvasDark(): boolean {
    return this.readerPresentation.fullscreen ? this.readerCanvasDark() :
      (this.statusBarLightIcons ?? this.readerCanvasDark())
  }

  private canSampleStatusBar(): boolean {
    return this.request.productionSources === true && this.request.readingChrome && this.session !== null &&
      !this.readerPresentation.fullscreen && !this.indicatorChromeVisible && !this.statusBarInteractionBusy &&
      !this.readerSettingsSheetShown && !this.bookmarkSheetShown && this.safeArea.topAvoidHeight > 0 &&
      readerEntryWindowReady(this.entryTransition, this.rootWindowPresentationSettled()) &&
      !this.readerThumbnailTransition.opening()
  }

  private sampleStatusBar = async (current: () => boolean): Promise<void> => {
    if (!current() || !this.canSampleStatusBar()) return
    const light = await sampleReaderStatusBarLightIcons(this.getUIContext(), 'rkit-reading-surface',
      this.safeArea.topAvoidHeight, this.windowCanvasDark())
    if (current() && this.canSampleStatusBar() && this.statusBarLightIcons !== light) {
      this.statusBarLightIcons = light
    }
  }

  @Monitor('externalRouteActive', 'routeActive', 'labVisibility.foreground', 'hostClosing', 'closeRequested',
    'entryPhase', 'readerThumbnailTransition.phase', 'readerThumbnailTransition.presentationEpoch',
    'readerSettingsSheetShown', 'bookmarkSheetShown', 'indicatorChromeVisible', 'safeArea.topAvoidHeight', 'session')
  private updateStatusBarContrast(): void {
    if (this.canSampleStatusBar()) this.statusBarContrast.request(this.sampleStatusBar)
    else this.statusBarContrast.cancel()
  }

  // Mirror the legacy ReaderPage presentation monitors: a fullscreen/background
  // flip must reach the window through the surface's authoritative chrome event,
  // not wait for the next chrome toggle.
  @Monitor('readerPresentation.fullscreen', 'readerPresentation.backgroundMode',
    'themeDisplay.effectiveDark')
  syncReaderPresentationWindow(): void {
    this.chromeRepublishToken += 1
    this.statusBarLightIcons = null
    this.updateStatusBarContrast()
  }

  private readerCanvasBackground(): ResourceColor {
    if (this.readerPresentation.backgroundMode === NhReaderBackgroundMode.GRAY) return '#FF303030'
    if (this.readerPresentation.backgroundMode === NhReaderBackgroundMode.WHITE ||
      (this.readerPresentation.backgroundMode === NhReaderBackgroundMode.AUTO && !this.themeDisplay.effectiveDark)) {
      return '#FFFFFFFF'
    }
    return '#FF000000'
  }

  private readerCanvasForeground(): ResourceColor {
    return this.readerCanvasDark() ? '#FFFFFFFF' : '#FF000000'
  }

  @Local private enhancementWidthPx: number = 0
  @Local private enhancementHeightPx: number = 0

  private enhancementViewport(): NextNReaderSuperResolutionViewport | null {
    const policy = this.session?.snapshot().policy
    if (policy === undefined) return null
    const surfaceWidth = this.enhancementWidthPx || this.safeArea.mainWindowWidthPx
    const width = policy.layout === 'continuous' && policy.continuousAxis === 'vertical' ?
      Math.round(surfaceWidth * this.readerPresentation.webtoonWidth / 100) : surfaceWidth
    const height = this.enhancementHeightPx || this.safeArea.mainWindowHeightPx
    return new NextNReaderSuperResolutionViewport(width, height, policy)
  }

  private enhancementViewportIdentity(): string {
    const viewport = this.enhancementViewport()
    return viewport === null ? '' :
      `${viewport.identity()}:${this.readerPresentation.mode}:${this.readerPresentation.doublePageEnabled}:${this.readerPresentation.spreadLayoutMode}`
  }

  private enhancementTargetWidth(page: ReaderPage): number {
    const snapshot = this.session?.snapshot()
    if (snapshot === undefined) return 0
    const viewport = this.enhancementViewport()
    const item = snapshot.window.find((candidate): boolean => candidate.frames.some((frame: ReaderPagedFrame): boolean =>
      frame.part.sourceIndex === page.sourceIndex && frame.part.unit.equals(page.unit)))
    return viewport?.targetWidth(page, item?.frames ?? snapshot.frames) ?? 0
  }

  @Local private sessionSuperResolution: boolean | null = null
  @Local private installedSessionModel: string = ''
  @Local private enhancementModels: ReaderEnhancementModelsState = connectReaderEnhancementModels()
  private sessionModelCheck: number = 0

  private enhancementEnabled(): boolean {
    return this.presentationReady && (this.sessionSuperResolution ?? this.readerPresentation.superResolutionEnabled)
  }

  private canToggleSession(): boolean {
    // Saved off removes the badge. Session off retains the same long-press target until exit.
    return this.readerPresentation.superResolutionEnabled && this.request.productionSources === true &&
      this.readerPresentation.superResolutionModel === this.installedSessionModel
  }

  @Monitor('readerPresentation.superResolutionEnabled', 'readerPresentation.superResolutionModel')
  private resetSessionModel(): void {
    this.sessionSuperResolution = null
    this.refreshSessionModel()
  }

  @Monitor('presentationReady', 'readerSettingsSheetShown', 'enhancementModels.revision')
  private refreshSessionModel(): void {
    const generation = ++this.sessionModelCheck
    if (!this.presentationReady || this.readerSettingsSheetShown || !this.request.productionSources) return
    const model = this.readerPresentation.superResolutionModel
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext
    ReaderSuperResolutionModelService.isInstalled(context, model).then((ok: boolean): void => {
      if (generation === this.sessionModelCheck) this.installedSessionModel = ok ? model : ''
    }).catch((): void => {
      if (generation === this.sessionModelCheck) this.installedSessionModel = ''
    })
  }

  private toggleSession(): void {
    if (!this.canToggleSession() || !this.hostRouteActive() || this.hostClosing || this.closeRequested) return
    this.sessionSuperResolution = !this.enhancementEnabled()
    this.showHostActionUnavailable(this.sessionSuperResolution ? 'reader_super_resolution_session_enabled' :
      'reader_super_resolution_session_disabled')
  }

  private superResolutionConfiguration(): NextNReaderSuperResolutionConfiguration {
    return new NextNReaderSuperResolutionConfiguration(
      this.enhancementEnabled(),
      this.readerPresentation.superResolutionModel,
      this.readerPresentation.superResolutionMaxHeight,
      this.readerPresentation.superResolutionInputPercent,
      this.readerPresentation.superResolutionInputPercent < 0 ? this.enhancementViewportIdentity() : '',
    )
  }

  private superResolutionIdentity(): string {
    return this.superResolutionConfiguration().identity()
  }

  private translationSourceLanguage(): string {
    if (this.comicSourceLanguage !== 'auto') {
      return this.comicSourceLanguage
    }
    const detail: NhGalleryDetail | null = this.adapter?.progressDetail(this.request.work) ?? null
    if (detail === null) return 'auto'
    for (let index: number = 0; index < detail.tags.length; index++) {
      const tag: NhTag = detail.tags[index]
      const namespace = tag.type.trim().toLowerCase()
      const language = tag.name.trim()
      if ((namespace === 'language' || namespace === 'languages') && language.length > 0 &&
        language.toLowerCase() !== 'translated') return language
    }
    return 'auto'
  }

  private translationConfiguration(_page: ReaderPage): NextNReaderTranslationConfiguration {
    const targetLanguage = (this.comicTargetLanguage || CommentTranslationService.targetLanguage())
    const projectId = `nh-reader-${this.request.work}-${targetLanguage}`
    if (!this.request.productionSources || targetLanguage.length === 0) {
      return new NextNReaderTranslationConfiguration(false, '', '', 'auto', '', 0, '', 0)
    }
    if (this.comicVisualRoute === COMIC_VISUAL_ROUTE_KOHARU ||
      this.comicVisualRoute === COMIC_VISUAL_ROUTE_MANGA_WEB) {
      return new NextNReaderTranslationConfiguration(this.remotePageProfile.length > 0,
        projectId, targetLanguage, 'auto', this.remotePageProfile, 1, 'server-default', 0)
    }
    if (this.comicVisualRoute === COMIC_VISUAL_ROUTE_TORII) {
      return new NextNReaderTranslationConfiguration(
        this.toriiRuntimeProfileId.length > 0 && this.toriiRuntimeModelId.length > 0,
        projectId, targetLanguage, this.translationSourceLanguage(), this.toriiRuntimeProfileId,
        TORII_WHOLE_PAGE_SOURCE_REVISION, this.toriiRuntimeModelId, 0)
    }
    const binding = this.llmSources.mangaBinding
    const profile = binding.configured() ? this.llmSources.findById(binding.sourceProfileId) : null
    const rendererReady = this.comicVisualRoute !== COMIC_VISUAL_ROUTE_SELF_HOSTED ||
      (this.mangaRenderingService.initialized && this.mangaRenderingService.enabled)
    const enabled = profile !== null && supportsMangaTranslation(profile, this.comicRequireImage, binding.modelId) && rendererReady
    // The runtime writes its own provider-qualified identity into the result
    // page; match that exact convention so a produced result is not rejected
    // as stale. The legacy Reader uses the same qualified form.
    const runtimeProfileId: string = profile === null
      ? ''
      : 'llm-source:' + profile.sourceProfileId + ':r' + profile.sourceRevision
    return new NextNReaderTranslationConfiguration(enabled, projectId, targetLanguage,
      this.translationSourceLanguage(), runtimeProfileId, profile?.sourceRevision ?? 0,
      binding.modelId, this.comicVisualRoute === COMIC_VISUAL_ROUTE_SELF_HOSTED &&
        this.mangaRenderingService.enabled ? this.mangaRenderingService.selectionEpoch : 0)
  }

  private translationFrame(sourceIndex: number): ReaderPagedFrame | null {
    return this.session?.snapshot().frames.find(
      (frame: ReaderPagedFrame): boolean => frame.part.sourceIndex === sourceIndex,
    ) ?? null
  }

  private translationWindowFrame(sourceIndex: number): ReaderPagedFrame | null {
    const state = this.session?.snapshot()
    if (state === null || state === undefined) return null
    for (const item of state.window) {
      const frame = item.frames.find(
        (candidate: ReaderPagedFrame): boolean => candidate.part.sourceIndex === sourceIndex,
      )
      if (frame !== undefined) return frame
    }
    return null
  }

  private translationPage(sourceIndex: number): ReaderPage | null {
    const framePage = this.translationWindowFrame(sourceIndex)?.asset.page
    if (framePage !== null && framePage !== undefined) return framePage
    return this.session?.snapshot().pageMetadata.find(
      (page: ReaderPage): boolean => page.sourceIndex === sourceIndex,
    ) ?? null
  }

  private translationIdentity(sourceIndex: number): string {
    const page = this.translationPage(sourceIndex)
    return page === null || page === undefined ? '' : this.translationConfiguration(page).identity()
  }

  private pageIncluded(values: number[], sourceIndex: number): boolean {
    return values.includes(sourceIndex)
  }

  private includePage(values: number[], sourceIndex: number): number[] {
    return values.includes(sourceIndex) ? values : values.concat([sourceIndex])
  }

  private excludePage(values: number[], sourceIndex: number): number[] {
    return values.filter((value: number): boolean => value !== sourceIndex)
  }

  private processingPreference(page: ReaderPage, automatic: boolean): ReaderVariantPreference {
    const index = page.sourceIndex
    const requested = this.pageIncluded(this.translationRequestedPages, index) ||
      (this.translationAutoEnabled && automatic && !this.pageIncluded(this.translationAutoFailedPages, index))
    const identity = this.translationConfiguration(page).identity()
    if (requested && !this.pageIncluded(this.translationHiddenPages, index) && identity.length > 0) {
      return new ReaderVariantPreference('translated', identity)
    }
    const enhancement = this.superResolutionConfiguration()
    return enhancement.enabled ? new ReaderVariantPreference('enhanced', enhancement.identity()) : new ReaderVariantPreference()
  }

  private variantPreference(sourceIndex: number): ReaderVariantPreference {
    const translationRequested = this.pageIncluded(this.translationRequestedPages, sourceIndex) ||
      (this.translationAutoEnabled && sourceIndex === this.currentSourceIndex &&
        !this.pageIncluded(this.translationAutoFailedPages, sourceIndex))
    const identity = this.translationIdentity(sourceIndex)
    if (translationRequested && !this.pageIncluded(this.translationHiddenPages, sourceIndex) && identity.length > 0) {
      return new ReaderVariantPreference('translated', identity)
    }
    const enhancement = this.superResolutionConfiguration()
    return enhancement.enabled
      ? new ReaderVariantPreference('enhanced', enhancement.identity())
      : new ReaderVariantPreference()
  }

  @Monitor('bookmarkChanges.revision')
  private async loadPageBookmarks(): Promise<void> {
    const session = this.session
    if (!session || !this.request.productionSources || !this.request.progressReadWrite ||
      this.bookmarkChanges.restoring) return
    const gid = this.request.work
    const restore = PageBookmarkRepository.restoreRevision
    const current = (): boolean => session === this.session && this.request.work === gid &&
      !this.volumeDisposed && !this.hostClosing && !this.closeRequested &&
      !this.bookmarkChanges.restoring && restore === PageBookmarkRepository.restoreRevision
    try {
      const rows = await PageBookmarkRepository.list(this.getUIContext().getHostContext() as common.UIAbilityContext, gid)
      if (!current()) return
      this.pageBookmarks = rows
      this.bookmarksLoaded = true
      const position = session.snapshot().observedPosition()
      if (position) this.fillBookmarkImages(position)
    } catch (_) {
      if (current()) this.bookmarkError()
    }
  }

  private bookmarkError(): void {
    this.getUIContext().getPromptAction().showToast({ message: AppStrings.get('page_bookmark_failed') })
  }

  private writableBookmarks(): boolean {
    return !this.safeMode.restricted() && this.request.productionSources === true &&
      this.request.progressReadWrite && !this.bookmarkChanges.restoring &&
      this.hostRouteActive() && this.labVisibility.foreground && !this.closeRequested && !this.hostClosing && !this.volumeDisposed
  }

  private fillBookmarkImages(position: ReaderObservedPosition): void {
    if (!this.pageBookmarks.length || !this.writableBookmarks() || !position.anchor.unit.equals(this.unitKey)) return
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext
    for (const index of position.displayedSourceIndexes) {
      const mark = this.pageBookmarks.find((row: PageBookmark): boolean => row.pageIndex === index)
      if (!mark) continue
      const frame = this.translationWindowFrame(index) ?? this.translationFrame(index)
      if (!frame || frame.asset.phase !== 'displayed' || frame.asset.kind !== 'original' ||
        !frame.part.unit.equals(this.unitKey) || mark.pageKey !== frame.part.pageKey) continue
      void PageBookmarkThumbnail.fill(context, mark, this.bookmarkSource(frame))
    }
  }

  private bookmarkSource(frame: ReaderPagedFrame): string {
    const source = frame.asset.saveUri
    if (source.startsWith('file://') || source.startsWith('/')) return source
    if (frame.asset.variant === 'default' || frame.asset.variant === 'original') return frame.asset.uri
    return ''
  }

  private bookmarkLabel(index: number): string {
    return AppStrings.get(this.pageBookmarks.some((mark: PageBookmark): boolean => mark.pageIndex === index) ?
      'page_bookmark_remove' : 'page_bookmark_add')
  }

  // Keep the existing toolbar layout. Only compactMoreActions exposes reader-kit's image submenu.
  private bookmarkAppearance(): ReaderChromeAppearance {
    if (!this.request.productionSources) return DEFAULT_READER_CHROME_APPEARANCE
    const blur = this.readerPresentation.readerControlBlur
    return {
      disableControlBlur: !blur,
      applyInformationDialogSurface: (options: AlertDialogParam): void => {
        applyReaderInformationMaterial(options, blur)
      },
      resolveImageContextMenuOptions: (options: ContextMenuOptions): ContextMenuOptions => {
        // ReaderChrome passes through the dismissal bound by resolveMenuOptions for this press.
        applyReaderMaterial(options, blur)
        return options
      },
      bottomHeight: DEFAULT_READER_CHROME_APPEARANCE.bottomHeight, sliderHeight: DEFAULT_READER_CHROME_APPEARANCE.sliderHeight,
      controlsHeight: DEFAULT_READER_CHROME_APPEARANCE.controlsHeight,
      controlsPadding: DEFAULT_READER_CHROME_APPEARANCE.controlsPadding,
      columnSpacing: DEFAULT_READER_CHROME_APPEARANCE.columnSpacing,
      topActionSpacing: DEFAULT_READER_CHROME_APPEARANCE.topActionSpacing,
      fixedCounterSides: DEFAULT_READER_CHROME_APPEARANCE.fixedCounterSides,
      mediaActionsInMenu: DEFAULT_READER_CHROME_APPEARANCE.mediaActionsInMenu,
      spreadControlsLeading: DEFAULT_READER_CHROME_APPEARANCE.spreadControlsLeading, compactMoreActions: true,
      resolveMenuOptions: (options: MenuOptions): MenuOptions => {
        const session = this.session
        if (session instanceof NextNBookmarkSession &&
          (options.placement === Placement.BottomLeft || options.placement === Placement.BottomRight)) {
          const state = session.snapshot()
          const index = options.placement === Placement.BottomLeft && session.pressedPage >= 0 ?
            session.pressedPage : state.anchor?.sourceIndexHint ?? this.currentSourceIndex
          session.bindMenu(options, state.policy.layout === 'spread' ?
            AppStrings.get('page_bookmark_action') : this.bookmarkLabel(index))
        }
        return readerMenuOptions(options, blur)
      },
    }
  }

  private async togglePageBookmark(source: ReaderUnitKey, navigation: number, index: number,
    target?: ReaderImageMenuTarget): Promise<void> {
    const session = this.session
    if (!session || !this.writableBookmarks() || this.bookmarkBusy || !this.bookmarksLoaded) return
    const snapshot = (): ReaderPagedSnapshot | null => target ? session.imageMenuSnapshot(target) : session.snapshot()
    const state = snapshot()
    if (!state || !state.unit?.key.equals(source) || state.navigationRevision !== navigation ||
      state.anchor?.sourceIndexHint !== index || !source.equals(this.unitKey)) return
    const revision = PageBookmarkRepository.restoreRevision
    this.bookmarkBusy = true
    try {
      let pageIndex = index
      if (state.policy.layout === 'spread' && state.frames.length === 2) {
        const left = state.frames[0].part.sourceIndex
        const right = state.frames[1].part.sourceIndex
        try {
          // An empty color is rejected as an invalid parameter on device before either side appears.
          const result = await this.getUIContext().getPromptAction().showActionMenu({
            title: AppStrings.get('page_bookmarks'),
            buttons: [
              { text: AppStrings.get('page_bookmark_left') + ' P' + (left + 1) + ' · ' + this.bookmarkLabel(left), color: $r('sys.color.font_primary') },
              { text: AppStrings.get('page_bookmark_right') + ' P' + (right + 1) + ' · ' + this.bookmarkLabel(right), color: $r('sys.color.font_primary') },
            ],
          })
          if (result.index !== 0 && result.index !== 1) return
          pageIndex = result.index === 0 ? left : right
        } catch (error) {
          const code = (error as BusinessError).code
          if (code === 401 || code === 100001) this.bookmarkError()
          return
        }
      }
      const current = snapshot()
      if (!current || current.navigationRevision !== navigation || !current.unit?.key.equals(source) ||
        current.topologyRevision !== state.topologyRevision || !this.writableBookmarks() ||
        revision !== PageBookmarkRepository.restoreRevision) return
      const frame = current.frames.find((f: ReaderPagedFrame): boolean => f.part.sourceIndex === pageIndex &&
        f.part.unit.equals(source) && f.asset.kind === 'original' && f.asset.phase === 'displayed')
      if (!frame || !frame.part.pageKey) return
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext
      const old = this.pageBookmarks.find((mark: PageBookmark): boolean => mark.pageIndex === pageIndex)
      if (old) await PageBookmarkRepository.remove(context, [old])
      else {
        // This validated frame can leave the viewport before the async list read completes.
        const uri = this.bookmarkSource(frame)
        await PageBookmarkRepository.add(context, source.work, pageIndex, frame.part.pageKey,
          (mark: PageBookmark): void => { void PageBookmarkThumbnail.fill(context, mark, uri) })
      }
      // The observer may have delivered an earlier snapshot. Read once behind
      // the committed edit, including removal. Unrelated revisions cannot delay exit.
      if (session === this.session && revision === PageBookmarkRepository.restoreRevision) {
        await this.loadPageBookmarks()
      }
    } catch (_) {
      this.bookmarkError()
    } finally { this.bookmarkBusy = false }
  }

  @Builder
  private BookmarkSheet() {
    PageBookmarkGallery({
      active: this.bookmarkSheetShown && this.writableBookmarks(),
      blurEnabled: this.readerPresentation.readerControlBlur,
      marks: this.pageBookmarks,
      missingImage: (mark: PageBookmark, visible: () => boolean): void => {
        const session = this.session
        const unit = this.unitKey
        const active = (): boolean => visible() && this.bookmarkSheetShown && this.writableBookmarks() &&
          session === this.session && mark.gid === this.request.work && session?.snapshot().unit?.key.equals(unit) === true
        if (!active()) return
        const uri = this.adapter?.bookmarkFile(unit, mark.pageIndex, mark.pageKey)
        if (uri) void PageBookmarkThumbnail.fill(this.getUIContext().getHostContext() as common.UIAbilityContext,
          mark, uri, active)
      },
      close: (): void => { this.bookmarkSheetShown = false },
      openPage: (mark: PageBookmark): void => {
        const state = this.session?.snapshot()
        if (state && this.bookmarkSheetShown && mark.gid === this.request.work && this.writableBookmarks() &&
          this.session?.seekSource(mark.pageIndex, this.unitKey, state.navigationRevision)) {
          this.bookmarkSheetShown = false
        } else {
          this.bookmarkError()
        }
      },
    })
  }

  @Local private copyBusy: boolean = false

  private async copyPage(source: ReaderUnitKey, navigation: number, index: number,
    pressed?: ReaderImageMenuTarget): Promise<void> {
    const session = this.session
    if (!session || this.copyBusy || !this.readerInputActive()) return
    const snapshot = (): ReaderPagedSnapshot | null => pressed ? session.imageMenuSnapshot(pressed) : session.snapshot()
    const state = snapshot()
    if (!state || !state.unit?.key.equals(source) || state.navigationRevision !== navigation ||
      state.anchor?.sourceIndexHint !== index) return
    this.copyBusy = true
    const local = new NextNReaderImageFile()
    try {
      let choice: ReaderImageSaveChoice = 'current'
      if (state.policy.layout === 'spread' && state.frames.length === 2) {
        try {
          const result = await this.getUIContext().getPromptAction().showActionMenu({
            title: AppStrings.get('reader_copy_page_image'),
            buttons: [
              { text: AppStrings.get('page_bookmark_left'), color: $r('sys.color.font_primary') },
              { text: AppStrings.get('page_bookmark_right'), color: $r('sys.color.font_primary') },
            ],
          })
          if (result.index !== 0 && result.index !== 1) return
          choice = result.index === 0 ? 'left' : 'right'
        } catch (_) { return }
      }
      const target = ReaderImageSaveTarget.from(state, choice)
      if (!target) throw new Error('reader_copy_unavailable')
      const current = (): boolean => {
        if (this.session !== session || !this.readerInputActive()) return false
        const next = snapshot()
        return next !== null && next.topologyRevision === state.topologyRevision &&
          ReaderImageSaveTarget.from(next, choice)?.equals(target) === true
      }
      if (!current()) return
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext
      const path = await local.prepare(target.items[0].uri, context.cacheDir)
      if (!current()) return
      const file = await fileIo.open(path, fileIo.OpenMode.READ_ONLY)
      try {
        const decoder = image.createImageSource(file.fd)
        try {
          const pixels = await decoder.createPixelMap()
          try {
            if (!current()) return
            const data = pasteboard.createData(pasteboard.MIMETYPE_PIXELMAP, pixels)
            const property = data.getProperty()
            property.shareOption = pasteboard.ShareOption.LOCALDEVICE
            data.setProperty(property)
            await pasteboard.getSystemPasteboard().setData(data)
          } finally { await pixels.release() }
        } finally { await decoder.release() }
      } finally { await fileIo.close(file) }
      if (current()) this.showHostActionUnavailable('reader_page_image_copied')
    } catch (_) {
      if (this.session === session && this.readerInputActive()) this.showHostActionUnavailable('reader_page_image_action_failed')
    } finally {
      local.release()
      this.copyBusy = false
    }
  }

  private hostActions(): ReaderHostAction[] {
    const actions = this.translationActions()
    if (this.request.productionSources && this.request.progressReadWrite) {
      const enabled = this.bookmarksLoaded && !this.bookmarkBusy && !this.bookmarkChanges.restoring
      actions.push(new ReaderHostAction('bookmark-page', this.bookmarkLabel(this.currentSourceIndex), enabled, false, false, 'page'))
      const count = this.pageBookmarks.length
      actions.push(new ReaderHostAction('page-bookmarks', AppStrings.get('page_bookmarks') +
        ' (' + count + ')', enabled))
    }
    if (this.request.productionSources && this.request.readingChrome) {
      actions.push(new ReaderHostAction('copy-page', AppStrings.get('reader_copy_page_image'),
        !this.copyBusy, false, false, 'page'))
    }
    return actions
  }

  private handleHostAction(id: string, source: ReaderUnitKey, navigation: number, sourceIndex: number,
    target?: ReaderImageMenuTarget): void {
    if (this.request.readingChrome && (!this.readerInputActive() || this.safeMode.restricted())) return
    if (id === 'copy-page') {
      void this.copyPage(source, navigation, sourceIndex, target)
    } else if (id === 'bookmark-page') {
      void this.togglePageBookmark(source, navigation, sourceIndex, target)
    } else if (id === 'page-bookmarks') {
      if (!this.bookmarkBusy && this.writableBookmarks() && this.currentTranslationTarget(source, navigation, sourceIndex)) {
        this.bookmarkSheetShown = true
        void this.loadPageBookmarks()
      }
    } else this.handleTranslationAction(id, source, navigation, sourceIndex)
  }

  private translationActions(): ReaderHostAction[] {
    if (!this.request.productionSources || this.currentSourceIndex < 0) return []
    const hidden = this.pageIncluded(this.translationHiddenPages, this.currentSourceIndex)
    const translated = !hidden &&
      (this.translationFrame(this.currentSourceIndex)?.asset.phase === 'displayed' &&
        this.translationFrame(this.currentSourceIndex)?.asset.variant === 'translated')
    const label = translated ? AppStrings.get('reader_comic_translation_show_original') :
      hidden ? AppStrings.get('reader_comic_translation_show_result') :
        AppStrings.get('reader_comic_translation_action')
    const configured = this.translationIdentity(this.currentSourceIndex).length > 0
    return [
      new ReaderHostAction('translate-page', label, configured || translated || hidden,
        translated, this.translationBusyPage >= 0),
      new ReaderHostAction('translate-auto', AppStrings.get('reader_comic_translation_auto'), configured,
        this.translationAutoEnabled, this.translationBusyPage >= 0),
    ]
  }

  private currentTranslationTarget(source: ReaderUnitKey, navigation: number, sourceIndex: number): boolean {
    const state = this.session?.snapshot()
    return state?.phase === 'ready' && state.unit?.key.equals(source) === true &&
      state.navigationRevision === navigation && state.anchor?.sourceIndexHint === sourceIndex
  }

  private handleTranslationAction(id: string, source: ReaderUnitKey, navigation: number, sourceIndex: number): void {
    if (!this.currentTranslationTarget(source, navigation, sourceIndex)) return
    if (id === 'translate-auto') {
      this.toggleTranslationAuto(sourceIndex)
      return
    }
    if (id !== 'translate-page' || this.translationBusyPage >= 0) return
    const hidden = this.pageIncluded(this.translationHiddenPages, sourceIndex)
    // A hidden page keeps its translated plan, so the frame variant alone would
    // keep reading as "translated shown" and the action could never re-show it.
    // Hidden therefore takes priority, matching the legacy Reader label.
    const translated = !hidden &&
      (this.translationFrame(sourceIndex)?.asset.phase === 'displayed' &&
        this.translationFrame(sourceIndex)?.asset.variant === 'translated')
    if (translated) {
      this.translationHiddenPages = this.includePage(this.translationHiddenPages, sourceIndex)
      this.translationRequestedPages = this.excludePage(this.translationRequestedPages, sourceIndex)
    } else {
      this.translationHiddenPages = this.excludePage(this.translationHiddenPages, sourceIndex)
      this.translationAutoFailedPages = this.excludePage(this.translationAutoFailedPages, sourceIndex)
      this.translationRequestedPages = this.includePage(this.translationRequestedPages, sourceIndex)
      this.translationBusyPage = sourceIndex
      this.translationErrorPage = -1
    }
    if (hidden) this.translationRequestedPages = this.includePage(this.translationRequestedPages, sourceIndex)
    this.translationPreferenceRevision += 1
  }

  private toggleTranslationAuto(sourceIndex: number): void {
    if (this.translationBusyPage >= 0) return
    if (this.translationAutoEnabled) {
      this.translationAutoEnabled = false
      this.translationPreferenceRevision += 1
      return
    }
    if (this.translationIdentity(sourceIndex).length === 0) return
    this.getUIContext().showAlertDialog({
      title: AppStrings.get('reader_comic_translation_auto'),
      message: AppStrings.get('reader_comic_translation_auto_confirm'),
      primaryButton: { value: AppStrings.get('common_cancel'), action: (): void => {} },
      secondaryButton: {
        value: AppStrings.get('common_on'),
        action: (): void => {
          this.translationAutoFailedPages = []
          this.translationHiddenPages = this.excludePage(this.translationHiddenPages, sourceIndex)
          this.translationAutoEnabled = true
          if (this.translationFrame(sourceIndex)?.asset.variant !== 'translated') this.translationBusyPage = sourceIndex
          this.translationPreferenceRevision += 1
        },
      },
    })
  }

  private handleVariantSelection(sourceIndex: number, preference: ReaderVariantPreference,
    result: 'changed' | 'unchanged' | 'unavailable' | 'stale'): void {
    if (preference.variant !== 'translated') return
    if (this.translationBusyPage === sourceIndex) this.translationBusyPage = -1
    if (result === 'changed' || result === 'unchanged') {
      this.translationRequestedPages = this.includePage(this.translationRequestedPages, sourceIndex)
      this.translationReadyPages = this.includePage(this.translationReadyPages, sourceIndex)
      this.translationAutoFailedPages = this.excludePage(this.translationAutoFailedPages, sourceIndex)
      if (this.translationErrorPage === sourceIndex) this.translationErrorPage = -1
      return
    }
    if (result === 'unavailable') {
      this.translationRequestedPages = this.excludePage(this.translationRequestedPages, sourceIndex)
      if (this.translationAutoEnabled) {
        this.translationAutoFailedPages = this.includePage(this.translationAutoFailedPages, sourceIndex)
      }
      if (sourceIndex === this.currentSourceIndex) {
        this.translationErrorPage = sourceIndex
      }
      this.translationPreferenceRevision += 1
    }
  }

  private restoreComicVisualRouteIdentity(): void {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext
    if (ReaderSelfHostedRehearsal.active()) {
      // Process-local self-hosted rehearsal: no user setting is written.
      ComicTranslationRuntimeService.setSelfHostedRuntimeOverrideForRehearsal(
        context, ReaderSelfHostedRehearsal.currentEndpoint(), ReaderSelfHostedRehearsal.currentUser(),
        ReaderSelfHostedRehearsal.currentPassword())
      this.comicVisualRoute = COMIC_VISUAL_ROUTE_SELF_HOSTED
      this.mangaRenderingService.initialized = true
      this.mangaRenderingService.enabled = true
      this.translationPreferenceRevision += 1
      return
    }
    ComicVisualProviderSettings.load(context).then(async (snapshot: ComicVisualProviderSettingsSnapshot): Promise<void> => {
      if (this.volumeDisposed || this.closeRequested || this.hostClosing) return
      const remoteProfile = await ComicTranslationRuntimeService.configuredWholePageProfile(context, snapshot)
      if (this.volumeDisposed || this.closeRequested || this.hostClosing) return
      this.comicSourceLanguage = snapshot.sourceLanguage
      this.comicTargetLanguage = snapshot.targetLanguage
      this.comicRequireImage = snapshot.multimodalTranslationEnabled
      this.remotePageProfile = remoteProfile
      this.comicVisualRoute = snapshot.route
      this.toriiRuntimeProfileId = ''
      this.toriiRuntimeModelId = ''
      if (snapshot.route === COMIC_VISUAL_ROUTE_TORII) {
        const credential = ToriiWholePageSecretStore.readSync(context)
        const config = new ToriiWholePageConfig()
        config.toriiApiKey = credential.toriiApiKey
        config.modelId = snapshot.toriiModelId
        config.fontId = ToriiFontCatalog.effectiveFontId(snapshot.toriiFontId,
          (this.comicTargetLanguage || CommentTranslationService.targetLanguage()))
        try {
          config.assertValid()
          this.toriiRuntimeProfileId = config.sourceProfileId()
          this.toriiRuntimeModelId = config.modelId
        } catch (_error) {}
      }
      this.translationPreferenceRevision += 1
    }).catch((): void => {})
  }

  @Monitor('language.effectiveLocale', 'llmSources.mangaBinding', 'llmSources.profiles',
    'mangaRenderingService.selectionEpoch', 'comicVisualRoute', 'remotePageProfile', 'toriiRuntimeProfileId', 'toriiRuntimeModelId')
  private onTranslationRuntimeChanged(): void {
    this.translationAutoFailedPages = []
    this.translationReadyPages = []
    this.translationErrorPage = -1
    if (this.translationAutoEnabled && this.translationIdentity(this.currentSourceIndex).length === 0) {
      this.translationAutoEnabled = false
      this.translationBusyPage = -1
    }
    this.translationPreferenceRevision += 1
  }

  private setEnhancementInteractionBusy(busy: boolean): void {
    if (this.enhancementInteractionTimer >= 0) {
      clearTimeout(this.enhancementInteractionTimer)
      this.enhancementInteractionTimer = -1
    }
    if (busy) {
      ReaderSuperResolutionService.setInteractionPaused(true)
      return
    }
    this.enhancementInteractionTimer = setTimeout((): void => {
      this.enhancementInteractionTimer = -1
      ReaderSuperResolutionService.setInteractionPaused(false)
    }, 420)
  }

  private observeReaderPosition(position: ReaderObservedPosition): void {
    this.updateStatusBarContrast()
    this.fillBookmarkImages(position)
    const sourceIndex = position.anchor.sourceIndexHint
    const flight = this.readerThumbnailTransition
    if (flight.directSurfaceKind === 'card' && flight.galleryId === this.request.work &&
      (flight.waitingReader() || flight.opening())) {
      const frame = this.session?.snapshot().frames.find((part: ReaderPagedFrame): boolean =>
        part.part.sourceIndex === sourceIndex && part.asset.kind === 'original')
      if (frame !== undefined) {
        const context = this.getUIContext()
        try {
          const id = `rkit-entry-content-${this.entryTransition?.entryId ?? 0}-${frame.slotId}-${frame.asset.assetRequestId}`
          const rect = context.getComponentUtils().getRectangleById(id)
          const root = context.getComponentUtils().getRectangleById('reader-overlay-navigation')
          flight.fitCardPage(context.px2vp(rect.windowOffset.x - root.windowOffset.x),
            context.px2vp(rect.windowOffset.y - root.windowOffset.y),
            context.px2vp(rect.size.width), context.px2vp(rect.size.height))
        } catch (_) {
          // An unmounted leaf keeps the ordinary composed handoff.
        }
      }
    }
    // Content handoff is independent of whether this page's progress was saved.
    if (!this.rootOwnedEntryTarget || this.entryTransition === null || !this.entryTransition.pending()) {
      ReaderThumbnailTransitionCoordinator.notifyReaderImageReady(
        this.getUIContext(), this.request.work, position.anchor.sourceIndexHint + 1)
    }
    const pageIndex = this.observedProgress.observe(this.request.work, position.pageCount, position.anchor)
    if (pageIndex < 0) return
    if (this.currentSourceIndex !== pageIndex) {
      this.currentSourceIndex = pageIndex
      if (this.translationAutoEnabled && !this.pageIncluded(this.translationAutoFailedPages, pageIndex) &&
        !this.pageIncluded(this.translationHiddenPages, pageIndex) &&
        this.translationFrame(pageIndex)?.asset.variant !== 'translated') this.translationBusyPage = pageIndex
      this.translationPreferenceRevision += 1
    }
    const overlay = connectReaderOverlayNavigation()
    if (this.request.productionSources && overlay.activeReader?.routeEpoch === this.request.routeEpoch &&
      overlay.activeReader?.galleryId === Number(this.request.work) && !overlay.closing) {
      overlay.observedPage = pageIndex
    }
    this.progressWrites.save(this.progressEpoch, this.request.work, pageIndex)
    console.info(`[NextNReaderLab] observed_progress gallery=${this.request.work} page=${pageIndex}`)
  }

  syncKeepScreenOn(): void {
    this.keepScreenOn?.setActive(this.request.readingChrome && this.hostRouteActive() && this.labVisibility.foreground &&
      this.entryPhase !== 'layout' && !this.closeRequested && !this.hostClosing && this.readerPresentation.keepScreenOn)
  }

  @Monitor('readerPresentation.keepScreenOn', 'closeRequested', 'hostClosing')
  syncKeepScreenOnPolicy(): void { this.syncKeepScreenOn() }

  private async restorePresentation(context: common.UIAbilityContext): Promise<void> {
    try {
      await ReaderPresentationService.restore(context)
      if (this.volumeDisposed) return
      this.presentationReady = true
      this.syncReaderActivity()
    } catch (_error) {
      console.warn('[NextNReaderLab] reader_preferences_unavailable')
    }
  }

  @Monitor('routeActive', 'externalRouteActive', 'labVisibility.foreground', 'entryPhase', 'readerPresentation.volumeKeyTurn',
    'readerPresentation.volumeKeyReverse', 'readerPresentation.smartKeyPageTurn', 'manualCropTarget', 'turnAssistMenuShown', 'copyBusy', 'bookmarkBusy',
    'presentationReady', 'closeRequested', 'hostClosing', 'readerSettingsSheetShown', 'bookmarkSheetShown', 'session')
  syncReaderActivity(): void {
    this.session?.setProcessingActive(this.request.readingChrome && !this.volumeDisposed &&
      !this.closeRequested && !this.hostClosing && this.hostRouteActive() && this.manualCropTarget === null &&
      this.labVisibility.foreground && !this.readerSettingsSheetShown && !this.bookmarkSheetShown)
    this.syncKeepScreenOn()
    const enabled = this.labRequest?.volumeKeysOverride ??
      (this.presentationReady && this.readerPresentation.volumeKeyTurn)
    this.volumeKeys.setActive(this.turnInputActive() && enabled, this.readerPresentation.volumeKeyReverse)
    this.smartKey.setActive(this.smartKeyAdmitted())
    this.syncEyeGazePageTurn()
    if (!this.hostRouteActive() || !this.labVisibility.foreground) this.autoScrollEnabled = false
  }

  private readerInputActive(): boolean {
    return !this.volumeDisposed && !this.closeRequested && !this.hostClosing && this.session !== null &&
      this.request.readingChrome && this.hostRouteActive() && this.labVisibility.foreground &&
      !this.readerSettingsSheetShown && !this.bookmarkSheetShown && this.manualCropTarget === null &&
      this.entryPhase !== 'layout'
  }

  @Local private localGallery: boolean = false
  @Local private wifi: boolean = false
  private preloadMonitor: ReaderPreloadNetworkMonitor | null = null

  @Monitor('readerPresentation.preloadWifiOnly', 'presentationReady')
  private syncPreloadNetwork(): void {
    this.preloadMonitor?.dispose()
    this.preloadMonitor = null
    this.wifi = false
    if (this.volumeDisposed || !this.presentationReady || !this.readerPresentation.preloadWifiOnly) return
    this.preloadMonitor = new ReaderPreloadNetworkMonitor((wifi: boolean): void => { this.wifi = wifi })
  }

  private preloadAllowed(): boolean {
    return !this.readerPresentation.preloadWifiOnly || this.wifi || this.localGallery
  }

  private readerPreloadDepth(): number {
    return this.preloadAllowed() ? this.readerPresentation.preloadPages : 0
  }

  @Monitor('readerPresentation.preloadPages', 'readerPresentation.preloadWifiOnly', 'wifi', 'localGallery')
  private syncPreloadDepth(): void {
    const session = this.session
    if (!session || this.volumeDisposed || this.closeRequested || this.hostClosing || !this.request.readingChrome) return
    const depth = this.readerPreloadDepth()
    // Native reconciliation reads the file budget. Above the native cap only a
    // processing policy refresh can add or retire the remaining file requests.
    session.setPreloadDepth(depth)
    session.setPagedPreloadDepth(depth)
    this.translationPreferenceRevision += 1
  }

  @Local private autoScrollEnabled: boolean = false
  @Local private autoScrollSpeed: number = 66
  @Local private autoReadStopRevision: number = 0
  @Local private gazeTurnOverride: boolean | null = null
  @Local private turnAssistMenuShown: boolean = false
  @Local private gazeUiState: GazeTurnUiState = {
    tracking: false, phase: GazePhase.CALIBRATING, errorMessage: null
  }
  private smartKey: ReaderSmartKeyNavigation = new ReaderSmartKeyNavigation((next: boolean): void => {
    if (this.smartKeyAdmitted()) this.input.move(next ? 'next' : 'previous')
  })
  private gazePageTurn: GazePageTurnController = new GazePageTurnController(
    (): boolean => this.turnInputActive() && this.input.move('next'), (): boolean => this.gazeAdmitted())

  // Koma keeps tracking through the assist menu. Suppress turns at the
  // input boundary without restarting camera tracking or calibration.
  private turnInputActive(): boolean {
    return this.readerInputActive() && !this.turnAssistMenuShown && !this.copyBusy && !this.bookmarkBusy
  }

  private smartKeyAdmitted(): boolean {
    return this.presentationReady && this.turnInputActive() &&
      this.readerPresentation.smartKeyPageTurn
  }

  private gazeRequested(): boolean {
    return this.gazeTurnOverride ?? this.readerPresentation.eyeGazePageTurn
  }

  private gazeAdmitted(): boolean {
    return this.request.productionSources === true && this.presentationReady && this.readerInputActive() && this.gazeRequested()
  }

  @Monitor('readerPresentation.eyeGazePageTurn')
  private onGazeDefaultChanged(): void {
    this.gazeTurnOverride = null
    if (this.readerPresentation.eyeGazePageTurn) {
      this.autoReadStopRevision += 1
      this.autoScrollEnabled = false
    }
    this.syncEyeGazePageTurn()
  }

  @Monitor('readerPresentation.mode')
  private onScrollModeChanged(): void {
    if (!this.verticalContinuous()) this.autoScrollEnabled = false
  }

  private verticalContinuous(): boolean {
    return this.readerPresentation.mode === NhReaderMode.VERTICAL
  }

  private selectTurnAssist(mode: ReaderTurnAssist, params: ReaderAutoReadControlParams): void {
    if (!this.readerInputActive()) return
    if (mode !== 'auto') params.onSetEnabled(false)
    this.autoScrollEnabled = mode === 'scroll' && this.verticalContinuous()
    this.gazeTurnOverride = mode === 'gaze'
    if (mode === 'gaze' && this.gazeUiState.errorMessage !== null) this.gazePageTurn.stopTracking()
    this.syncEyeGazePageTurn()
    if (mode === 'auto') params.onSetEnabled(true)
  }

  @Builder
  private HostAutoReadControl(params: ReaderAutoReadControlParams) {
    ReaderTurnAssistControl({
      blurEnabled: this.readerPresentation.readerControlBlur,
      mode: params.enabled ? 'auto' : this.autoScrollEnabled ? 'scroll' : this.gazeRequested() ? 'gaze' : 'off',
      gazeTracking: this.gazeUiState.tracking,
      controlEnabled: params.active && (params.ready || params.enabled || this.gazeRequested()),
      autoAvailable: params.available,
      scrollAvailable: params.ready && this.verticalContinuous(),
      scrollSpeed: this.autoScrollSpeed,
      onScrollSpeed: (speed: number): void => { this.autoScrollSpeed = speed },
      gazeAvailable: params.ready,
      onSelect: (mode: ReaderTurnAssist): void => { this.selectTurnAssist(mode, params) },
      onMenuVisible: (shown: boolean): void => {
        this.turnAssistMenuShown = shown
        params.onMenuVisible(shown)
      },
    })
  }

  private syncEyeGazePageTurn(): void {
    if (this.gazeAdmitted()) {
      void this.gazePageTurn.setActive(true, this.getUIContext().getHostContext() as common.UIAbilityContext)
    } else {
      this.gazePageTurn.stopTracking()
    }
  }

  @Builder private GazeStatus() {
    GazePageTurnIndicator({ state: this.gazeUiState })
  }

  private hostRouteActive(): boolean {
    return this.embedded ? this.externalRouteActive : this.routeActive
  }

  @Builder
  private EmptySettingsSheetContent(scope: ReaderGallerySettings | null) {
    Column() {}
  }

  private openHostSettings(): void {
    if (!this.hostSettingsAvailable || !this.request.productionSources || this.closeRequested || this.hostClosing) return
    this.readerDisplay.closePreview()
    this.readerSettingsSheetShown = true
  }

  private closeHostSettings(): void {
    this.readerSettingsSheetShown = false
    this.readerDisplay.closePreview()
  }

  private showHostActionUnavailable(key: string): void {
    try { this.getUIContext().getPromptAction().showToast({ message: AppStrings.get(key) }) } catch (_) {}
  }

  private async openCurrentGalleryExternally(source: ReaderUnitKey): Promise<void> {
    const galleryId = Number(source.work)
    if (!this.request.productionSources || !Number.isSafeInteger(galleryId) || galleryId <= 0 ||
      source.work !== this.request.work ||
      !await NhGalleryExternalOpenService.openCanonicalGallery(
        this.getUIContext().getHostContext() as common.UIAbilityContext,
        galleryId,
      )) this.showHostActionUnavailable('gallery_error_external_open_unavailable')
  }

  private persistRuntimePolicy(policy: ReaderDisplayPolicy, intent: ReaderRuntimePolicyIntent): void {
    if (!this.request.productionSources) return
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext
    if (intent === 'layout') void NextNReaderRuntimePreferences.applyLayout(context, policy, this.gallerySettings)
    else if (intent === 'reading_mode') void NextNReaderRuntimePreferences.applyReadingMode(context, policy, this.gallerySettings)
    else if (intent === 'direction') void NextNReaderRuntimePreferences.applyDirection(context, policy, this.gallerySettings)
    else if (intent === 'spread_layout') void NextNReaderRuntimePreferences.applySpreadLayout(context, policy, this.gallerySettings)
    else if (intent === 'first_page_alone') {
      const galleryId = Number(this.request.work)
      if (Number.isSafeInteger(galleryId) && galleryId > 0) {
        void NextNReaderRuntimePreferences.applyFirstPageAlone(context, galleryId, policy)
      }
    }
  }

  @Builder
  private HostModeControl(params: ReaderModeControlParams) {
    ReaderModeControl({
      blurEnabled: this.readerPresentation.readerControlBlur,
      readerMode: NextNReaderInitialPolicy.modeForPolicy(params.policy),
      controlEnabled: params.enabled,
      supportsHorizontalContinuous: true,
      onModeChange: (mode: NhReaderMode): void => {
        const policy = params.policy.copy()
        NextNReaderInitialPolicy.applyMode(policy, mode, this.readerPresentation.doublePageEnabled)
        params.onChange(policy)
      },
      onMenuVisible: (visible: boolean): void => { params.onMenuVisible(visible) },
    })
  }

  @Local private manualCropTarget: ReaderPagedSnapshot | null = null
  @Local private manualCropSaving: boolean = false
  @Local private manualCropRevision: number = 0
  private manualCropPaused: boolean = false
  private manualCropDirty: boolean = false
  private manualCrop: ReaderManualCrop = new ReaderManualCrop()

  private resetManualCrop(): void {
    if (!this.manualCrop.hasRules()) return
    this.manualCrop = new ReaderManualCrop()
    this.manualCropPaused = false
    this.manualCropRevision += 1
  }

  private manualCropMode(): boolean {
    const mode = this.readerPresentation.mode
    return this.gallerySettings !== null && !isNhReaderContinuousMode(mode) &&
      (mode === NhReaderMode.PAGED_VERTICAL || !this.readerPresentation.doublePageEnabled)
  }

  private currentCropPolicy(): ReaderCropPolicy {
    const automatic = this.initialCropBorders()
    const strength = this.cropStrength()
    if (!this.manualCropRevision) {
      return new ReaderCropPolicy(automatic,
        this.request.productionSources === true || this.labRequest?.cropBorders === true, strength)
    }
    const manual = this.manualCropMode() && this.manualCrop.hasRules() && !this.manualCropPaused
    return new ReaderCropPolicy(automatic || manual, true,
      JSON.stringify([strength, automatic, manual, this.manualCropRevision]))
  }

  private openManualCrop(): void {
    if (!this.session || !this.adapter || !this.readerSettingsSheetShown || !this.hostRouteActive() ||
      this.hostClosing || this.closeRequested || !this.labVisibility.foreground) return
    const snapshot = this.session.snapshot()
    // A layout switch can retain the displayed page while the sheet suspends viewport
    // confirmation. Use the selected whole frame for edits, leaving progress untouched.
    const anchor = snapshot.anchor
    const frame = snapshot.frames.find((item: ReaderPagedFrame): boolean =>
      item.part.fragment === 'whole' && item.part.sourceIndex === anchor?.sourceIndexHint &&
      item.asset.kind === 'original' && item.asset.hasDisplayedPixels())
    const page = frame?.asset.page
    if (!anchor || !frame || !page || snapshot.phase !== 'ready' || !snapshot.unit?.key.equals(this.unitKey) ||
      !this.unitKey.equals(anchor.unit) || !this.unitKey.equals(page.unit) || !this.unitKey.equals(frame.part.unit) ||
      page.key !== frame.part.pageKey || page.sourceIndex !== anchor.sourceIndexHint ||
      (anchor.pageKey !== null && anchor.pageKey !== page.key) || !this.manualCropMode() ||
      snapshot.policy.layout !== 'single' || snapshot.policy.automaticPaging || readerPolicyRotatesPage(snapshot.policy, page)) {
      this.showHostActionUnavailable('reader_manual_crop_unavailable')
      return
    }
    this.manualCropDirty = false
    this.manualCropTarget = snapshot
    this.autoReadStopRevision += 1
    this.closeHostSettings()
  }

  private async saveManualCrop(target: ReaderPagedSnapshot, edits: ReaderCropEdits): Promise<void> {
    const scope = this.gallerySettings
    const session = this.session
    const current = (): boolean => this.manualCropTarget === target && this.session === session &&
      this.gallerySettings === scope && this.hostRouteActive() && this.labVisibility.foreground &&
      !this.closeRequested && !this.hostClosing && !this.volumeDisposed && this.manualCropMode() &&
      session?.snapshot().unit?.key.equals(this.unitKey) === true
    if (!scope || this.manualCropSaving || !edits.changed() || !current()) return
    this.manualCropSaving = true
    try {
      const crop = await ReaderManualCrop.save(this.getUIContext().getHostContext() as common.UIAbilityContext,
        scope, edits, current)
      if (this.manualCropTarget !== target || this.session !== session) return
      this.manualCrop = crop
      this.manualCropPaused = false
      this.manualCropRevision += 1
      this.manualCropDirty = false
      this.manualCropTarget = null
    } catch (_) {
      if (current()) this.showHostActionUnavailable('reader_manual_crop_failed')
    } finally { this.manualCropSaving = false }
  }

  private closeManualCrop(): void {
    const target = this.manualCropTarget
    if (target === null || this.manualCropSaving) return
    if (!this.manualCropDirty) {
      this.manualCropTarget = null
      return
    }
    this.getUIContext().showAlertDialog({
      message: AppStrings.get('reader_manual_crop_discard_title'),
      primaryButton: { value: AppStrings.get('common_cancel'), action: (): void => {} },
      secondaryButton: { value: AppStrings.get('reader_manual_crop_discard'), action: (): void => {
        if (this.manualCropTarget !== target || this.manualCropSaving) return
        this.manualCropDirty = false
        this.manualCropTarget = null
      } } })
  }

  @Builder private ManualCropOverlay(target: ReaderPagedSnapshot, unit: ReaderUnit, adapter: NextNReaderLabAdapter) {
    ReaderCropEditor({
      blurEnabled: this.readerPresentation.readerControlBlur,
      pageIndex: target.anchor!.sourceIndexHint, pageCount: unit.pageCount,
      saved: this.manualCrop, saving: this.manualCropSaving, canvasColor: this.readerCanvasBackground(),
      canvasInk: this.readerCanvasForeground(),
      topInset: this.safeArea.topAvoidHeight, bottomInset: this.safeArea.bottomAvoidHeight,
      loadPage: (index: number, cancellation: ReaderCancellation): Promise<ReaderCropPreview> =>
        adapter.cropPreview(unit, index, cancellation),
      onSave: (edits: ReaderCropEdits): void => { void this.saveManualCrop(target, edits) },
      onDraftChange: (dirty: boolean): void => { if (this.manualCropTarget === target) this.manualCropDirty = dirty },
      onCancel: (): void => { this.closeManualCrop() },
    })
  }

  private persistCrop(enabled: boolean, policy: ReaderDisplayPolicy): void {
    if (!this.request.productionSources) return
    if (this.manualCropMode() && this.manualCrop.hasRules()) {
      this.manualCropPaused = !enabled
      this.manualCropRevision += 1
      if (enabled || !this.initialCropBorders()) return
    }
    void NextNReaderRuntimePreferences.applyCrop(
      this.getUIContext().getHostContext() as common.UIAbilityContext,
      policy,
      enabled, this.gallerySettings)
  }

  /** Production inherits the canonical mode-specific choice; debug trials keep their explicit request contract. */
  private initialCropBorders(): boolean {
    if (this.labRequest?.cropBorders === true) return true
    if (this.request.productionSources !== true) return false
    return isNhReaderContinuousMode(this.readerPresentation.mode)
      ? this.readerPresentation.cropBordersContinuous
      : this.readerPresentation.cropBordersPaged
  }

  /** Mode-specific detection strength; must reach every shared crop source and the crop-policy revision. */
  private cropStrength(): string {
    return isNhReaderContinuousMode(this.readerPresentation.mode)
      ? this.readerPresentation.cropStrengthContinuous
      : this.readerPresentation.cropStrengthPaged
  }

  @Builder
  private readerContent() {
    Stack({ alignContent: Alignment.TopStart }) {
        if (this.session !== null) {
          if (this.request.readingChrome) {
            ReaderSurface({ session: this.session, initialUnit: this.unitKey, initialIndex: this.request.pageIndex,
              imageEffects: readerImageEffects(this.readerDisplay.effective()),
              chromeSuppressed: this.filterPreviewActive(),
              modeControl: (params: ReaderModeControlParams): void => { this.HostModeControl(params) },
              imageInterpolation: this.readerPresentation.imageScalingQuality === 'low' ? ImageInterpolation.Low :
                this.readerPresentation.imageScalingQuality === 'high' ? ImageInterpolation.High : ImageInterpolation.Medium,
              canvasBackground: this.readerCanvasBackground(), canvasForeground: this.readerCanvasForeground(),
              // The root close proxy owns the moving page. Keep the canvas
              // fade, but let the live body and controls yield during that flight.
              canvasBackdropOpacity: this.readerThumbnailTransition.backdropOpacity,
              bodyOpacity: this.readerThumbnailTransition.readerBodyOpacity(),
              input: this.input, mediaActions: this.mediaActions,
              tapPolicy: new ReaderTapPolicy(
                (x: number, y: number, layout: ReaderLayout): ReaderTapAction => this.resolveTapZone(x, y, layout),
                this.tapZonePreviewRegions(), this.tapZonePreviewRevision),
              // Legacy waits for target readiness, then starts a fresh full dwell before turning. Reader-kit owns that gate.
              autoReadControl: (params: ReaderAutoReadControlParams): void => { this.HostAutoReadControl(params) },
              autoReadStopRevision: this.autoReadStopRevision,
              autoScrollSpeed: this.autoScrollEnabled && !this.copyBusy && this.verticalContinuous() ? this.autoScrollSpeed : 0,
              onAutoScrollStop: (): void => { this.autoScrollEnabled = false },
              bottomStatusVisible: this.gazeUiState.tracking || this.gazeUiState.errorMessage !== null,
              bottomStatus: (): void => { this.GazeStatus() },
              imageScaleType: this.readerPresentation.imageScaleType,
              zoomStart: this.readerPresentation.zoomStart,
              doubleTapEnabled: this.readerPresentation.doubleTapZoomEnabled,
              doubleTapIntervalMs: this.readerPresentation.doubleTapIntervalMs,
              imageLongPressEnabled: this.readerPresentation.imageLongPressEnabled,
              autoReadPolicy: new ReaderAutoReadPolicy(true, this.readerPresentation.autoPageSeconds, 'source'),
              // Every reader experience entry opens chrome-hidden exactly like the
              // legacy ReaderPage. Automation that needs the menus reveals them
              // with a real tap instead of changing the user's initial experience.
              initialChromeVisible: false,
              chromeRepublishToken: this.chromeRepublishToken,
              pageTurnAnimation: this.labRequest?.pageTurnAnimationOverride ?? this.readerPresentation.pageTurnAnimation,
              preloadDepth: this.readerPreloadDepth(),
              variantPolicy: new ReaderVariantPolicy(new ReaderVariantPreference(
                this.enhancementEnabled() ? 'enhanced' : 'default',
                this.superResolutionIdentity()), this.translationPreferenceRevision,
                (sourceIndex: number): ReaderVariantPreference => this.variantPreference(sourceIndex),
                (sourceIndex: number, preference: ReaderVariantPreference,
                  result: 'changed' | 'unchanged' | 'unavailable' | 'stale'): void => {
                  this.handleVariantSelection(sourceIndex, preference, result)
                }, (page: ReaderPage, automatic: boolean): ReaderVariantPreference =>
                  this.processingPreference(page, automatic), this.translationAutoEnabled && this.preloadAllowed()),
              temporaryVariantControl: new ReaderTemporaryVariantControl(
                this.enhancementEnabled(),
                (enabled: boolean): void => {
                  this.showHostActionUnavailable(enabled ? 'reader_super_resolution_page_enabled' :
                    'reader_super_resolution_page_disabled')
                }, this.canToggleSession() ? this.enhancementEnabled() : null,
                this.canToggleSession() ? (): void => { this.toggleSession() } : null),
              pageGap: this.readerPresentation.mode === NhReaderMode.VERTICAL ?
                continuousPageGapVp(this.readerPresentation.pageGapContinuous) :
                isNhReaderHorizontalContinuousMode(this.readerPresentation.mode) ? 0 :
                  pagedPageGapVp(this.readerPresentation.pageGapPaged),
              webtoonTurnDistanceRatio: this.readerPresentation.webtoonTurnDistance / 100,
              pageNumberFontSize: NextNReaderStatusFontSize,
              pageStatusAlignmentHeight: NextNReaderStatusHeightVp,
              webtoonWidthRatio: this.readerPresentation.webtoonWidth / 100,
              chromeAppearance: this.bookmarkAppearance(),
              showPersistentEnhancement: this.readerPresentation.showEnhancementIndicator,
              showPageNumber: this.readerPresentation.showPageNumber,
              // Entry animation is optional; an incompatible cropped target cancels the flight.
              // Never remove a production reading feature merely because the source was a thumbnail.
              cropPolicy: this.currentCropPolicy(),
              hostSettings: this.hostSettingsAvailable
                ? new ReaderHostSettings((): void => { this.openHostSettings() }) : null,
              externalOpen: this.request.productionSources === true
                ? new ReaderExternalOpen((source: ReaderUnitKey): void => {
                  void this.openCurrentGalleryExternally(source)
                }) : null,
                hostActions: new NextNHostActions(this.session, this.hostActions(),
                  (id: string, source: ReaderUnitKey, navigation: number, sourceIndex: number,
                    target?: ReaderImageMenuTarget): void => {
                    this.handleHostAction(id, source, navigation, sourceIndex, target)
                  }),
              hostStatus: this.currentSourceIndex >= 0 &&
                (this.translationBusyPage === this.currentSourceIndex || this.translationErrorPage === this.currentSourceIndex)
                ? new ReaderHostStatus(this.translationBusyPage === this.currentSourceIndex
                  ? AppStrings.get('reader_comic_translation_running')
                  : AppStrings.get('reader_comic_translation_failed'),
                this.translationBusyPage === this.currentSourceIndex) : null,
              preferenceSink: new ReaderPreferenceSink(
                (policy, intent): void => { this.persistRuntimePolicy(policy, intent) },
                (enabled, policy): void => { this.persistCrop(enabled, policy) }),
              entryTransition: this.entryTransition,
              onAssetPresented: (slot: number, request: number, success: boolean, width: number, height: number): void => {
                if (success) this.updateStatusBarContrast()
                if (!this.rootOwnedEntryTarget || this.entryTransition === null) return
                console.info(`[NextNReaderEntry] presented id=${this.entryTransition.entryId} ` +
                  `slot=${slot} asset=${request} success=${success} size=${width}x${height} ` +
                  `phase=${this.entryTransition.phase} foreground=${this.labVisibility.foreground} ` +
                  `active=${this.hostRouteActive()}`)
              },
              // The root proxy and the Reader-owned opening placeholder keep the selected image
              // visible until the state machine starts its image handoff.  Do not expose the
              // live pager (or its decode feedback) merely because the root route mounted.
              contentOpacity: this.openingContentOpacity(),
              openingPreview: this.openingPreview(),
              active: this.hostRouteActive() && this.labVisibility.foreground && !this.readerSettingsSheetShown &&
                !this.bookmarkSheetShown && this.manualCropTarget === null,
              // Crop is a transient overlay like settings. Only leaving the live reader retires temporary HD.
              temporaryVariantActive: this.hostRouteActive() && this.labVisibility.foreground &&
                !this.closeRequested && !this.hostClosing,
              closing: this.closeRequested || this.hostClosing,
              windowPresentation: this.ownsTrialWindow() ? this.trialWindow.presentation : this.windowPresentation,
              windowFullscreen: this.readerPresentation.fullscreen, windowCanvasDark: this.windowCanvasDark(),
              topInset: this.safeArea.topAvoidHeight, bottomInset: this.safeArea.bottomAvoidHeight,
              accent: ThemeTokens.BRAND,
              onClose: (context: ReaderCloseContext | null): void => this.closeTrial(false, context),
              observation: new ReaderObservationSink(null,
                (position: ReaderObservedPosition): void => this.observeReaderPosition(position)),
              activitySink: new ReaderActivitySink(
                (visible: boolean): void => this.syncChromeVisible(visible),
                (busy: boolean): void => {
                  this.statusBarInteractionBusy = busy
                  this.updateStatusBarContrast()
                  this.setEnhancementInteractionBusy(busy)
                }) })
                .bindSheet($$this.bookmarkSheetShown, this.BookmarkSheet(), appSheetOptions({
                  detents: [SheetSize.LARGE], showClose: false,
                  onDisappear: (): void => { this.bookmarkSheetShown = false },
                }))
          } else {
          ReaderLabSurface({ session: this.session, initialUnit: this.unitKey, initialIndex: this.request.pageIndex,
            preloadDepth: this.readerPresentation.preloadPages,
            failurePage: this.labRequest?.failurePage ?? -1,
            failureLayout: this.labRequest?.failureLayout ?? 'continuous',
            delayedMetricsPage: this.labRequest?.delayedMetricsPage ?? -1,
            active: this.hostRouteActive() && this.labVisibility.foreground })
          }
        }
        if (this.request.productionSources && this.request.readingChrome && this.hostRouteActive() &&
          this.labVisibility.foreground && this.session !== null && this.entryPhase === 'finished' &&
          this.readerPresentation.fullscreen && this.safeArea.topAvoidHeight === 0 && !this.indicatorChromeVisible &&
          !this.readerSettingsSheetShown && !this.bookmarkSheetShown && !this.closeRequested && !this.hostClosing &&
          (this.readerPresentation.showReaderClock || this.readerPresentation.showReaderBattery)) {
          ReaderCornerIndicators({ showClock: this.readerPresentation.showReaderClock,
            showBattery: this.readerPresentation.showReaderBattery })
        }
        if (this.manualCropTarget && this.manualCropTarget.unit && this.adapter && !this.readerSettingsSheetShown) {
          this.ManualCropOverlay(this.manualCropTarget, this.manualCropTarget.unit, this.adapter)
        }
    }
    .width('100%').height('100%')
    .onSizeChange((_, size): void => {
      this.enhancementWidthPx = Math.round(this.getUIContext().vp2px(Number(size.width)))
      this.enhancementHeightPx = Math.round(this.getUIContext().vp2px(Number(size.height)))
      this.updateStatusBarContrast()
    })
    // Ordinary system entry must already paint its canvas while policy/progress
    // initialize; the mounted surface and thumbnail flights retain their owners.
    .backgroundColor(this.request.readingChrome && this.entryTransition === null && this.session === null
      ? this.readerCanvasBackground() : Color.Transparent)
    .padding({ top: this.request.readingChrome ? 0 : this.safeArea.topAvoidHeight + ThemeTokens.TITLE_BAR_HEIGHT,
      bottom: this.request.readingChrome ? 0 : this.safeArea.bottomAvoidHeight })
    .bindSheet(
      $$this.readerSettingsSheetShown,
      this.settingsSheetContent(this.gallerySettings),
      appSheetOptions({
        detents: [this.filterSheetDetent(), SheetSize.LARGE],
        detentSelection: this.filterSheetDetent(),
        maskColor: this.filterPreviewActive() ? Color.Transparent : $r('sys.color.ohos_id_color_mask_thin'),
        onWillDismiss: (action: DismissSheetAction): void => {
          if (action.reason === DismissReason.PRESS_BACK && this.onSettingsSheetBack()) return
          action.dismiss()
        },
        showClose: false,
        onDisappear: (): void => { this.closeHostSettings() },
      }),
    )
  }

  build() {
    if (this.embedded) {
      this.readerContent()
    } else {
      HdsNavDestination() {
        this.readerContent()
      }.titleBar(nextNHdsTitle($r('app.string.rkit_lab_title')))
      .systemBarStyle(this.ownsTrialWindow() ? readerEntryStatusBarStyle(this.entryTransition, this.rootWindowPresentationSettled(),
        this.themeDisplay.effectiveDark ? '#FFFFFFFF' : '#FF000000', '#FFFFFFFF', this.trialWindow.statusBarVisible())
          : this.delegatedSystemBarStyle,
        this.ownsTrialWindow() ? readerEntryStatusBarStyle(this.entryTransition, this.rootWindowPresentationSettled(),
          this.themeDisplay.effectiveDark ? '#FFFFFFFF' : '#FF000000', '#FFFFFFFF', this.trialWindow.statusBarVisible())
          : this.delegatedSystemBarStyle)
      .hideTitleBar(this.request.readingChrome)
      .onBackPressed((): boolean => {
        if (!this.request.readingChrome) return false
        this.closeTrial()
        return true
      })
      .onShown((): void => { this.routeActive = true; this.onShown() })
      .onHidden((): void => { this.routeActive = false })
    }
  }
}
