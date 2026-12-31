import { GalleryFeedCanvas } from './GalleryFeedCanvas'
import { GalleryFeedLayout } from './GalleryFeedCard'
import { isGalleryFeedMode } from '../state/BrowsePresentationState'
import { AppStrings } from '../i18n/AppStrings'
import { NhBrowsePresentation } from '../model/NhBrowsePresentation'
import { NhGallerySummary } from '../model/NhGallery'
import { BrowsePresentationState, connectBrowsePresentation } from '../state/BrowsePresentationState'
import { GalleryDetailTransitionCoordinator } from '../navigation/GalleryDetailTransitionCoordinator'
import { GalleryCoverPrefetcher } from '../services/GalleryCoverPrefetcher'
import { requestGalleryCoverRetry } from '../state/GalleryCoverRetryState'
import { ThemeTokens } from '../theme/ThemeTokens'
import { CollectionFooterState } from '../model/CollectionFooterState'
import { galleryCoverWallReuseId, GalleryCoverWallCard } from './GalleryCoverWallCard'
import { galleryGridReuseId, GalleryGridCard } from './GalleryGridCard'
import { GalleryDetailTransitionSourceSlot } from './GalleryDetailTransitionSourceSlot'
import { galleryListItemReuseId, GalleryListItem } from './GalleryListItem'
import { GalleryMediumCard } from './GalleryMediumCard'
import { galleryWaterfallCompactReuseId, GalleryWaterfallCompactCard } from './GalleryWaterfallCompactCard'
import { galleryWaterfallReuseId, GalleryWaterfallCard } from './GalleryWaterfallCard'
import { LoadingFooter } from './LoadingFooter'
import { PageEmptyState, PageErrorState, PageLoadingState } from './PageStates'
import { NextNPullRefreshController } from './PullRefresh'
import { PullRefreshGridScaffold } from './PullRefreshGridScaffold'
import { PullRefreshListScaffold } from './PullRefreshListScaffold'
import { PullRefreshWaterFlowScaffold } from './PullRefreshWaterFlowScaffold'

/**
 * One NextE-shaped gallery collection parent tree for NextN browse-like
 * surfaces.  A caller owns request generations and filters; this component
 * owns only the common visual state, one top refresh owner, safe-area
 * reserves, density branch and pagination tail.
 *
 * It deliberately contains no source, query, account-bound, or Gallery-route
 * policy.  Those remain leaf data/action boundaries when callers migrate.
 */
@ComponentV2
export struct GalleryCollectionBody {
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
  /**
   * A destination may retain a small, source-owned result-context row before
   * the gallery cards (for example Search's committed
   * language/sort snapshot). The collection still owns all gallery-card,
   * footer and refresh branches; this is only a leaf insertion boundary.
   */
  @Param leadingItemCount: number = 0
  @BuilderParam leadingContent: () => void = this.EmptyLeadingContent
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
  /** Supplied only by the shared List host for adaptive medium-card cover sizing. */
  @Local listContentWidth: number = 0
  private transitionScope: string = GalleryDetailTransitionCoordinator.allocateScope('collection')
  private coverPrefetcher: GalleryCoverPrefetcher = new GalleryCoverPrefetcher()
  @Local browsePresentation: BrowsePresentationState = connectBrowsePresentation()

  private effectivePresentation(): NhBrowsePresentation {
    return this.presentationOverride === null ? this.browsePresentation.mode : this.presentationOverride
  }

  /**
   * One shared top-inset contract: the caller's topPadding reserves only its
   * pinned chrome (source selector, search field), and the shared list gap is
   * added here so every collection surface keeps the same card-to-chrome
   * rhythm without per-page spacing values.
   */
  private effectiveTopPadding(): number {
    return this.topPadding
  }

  private isGallerySelected(gallery: NhGallerySummary): boolean {
    return this.selectedGalleryId > 0 && gallery.id === this.selectedGalleryId
  }

  private normalizedLeadingItemCount(): number {
    return this.leadingItemCount > 0 ? this.leadingItemCount : 0
  }

  /** Includes caller-owned leading content and this parent's single footer. */
  private contentItemCount(): number {
    return this.normalizedLeadingItemCount() + this.galleries.length + 1
  }

