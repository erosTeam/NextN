import { common } from '@kit.AbilityKit'
import {
  AppPrompt,
  GalleryListReorderState,
  connectGalleryListReorder,
  connectMotionSettings,
  ReorderRect,
  CollectionFooterState,
  GalleryDetailTransitionCoordinator,
  GalleryDetailTransitionSourceSlot,
  DiagnosticLogger,
  HistoryRepository,
  HistoryCursor,
  HistoryPageResult,
  LoadingFooter,
  AppStrings,
  NhReadingHistoryItem,
  NhGallerySummary,
  PageEmptyState,
  PageErrorState,
  PageLoadingState,
  NextNPullRefreshController,
  PullRefreshListScaffold,
  ReadingHistoryState,
  RootRefreshRegistry,
  ThemeTokens,
  connectReadingHistory,
} from 'shared'
import { HistoryListRow } from '../components/HistoryListRow'
import {
  HistoryPinnedDayHeaderState,
  connectHistoryPinnedDayHeader,
} from '../components/HistoryPinnedDayHeader'

const HISTORY_PAGE_SIZE: number = 24
const HISTORY_PREFETCH_DISTANCE: number = 4

// LazyForEach keeps the row for a gallery ID even after a group reload. Keep that
// identity for transitions and publish fresh repository snapshots to the retained row.
@ObservedV2
class HistoryRowState {
  readonly galleryId: number
  @Trace record: NhReadingHistoryItem

  constructor(record: NhReadingHistoryItem) {
    this.galleryId = record.galleryId
    this.record = record
  }
}

/** Stable group-local source; LazyForEach subscribes directly to its listener. */
class HistoryDayDataSource implements IDataSource {
  private items: HistoryRowState[] = []
  private listeners: DataChangeListener[] = []

  totalCount(): number {
    return this.items.length
  }

  getData(index: number): HistoryRowState {
    return this.items[index]
  }

  getAll(): HistoryRowState[] {
    return this.items
  }

  setData(items: HistoryRowState[]): void {
    if (this.items.length === items.length && items.every((row: HistoryRowState, index: number) =>
      row === this.items[index])) {
      return
    }
    this.items = items
    this.notify([{ type: DataOperationType.RELOAD }])
  }

  appendData(items: HistoryRowState[]): void {
    if (items.length === 0) {
      return
    }
    const start: number = this.items.length
    items.forEach((item: HistoryRowState): void => {
      this.items.push(item)
    })
    this.notify([{
      type: DataOperationType.ADD,
      index: start,
      count: items.length,
      key: items.map((item: HistoryRowState): string => `${item.galleryId}`),
    }])
  }

  removeGallery(galleryId: number): boolean {
    const index: number = this.items.findIndex((item: HistoryRowState): boolean =>
      item.galleryId === galleryId,
    )
    if (index < 0) {
      return false
    }
    this.items.splice(index, 1)
    this.notify([{ type: DataOperationType.DELETE, index: index, count: 1 }])
    return true
  }

  registerDataChangeListener(listener: DataChangeListener): void {
    if (this.listeners.indexOf(listener) < 0) {
      this.listeners.push(listener)
    }
  }

  unregisterDataChangeListener(listener: DataChangeListener): void {
    const index: number = this.listeners.indexOf(listener)
    if (index >= 0) {
      this.listeners.splice(index, 1)
    }
  }

  private notify(operations: DataOperation[]): void {
    this.listeners.forEach((listener: DataChangeListener): void => {
      listener.onDatasetChange(operations)
    })
  }
}

/** A local-calendar group; its rows remain ordered by the repository's open time. */
class HistoryDayGroup {
  dayStart: number
  dataSource: HistoryDayDataSource = new HistoryDayDataSource()

  constructor(dayStart: number) {
    this.dayStart = dayStart
  }
}

/**
 * Local reading history. Date grouping is presentation over the bounded RDB
 * cursor; it never starts a network request or changes stored resume records.
 */
