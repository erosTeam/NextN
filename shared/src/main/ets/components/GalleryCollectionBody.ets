import { GalleryFeedCanvas } from './GalleryFeedCanvas'
import { GalleryFeedLayout } from './GalleryFeedCard'
import { AppStrings } from '../i18n/AppStrings'
import { NhBrowsePresentation } from '../model/NhBrowsePresentation'
import { NhGallerySummary } from '../model/NhGallery'
import { BrowsePresentationState, connectBrowsePresentation } from '../state/BrowsePresentationState'
import { GalleryDetailTransitionCoordinator } from '../navigation/GalleryDetailTransitionCoordinator'
import { GalleryCoverPrefetcher } from '../services/GalleryCoverPrefetcher'
import { requestGalleryCoverRetry } from '../state/GalleryCoverRetryState'
import { ThemeTokens } from '../theme/ThemeTokens'
import { CollectionFooterState } from '../model/CollectionFooterState'
import { LoadingFooter } from './LoadingFooter'
import { PageErrorState, PageLoadingState } from './PageStates'
import { NextNPullRefreshController } from './PullRefresh'

/**
 * All six density modes share one live canvas. The route scope owns geometry
 * and stays stable across layout changes. Only rows from the same published
 * source can share a reorder animation or an in-flight cover snapshot.
 */
@ComponentV2
export struct GalleryCollectionBody {
  @Require @Param populationKey: string
  @Require @Param galleries: NhGallerySummary[]
  /** Home sources may pin a renderer; all other collection callers follow the shared setting. */
  @Param active: boolean = true
  @Local private feed: GalleryFeedLayout = new GalleryFeedLayout()

  aboutToAppear(): void {
    this.feed.mode = this.effectivePresentation()
    this.feed.replace(this.galleries)
  }

  @Monitor('galleries', 'galleries.length')
  feedRowsChanged(): void {
    this.feed.replace(this.galleries)
  }

  @Monitor('presentationOverride', 'browsePresentation.mode')
  feedModeChanged(): void {
    this.feed.mode = this.effectivePresentation()
  }

  @Param presentationOverride: NhBrowsePresentation | null = null
  /** A Home split peer may mark one loaded card; all other callers leave this at zero. */
  @Param selectedGalleryId: number = 0
  @Param isInitialLoading: boolean = false
  /** Page-one refresh keeps rows mounted; its footer must not imply a settled cursor. */
  @Param isRefreshing: boolean = false
  @Param isLoadingMore: boolean = false
  /** Request state is caller-owned; a visible length never proves another page exists. */
  @Param canLoadMore: boolean = false
  @Param errorMessage: string = ''
  @Param loadMoreErrorMessage: string = ''
  @Param emptyMessage: string = AppStrings.get('common_nothing_to_show')
  @Param loadingMessage: string = AppStrings.get('common_loading')
  /** Callers retain source-specific tail wording rather than being restyled by this host. */
  @Param footerLoadingText: string = AppStrings.get('footer_loading_more')
  @Param footerAvailableText: string = AppStrings.get('footer_more_available')
  @Param footerCompleteText: string = AppStrings.get('footer_up_to_date')
  @Param footerIdleText: string = ''
  @Param footerRetryLabel: string = AppStrings.get('footer_try_again')
  @Param bottomPadding: number = ThemeTokens.LIST_BOTTOM_PADDING
  @Param topPadding: number = 0
  @Param scroller: Scroller = new Scroller()
  @Param controller: NextNPullRefreshController = new NextNPullRefreshController()
  @Param refreshEnabled: boolean = true
  @Param backToTop: boolean = true
  @Event onRefresh?: () => Promise<void>
  @Event onRetry?: () => void
  @Event onLoadMore?: () => Promise<void>
  /** Separate footer retry preserves callers that gate tail reach-end after an error. */
  @Event onRetryLoadMore?: () => void
  @Event onOpenGallery?: (galleryId: number, seed?: NhGallerySummary) => void
  @Event onDidScroll?: (offset: number, state: ScrollState) => void
  @Event onUserScroll?: () => void
  private transitionScope: string = GalleryDetailTransitionCoordinator.allocateScope('collection')
  private coverPrefetcher: GalleryCoverPrefetcher = new GalleryCoverPrefetcher()
  @Local browsePresentation: BrowsePresentationState = connectBrowsePresentation()

  private effectivePresentation(): NhBrowsePresentation {
    return this.presentationOverride === null ? this.browsePresentation.mode : this.presentationOverride
  }

  private async requestLoadMore(): Promise<void> {
    if (this.onLoadMore) {
      await this.onLoadMore()
    }
  }

  private requestRetryLoadMore(): void {
    if (this.onRetryLoadMore) {
      this.onRetryLoadMore()
      return
    }
    this.requestLoadMore()
  }

  private async refreshCollection(): Promise<void> {
    requestGalleryCoverRetry()
    if (this.onRefresh) {
      await this.onRefresh()
    }
  }

  private openGallery(row: NhGallerySummary, mode: string, sourceCurrent: () => boolean): void {
    const owner = this.populationKey
    const current = (): boolean => this.active && owner === this.populationKey &&
      mode === this.effectivePresentation() && sourceCurrent()
    if (row.id <= 0 || !this.onOpenGallery || !current()) return
    const gid = row.id.toString()
    GalleryDetailTransitionCoordinator.open(
      this.getUIContext(),
      GalleryDetailTransitionCoordinator.sourceId(this.transitionScope, mode, gid),
      gid,
      (): void => { this.onOpenGallery?.(row.id, row) },
      GalleryDetailTransitionCoordinator.sourceCoverId(this.transitionScope, mode, gid),
      row.thumbnailUrl,
      this.galleryDetailSourceCardRadius(),
      this.galleryDetailSourceCoverRadius(),
      this.galleryDetailSourceSurfaceId(),
      current, row, mode,
    )
  }