  private fullRowContentIndexes(): number[] {
    const indexes: number[] = []
    const leading: number = this.normalizedLeadingItemCount()
    for (let index: number = 0; index < leading; index += 1) {
      indexes.push(index)
    }
    indexes.push(this.contentItemCount() - 1)
    return indexes
  }

  private requestRetry(): void {
    if (this.onRetry) {
      this.onRetry()
    }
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

  private openGallery(galleryId: number, seed?: NhGallerySummary, current: () => boolean = (): boolean => true): void {
    if (galleryId <= 0 || !this.onOpenGallery) {
      return
    }
    if (seed === undefined) {
      this.onOpenGallery(galleryId)
      return
    }
    GalleryDetailTransitionCoordinator.open(
      this.getUIContext(),
      this.galleryDetailSourceId(seed),
      galleryId.toString(),
      (): void => {
        if (this.onOpenGallery) {
          this.onOpenGallery(galleryId, seed)
        }
      },
      this.galleryDetailSourceCoverId(seed),
      seed.thumbnailUrl,
      this.galleryDetailSourceCardRadius(),
      this.galleryDetailSourceCoverRadius(),
      this.galleryDetailSourceSurfaceId(),
      current, seed, this.effectivePresentation(),
    )
  }

  private galleryDetailSourceId(gallery: NhGallerySummary): string {
    return GalleryDetailTransitionCoordinator.sourceId(
      this.transitionScope,
      this.effectivePresentation(),
      gallery.id.toString(),
    )
  }

  private galleryDetailSourceCoverId(gallery: NhGallerySummary): string {
    return GalleryDetailTransitionCoordinator.sourceCoverId(
      this.transitionScope,
      this.effectivePresentation(),
      gallery.id.toString(),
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

  /** List indexes are already normalized by PullRefreshListScaffold. */
  private onListVisibleRange(end: number): void {
    this.onGalleryVisibleRange(end - this.normalizedLeadingItemCount())
  }

  /** Grid/WaterFlow indexes include their shared top-reserve item at index zero. */
  private onSurfaceVisibleRange(end: number): void {
    this.onGalleryVisibleRange(end - 1 - this.normalizedLeadingItemCount())
  }

  private onGalleryVisibleRange(galleryEnd: number): void {
    if (this.galleries.length === 0 || galleryEnd < this.galleries.length - 1) {
      return
    }
    this.requestLoadMore()
  }

  /** List indexes are already normalized by PullRefreshListScaffold. */
  private onListPrefetchRange(start: number, end: number): void {
    const leading: number = this.normalizedLeadingItemCount()
    this.coverPrefetcher.schedule(this.galleries, start - leading, end - leading)
  }

  /** Grid/WaterFlow indexes include their shared top-reserve item at index zero. */
  private onSurfacePrefetchRange(start: number, end: number): void {
    const leading: number = this.normalizedLeadingItemCount()
    this.coverPrefetcher.schedule(this.galleries, start - 1 - leading, end - 1 - leading)
  }

  @Builder
  private EmptyLeadingContent() {}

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

  @Builder
  private ListCards() {
    this.leadingContent()
    ForEach(this.galleries, (gallery: NhGallerySummary): void => {
      ListItem() {
        GalleryDetailTransitionSourceSlot({
          sourceComponentId: this.galleryDetailSourceId(gallery),
        }) {
          if (this.effectivePresentation() === NhBrowsePresentation.LIST) {
            GalleryMediumCard({
              gallery: gallery,
              selected: this.isGallerySelected(gallery),
              listContentWidth: this.listContentWidth,
              transitionCoverId: this.galleryDetailSourceCoverId(gallery),
              onOpen: (_galleryId: number): void => {
                this.openGallery(gallery.id, gallery)
              },
            })
          } else {
            GalleryListItem({
              gallery: gallery,
              selected: this.isGallerySelected(gallery),
              transitionCoverId: this.galleryDetailSourceCoverId(gallery),
              onOpen: (_galleryId: number): void => {
                this.openGallery(gallery.id, gallery)
              },
            }).reuse({ reuseId: () => galleryListItemReuseId(gallery) })
          }
        }
      }
      .id(this.galleryDetailSourceId(gallery))
    }, (gallery: NhGallerySummary): string => gallery.id.toString())
    ListItem() {
      this.CollectionFooter()
    }
  }

  @Builder
  private GridCards() {
    this.leadingContent()
    ForEach(this.galleries, (gallery: NhGallerySummary): void => {
      GridItem() {
        GalleryDetailTransitionSourceSlot({
          sourceComponentId: this.galleryDetailSourceId(gallery),
        }) {
          GalleryGridCard({
            gallery: gallery,
            selected: this.isGallerySelected(gallery),
            transitionCoverId: this.galleryDetailSourceCoverId(gallery),
            onOpen: (_galleryId: number): void => {
              this.openGallery(gallery.id, gallery)
            },
          }).reuse({ reuseId: () => galleryGridReuseId(gallery) })
        }
      }
      .id(this.galleryDetailSourceId(gallery))
    }, (gallery: NhGallerySummary): string => gallery.id.toString())
    GridItem() {
      this.CollectionFooter()
    }
  }

  @Builder
  private WaterfallCards(mode: NhBrowsePresentation) {
    this.leadingContent()
    ForEach(this.galleries, (gallery: NhGallerySummary): void => {
      FlowItem() {
        GalleryDetailTransitionSourceSlot({
          sourceComponentId: this.galleryDetailSourceId(gallery),
        }) {
          if (mode === NhBrowsePresentation.WATERFALL) {
            GalleryWaterfallCard({
              gallery: gallery,
              selected: this.isGallerySelected(gallery),
              transitionCoverId: this.galleryDetailSourceCoverId(gallery),
              onOpen: (_galleryId: number): void => {
                this.openGallery(gallery.id, gallery)
              },
            }).reuse({ reuseId: () => galleryWaterfallReuseId(gallery) })
          } else if (mode === NhBrowsePresentation.WATERFALL_COMPACT) {
            GalleryWaterfallCompactCard({
              gallery: gallery,
              selected: this.isGallerySelected(gallery),
              transitionCoverId: this.galleryDetailSourceCoverId(gallery),
              onOpen: (_galleryId: number): void => {
                this.openGallery(gallery.id, gallery)
              },
            }).reuse({ reuseId: () => galleryWaterfallCompactReuseId(gallery) })
          } else {
            GalleryCoverWallCard({
              gallery: gallery,
              selected: this.isGallerySelected(gallery),
              transitionCoverId: this.galleryDetailSourceCoverId(gallery),
              onOpen: (_galleryId: number): void => {
                this.openGallery(gallery.id, gallery)
              },
            }).reuse({ reuseId: () => galleryCoverWallReuseId(gallery) })
          }
        }
      }
      .width('100%')
      .id(this.galleryDetailSourceId(gallery))
    }, (gallery: NhGallerySummary): string => gallery.id.toString())
    FlowItem() {
      this.CollectionFooter()
    }
  }

  @Builder
  private CollectionContent() {
    if (this.effectivePresentation() === NhBrowsePresentation.WATERFALL) {
      PullRefreshWaterFlowScaffold({
        scroller: this.scroller,
        controller: this.controller,
        refreshEnabled: this.refreshEnabled,
        minColumnWidth: ThemeTokens.GALLERY_WATERFALL_MIN_WIDTH,
        densityMode: NhBrowsePresentation.WATERFALL,
        densityEnabled: true,
        gap: ThemeTokens.GALLERY_GRID_GAP,
        horizontalPadding: ThemeTokens.GALLERY_GRID_GAP,
        topPadding: this.effectiveTopPadding(),
        bottomPadding: this.bottomPadding,
        floatingBottomClearance: this.bottomPadding === ThemeTokens.ROOT_FLOATING_TAB_RESERVE ? this.bottomPadding : 0,
        contentItemCount: this.contentItemCount(),
        fullRowContentIndexes: this.fullRowContentIndexes(),
        backToTop: this.backToTop,
        onRefresh: async (): Promise<void> => {
          await this.refreshCollection()
        },
        onReachEnd: (): void => {
          this.requestLoadMore()
        },
        onScrollIndex: (start: number, end: number): void => {
          this.onSurfaceVisibleRange(end)
          this.onSurfacePrefetchRange(start, end)
        },
        onDidScroll: (offset: number, state: ScrollState): void => {
          if (this.onDidScroll) {
            this.onDidScroll(offset, state)
          }
        },
        onUserScroll: (): void => {
          if (this.onUserScroll) {
            this.onUserScroll()
          }
        },
      }) {
        this.WaterfallCards(NhBrowsePresentation.WATERFALL)
      }
    } else if (this.effectivePresentation() === NhBrowsePresentation.WATERFALL_COMPACT) {
      PullRefreshWaterFlowScaffold({
        scroller: this.scroller,
        controller: this.controller,
        refreshEnabled: this.refreshEnabled,
        minColumnWidth: ThemeTokens.GALLERY_WATERFALL_COMPACT_MIN_WIDTH,
        densityMode: NhBrowsePresentation.WATERFALL_COMPACT,
        densityEnabled: true,
        gap: ThemeTokens.GALLERY_GRID_GAP,
        horizontalPadding: ThemeTokens.GALLERY_GRID_GAP,
        topPadding: this.effectiveTopPadding(),
        bottomPadding: this.bottomPadding,
        floatingBottomClearance: this.bottomPadding === ThemeTokens.ROOT_FLOATING_TAB_RESERVE ? this.bottomPadding : 0,
        contentItemCount: this.contentItemCount(),
        fullRowContentIndexes: this.fullRowContentIndexes(),
        backToTop: this.backToTop,
        onRefresh: async (): Promise<void> => {
          await this.refreshCollection()
        },
        onReachEnd: (): void => {
          this.requestLoadMore()
        },
        onScrollIndex: (start: number, end: number): void => {
          this.onSurfaceVisibleRange(end)
          this.onSurfacePrefetchRange(start, end)
        },
        onDidScroll: (offset: number, state: ScrollState): void => {
          if (this.onDidScroll) {
            this.onDidScroll(offset, state)
          }
        },
        onUserScroll: (): void => {
          if (this.onUserScroll) {
            this.onUserScroll()
          }
        },
      }) {
        this.WaterfallCards(NhBrowsePresentation.WATERFALL_COMPACT)
      }
    } else if (this.effectivePresentation() === NhBrowsePresentation.COVER_WALL) {
      PullRefreshWaterFlowScaffold({
        scroller: this.scroller,
        controller: this.controller,
        refreshEnabled: this.refreshEnabled,
        minColumnWidth: ThemeTokens.GALLERY_COVER_WALL_MIN_WIDTH,
        densityMode: NhBrowsePresentation.COVER_WALL,
        densityEnabled: true,
        gap: ThemeTokens.GALLERY_GRID_GAP,
        horizontalPadding: ThemeTokens.GALLERY_GRID_GAP,
        topPadding: this.effectiveTopPadding(),
        bottomPadding: this.bottomPadding,
        floatingBottomClearance: this.bottomPadding === ThemeTokens.ROOT_FLOATING_TAB_RESERVE ? this.bottomPadding : 0,
        contentItemCount: this.contentItemCount(),
        fullRowContentIndexes: this.fullRowContentIndexes(),
        backToTop: this.backToTop,
        onRefresh: async (): Promise<void> => {
          await this.refreshCollection()
        },
        onReachEnd: (): void => {
          this.requestLoadMore()
        },
        onScrollIndex: (start: number, end: number): void => {
          this.onSurfaceVisibleRange(end)
          this.onSurfacePrefetchRange(start, end)
        },
        onDidScroll: (offset: number, state: ScrollState): void => {
          if (this.onDidScroll) {
            this.onDidScroll(offset, state)
          }
        },
        onUserScroll: (): void => {
          if (this.onUserScroll) {
            this.onUserScroll()
          }
        },
      }) {
        this.WaterfallCards(NhBrowsePresentation.COVER_WALL)
      }
    } else if (this.effectivePresentation() === NhBrowsePresentation.COVER_GRID) {
      PullRefreshGridScaffold({
        scroller: this.scroller,
        controller: this.controller,
        refreshEnabled: this.refreshEnabled,
        minColumnWidth: ThemeTokens.GALLERY_GRID_MIN_WIDTH,
        densityMode: NhBrowsePresentation.COVER_GRID,
        densityEnabled: true,
        gap: ThemeTokens.GALLERY_GRID_GAP,
        horizontalPadding: ThemeTokens.GALLERY_GRID_GAP,
        topPadding: this.effectiveTopPadding(),
        bottomPadding: this.bottomPadding,
        floatingBottomClearance: this.bottomPadding === ThemeTokens.ROOT_FLOATING_TAB_RESERVE ? this.bottomPadding : 0,
        contentItemCount: this.contentItemCount(),
        fullRowContentIndexes: this.fullRowContentIndexes(),
        backToTop: this.backToTop,
        onRefresh: async (): Promise<void> => {
          await this.refreshCollection()
        },
        onReachEnd: (): void => {
          this.requestLoadMore()
        },
        onScrollIndex: (start: number, end: number): void => {
          this.onSurfaceVisibleRange(end)
          this.onSurfacePrefetchRange(start, end)
        },
        onDidScroll: (offset: number, state: ScrollState): void => {
          if (this.onDidScroll) {
            this.onDidScroll(offset, state)
          }
        },
        onUserScroll: (): void => {
          if (this.onUserScroll) {
            this.onUserScroll()
          }
        },
      }) {
        this.GridCards()
      }
    } else {
      PullRefreshListScaffold({
        scroller: this.scroller,
        controller: this.controller,
        refreshEnabled: this.refreshEnabled,
        listSpace: this.effectivePresentation() === NhBrowsePresentation.LIST
          ? ThemeTokens.SPACE_SM
          : 0,
        topPadding: this.effectiveTopPadding(),
        bottomPadding: this.bottomPadding,
        floatingBottomClearance: this.bottomPadding === ThemeTokens.ROOT_FLOATING_TAB_RESERVE ? this.bottomPadding : 0,
        itemCount: this.contentItemCount(),
        normalizeContentIndexes: true,
        backToTop: this.backToTop,
        onRefresh: async (): Promise<void> => {
          await this.refreshCollection()
        },
        onReachEnd: (): void => {
          this.requestLoadMore()
        },
        onScrollIndex: (start: number, end: number, _center: number): void => {
          this.onListVisibleRange(end)
          this.onListPrefetchRange(start, end)
        },
        onContentWidth: (contentWidth: number): void => {
          this.listContentWidth = contentWidth
        },
        onDidScroll: (offset: number, state: ScrollState): void => {
          if (this.onDidScroll) {
            this.onDidScroll(offset, state)
          }
        },
        onUserScroll: (): void => {
          if (this.onUserScroll) {
            this.onUserScroll()
          }
        },
      }) {
        this.ListCards()
      }
    }
  }

  build() {
    Column() {
      if (this.isInitialLoading && this.galleries.length === 0) {
        PageLoadingState({ text: this.loadingMessage })
      } else if (this.errorMessage.length > 0 && this.galleries.length === 0) {
        PageErrorState({
          message: this.errorMessage,
          onRetry: (): void => {
            this.requestRetry()
          },
        })
      } else {
        if (this.normalizedLeadingItemCount() === 0 && isGalleryFeedMode(this.effectivePresentation())) {
          GalleryFeedCanvas({
            emptyMessage: this.emptyMessage,
            feed: this.feed, scope: this.transitionScope, scroller: this.scroller,
            controller: this.controller, refreshEnabled: this.refreshEnabled,
            selectedGalleryId: this.selectedGalleryId, active: this.active,
            backToTop: this.backToTop, topPadding: this.effectiveTopPadding(), bottomPadding: this.bottomPadding,
            floatingBottomClearance: this.bottomPadding === ThemeTokens.ROOT_FLOATING_TAB_RESERVE ? this.bottomPadding : 0,
            populationVersion: (): number => this.feed.revision,
            populationScope: (): string => this.transitionScope,
            footerContent: (): void => { this.CollectionFooter() },
            onRefresh: async (): Promise<void> => { await this.refreshCollection() },
            onBottomRefresh: (): Promise<void> => this.requestLoadMore(),
            canStartBottomRefresh: (): boolean => this.canLoadMore && !this.isLoadingMore &&
              !this.isRefreshing && this.loadMoreErrorMessage.length === 0,
            onLoad: (): void => { this.requestLoadMore() },
            onScrollIndex: (start: number, end: number): void => {
              this.onListVisibleRange(end)
              this.onListPrefetchRange(start, end)
            },
            onDidScroll: (offset: number, state: ScrollState): void => { this.onDidScroll?.(offset, state) },
            onUserScroll: (): void => { this.onUserScroll?.() },
            open: (row: NhGallerySummary, mode: string, current: () => boolean): void => {
              if (current() && mode === this.effectivePresentation()) {
                this.openGallery(row.id, row, (): boolean => current() && mode === this.effectivePresentation())
              }
            },
          })
        } else if (this.galleries.length === 0) {
          PageEmptyState({ message: this.emptyMessage })
        } else {
          this.CollectionContent()
        }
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