@ComponentV2
export struct HistoryPage {
  @Local items: NhReadingHistoryItem[] = []
  @Local loadedDayGroups: HistoryDayGroup[] = []
  // Day groups keep their numeric local-calendar identity. This value is
  // refreshed at the next local midnight so relative labels never become
  // stale while the History tab remains mounted.
  @Local currentDayStart: number = 0
  @Local isInitialLoading: boolean = false
  @Local isRefreshing: boolean = false
  @Local isLoadingMore: boolean = false
  @Local hasMore: boolean = false
  @Local errorMessage: string = ''
  @Local loadMoreErrorMessage: string = ''
  @Param scroller: Scroller = new Scroller()
  @Param clearVersion: number = 0
  @Param destinationShown: boolean = false
  @Event onOpenGallery?: (galleryId: number, seed?: NhGallerySummary) => void
  @Event onDidScroll?: (offset: number, state: ScrollState) => void
  @Local private history: ReadingHistoryState = connectReadingHistory()
  private transitionScope: string = GalleryDetailTransitionCoordinator.allocateScope('history')
  @Local private pinnedDayHeader: HistoryPinnedDayHeaderState = connectHistoryPinnedDayHeader()
  private requestGeneration: number = 0
  private cursor: HistoryCursor | null = null
  /** A History destination reloads on its first appear or a local write. */
  private historyLoaded: boolean = false
  private observedHistoryRevision: number = -1
  private isVisible: boolean = false
  private listReorder: GalleryListReorderState = connectGalleryListReorder()
  private reorderBaseline: Map<string, ReorderRect> = new Map<string, ReorderRect>()
  private reorderSeq: number = 0
  private refreshController: NextNPullRefreshController = new NextNPullRefreshController()
  private dayRolloverTimer: number = -1
  // ListItemGroup rectangles are in List viewport coordinates. This is the
  // corresponding window coordinate so the HDS pin surface can be compared
  // without making an offset assumption about the immersive title bar.
  private historyListGlobalY: number = -1
  private pinnedDaySyncTimer: number = -1

  aboutToAppear(): void {
    this.isVisible = true
    RootRefreshRegistry.register(this.scroller, (): void => {
      this.resetPinnedDayHeader()
      if (this.items.length > 0) {
        this.refreshController.requestRefresh()
        return
      }
      this.scroller.scrollToIndex(0)
      this.reload(true)
    })
    this.resetPinnedDayHeader()
    this.refreshCurrentDay()
    this.scheduleCurrentDayRefresh()
    this.reloadIfHistoryChanged()
  }

  aboutToDisappear(): void {
    this.isVisible = false
    this.reorderSeq++
    this.reorderBaseline.clear()
    RootRefreshRegistry.unregister(this.scroller)
    if (this.dayRolloverTimer >= 0) {
      clearTimeout(this.dayRolloverTimer)
      this.dayRolloverTimer = -1
    }
    if (this.pinnedDaySyncTimer >= 0) {
      clearTimeout(this.pinnedDaySyncTimer)
      this.pinnedDaySyncTimer = -1
    }
    this.historyListGlobalY = -1
    this.resetPinnedDayHeader()
  }

  @Monitor('clearVersion')
  onClearRequested(): void {
    if (this.clearVersion > 0) {
      this.confirmClearHistory()
    }
  }

  @Monitor('history.revision')
  onHistoryRevisionChanged(): void {
    if (this.isVisible) {
      this.reloadIfHistoryChanged()
    }
  }

  private measureOne(id: string, key: string, ui: UIContext, out: Map<string, ReorderRect>): void {
    try {
      const info = ui.getComponentUtils().getRectangleById(id)
      const width: number = ui.px2vp(info.size.width)
      const height: number = ui.px2vp(info.size.height)
      if (width <= 0 || height <= 0) {
        return
      }
      out.set(key, {
        x: ui.px2vp(info.windowOffset.x),
        y: ui.px2vp(info.windowOffset.y),
      })
    } catch (_error) {
      // Not mounted (virtualized). Skip; it has no measurable origin.
    }
  }

  private historyDayKey(dayKey: string): string {
    return `${this.transitionScope}:day:${dayKey}`
  }

  // Reorder pose keys are namespaced with this page's transition scope: the reorder coordinator is
  // shared across every list in the process, and the same gallery can be mounted here and in the
  // retained home/favorites pages at once.
  private historyRowKey(gid: string): string {
    return `${this.transitionScope}:row:${gid}`
  }

  private historyDayHeaderId(dayKey: string): string {
    return this.transitionScope + '-day-' + dayKey
  }

  private measureVisibleHistory(): Map<string, ReorderRect> {
    const out: Map<string, ReorderRect> = new Map<string, ReorderRect>()
    const ui: UIContext = this.getUIContext()
    this.dayGroups().forEach((group: HistoryDayGroup) => {
      this.measureOne(this.historyDayHeaderId(group.dayStart.toString()), this.historyDayKey(group.dayStart.toString()), ui, out)
      group.dataSource.getAll().forEach((row: HistoryRowState) => {
        this.measureOne(this.galleryDetailSourceId(row), this.historyRowKey(row.galleryId.toString()), ui, out)
      })
    })
    return out
  }