  private galleryDetailSourceSurfaceId(): string {
    return GalleryDetailTransitionCoordinator.sourceSurfaceId(
      this.transitionScope,
      this.effectivePresentation(),
    )
  }

  private galleryDetailSourceCardRadius(): number {
    const presentation: string = this.effectivePresentation()
    if (
      presentation === NhBrowsePresentation.WATERFALL ||
      presentation === NhBrowsePresentation.WATERFALL_COMPACT
    ) {
      return ThemeTokens.RADIUS_CARD
    }
    if (
      presentation === NhBrowsePresentation.COVER_GRID ||
      presentation === NhBrowsePresentation.COVER_WALL
    ) {
      return ThemeTokens.GALLERY_GRID_CARD_RADIUS
    }
    return presentation === NhBrowsePresentation.LIST ? ThemeTokens.RADIUS_MD : 0
  }

  private galleryDetailSourceCoverRadius(): number {
    const presentation: string = this.effectivePresentation()
    if (presentation === NhBrowsePresentation.WATERFALL) {
      // This cover occupies only the top of the rounded card. The expanding outer surface owns its
      // top corners; keeping the inner bottom edge square avoids inventing two rounded lower corners.
      return 0
    }
    if (presentation === NhBrowsePresentation.WATERFALL_COMPACT) {
      return ThemeTokens.RADIUS_CARD
    }
    if (presentation === NhBrowsePresentation.COVER_WALL) {
      return ThemeTokens.GALLERY_GRID_CARD_RADIUS
    }
    if (presentation === NhBrowsePresentation.LIST) {
      return 0
    }
    return ThemeTokens.THUMB_RADIUS
  }

  private canPage(): boolean {
    return this.active && this.canLoadMore && !this.isLoadingMore &&
      !this.isRefreshing && this.loadMoreErrorMessage.length === 0
  }

  @Builder
  private CollectionFooter() {
    LoadingFooter({
      isLoading: this.isLoadingMore,
      isError: this.loadMoreErrorMessage.length > 0,
      canLoadMore: CollectionFooterState.canOfferMore(
        this.isRefreshing,
        this.canLoadMore,
        this.isLoadingMore,
        this.loadMoreErrorMessage.length > 0,
      ),
      isComplete: this.isComplete(),
      loadingText: this.footerLoadingText,
      errorMessage: this.loadMoreErrorMessage,
      availableText: this.footerAvailableText,
      completeText: this.footerCompleteText,
      // Page-one refresh may replace both the cursor and item count. Avoid
      // showing stale page progress while the caller still owns that request.
      idleText: CollectionFooterState.idleText(this.isRefreshing, this.footerIdleText),
      retryLabel: this.footerRetryLabel,
      onRetry: (): void => {
        this.requestRetryLoadMore()
      },
      onLoadMore: (): void => {
        this.requestLoadMore()
      },
    })
  }

  private isComplete(): boolean {
    return CollectionFooterState.isComplete(
      this.isRefreshing,
      this.canLoadMore,
      this.isLoadingMore,
      this.loadMoreErrorMessage.length > 0,
    )
  }

  build() {
    Column() {
      if (this.isInitialLoading && this.galleries.length === 0) {
        PageLoadingState({ text: this.loadingMessage })
      } else if (this.errorMessage.length > 0 && this.galleries.length === 0) {
        PageErrorState({
          message: this.errorMessage,
          onRetry: (): void => {
            this.onRetry?.()
          },
        })
      } else {
        GalleryFeedCanvas({
          emptyMessage: this.emptyMessage,
          feed: this.feed, scope: this.transitionScope, scroller: this.scroller,
          controller: this.controller, refreshEnabled: this.refreshEnabled,
          selectedGalleryId: this.selectedGalleryId, active: this.active,
          backToTop: this.backToTop, topPadding: this.topPadding, bottomPadding: this.bottomPadding,
          floatingBottomClearance: this.bottomPadding === ThemeTokens.ROOT_FLOATING_TAB_RESERVE ? this.bottomPadding : 0,
          populationVersion: (): number => this.feed.revision,
          populationScope: (): string => this.populationKey,
          footerContent: (): void => { this.CollectionFooter() },
          onRefresh: async (): Promise<void> => { await this.refreshCollection() },
          onBottomRefresh: (): Promise<void> => this.requestLoadMore(),
          canStartBottomRefresh: (): boolean => this.canPage(),
          onLoad: (): void => { void this.requestLoadMore() },
          // The canvas already gates paging at the end of its visible window.
          onScrollIndex: (start: number, end: number): void => {
            if (this.active) this.coverPrefetcher.schedule(this.galleries, start, end)
          },
          onDidScroll: (offset: number, state: ScrollState): void => { this.onDidScroll?.(offset, state) },
          onUserScroll: (): void => { this.onUserScroll?.() },
          open: (row: NhGallerySummary, mode: string, current: () => boolean): void => {
            this.openGallery(row, mode, current)
          },
        })
      }
    }
    .width('100%')
    .height('100%')
    .id(this.galleryDetailSourceSurfaceId())
  }

  aboutToDisappear(): void {
    this.coverPrefetcher.cancelAll()
  }
}