  // The retained destination still receives history writes under the reader.
  // Only measure origins at rest, once HDS has completed the return transition.
  @Monitor('destinationShown')
  private historyVisibilityChanged(): void {
    this.reorderSeq++
    this.reorderBaseline.clear()
    if (!this.destinationShown) return
    this.refreshReorderBaseline()
    this.schedulePinnedDaySync()
  }

  private refreshReorderBaseline(): void {
    if (this.isVisible && this.destinationShown && connectMotionSettings().layoutMotion !== 'off') {
      this.reorderBaseline = this.measureVisibleHistory()
    }
  }

  // New visible order across day groups, used for the staggered start rank only.
  private reorderRankOf(): (key: string) => number {
    const order: Map<string, number> = new Map<string, number>()
    let rank: number = 0
    this.dayGroups().forEach((group: HistoryDayGroup) => {
      order.set(this.historyDayKey(group.dayStart.toString()), rank)
      rank++
      group.dataSource.getAll().forEach((row: HistoryRowState) => {
        order.set(this.historyRowKey(row.galleryId.toString()), rank)
        rank++
      })
    })
    return (key: string): number => {
      const r: number | undefined = order.get(key)
      return r === undefined ? 0 : r
    }
  }

  // Only a replacement or removal can move existing rows. A cursor append
  // updates the sticky day mirror without animating rows into the viewport.
  private scheduleHistoryReorder(): void {
    const seq = ++this.reorderSeq
    if (!this.destinationShown || connectMotionSettings().layoutMotion === 'off') {
      this.reorderBaseline.clear()
      return
    }
    const before = this.reorderBaseline
    setTimeout((): void => {
      if (seq !== this.reorderSeq || !this.isVisible || !this.destinationShown ||
        connectMotionSettings().layoutMotion === 'off') return
      const after = this.measureVisibleHistory()
      if (before.size > 0 && after.size > 0) {
        this.listReorder.apply(this.getUIContext(), before, after, this.reorderRankOf())
      }
      this.reorderBaseline = after
    }, 0)
  }

  @Monitor('pinnedDayHeader.pinSurfaceTopY')
  onPinnedDaySurfaceChanged(): void {
    this.syncPinnedDayHeader()
  }

  private context(): common.UIAbilityContext {
    return this.getUIContext().getHostContext() as common.UIAbilityContext
  }

  private galleryDetailSourceId(item: HistoryRowState): string {
    return GalleryDetailTransitionCoordinator.sourceId(
      this.transitionScope,
      'history',
      item.galleryId.toString(),
    )
  }

  private galleryDetailSourceCoverId(item: HistoryRowState): string {
    return GalleryDetailTransitionCoordinator.sourceCoverId(
      this.transitionScope,
      'history',
      item.galleryId.toString(),
    )
  }

  private galleryDetailSourceSurfaceId(): string {
    return GalleryDetailTransitionCoordinator.sourceSurfaceId(this.transitionScope, 'history')
  }

  private openGalleryDetail(item: HistoryRowState): void {
    if (!this.onOpenGallery || item.galleryId <= 0) {
      return
    }
    const seed: NhGallerySummary = item.record.toSummary()
    GalleryDetailTransitionCoordinator.open(
      this.getUIContext(),
      this.galleryDetailSourceId(item),
      item.galleryId.toString(),
      (): void => {
        if (this.onOpenGallery) {
          this.onOpenGallery(item.galleryId, seed)
        }
      },
      this.galleryDetailSourceCoverId(item),
      item.record.thumbnailUrl,
      0,
      ThemeTokens.THUMB_RADIUS,
      this.galleryDetailSourceSurfaceId(),
      (): boolean => this.isVisible && this.destinationShown &&
        this.items.some((row: NhReadingHistoryItem): boolean => row.galleryId === seed.id && row.thumbnailUrl === seed.thumbnailUrl),
      seed, 'simple_list',
    )
  }

  private isCurrentRequest(generation: number): boolean {
    return generation === this.requestGeneration
  }

  /**
   * Align with NextE's page-owned cursor model: a retained root does not
   * reconstruct local rows on every tab appearance, but a completed history
   * write is still observed before the page is shown again.
   */
  private reloadIfHistoryChanged(): void {
    const revision: number = this.history.revision
    if (this.historyLoaded && revision === this.observedHistoryRevision) {
      return
    }
    if (!this.historyLoaded && (this.isInitialLoading || this.isRefreshing)) {
      return
    }
    this.reload(true)
  }

  private async reload(force: boolean = false): Promise<void> {
    if (!force && (this.isInitialLoading || this.isRefreshing)) {
      return
    }
    const generation: number = this.requestGeneration + 1
    this.requestGeneration = generation
    const requestedHistoryRevision: number = this.history.revision
    this.isLoadingMore = false
    const keepsRows: boolean = this.items.length > 0
    this.isInitialLoading = !keepsRows
    this.isRefreshing = keepsRows
    this.errorMessage = ''
    this.loadMoreErrorMessage = ''
    let refreshOutcome: string = 'pending'
    if (keepsRows) {
      DiagnosticLogger.info(
        'collection',
        'collection_refresh_started',
        `source=history generation=${generation} rows=${this.items.length}`,
      )
    }
    try {
      const page: HistoryPageResult = await HistoryRepository.loadPage(
        this.context(),
        HISTORY_PAGE_SIZE,
        null,
      )
      if (!this.isCurrentRequest(generation)) {
        return
      }
      this.items = page.items
      this.resetDayGroups(page.items)
      this.scheduleHistoryReorder()
      this.cursor = page.nextCursor
      this.hasMore = page.hasMore
      refreshOutcome = 'success'
      this.schedulePinnedDaySync()
    } catch (error) {
      if (!this.isCurrentRequest(generation)) {
        return
      }
      const message: string = AppStrings.get('history_load_failed')
      if (!keepsRows) {
        this.errorMessage = message
      } else if (this.isVisible) {
        AppPrompt.showToast(this.getUIContext(), message)
      }
      refreshOutcome = 'error'
      this.schedulePinnedDaySync()
    } finally {
      if (this.isCurrentRequest(generation)) {
        this.isInitialLoading = false
        this.isRefreshing = false
        this.historyLoaded = true
        this.observedHistoryRevision = requestedHistoryRevision
        if (keepsRows) {
          DiagnosticLogger.info(
            'collection',
            'collection_refresh_settled',
            `source=history generation=${generation} outcome=${refreshOutcome} rows=${this.items.length}`,
          )
        }
        if (this.isVisible && this.history.revision !== requestedHistoryRevision) {
          this.reloadIfHistoryChanged()
        }
      }
    }
  }

  private canLoadMore(): boolean {
    return !this.isInitialLoading && !this.isRefreshing && !this.isLoadingMore &&
      this.loadMoreErrorMessage.length === 0 && this.hasMore && this.cursor !== null
  }

  private async loadMore(): Promise<void> {
    if (!this.canLoadMore() || this.cursor === null) return
    const generation: number = this.requestGeneration
    const requestedCursor: HistoryCursor = this.cursor
    this.isLoadingMore = true
    this.loadMoreErrorMessage = ''
    try {
      const page: HistoryPageResult = await HistoryRepository.loadPage(
        this.context(),
        HISTORY_PAGE_SIZE,
        requestedCursor,
      )
      if (!this.isCurrentRequest(generation)) {
        return
      }
      const appended: NhReadingHistoryItem[] = this.dedupePage(page.items)
      if (appended.length > 0) {
        this.items = this.items.concat(appended)
        this.appendDayGroups(appended)
      }
      this.cursor = page.nextCursor
      this.hasMore = page.hasMore
      this.schedulePinnedDaySync()
    } catch (error) {
      if (this.isCurrentRequest(generation)) {
        this.loadMoreErrorMessage = AppStrings.get('history_load_failed')
      }
    } finally {
      if (this.isCurrentRequest(generation)) {
        this.isLoadingMore = false
      }
    }
  }

  /**
   * A visible pagination failure stays stable at the tail. Only the footer's
   * deliberate retry clears that failure and starts one guarded request;
   * onReachEnd and row-appearance prefetches remain passive while it is shown.
   */
  private retryLoadMore(): void {
    if (
      this.loadMoreErrorMessage.length === 0 ||
      this.isInitialLoading ||
      this.isRefreshing ||
      this.isLoadingMore ||
      !this.hasMore ||
      this.cursor === null
    ) {
      return
    }
    this.loadMoreErrorMessage = ''
    this.loadMore()
  }

  private loadMoreIfNearTail(galleryId: number): void {
    const index: number = this.items.findIndex((item: NhReadingHistoryItem): boolean =>
      item.galleryId === galleryId,
    )
    if (index >= this.items.length - HISTORY_PREFETCH_DISTANCE) {
      this.loadMore()
    }
  }

  private async removeHistory(item: NhReadingHistoryItem): Promise<void> {
    const generation: number = this.requestGeneration + 1
    this.requestGeneration = generation
    this.isInitialLoading = false
    this.isRefreshing = false
    this.isLoadingMore = false
    this.loadMoreErrorMessage = ''
    try {
      await HistoryRepository.remove(this.context(), item.galleryId)
      if (!this.isCurrentRequest(generation)) {
        return
      }
      this.items = this.items.filter((candidate: NhReadingHistoryItem): boolean =>
        candidate.galleryId !== item.galleryId,
      )
      this.removeFromDayGroups(item.galleryId)
      this.scheduleHistoryReorder()
      this.errorMessage = ''
      this.historyLoaded = true
      this.observedHistoryRevision = this.history.revision
      this.schedulePinnedDaySync()
      if (this.hasMore) {
        this.loadMore()
      }
    } catch (error) {
      if (!this.isCurrentRequest(generation)) {
        return
      }
      if (this.isVisible) {
        AppPrompt.showToast(this.getUIContext(), AppStrings.get('history_remove_failed'))
      }
    }
  }

  private async clearHistory(): Promise<void> {
    const generation: number = this.requestGeneration + 1
    this.requestGeneration = generation
    this.isInitialLoading = false
    this.isRefreshing = false
    this.isLoadingMore = false
    try {
      await HistoryRepository.clear(this.context())
      if (!this.isCurrentRequest(generation)) {
        return
      }
      this.items = []
      this.loadedDayGroups = []
      this.reorderSeq++
      this.reorderBaseline.clear()
      this.cursor = null
      this.hasMore = false
      this.errorMessage = ''
      this.loadMoreErrorMessage = ''
      this.historyLoaded = true
      this.observedHistoryRevision = this.history.revision
      this.resetPinnedDayHeader()
    } catch (error) {
      if (!this.isCurrentRequest(generation)) {
        return
      }
      if (this.isVisible) {
        AppPrompt.showToast(this.getUIContext(), AppStrings.get('history_clear_failed'))
      }
    }
  }

  private confirmRemoveHistory(item: NhReadingHistoryItem): void {
    this.getUIContext().showAlertDialog({
      title: AppStrings.get('history_remove_title'),
      message: AppStrings.get('history_remove_message'),
      primaryButton: {
        value: AppStrings.get('common_cancel'),
        action: (): void => {},
      },
      secondaryButton: {
        value: AppStrings.get('history_remove_action'),
        fontColor: Color.Red,
        action: (): void => {
          this.removeHistory(item)
        },
      },
    })
  }

  private confirmClearHistory(): void {
    if (this.items.length === 0) {
      return
    }
    this.getUIContext().showAlertDialog({
      title: AppStrings.get('history_clear_title'),
      message: AppStrings.get('history_clear_message'),
      primaryButton: {
        value: AppStrings.get('common_cancel'),
        action: (): void => {},
      },
      secondaryButton: {
        value: AppStrings.get('history_clear_action'),
        fontColor: Color.Red,
        action: (): void => {
          this.clearHistory()
        },
      },
    })
  }

  private localDayStart(timestamp: number): number {
    if (timestamp <= 0) {
      return 0
    }
    const date: Date = new Date(timestamp)
    return new Date(date.getFullYear(), date.getMonth(), date.getDate()).getTime()
  }

  private refreshCurrentDay(): void {
    this.currentDayStart = this.localDayStart(Date.now())
    this.pinnedDayHeader.currentDayStart = this.currentDayStart
    this.syncPinnedDayHeader()
  }

  private scheduleCurrentDayRefresh(): void {
    if (this.dayRolloverTimer >= 0) {
      clearTimeout(this.dayRolloverTimer)
    }
    const now: Date = new Date()
    const nextLocalMidnight: number = new Date(
      now.getFullYear(),
      now.getMonth(),
      now.getDate() + 1,
    ).getTime()
    this.dayRolloverTimer = setTimeout((): void => {
      this.dayRolloverTimer = -1
      this.refreshCurrentDay()
      this.scheduleCurrentDayRefresh()
    }, Math.max(1, nextLocalMidnight - now.getTime() + 1))
  }

  private resetPinnedDayHeader(): void {
    this.pinnedDayHeader.visible = false
  }

  private schedulePinnedDaySync(): void {
    if (this.pinnedDaySyncTimer >= 0) {
      clearTimeout(this.pinnedDaySyncTimer)
    }
    this.pinnedDaySyncTimer = setTimeout((): void => {
      this.pinnedDaySyncTimer = -1
      this.syncPinnedDayHeader()
    }, 0)
  }

  private onHistoryListArea(area: Area): void {
    this.historyListGlobalY = area.globalPosition.y as number
    this.syncPinnedDayHeader()
  }

  /**
   * Mirrors only a group header that has actually crossed the HDS bottom
   * surface. `getItemRect` intentionally returns a zero rect for off-screen
   * items, so hidden/off-screen groups cannot become a speculative pin target.
   */
  private syncPinnedDayHeader(): void {
    const pinSurfaceTopY: number = this.pinnedDayHeader.pinSurfaceTopY
    if (pinSurfaceTopY < 0 || this.historyListGlobalY < 0) {
      this.resetPinnedDayHeader()
      return
    }
    const groups: HistoryDayGroup[] = this.dayGroups()
    if (groups.length === 0) {
      this.resetPinnedDayHeader()
      return
    }
    const pinSurfaceYInList: number = pinSurfaceTopY - this.historyListGlobalY
    // The scaffold's inset occupies index 0; failure feedback never inserts a row.
    const firstGroupIndex: number = 1
    let activeGroup: HistoryDayGroup | undefined = undefined
    let activeHeaderY: number = -Infinity
    try {
      for (let index: number = 0; index < groups.length; index += 1) {
        const groupRect = this.scroller.getItemRect(firstGroupIndex + index)
        if (
          groupRect.height > 0 &&
          groupRect.y < pinSurfaceYInList &&
          groupRect.y > activeHeaderY
        ) {
          activeGroup = groups[index]
          activeHeaderY = groupRect.y
        }
      }
    } catch (_error) {
      // Before List attachment the controller has no geometry. A hidden
      // mirror is the only correct state until the next area/scroll callback.
      this.resetPinnedDayHeader()
      return
    }
    if (activeGroup === undefined) {
      this.resetPinnedDayHeader()
      return
    }
    const currentDayStart: number = this.currentDayStart > 0
      ? this.currentDayStart
      : this.localDayStart(Date.now())
    if (this.pinnedDayHeader.dayStart !== activeGroup.dayStart) {
      this.pinnedDayHeader.dayStart = activeGroup.dayStart
    }
    if (this.pinnedDayHeader.currentDayStart !== currentDayStart) {
      this.pinnedDayHeader.currentDayStart = currentDayStart
    }
    this.pinnedDayHeader.visible = true
  }

  /** Resolve relative day text only when the header is rendered, never in RDB. */
  private dayLabel(dayStart: number): string {
    if (dayStart <= 0) {
      return AppStrings.get('history_earlier')
    }
    const currentDayStart: number = this.currentDayStart > 0
      ? this.currentDayStart
      : this.localDayStart(Date.now())
    const dayDelta: number = Math.round((currentDayStart - dayStart) / 86400000)
    if (dayDelta === 0) {
      return AppStrings.get('history_today')
    }
    if (dayDelta === 1) {
      return AppStrings.get('history_yesterday')
    }
    if (dayDelta === 2) {
      return AppStrings.get('history_day_before_yesterday')
    }
    const date: Date = new Date(dayStart)
    const year: string = `${date.getFullYear()}`
    const month: string = `${date.getMonth() + 1}`.padStart(2, '0')
    const day: string = `${date.getDate()}`.padStart(2, '0')
    return `${year}-${month}-${day}`
  }

  private dayGroups(): HistoryDayGroup[] {
    return this.loadedDayGroups
  }

  private resetDayGroups(items: NhReadingHistoryItem[]): void {
    const existingByDay: Map<number, HistoryDayGroup> = new Map<number, HistoryDayGroup>()
    const existingRows = new Map<number, HistoryRowState>()
    this.loadedDayGroups.forEach((group: HistoryDayGroup): void => {
      existingByDay.set(group.dayStart, group)
      group.dataSource.getAll().forEach((row: HistoryRowState) => {
        existingRows.set(row.galleryId, row)
      })
    })
    const groups: HistoryDayGroup[] = []
    const rowsByDay: Map<number, HistoryRowState[]> = new Map<number, HistoryRowState[]>()
    items.forEach((item: NhReadingHistoryItem): void => {
      const dayStart: number = this.localDayStart(item.lastOpenedAt)
      let rows: HistoryRowState[] | undefined = rowsByDay.get(dayStart)
      if (rows === undefined) {
        rows = []
        rowsByDay.set(dayStart, rows)
        let group: HistoryDayGroup | undefined = existingByDay.get(dayStart)
        if (group === undefined) {
          group = new HistoryDayGroup(dayStart)
        }
        groups.push(group)
      }
      let row = existingRows.get(item.galleryId)
      if (row === undefined) {
        row = new HistoryRowState(item)
      } else {
        row.record = item
      }
      rows.push(row)
    })
    groups.forEach((group: HistoryDayGroup): void => {
      group.dataSource.setData(rowsByDay.get(group.dayStart) ?? [])
    })
    this.loadedDayGroups = groups
  }

  private appendDayGroups(items: NhReadingHistoryItem[]): void {
    if (items.length === 0) {
      return
    }
    const groups: HistoryDayGroup[] = this.loadedDayGroups.slice()
    let group: HistoryDayGroup | undefined = groups.length > 0 ? groups[groups.length - 1] : undefined
    items.forEach((item: NhReadingHistoryItem): void => {
      const dayStart: number = this.localDayStart(item.lastOpenedAt)
      if (group === undefined || group.dayStart !== dayStart) {
        group = new HistoryDayGroup(dayStart)
        groups.push(group)
      }
      group.dataSource.appendData([new HistoryRowState(item)])
    })
    this.loadedDayGroups = groups
  }

  private removeFromDayGroups(galleryId: number): void {
    for (let index: number = 0; index < this.loadedDayGroups.length; index += 1) {
      const group: HistoryDayGroup = this.loadedDayGroups[index]
      if (!group.dataSource.removeGallery(galleryId)) {
        continue
      }
      if (group.dataSource.totalCount() === 0) {
        const groups: HistoryDayGroup[] = this.loadedDayGroups.slice()
        groups.splice(index, 1)
        this.loadedDayGroups = groups
      }
      return
    }
  }

  private dedupePage(items: NhReadingHistoryItem[]): NhReadingHistoryItem[] {
    const loadedIds: Set<number> = new Set<number>()
    this.items.forEach((item: NhReadingHistoryItem): void => {
      loadedIds.add(item.galleryId)
    })
    const unique: NhReadingHistoryItem[] = []
    items.forEach((item: NhReadingHistoryItem): void => {
      if (item.galleryId > 0 && !loadedIds.has(item.galleryId)) {
        loadedIds.add(item.galleryId)
        unique.push(item)
      }
    })
    return unique
  }

  @Builder
  private HistoryDayHeader(group: HistoryDayGroup) {
    Text(this.dayLabel(group.dayStart))
      .id(this.historyDayHeaderId(group.dayStart.toString()))
      .attributeModifier(this.listReorder.modifierFor(this.historyDayKey(group.dayStart.toString())))
      .fontSize(ThemeTokens.FONT_SIZE_BODY)
      .fontWeight(FontWeight.Bold)
      .fontColor(ThemeTokens.BRAND)
    .width('100%')
    .padding({
      left: ThemeTokens.SPACE_SM,
      right: ThemeTokens.SPACE_SM,
      top: ThemeTokens.SPACE_SM,
      bottom: ThemeTokens.SPACE_XS,
    })
  }

  @Builder
  private HistoryEntry(item: HistoryRowState) {
    HistoryListRow({
      item: item.record,
      transitionCoverId: this.galleryDetailSourceCoverId(item),
      onOpenGallery: (galleryId: number): void => {
        this.openGalleryDetail(item)
      },
    })
      .gesture(
        LongPressGesture({ repeat: false, duration: 500 })
          .onAction((): void => {
            this.confirmRemoveHistory(item.record)
          }),
      )
  }

  /**
   * The swipe affordance deliberately invokes the same confirmation path as
   * long press. It is not a destructive shortcut and does not mutate RDB
   * before the user confirms.
   */
  @Builder
  private HistoryDeleteSwipe(item: HistoryRowState) {
    Row() {
      Button() {
        SymbolGlyph($r('sys.symbol.trash'))
          .fontSize(ThemeTokens.FONT_SIZE_TITLE)
          .fontColor([Color.White])
      }
      .width(ThemeTokens.MIN_TOUCH_TARGET)
      .height(ThemeTokens.MIN_TOUCH_TARGET)
      .backgroundColor(Color.Red)
      .accessibilityText(AppStrings.get('history_remove_action'))
      .onClick((): void => {
        this.confirmRemoveHistory(item.record)
      })
    }
    .height('100%')
    .padding({ left: ThemeTokens.SPACE_MD, right: ThemeTokens.SPACE_MD })
    .justifyContent(FlexAlign.Center)
  }

  @Builder
  private HistoryDayGroups() {
    ForEach(this.dayGroups(), (group: HistoryDayGroup): void => {
      ListItemGroup({ header: this.HistoryDayHeader(group), space: 0 }) {
        LazyForEach(group.dataSource, (item: HistoryRowState): void => {
          ListItem() {
            GalleryDetailTransitionSourceSlot({
              sourceComponentId: this.galleryDetailSourceId(item),
            }) {
              this.HistoryEntry(item)
            }
          }
          .id(this.galleryDetailSourceId(item))
          .attributeModifier(this.listReorder.modifierFor(this.historyRowKey(item.galleryId.toString())))
          .swipeAction({
            end: () => {
              this.HistoryDeleteSwipe(item)
            },
          })
          .onAppear((): void => {
            this.loadMoreIfNearTail(item.galleryId)
          })
        }, (item: HistoryRowState): string => item.galleryId.toString())
      }
    }, (group: HistoryDayGroup): string => `${group.dayStart}`)
  }

  @Builder
  private HistoryLoadingFooter() {
    LoadingFooter({
      isLoading: this.isLoadingMore,
      isError: this.loadMoreErrorMessage.length > 0,
      canLoadMore: CollectionFooterState.canOfferMore(
        this.isRefreshing,
        this.hasMore,
        this.isLoadingMore,
        this.loadMoreErrorMessage.length > 0,
      ),
      isComplete: this.items.length > 0 && CollectionFooterState.isComplete(
        this.isRefreshing,
        this.hasMore,
        this.isLoadingMore,
        this.loadMoreErrorMessage.length > 0,
      ),
      errorMessage: this.loadMoreErrorMessage,
      onRetry: (): void => {
        this.retryLoadMore()
      },
      onLoadMore: (): void => {
        this.loadMore()
      },
    })
  }

  /** The reference keeps every state inside the one scroll owner. */
  @Builder
  private HistoryRows() {
    if (this.isInitialLoading && this.items.length === 0) {
      ListItem() {
        Column() {
          PageLoadingState({ text: AppStrings.get('history_loading') })
        }
        .height(240)
        .justifyContent(FlexAlign.Center)
      }
    } else if (this.errorMessage.length > 0 && this.items.length === 0) {
      ListItem() {
        Column() {
          PageErrorState({
            message: this.errorMessage,
            onRetry: (): void => {
              this.reload(true)
            },
          })
        }
        .height(240)
        .justifyContent(FlexAlign.Center)
      }
    } else if (this.items.length === 0) {
      ListItem() {
        PageEmptyState({ message: AppStrings.get('history_empty') })
      }
    } else {
      this.HistoryDayGroups()
      ListItem() {
        this.HistoryLoadingFooter()
      }
    }
  }

  build() {
    Column() {
      PullRefreshListScaffold({
        scroller: this.scroller,
        listSpace: 0,
        bottomPadding: ThemeTokens.LIST_BOTTOM_PADDING,
        controller: this.refreshController,
        onRefresh: async (): Promise<void> => {
          await this.reload(true)
        },
        canStartBottomRefresh: (): boolean => this.canLoadMore(),
        onBottomRefresh: (): Promise<void> => this.loadMore(),
        onReachEnd: (): void => {
          this.loadMore()
        },
        onDidScroll: (offset: number, state: ScrollState): void => {
          this.syncPinnedDayHeader()
          if (state === ScrollState.Idle) {
            this.refreshReorderBaseline()
          }
          if (this.onDidScroll) {
            this.onDidScroll(offset, state)
          }
        },
        onListAreaChange: (area: Area): void => {
          this.onHistoryListArea(area)
        },
      }) {
        this.HistoryRows()
      }
    }
    .width('100%')
    .height('100%')
    .id(this.galleryDetailSourceSurfaceId())
    .backgroundColor(ThemeTokens.SURFACE)
  }
}
