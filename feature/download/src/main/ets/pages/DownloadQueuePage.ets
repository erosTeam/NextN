import { ReaderArchiveSource, ReaderZipArchive } from 'shared'
import { DownloadExportFormat, DownloadExportService, DownloadBatchExportResult } from 'shared'
import { common } from '@kit.AbilityKit'
import { image } from '@kit.ImageKit'
import { FrameCallback, UIUtils, SymbolGlyphModifier, LoadingDialogV2 } from '@kit.ArkUI'
import {
  AppPrompt,
  appMotion,
  connectMotionSettings,
  GalleryDetailTransitionCoordinator,
  GalleryDetailTransitionSourceSlot,
  GalleryListReorderState,
  ReorderRect,
  connectGalleryListReorder,
  ReaderThumbnailTransitionCoordinator,
  ReaderThumbnailTransitionState,
  connectReaderThumbnailTransition,
  connectNhReadProgress,
  NhGalleryPage,
  NhGallerySummary,
  DownloadQueueAction,
  DownloadQueueActionBridge,
  DownloadQueueActionState,
  DownloadBatchResult,
  DownloadQueueService,
  DownloadQueueSignalState,
  DownloadQueueState,
  AppStrings,
  NhDownloadTask,
  NhDownloadTaskProjection,
  NhDownloadSortMode,
  NhDownloadTaskStatus,
  PageEmptyState,
  PageErrorState,
  PageLoadingState,
  GalleryThumbnail,
  SecondaryListScaffold,
  ThemeTokens,
  connectDownloadQueueActions,
  connectDownloadQueue,
  connectDownloadQueueSignal,
} from 'shared'
import { appMenuOptions, appSheetOptions, NextNModalScaffold, NextNListRow, NextNGroupedListSection, ListRowDivider } from 'shared'
import {
  DOWNLOAD_TITLE_SEARCH_HEIGHT,
} from '../components/DownloadTitleBar'
import {
  DownloadPinnedGroupHeaderState,
  DOWNLOAD_PINNED_GROUP_HEADER_HEIGHT,
  connectDownloadPinnedGroupHeader,
  DownloadGroupCaption,
} from '../components/DownloadPinnedGroupHeader'

// Only NH gallery formats. Keep the native submenu builder alive until ArkUI
// expands it, and bind its callbacks to the task which opened this menu.
const GALLERY_FORMATS: string[] = [DownloadExportFormat.CBZ, DownloadExportFormat.ZIP,
  DownloadExportFormat.EPUB, DownloadExportFormat.HTMLZ, DownloadExportFormat.PDF]

@ComponentV2
struct DownloadActionMenu {
  @Require @Param task: NhDownloadTask
  @Param readable: boolean = false
  @Event read: (task: NhDownloadTask) => void = () => {}
  @Event remove: (task: NhDownloadTask) => void = () => {}
  @Event exportFile: (task: NhDownloadTask, format: string) => void = () => {}

  @Builder
  private Formats() {
    Menu() {
      ForEach(GALLERY_FORMATS, (format: string) => {
        MenuItem({ content: AppStrings.get('download_export_' + format) })
          .onClick((): void => { this.exportFile(this.task, format) })
      }, (format: string): string => format)
    }
  }

  build() {
    Menu() {
      if (this.readable) {
        MenuItem({ content: AppStrings.get('download_read_export') })
          .onClick((): void => { this.read(this.task) })
      }
      if (this.task.isComplete()) {
        MenuItem({ content: AppStrings.get('download_export'), builder: () => { this.Formats() } })
      }
      MenuItem({ content: AppStrings.get('download_delete_task') })
        .onClick((): void => { this.remove(this.task) })
    }.subMenuExpandingMode(SubMenuExpandingMode.STACK_EXPAND)
  }
}

class DownloadReorderFrame extends FrameCallback {
  private run: () => void
  constructor(run: () => void) {
    super()
    this.run = run
  }
  onFrame(_time: number): void { this.run() }
}

interface DepartingTask {
  pixels: image.PixelMap
  x: number
  y: number
  width: number
  height: number
}

// These mirror the local pieces of NextE's DownloadGalleryTaskCard. They stay
// page-local because the queue model deliberately contains no visual concerns.
const DOWNLOAD_TASK_PROGRESS_HEIGHT: number = 4
const DOWNLOAD_TASK_COVER_WIDTH: number = 78
const DOWNLOAD_TASK_COVER_HEIGHT: number = 110
const DOWNLOAD_TASK_CARD_PADDING: number = ThemeTokens.SPACE_SM
const DOWNLOAD_TASK_COVER_RADIUS: number = ThemeTokens.RADIUS_CARD - DOWNLOAD_TASK_CARD_PADDING
const DOWNLOAD_TASK_ACTION_SIZE: number = 32
const DOWNLOAD_TASK_ACTION_BUTTON_SIZE: number = DOWNLOAD_TASK_ACTION_SIZE - ThemeTokens.SPACE_XS

/**
 * A queued download already retains the gallery thumbnail URL captured at
 * enqueue time. Keep that visual identity local to the queue card instead of
 * issuing another gallery request just to render a cover. The cover is a
 * separate hit target: it opens the gallery while the card and inline actions
 * retain their reader and pause/resume behavior.
 */
@ComponentV2
struct DownloadTaskCover {
  @Require @Param task: NhDownloadTask
  @Param coverId: string = ''
  @Event onOpenGallery?: (galleryId: number) => void

  build() {
    GalleryThumbnail({
      src: this.task.thumbnailUrl,
      surfaceId: this.coverId,
      widthValue: DOWNLOAD_TASK_COVER_WIDTH,
      heightValue: DOWNLOAD_TASK_COVER_HEIGHT,
      objectFit: ImageFit.Cover,
      radius: DOWNLOAD_TASK_COVER_RADIUS,
    })
      .backgroundColor(ThemeTokens.COVER_PLACEHOLDER)
      .borderRadius(DOWNLOAD_TASK_COVER_RADIUS)
      .accessibilityText(AppStrings.get('gallery_action_open'))
      .onClick((): void => {
        if (this.onOpenGallery) {
          this.onOpenGallery(this.task.galleryId)
        }
      })
  }
}

/**
 * Presentation-only failure codes. DownloadQueueService retains raw storage
 * and transport failures on its worker/task boundary; this page maps the
 * visible state to localized copy without changing queue behavior.
 */
class DownloadQueueUiErrorCode {
  static readonly LOAD_FAILED: string = 'download_queue_load_failed'
  static readonly UPDATE_FAILED: string = 'download_queue_update_failed'
  static readonly REMOVE_FAILED: string = 'download_queue_remove_failed'
  static readonly EXPORT_FAILED: string = 'download_queue_export_failed'
}

/**
 * The real fifth root: app-private downloads only appear after the queue
 * exists. Single tasks use a native submenu. Batch export uses the grouped
 * format sheet and starts only after the native sheet has disappeared.
 */
@ComponentV2
export struct DownloadQueuePage {
  @Local selectedIds: Set<number> = new Set<number>()
  private suppressedSelectionId: number = 0
  @Local tasks: NhDownloadTask[] = []
  @Local isLoading: boolean = true
  @Local errorMessage: string = ''
  @Param scroller: Scroller = new Scroller()
  @Event onOpenGallery?: (galleryId: number, seed?: NhGallerySummary) => void
  @Event onOpenArchive?: (galleryId: number, source: ReaderArchiveSource) => void
  @Event onOpenReader?: (galleryId: number, animated: boolean) => void
  @Param active: boolean = true
  @Local private readerTransition: ReaderThumbnailTransitionState = connectReaderThumbnailTransition()
  private transitionScope: string = GalleryDetailTransitionCoordinator.allocateScope('download')
  private listReorder: GalleryListReorderState = connectGalleryListReorder()
  private reorderSeq: number = 0
  @Event onDidScroll?: (offset: number, state: ScrollState) => void
  @Local queue: DownloadQueueState = connectDownloadQueue()
  @Local queueSignal: DownloadQueueSignalState = connectDownloadQueueSignal()
  @Local queueProjectionTick: number = 0
  @Local taskGroups: NhDownloadTask[][] = [[], [], [], []]
  /** Sort is page-local; search draft/open state lives in the HDS bridge. */
  @Local sortMode: string = NhDownloadSortMode.ADDED_DESC
  @Local sortMenuShown: boolean = false
  @Local taskActionMenuGalleryId: number = 0
  @Local private batchExportSheetShown: boolean = false
  private mounted: boolean = false
  private pendingFormat: string = ''
  @Local private exportProgress: string = ''
  private exportDialogId: number = -1
  @Local titleActions: DownloadQueueActionState = connectDownloadQueueActions()
  @Local private pinnedGroupHeader: DownloadPinnedGroupHeaderState = connectDownloadPinnedGroupHeader()
  /**
   * EntryAbility restores the durable queue before the root tabs mount. The
   * page keeps a fallback only when no startup result exists. It observes an
   * in-flight startup restore without becoming a second storage owner. A
   * known startup failure remains in the existing error state until the user
   * explicitly retries it; mounting or re-entering this tab never retries.
   */
  private queueBootstrapResolved: boolean = false
  private queueBootstrapInFlight: boolean = false
  /** A failed first restore stays visible until the user explicitly retries it. */
  private queueBootstrapAttempted: boolean = false
  private queueBootstrapGeneration: number = 0
  /** Last queue publication projected into this page-local search/sort view. */
  private resolvedQueueRevision: number = -1
  private handledTitleActionSeq: number = 0
  private downloadListGlobalY: number = -1
  private pinnedGroupSyncTimer: number = -1
  private projectionTimer: number = -1
  private queueSnapshotPending: boolean = false

  aboutToAppear(): void {
    this.mounted = true
    // Do not replay an old retained title command when this page is recreated.
    this.handledTitleActionSeq = this.titleActions.commandSeq
    this.publishSelection()
    this.resetPinnedGroupHeader()
    this.ensureQueueForAppearance()
  }

  aboutToDisappear(): void {
    this.mounted = false
    this.pendingFormat = ''
    this.closeExportProgress()
    if (this.projectionTimer !== -1) clearTimeout(this.projectionTimer)
    this.projectionTimer = -1
    this.queueSnapshotPending = false
    this.reorderSeq++
    this.releaseDeparture()
    if (this.pinnedGroupSyncTimer >= 0) {
      clearTimeout(this.pinnedGroupSyncTimer)
      this.pinnedGroupSyncTimer = -1
    }
    this.downloadListGlobalY = -1
    this.taskActionMenuGalleryId = 0
    this.resetPinnedGroupHeader()
  }

  @Monitor('queueSignal.version')
  onQueueChanged(): void {
    this.queueSnapshotPending = true
    this.scheduleProjection()
  }

  // Projection can flush native layout for a reorder. Leave Monitor first and
  // combine queue and filter changes into one read of the latest view.
  private scheduleProjection(): void {
    if (this.projectionTimer !== -1) return
    this.projectionTimer = setTimeout((): void => {
      this.projectionTimer = -1
      if (this.queueSnapshotPending) {
        this.queueSnapshotPending = false
        this.refreshQueueSnapshot()
      } else {
        this.rebuildTaskProjection()
      }
    }, 0)
  }

  private refreshQueueSnapshot(): void {
    // The signal is published after every in-memory queue replacement,
    // including per-page progress. Rebuild the retained page's local
    // projection without re-reading durable storage.
    if (!this.queueBootstrapResolved && DownloadQueueService.isRestored()) {
      this.adoptRestoredQueue()
      return
    }
    this.projectQueueSnapshot()
  }

  private ensureQueueForAppearance(): void {
    if (!this.queueBootstrapResolved && DownloadQueueService.isRestored()) {
      this.adoptRestoredQueue()
      return
    }
    if (!this.queueBootstrapAttempted) {
      if (DownloadQueueService.isBootstrapRestorePending()) {
        this.observeBootstrapRestore()
        return
      }
      if (DownloadQueueService.hasFailedBootstrapRestore()) {
        this.adoptFailedBootstrapRestore()
        return
      }
      this.bootstrapQueue()
      return
    }
    if (!this.queueBootstrapResolved) {
      return
    }
    this.reconcileQueueProjection()
    // aboutToDisappear clears the HDS mirror. Re-arm the existing geometry
    // sync without rebuilding cards or changing the ListItemGroup indexes.
    this.schedulePinnedGroupSync()
  }

  private observeBootstrapRestore(): void {
    if (this.queueBootstrapAttempted || this.queueBootstrapInFlight) {
      return
    }
    const task: Promise<void> | null = DownloadQueueService.currentBootstrapRestoreTask()
    if (task === null) {
      this.bootstrapQueue()
      return
    }
    const generation: number = this.queueBootstrapGeneration + 1
    this.queueBootstrapGeneration = generation
    this.queueBootstrapAttempted = true
    this.queueBootstrapInFlight = true
    this.isLoading = true
    this.errorMessage = ''
    task.then(
      (): void => {
        if (generation !== this.queueBootstrapGeneration) {
          return
        }
        if (DownloadQueueService.isRestored()) {
          this.adoptRestoredQueue()
          return
        }
        this.adoptFailedBootstrapRestore()
      },
      (): void => {
        if (generation === this.queueBootstrapGeneration) {
          this.adoptFailedBootstrapRestore()
        }
      },
    )
  }

  private adoptRestoredQueue(): void {
    this.queueBootstrapAttempted = true
    this.queueBootstrapResolved = true
    this.queueBootstrapInFlight = false
    this.isLoading = false
    this.errorMessage = ''
    this.projectQueueSnapshot()
  }

  private adoptFailedBootstrapRestore(): void {
    this.queueBootstrapAttempted = true
    this.queueBootstrapResolved = false
    this.queueBootstrapInFlight = false
    this.isLoading = false
    this.resolvedQueueRevision = -1
    this.errorMessage = this.queueErrorMessage(DownloadQueueUiErrorCode.LOAD_FAILED)
  }

  private reconcileQueueProjection(): void {
    if (this.resolvedQueueRevision === this.queue.revision) {
      return
    }
    this.projectQueueSnapshot()
  }

  private projectQueueSnapshot(): void {
    // Preserve the queue's observed task identities. Stable ForEach keys then
    // keep their rows while @Trace field changes and this tick invalidate the
    // dynamic progress/status builders.
    this.tasks = this.queue.tasks.slice()
    this.resolvedQueueRevision = this.queue.revision
    this.rebuildTaskProjection()
    this.queueProjectionTick += 1
  }

  @Monitor('titleActions.searchText', 'sortMode')
  onLocalPresentationChanged(): void {
    this.scheduleProjection()
  }

  @Monitor('pinnedGroupHeader.folded')
  onGroupFoldChanged(): void {
    // Invalidate staged offsets. The next publication measures the live List
    // from its folded membership, so there is no cached baseline to replay.
    this.reorderSeq++
    this.publishSelection()
    this.schedulePinnedGroupSync()
  }

  @Monitor('pinnedGroupHeader.pinSurfaceTopY')
  onPinnedGroupSurfaceChanged(): void {
    this.syncPinnedGroupHeader()
  }

  @Monitor('titleActions.commandSeq')
  onTitleActionRequested(): void {
    if (this.titleActions.commandSeq <= this.handledTitleActionSeq) {
      return
    }
    this.handledTitleActionSeq = this.titleActions.commandSeq
    if (this.titleActions.batchBusy) return
    if (this.titleActions.command === DownloadQueueAction.SELECT) this.beginSelection()
    if (this.titleActions.command === DownloadQueueAction.CANCEL_SELECTION) this.titleActions.selectionMode = false
    if (this.titleActions.command === DownloadQueueAction.SELECT_ALL) this.selectAll()
    if (this.titleActions.command === DownloadQueueAction.PAUSE_SELECTED) this.applyVisibleBatch(true, true)
    if (this.titleActions.command === DownloadQueueAction.RESUME_SELECTED) this.applyVisibleBatch(false, true)
    if (this.titleActions.command === DownloadQueueAction.EXPORT_SELECTED &&
      this.titleActions.selectionMode && this.titleActions.selectedExportable > 0) {
      if (this.batchExportSheetShown || this.pendingFormat) return
      this.batchExportSheetShown = true
    }
    if (this.titleActions.command === DownloadQueueAction.DELETE_SELECTED) this.confirmDeleteSelected()
    if (this.titleActions.command === DownloadQueueAction.TOGGLE_SEARCH) {
      this.toggleSearch()
      return
    }
    if (this.titleActions.command === DownloadQueueAction.OPEN_SORT_MENU) {
      this.sortMenuShown = true
      return
    }
    if (this.titleActions.command === DownloadQueueAction.PAUSE_VISIBLE) {
      this.applyVisibleBatch(true)
      return
    }
    if (this.titleActions.command === DownloadQueueAction.RESUME_VISIBLE) {
      this.applyVisibleBatch(false)
    }
  }

  @Monitor('titleActions.selectionMode')
  private onSelectionChanged(): void {
    if (!this.titleActions.selectionMode) {
      this.pendingFormat = ''
      this.batchExportSheetShown = false
      this.selectedIds = new Set<number>()
      this.suppressedSelectionId = 0
      this.publishSelection()
    }
  }

  // Count and execute against the same projection. A folded or filtered
  // task must not survive as an invisible selection in the title bar.
  private canBatch(task: NhDownloadTask, pause: boolean): boolean {
    return pause ? task.status === NhDownloadTaskStatus.DOWNLOADING || task.status === NhDownloadTaskStatus.QUEUED :
      task.status === NhDownloadTaskStatus.PAUSED || task.status === NhDownloadTaskStatus.ERROR
  }

  private publishSelection(): void {
    const visible = this.visibleTasks()
    const kept = new Set<number>()
    let pausable = 0
    let resumable = 0
    let selectedPausable = 0
    let selectedResumable = 0
    let exportable = 0
    for (const task of visible) {
      const pause = this.canBatch(task, true)
      const resume = this.canBatch(task, false)
      if (pause) pausable++
      if (resume) resumable++
      if (!this.selectedIds.has(task.galleryId)) continue
      kept.add(task.galleryId)
      if (pause) selectedPausable++
      if (resume) selectedResumable++
      if (task.isComplete()) exportable++
    }
    // 删除按点选先后处理。重新分组只剔除隐藏项，不能用列表顺序重建选中集合。
    if (kept.size !== this.selectedIds.size) {
      this.selectedIds = new Set<number>(Array.from(this.selectedIds).filter((id: number) => kept.has(id)))
    }
    this.titleActions.visibleCount = visible.length
    this.titleActions.selectedCount = kept.size
    this.titleActions.selectedExportable = exportable
    this.titleActions.allSelected = visible.length > 0 && kept.size === visible.length
    this.titleActions.selectedPausable = selectedPausable
    this.titleActions.selectedResumable = selectedResumable
    DownloadQueueActionBridge.reportVisibleEligibility(pausable, resumable)
  }

  private beginSelection(id: number = 0): void {
    if (this.titleActions.batchBusy || this.titleActions.selectionMode) return
    this.closeTaskActionMenu()
    this.sortMenuShown = false
    this.selectedIds = new Set<number>(id > 0 ? [id] : [])
    this.titleActions.selectionMode = true
    this.suppressedSelectionId = id
    this.publishSelection()
  }

  private setSelected(id: number, selected: boolean): void {
    if (!this.titleActions.selectionMode || this.titleActions.batchBusy || this.selectedIds.has(id) === selected) return
    const next: Set<number> = new Set<number>(this.selectedIds)
    if (selected) next.add(id)
    else next.delete(id)
    this.selectedIds = next
    this.publishSelection()
  }

  private selectionTouch(event: TouchEvent): void {
    if (event.type === TouchType.Down) this.suppressedSelectionId = 0
  }

  private handleSelectionClick(id: number): boolean {
    if (this.suppressedSelectionId === id) {
      this.suppressedSelectionId = 0
      return true
    }
    if (!this.titleActions.selectionMode) return false
    this.setSelected(id, !this.selectedIds.has(id))
    return true
  }

  private selectAll(): void {
    this.selectedIds = new Set<number>(this.titleActions.allSelected ? [] :
      this.visibleTasks().map((task: NhDownloadTask) => task.galleryId))
    this.publishSelection()
  }

  private confirmDeleteSelected(): void {
    const ids: number[] = Array.from(this.selectedIds)
    if (ids.length === 0) return
    this.getUIContext().showAlertDialog({
      title: AppStrings.get('download_delete_confirm_title'),
      message: AppStrings.get('download_batch_delete_confirm').replace('%s', `${ids.length}`),
      primaryButton: { value: AppStrings.get('common_cancel'), action: (): void => {} },
      secondaryButton: { value: AppStrings.get('download_delete_confirm_action'), fontColor: Color.Red,
        action: (): void => { this.deleteSelected(ids) } },
    })
  }

  private async deleteSelected(ids: number[]): Promise<void> {
    if (this.titleActions.batchBusy) return
    this.titleActions.batchBusy = true
    DownloadQueueService.cancelSelectedStarts(ids)
    const failed: number[] = []
    try {
      for (let index: number = 0; index < ids.length; index++) {
        this.titleActions.batchProgress = AppStrings.get('download_batch_deleting').replace('%s', `${index + 1}/${ids.length}`)
        try { await DownloadQueueService.remove(this.context(), ids[index]) }
        catch (_error) { failed.push(ids[index]) }
      }
    } finally {
      this.titleActions.batchBusy = false
      this.titleActions.batchProgress = ''
      this.selectedIds = new Set<number>(failed)
      this.titleActions.selectionMode = failed.length > 0
      this.tasks = DownloadQueueService.snapshot()
      this.rebuildTaskProjection()
    }
    this.getUIContext().getPromptAction().showToast({ message: AppStrings.get('download_batch_deleted')
      .replace('%1$s', `${ids.length - failed.length}`).replace('%2$s', `${failed.length}`) })
  }

  private context(): common.UIAbilityContext {
    return this.getUIContext().getHostContext() as common.UIAbilityContext
  }

  /**
   * This is a bootstrap/error-retry boundary, never an appearance refresh.
   * The service already serializes cold restore; the page guard additionally
   * keeps a retained empty queue from briefly returning to PageLoadingState.
   */
  private async bootstrapQueue(): Promise<void> {
    if (this.queueBootstrapResolved || this.queueBootstrapInFlight) {
      return
    }
    const generation: number = this.queueBootstrapGeneration + 1
    this.queueBootstrapGeneration = generation
    this.queueBootstrapAttempted = true
    this.queueBootstrapInFlight = true
    this.isLoading = true
    this.errorMessage = ''
    try {
      await DownloadQueueService.restore(this.context())
      if (generation === this.queueBootstrapGeneration) {
        this.queueBootstrapResolved = true
        this.projectQueueSnapshot()
      }
    } catch (_error) {
      if (generation === this.queueBootstrapGeneration) {
        // Only a failed bootstrap re-opens this boundary for the explicit
        // retry action. Queue revisions themselves are projection-only.
        this.queueBootstrapResolved = false
        this.resolvedQueueRevision = -1
        this.errorMessage = this.queueErrorMessage(DownloadQueueUiErrorCode.LOAD_FAILED)
      }
    } finally {
      if (generation === this.queueBootstrapGeneration) {
        this.queueBootstrapInFlight = false
        this.isLoading = false
      }
    }
  }

  private taskKey(task: NhDownloadTask): string {
    return this.transitionScope + '-task-' + task.galleryId
  }

  private headerKey(group: number): string {
    return 'header:' + this.transitionScope + ':' + group
  }

  private openTaskGallery(task: NhDownloadTask): void {
    if (!this.onOpenGallery) return
    const seed = new NhGallerySummary()
    seed.id = task.galleryId
    seed.mediaId = task.mediaId
    seed.englishTitle = task.title
    seed.thumbnailUrl = task.thumbnailUrl
    seed.pageCount = task.pageCount
    const key = this.taskKey(task)
    GalleryDetailTransitionCoordinator.open(this.getUIContext(), key, seed.id.toString(),
      (): void => { this.onOpenGallery?.(seed.id, seed) },
      key + '-cover', task.thumbnailUrl, ThemeTokens.RADIUS_CARD, DOWNLOAD_TASK_COVER_RADIUS,
      this.transitionScope, (): boolean => this.active && this.visibleTasks().some(
        (row: NhDownloadTask): boolean => row.galleryId === seed.id))
  }

  private openTaskIfComplete(task: NhDownloadTask): void {
    if (!task.isComplete()) {
      return
    }
    if (this.onOpenReader) {
      const index = Math.max(0, connectNhReadProgress().index(task.galleryId))
      const entry = new NhGalleryPage()
      entry.number = index + 1
      entry.thumbnailUrl = task.thumbnailUrl
      ReaderThumbnailTransitionCoordinator.openDirect(this.getUIContext(), this.taskKey(task) + '-reader-cover',
        '', ReaderThumbnailTransitionCoordinator.DIRECT_KIND_CARD, Color.Transparent, DOWNLOAD_TASK_COVER_RADIUS,
        0, task.galleryId.toString(), index, entry,
        (animated: boolean): void => { this.onOpenReader?.(task.galleryId, animated) })
    } else if (this.onOpenGallery) {
      this.openTaskGallery(task)
    }
  }

  private async toggleTask(task: NhDownloadTask): Promise<void> {
    if (task.isComplete()) {
      this.openTaskIfComplete(task)
      return
    }
    try {
      if (task.status === NhDownloadTaskStatus.DOWNLOADING || task.status === NhDownloadTaskStatus.QUEUED) {
        await DownloadQueueService.pause(this.context(), task.galleryId)
      } else {
        await DownloadQueueService.resume(this.context(), task.galleryId)
      }
      this.tasks = DownloadQueueService.snapshot()
      this.rebuildTaskProjection()
    } catch (_error) {
      AppPrompt.showToast(this.getUIContext(), this.queueErrorMessage(DownloadQueueUiErrorCode.UPDATE_FAILED))
    }
  }

  // Only a format choice starts an export. Closing or swiping the sheet discards it.
  @Builder
  private BatchExportSheet() {
    NextNModalScaffold({
      expandable: true,
      title: AppStrings.get('download_export_selected'),
      onClose: (): void => { this.batchExportSheetShown = false },
    }) {
      ListItem() {
        NextNGroupedListSection({ inModal: true }) {
          ForEach(GALLERY_FORMATS, (format: string, index: number) => {
            if (index > 0) ListRowDivider()
            NextNListRow({
              title: AppStrings.get('download_export_' + format), showChevron: false,
              onAction: (): void => {
                if (!this.batchExportSheetShown || this.pendingFormat) return
                this.pendingFormat = format
                this.batchExportSheetShown = false
              },
            })
          }, (format: string): string => format)
        }
      }
    }
  }

  @Builder
  private ExportLoadingDialog() {
    LoadingDialogV2({ content: this.exportProgress })
  }

  private async showExportProgress(): Promise<void> {
    this.exportProgress = AppStrings.get('download_export_started')
    try {
      this.exportDialogId = await this.getUIContext().getPromptAction().openCustomDialog({
        builder: (): void => { this.ExportLoadingDialog() },
        alignment: DialogAlignment.Center, autoCancel: false,
        onWillDismiss: (_action: DismissDialogAction): void => {},
      })
    } catch (_) {
      if (this.mounted) AppPrompt.showToast(this.getUIContext(), this.exportProgress)
    }
  }

  private closeExportProgress(): void {
    const id = this.exportDialogId
    this.exportDialogId = -1
    if (id < 0) return
    try {
      this.getUIContext().getPromptAction().closeCustomDialog(id)
    } catch (_) {
      console.warn('[DownloadQueue] export_dialog_close_failed')
    }
  }

  // Both entry points re-resolve visible, completed NH tasks before taking
  // a snapshot. The service validates local pages and owns each gallery lease.
  private async exportTasks(format: string, single?: NhDownloadTask): Promise<void> {
    if (!this.mounted || !this.active || this.titleActions.batchBusy ||
      this.titleActions.selectionMode !== (single === undefined) || !GALLERY_FORMATS.includes(format)) return
    const tasks = this.visibleTasks().filter((task: NhDownloadTask): boolean =>
      task.isComplete() && (single ? task.galleryId === single.galleryId && task.mediaId === single.mediaId :
        this.selectedIds.has(task.galleryId))).map((task: NhDownloadTask): NhDownloadTask => task.copy())
    const skipped = single ? 0 : this.selectedIds.size - tasks.length
    if (!tasks.length) return
    this.titleActions.batchBusy = true
    let result: DownloadBatchExportResult
    try {
      await this.showExportProgress()
      if (!this.mounted || !this.active) return
      result = await DownloadExportService.exportBatch(this.context(), tasks, format,
        (current: number, total: number): void => {
          if (!single && this.mounted) {
            this.exportProgress = AppStrings.format('download_batch_export_progress', [String(current), String(total)])
          }
        })
    } catch (_) {
      AppPrompt.showToast(this.getUIContext(), this.queueErrorMessage(DownloadQueueUiErrorCode.EXPORT_FAILED))
      return
    } finally {
      this.closeExportProgress()
      this.exportProgress = ''
      this.titleActions.batchBusy = false
      if (this.mounted) this.publishSelection()
    }
    if (!this.mounted || !this.active) return
    if (!single) {
      AppPrompt.showToast(this.getUIContext(), AppStrings.format('download_batch_export_result',
        [String(result.files.length), String(result.failed), String(skipped)]))
    } else if (!result.files.length) {
      AppPrompt.showToast(this.getUIContext(), this.queueErrorMessage(DownloadQueueUiErrorCode.EXPORT_FAILED))
    }
    if (result.files.length === 0) return
    try {
      await DownloadExportService.shareFiles(this.context(), result.files)
    } catch (_) {
      // ShareKit can reject its own payload after the temporary files have been written.
      AppPrompt.showToast(this.getUIContext(), AppStrings.get('download_batch_export_saved'))
    }
  }

  private confirmDeleteTask(task: NhDownloadTask): void {
    this.getUIContext().showAlertDialog({
      title: AppStrings.get('download_delete_confirm_title'),
      message: AppStrings.get('download_delete_confirm_message'),
      primaryButton: {
        value: AppStrings.get('common_cancel'),
        action: (): void => {},
      },
      secondaryButton: {
        value: AppStrings.get('download_delete_confirm_action'),
        fontColor: Color.Red,
        action: (): void => {
          this.deleteTask(task)
        },
      },
    })
  }

  private async deleteTask(task: NhDownloadTask): Promise<void> {
    try {
      await DownloadQueueService.remove(this.context(), task.galleryId)
      this.tasks = DownloadQueueService.snapshot()
      this.rebuildTaskProjection()
    } catch (_error) {
      AppPrompt.showToast(this.getUIContext(), this.queueErrorMessage(DownloadQueueUiErrorCode.REMOVE_FAILED))
    }
  }

  private taskStatusLabel(task: NhDownloadTask): string {
    if (task.status === NhDownloadTaskStatus.DOWNLOADING) {
      return AppStrings.get(task.errorMessage.length > 0
        ? 'download_status_retrying' : 'download_status_downloading')
    }
    if (task.status === NhDownloadTaskStatus.PAUSED) {
      return AppStrings.get('download_status_paused')
    }
    if (task.status === NhDownloadTaskStatus.COMPLETE) {
      return AppStrings.get('download_status_complete')
    }
    if (task.status === NhDownloadTaskStatus.ERROR) {
      return AppStrings.get('download_status_error')
    }
    return AppStrings.get('download_status_queued')
  }

  @Local private departing: DepartingTask[] = []
  @Local private departureOpacity: number = 1
  @Local private emptyOpacity: number = 1
  private departureSerial: number = 0

  private releaseDeparture(): void {
    this.departureSerial++
    const old = this.departing
    this.departing = []
    this.emptyOpacity = 1
    this.departureOpacity = 1
    old.forEach((item: DepartingTask): void => { item.pixels.release().catch(() => {}) })
  }

  // The model has already committed the removal. Keep only the old painted
  // rows, under the live list, never a second interactive task or a file URL.
  private retainDepartures(prior: string[], next: string[]): void {
    if (connectMotionSettings().layoutMotion === 'off') return
    const ui = this.getUIContext()
    const layers: DepartingTask[] = []
    const keep = new Set<string>(next)
    for (const key of prior) {
      if (keep.has(key)) continue
      try {
        const id = key
        const root = ui.getComponentUtils().getRectangleById('nextn-download-queue-root')
        const row = ui.getComponentUtils().getRectangleById(id)
        const y = row.windowOffset.y - root.windowOffset.y
        if (row.size.width <= 0 || row.size.height <= 0 || y + row.size.height <= 0 || y >= root.size.height) continue
        const pixels = ui.getComponentSnapshot().getSync(id, { waitUntilRenderFinished: true })
        layers.push({ pixels, x: ui.px2vp(row.windowOffset.x - root.windowOffset.x),
          y: ui.px2vp(y), width: ui.px2vp(row.size.width), height: ui.px2vp(row.size.height) })
      } catch (_) {
        // Virtualized rows outside the laid-out window have no surface.
      }
    }
    this.releaseDeparture()
    if (!layers.length) return
    const serial = this.departureSerial
    this.departing = layers
    if (!next.length) this.emptyOpacity = 0
    ui.postFrameCallback(new DownloadReorderFrame((): void => {
      if (serial !== this.departureSerial) return
      ui.animateTo({ duration: appMotion().duration(90), curve: Curve.EaseOut,
        onFinish: (): void => {
          if (serial === this.departureSerial) this.releaseDeparture()
        } }, (): void => {
        this.departureOpacity = 0
        this.emptyOpacity = 1
      })
    }))
  }


  private projectedKeys(groups: NhDownloadTask[][]): string[] {
    const keys: string[] = []
    groups.forEach((rows: NhDownloadTask[], group: number): void => {
      if (rows.length > 0) keys.push(this.headerKey(group))
      if (this.pinnedGroupHeader.isFolded(group)) return
      for (const row of rows) keys.push(this.taskKey(row))
    })
    return keys
  }

  private taskRanks(keys: string[]): Map<string, number> {
    const ranks = new Map<string, number>()
    let rank = 0
    for (const key of keys) {
      ranks.set(key, rank)
      if (!key.startsWith('header:')) rank++
    }
    return ranks
  }

  private measureVisibleTasks(keys: string[]): Map<string, ReorderRect> {
    const out: Map<string, ReorderRect> = new Map<string, ReorderRect>()
    const ui: UIContext = this.getUIContext()
    for (let i: number = 0; i < keys.length; i++) {
      const key: string = keys[i]
      try {
        const info = ui.getComponentUtils().getRectangleById(key)
        const width: number = ui.px2vp(info.size.width)
        const height: number = ui.px2vp(info.size.height)
        if (width <= 0 || height <= 0) {
          continue
        }
        out.set(key, {
          x: ui.px2vp(info.windowOffset.x),
          y: ui.px2vp(info.windowOffset.y),
        })
      } catch (_error) {
        // Not mounted (virtualized off-screen / folded). Skip; it has no measurable origin.
      }
    }
    return out
  }

  private stageProjection(keys: string[], before: Map<string, ReorderRect>): boolean {
    const after = this.measureVisibleTasks(keys)
    if (!after.size) return false
    const ui = this.getUIContext()
    this.reorderSeq++
    const token = this.reorderSeq
    let start: () => void = (): void => {}
    const ranks = this.taskRanks(keys)
    start = this.listReorder.prepare(ui, before, after, (key: string): number => ranks.get(key) ?? 0,
      undefined, (cancel: () => void): () => void => {
        let queued = false
        return (): void => {
          if (queued) return
          queued = true
          ui.postFrameCallback(new DownloadReorderFrame((): void => {
            if (token === this.reorderSeq && this.active) start()
            else cancel()
          }))
        }
      })
    return true
  }

  private rebuildTaskProjection(): void {
    const groups = NhDownloadTaskProjection.build(this.tasks, this.titleActions.searchText, this.sortMode).groups
    // A progress publication updates the live labels. Only changed membership
    // or order should sample components and take ownership of row movement.
    const motion = this.active && !this.pinnedGroupHeader.foldTransitioning &&
      connectMotionSettings().layoutMotion !== 'off'
    const prior = motion ? this.projectedKeys(this.taskGroups) : []
    const next = motion ? this.projectedKeys(groups) : []
    const changed = prior.length > 0 && prior.join('|') !== next.join('|')
    const before = changed ? this.measureVisibleTasks(prior) : new Map<string, ReorderRect>()
    if (changed) {
      this.reorderSeq++
      this.retainDepartures(prior, next)
    }
    const publish = (): void => { this.taskGroups = groups }
    if (before.size && next.length) {
      const ui = this.getUIContext()
      // Native ListItemGroup needs a committed layout before inverse offsets
      // can be staged. The spring starts only after those offsets are applied.
      ui.animateTo({ duration: 0 }, (): void => {
        UIUtils.applySync(publish)
        UIUtils.flushUIUpdates()
      })
      ui.animateTo({ duration: 0 }, (): void => {
        if (!this.stageProjection(next, before)) {
          const token = this.reorderSeq
          ui.postFrameCallback(new DownloadReorderFrame((): void => {
            if (token === this.reorderSeq && this.active) {
              const ranks = this.taskRanks(next)
              this.listReorder.apply(ui, before, this.measureVisibleTasks(next),
                (key: string): number => ranks.get(key) ?? 0)
            }
          }))
        }
      })
    } else {
      publish()
    }
    this.publishSelection()
    this.schedulePinnedGroupSync()
  }

  /**
   * The title bar cannot inspect query/sort state. Flatten this local
   * projection so bulk commands affect precisely what the user can see.
   */
  private visibleTasks(): NhDownloadTask[] {
    const visible: NhDownloadTask[] = []
    for (let group: number = 0; group < this.taskGroups.length; group += 1) {
      if (this.pinnedGroupHeader.isFolded(group)) continue
      for (let index: number = 0; index < this.taskGroups[group].length; index += 1) {
        visible.push(this.taskGroups[group][index])
      }
    }
    return visible
  }

  private async applyVisibleBatch(pause: boolean, selected: boolean = false): Promise<void> {
    const galleryIds = this.visibleTasks().filter((task: NhDownloadTask): boolean =>
      this.canBatch(task, pause) && (!selected || this.selectedIds.has(task.galleryId)))
      .map((task: NhDownloadTask): number => task.galleryId)
    if (galleryIds.length === 0) {
      this.publishSelection()
      return
    }
    this.titleActions.batchBusy = true
    let result: DownloadBatchResult = new DownloadBatchResult()
    try {
      result = pause
        ? await DownloadQueueService.pauseVisible(this.context(), galleryIds)
        : await DownloadQueueService.resumeVisible(this.context(), galleryIds)
    } catch (_error) {
      result.requestedCount = galleryIds.length
      result.failedCount = galleryIds.length
    } finally {
      this.titleActions.batchBusy = false
    }
    // Every successful mutation is already durable. Always reconcile the
    // projection before presenting the aggregate outcome, including partials.
    this.tasks = DownloadQueueService.snapshot()
    this.rebuildTaskProjection()
    if (result.failedCount === 0) {
      if (selected) {
        this.getUIContext().getPromptAction().showToast({ message:
          AppStrings.get(pause ? 'download_batch_paused' : 'download_batch_queued')
            .replace('%s', `${result.succeededCount}`)
            .replace('%1$s', `${result.succeededCount}`).replace('%2$s', '0') })
      }
      return
    }
    AppPrompt.showToast(this.getUIContext(), this.batchOutcomeMessage(result))
  }

  private batchOutcomeMessage(result: DownloadBatchResult): string {
    if (result.hasPartialSuccess()) {
      return AppStrings.get('download_batch_partial')
        .replace('%1$d', `${result.succeededCount}`)
        .replace('%2$d', `${result.requestedCount}`)
        .replace('%3$d', `${result.failedCount}`)
    }
    return AppStrings.get('download_batch_failed')
      .replace('%1$d', `${result.failedCount}`)
  }

  private toggleSearch(): void {
    this.titleActions.searchActive = !this.titleActions.searchActive
    if (!this.titleActions.searchActive) {
      this.titleActions.searchText = ''
    }
  }

  private hasActiveSearch(): boolean {
    return this.titleActions.searchText.trim().length > 0
  }

  private visibleTaskCount(): number {
    let count: number = 0
    for (let group: number = 0; group < this.taskGroups.length; group += 1) {
      count += this.taskGroups[group].length
    }
    return count
  }

  /** Preserve the page's established list offset beneath the active search slot. */
  private searchFieldReserve(): number {
    return this.titleActions.searchActive
      ? DOWNLOAD_TITLE_SEARCH_HEIGHT
      : 0
  }

  private setSortMode(sortMode: string): void {
    this.sortMode = sortMode
    this.sortMenuShown = false
  }

  private visibleGroupIndexes(): number[] {
    const visible: number[] = []
    for (let group: number = 0; group < NhDownloadTaskProjection.GROUP_COUNT; group += 1) {
      if (this.taskGroups[group].length > 0) {
        visible.push(group)
      }
    }
    return visible
  }

  private resetPinnedGroupHeader(): void {
    this.pinnedGroupHeader.visible = false
  }

  private schedulePinnedGroupSync(): void {
    if (this.pinnedGroupSyncTimer >= 0) {
      clearTimeout(this.pinnedGroupSyncTimer)
    }
    this.pinnedGroupSyncTimer = setTimeout((): void => {
      this.pinnedGroupSyncTimer = -1
      this.syncPinnedGroupHeader()
    }, 0)
  }

  private onDownloadListArea(area: Area): void {
    this.downloadListGlobalY = area.globalPosition.y as number
    this.syncPinnedGroupHeader()
  }

  /**
   * Each nonempty lifecycle projection is one ListItemGroup after the scaffold
   * spacer. Mirror only a measured group whose header has crossed the HDS
   * surface; off-screen zero rects are never treated as active context.
   */
  private syncPinnedGroupHeader(): void {
    if (this.downloadListGlobalY < 0) {
      this.resetPinnedGroupHeader()
      return
    }
    // With search closed there is intentionally no zero-height title builder.
    // Its former global Y was the list's own top boundary, so use that stable
    // boundary directly for group crossing instead of depending on an
    // invisible HDS component to publish geometry.
    const pinSurfaceTopY: number = this.titleActions.searchActive
      ? this.pinnedGroupHeader.pinSurfaceTopY
      : this.downloadListGlobalY
    if (pinSurfaceTopY < 0) {
      this.resetPinnedGroupHeader()
      return
    }
    const groups: number[] = this.visibleGroupIndexes()
    if (groups.length === 0) {
      this.resetPinnedGroupHeader()
      return
    }
    const pinSurfaceYInList: number = pinSurfaceTopY - this.downloadListGlobalY
    let activeGroup: number = -1
    let activeHeaderY: number = -Infinity
    try {
      for (let index: number = 0; index < groups.length; index += 1) {
        const groupRect = this.scroller.getItemRect(1 + index)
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
      this.resetPinnedGroupHeader()
      return
    }
    if (activeGroup < 0) {
      this.resetPinnedGroupHeader()
      return
    }
    this.pinnedGroupHeader.group = activeGroup
    this.pinnedGroupHeader.count = this.taskGroups[activeGroup].length
    this.pinnedGroupHeader.visible = true
  }

  private taskSubtitle(task: NhDownloadTask): string {
    const detail: string = AppStrings.get('download_task_subtitle')
      .replace('%1$s', task.progressText())
      .replace('%2$s', this.taskStatusLabel(task))
    const failure: string = task.errorMessage.length > 0
      ? this.taskFailureText(task)
      : ''
    return failure.length > 0 ? `${detail} · ${failure}` : detail
  }

  private taskStatusText(task: NhDownloadTask): string {
    if (this.queueProjectionTick < 0) {
      return ''
    }
    const status: string = this.taskStatusLabel(task)
    if (task.errorMessage.length === 0) {
      return status
    }
    return `${status} · ${this.taskFailureText(task)}`
  }

  private taskFailureText(task: NhDownloadTask): string {
    // Retain compatibility with persisted native errors, but never render raw
    // transport messages (which may contain URLs or other private metadata).
    const failure: string = task.errorMessage.toLowerCase()
    if (failure.includes('timed out') || failure.includes('timeout') || failure.includes('2300028')) {
      return AppStrings.get('download_error_timeout')
    }
    if (failure.includes('network') || failure.includes('http') || failure.includes('connect')) {
      return AppStrings.get('download_error_network')
    }
    return AppStrings.get('download_error_page')
  }

  private taskProgressText(task: NhDownloadTask): string {
    if (this.queueProjectionTick < 0) {
      return ''
    }
    return task.pageCount > 0 ? task.progressText() : ''
  }

  private taskProgressPercent(task: NhDownloadTask): number {
    if (this.queueProjectionTick < 0) {
      return 0
    }
    if (task.pageCount <= 0) {
      return 0
    }
    const percent: number = task.completedPages * 100 / task.pageCount
    return Math.min(100, Math.max(0, percent))
  }

  private shouldShowTaskProgress(task: NhDownloadTask): boolean {
    if (this.queueProjectionTick < 0) {
      return false
    }
    return task.pageCount > 0 &&
      task.status !== NhDownloadTaskStatus.COMPLETE &&
      task.status !== NhDownloadTaskStatus.ERROR
  }

  private taskStatusColor(task: NhDownloadTask): ResourceColor {
    if (task.status === NhDownloadTaskStatus.ERROR || task.errorMessage.length > 0) {
      return Color.Red
    }
    return ThemeTokens.TEXT_PRIMARY
  }

  private taskActionIcon(task: NhDownloadTask): Resource {
    if (task.status === NhDownloadTaskStatus.DOWNLOADING || task.status === NhDownloadTaskStatus.QUEUED) {
      return $r('sys.symbol.pause')
    }
    return $r('sys.symbol.play_fill')
  }

  private queueErrorMessage(errorCode: string): string {
    switch (errorCode) {
      case DownloadQueueUiErrorCode.LOAD_FAILED:
        return AppStrings.get('download_error_load')
      case DownloadQueueUiErrorCode.REMOVE_FAILED:
        return AppStrings.get('download_error_delete')
      case DownloadQueueUiErrorCode.EXPORT_FAILED:
        return AppStrings.get('download_error_export')
      case DownloadQueueUiErrorCode.UPDATE_FAILED:
      default:
        return AppStrings.get('download_error_update')
    }
  }

  private taskActionLabel(task: NhDownloadTask): string {
    if (task.status === NhDownloadTaskStatus.ERROR) {
      return AppStrings.get('common_retry')
    }
    if (task.status === NhDownloadTaskStatus.DOWNLOADING || task.status === NhDownloadTaskStatus.QUEUED) {
      return AppStrings.get('download_action_pause')
    }
    return AppStrings.get('download_action_resume')
  }

  private taskAccessibilityLabel(task: NhDownloadTask): string {
    return AppStrings.get('download_task_accessibility')
      .replace('%1$s', task.title)
      .replace('%2$s', this.taskSubtitle(task))
  }

  @Builder
  private TaskActionButton(task: NhDownloadTask) {
    Button({ type: ButtonType.Circle, stateEffect: true }) {
      SymbolGlyph(this.taskActionIcon(task))
        .fontSize(ThemeTokens.FONT_SIZE_TITLE)
        .fontColor([ThemeTokens.BRAND])
    }
      .width(DOWNLOAD_TASK_ACTION_BUTTON_SIZE)
      .height(DOWNLOAD_TASK_ACTION_BUTTON_SIZE)
      .backgroundColor(Color.Transparent)
      .accessibilityText(this.taskActionLabel(task))
      .onClick((): void => {
        this.toggleTask(task)
      })
  }

  @Builder
  private TaskMetaLine(task: NhDownloadTask) {
    if (this.taskProgressText(task).length > 0) {
      Text(this.taskProgressText(task))
        .fontSize(ThemeTokens.FONT_SIZE_CAPTION)
        .fontColor(ThemeTokens.TEXT_SECONDARY)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')
    }
  }

  @Builder
  private TaskStatusText(task: NhDownloadTask) {
    Text(this.taskStatusText(task))
      .fontSize(ThemeTokens.FONT_SIZE_META)
      .fontColor(this.taskStatusColor(task))
      .fontWeight(FontWeight.Medium)
      .maxLines(1)
      .textOverflow({ overflow: TextOverflow.Ellipsis })
      .width('100%')
  }

  @Builder
  private TaskProgressBar(task: NhDownloadTask) {
    Progress({
      value: this.taskProgressPercent(task),
      total: 100,
      type: ProgressType.Linear,
    })
      .width('100%')
      .style({
        strokeWidth: DOWNLOAD_TASK_PROGRESS_HEIGHT,
        strokeRadius: DOWNLOAD_TASK_PROGRESS_HEIGHT / 2,
        enableSmoothEffect: true,
      })
      .color(ThemeTokens.BRAND)
      .backgroundColor(ThemeTokens.BRAND_CONTAINER)
  }

  @Builder
  private TaskPrimaryAction(task: NhDownloadTask) {
    if (!task.isComplete()) {
      this.TaskActionButton(task)
    }
  }

  private closeTaskActionMenu(): void {
    this.taskActionMenuGalleryId = 0
  }

  private takeMenuTask(source: NhDownloadTask): NhDownloadTask | undefined {
    if (!this.mounted || !this.active || this.titleActions.selectionMode || this.titleActions.batchBusy ||
      source.galleryId !== this.taskActionMenuGalleryId) return undefined
    this.closeTaskActionMenu()
    return this.visibleTasks().find((current: NhDownloadTask): boolean =>
      current.galleryId === source.galleryId && current.mediaId === source.mediaId)?.copy()
  }

  private async readExport(source: NhDownloadTask): Promise<void> {
    const task = this.takeMenuTask(source)
    if (!task || !ReaderZipArchive.available(this.context(), task)) return
    try {
      const archive = await ReaderZipArchive.openExport(this.context(), task)
      if (this.active && this.visibleTasks().some((current: NhDownloadTask): boolean =>
        current.galleryId === task.galleryId && current.mediaId === task.mediaId && current.isComplete())) {
        this.onOpenArchive?.(task.galleryId, archive)
      }
    } catch (_) {
      AppPrompt.showToast(this.getUIContext(), AppStrings.get('download_archive_unavailable'))
    }
  }

  @Builder
  private TaskActionMenu(task: NhDownloadTask) {
    DownloadActionMenu({
      task: task, readable: ReaderZipArchive.available(this.context(), task),
      read: (source: NhDownloadTask): void => { void this.readExport(source) },
      remove: (source: NhDownloadTask): void => {
        const current = this.takeMenuTask(source)
        if (current) this.confirmDeleteTask(current)
      },
      exportFile: (source: NhDownloadTask, format: string): void => {
        const current = this.takeMenuTask(source)
        if (current) void this.exportTasks(format, current)
      },
    })
  }

  @Builder
  private TaskMoreButton(task: NhDownloadTask) {
    Button({ type: ButtonType.Circle, stateEffect: true }) {
      SymbolGlyph($r('sys.symbol.dot_grid_2x2'))
        .fontSize(ThemeTokens.FONT_SIZE_TITLE)
        .fontColor([ThemeTokens.TEXT_SECONDARY])
    }
      .width(DOWNLOAD_TASK_ACTION_BUTTON_SIZE)
      .height(DOWNLOAD_TASK_ACTION_BUTTON_SIZE)
      .backgroundColor(Color.Transparent)
      .accessibilityText(AppStrings.get('download_action_more'))
      .onClick((): void => {
        if (!this.titleActions.batchBusy && !this.titleActions.selectionMode) this.taskActionMenuGalleryId = task.galleryId
      })
      .bindMenu(this.taskActionMenuGalleryId === task.galleryId, this.TaskActionMenu(task), appMenuOptions({
        placement: Placement.BottomRight,
        onDisappear: (): void => {
          if (this.taskActionMenuGalleryId === task.galleryId) {
            this.closeTaskActionMenu()
          }
        },
      }))
  }

  @Builder
  private TaskInlineActionColumn(task: NhDownloadTask) {
    Column({ space: ThemeTokens.SPACE_XS }) {
      if (this.titleActions.selectionMode) {
        Checkbox({ name: `${task.galleryId}` })
          .select(this.selectedIds.has(task.galleryId))
          .selectedColor(ThemeTokens.BRAND)
          .width(24).height(24).margin(0)
          .enabled(!this.titleActions.batchBusy)
          .accessibilityText(task.title)
          .onChange((selected: boolean) => this.setSelected(task.galleryId, selected))
      } else {
        this.TaskPrimaryAction(task)
        this.TaskMoreButton(task)
      }
    }
    .width(DOWNLOAD_TASK_ACTION_SIZE)
    .height('100%')
    .justifyContent(FlexAlign.End)
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  private QueueRow(task: NhDownloadTask) {
    Row({ space: ThemeTokens.SPACE_MD }) {
      DownloadTaskCover({
        task: task,
        coverId: this.taskKey(task) + '-cover',
        onOpenGallery: (galleryId: number): void => {
          if (!this.handleSelectionClick(galleryId) && this.onOpenGallery) {
            this.openTaskGallery(task)
          }
        },
      })
        .id(this.taskKey(task) + '-reader-cover')
        .visibility(this.readerTransition.sourceHidden(this.taskKey(task) + '-reader-cover') ?
          Visibility.Hidden : Visibility.Visible)
        .onTouch((event: TouchEvent) => this.selectionTouch(event))
        .priorityGesture(GestureGroup(GestureMode.Exclusive,
          LongPressGesture({ repeat: false, duration: 500 }).onAction(() => this.beginSelection(task.galleryId)),
          TapGesture().onAction(() => {
            if (!this.handleSelectionClick(task.galleryId) && this.onOpenGallery) this.openTaskGallery(task)
          })
        ))

      Column({ space: ThemeTokens.SPACE_XS }) {
        Text(task.title.length > 0 ? task.title : `#${task.galleryId}`)
          .fontSize(ThemeTokens.FONT_SIZE_BODY)
          .fontColor(ThemeTokens.TEXT_PRIMARY)
          .lineHeight(ThemeTokens.LINE_HEIGHT_BODY)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')

        Row({ space: ThemeTokens.SPACE_XS }) {
          Column({ space: ThemeTokens.SPACE_XS }) {
            this.TaskMetaLine(task)
            if (this.shouldShowTaskProgress(task)) {
              this.TaskProgressBar(task)
            }
            this.TaskStatusText(task)
          }
          .layoutWeight(1)
          .height('100%')
          this.TaskInlineActionColumn(task)
        }
        .alignItems(VerticalAlign.Top)
        .width('100%')
        .height(0)
        .layoutWeight(1)
      }
      .layoutWeight(1)
      .height(DOWNLOAD_TASK_COVER_HEIGHT)
      .justifyContent(FlexAlign.Start)
      // The cover remains the Gallery target; this semantic surface names the
      // independent completed-task Reader handoff on the metadata side.
      .id(`download-task-reader-${task.galleryId}`)
      .accessibilityText(this.taskAccessibilityLabel(task))
      .onTouch((event: TouchEvent) => this.selectionTouch(event))
      .gesture(GestureGroup(GestureMode.Exclusive,
        LongPressGesture({ repeat: false, duration: 500 }).onAction(() => this.beginSelection(task.galleryId)),
        TapGesture().onAction(() => {
          if (!this.handleSelectionClick(task.galleryId)) this.openTaskIfComplete(task)
        })
      ))
    }
    .width('100%')
    .padding({
      left: DOWNLOAD_TASK_CARD_PADDING,
      right: DOWNLOAD_TASK_CARD_PADDING,
      top: DOWNLOAD_TASK_CARD_PADDING,
      bottom: DOWNLOAD_TASK_CARD_PADDING,
    })
    .borderRadius(ThemeTokens.RADIUS_CARD)
    .backgroundColor(ThemeTokens.CARD_BACKGROUND)
    .alignItems(VerticalAlign.Top)
    .id(this.taskKey(task))
  }

  @Builder
  private QueueGroupHeader(group: number) {
    Row() {
      DownloadGroupCaption({ state: this.pinnedGroupHeader, group: group, count: this.taskGroups[group].length })
    }
    .width('100%')
    .height(DOWNLOAD_PINNED_GROUP_HEADER_HEIGHT)
    .id(this.headerKey(group))
    .attributeModifier(this.listReorder.modifierFor(this.headerKey(group)))
  }

  @Builder
  private QueueGroup(group: number) {
    ListItemGroup({ header: this.QueueGroupHeader(group), space: ThemeTokens.SPACE_SM - 2 }) {
      if (!this.pinnedGroupHeader.isFolded(group)) {
        ForEach(this.taskGroups[group], (task: NhDownloadTask): void => {
          ListItem() {
            GalleryDetailTransitionSourceSlot({ sourceComponentId: this.taskKey(task) }) {
              this.QueueRow(task)
            }
          }
          .attributeModifier(this.listReorder.modifierFor(this.taskKey(task)))
          .clip(false)
        }, (task: NhDownloadTask): string => task.galleryId.toString())
      }
    }
    .clip(false)
  }

  @Builder
  private QueueList() {
    SecondaryListScaffold({
      scroller: this.scroller,
      listSpace: 0,
      topPadding: this.titleActions.searchActive
        ? this.searchFieldReserve() + ThemeTokens.SPACE_SM
        : 0,
      bottomPadding: ThemeTokens.ROOT_FLOATING_TAB_RESERVE,
      floatingBottomClearance: ThemeTokens.ROOT_FLOATING_TAB_RESERVE,
      onDidScroll: (offset: number, state: ScrollState): void => {
        this.syncPinnedGroupHeader()
        if (this.onDidScroll) {
          this.onDidScroll(offset, state)
        }
      },
      onListAreaChange: (area: Area): void => {
        this.onDownloadListArea(area)
      },
    }) {
      if (this.hasActiveSearch() && this.visibleTaskCount() === 0) {
        ListItem() {
          PageEmptyState({ message: AppStrings.get('download_search_empty') })
        }
      } else {
        ForEach([0, 1, 2, 3], (group: number): void => {
          if (this.taskGroups[group].length > 0) {
            this.QueueGroup(group)
          }
        }, (group: number): string => group.toString())
      }
    }
  }

  @Builder
  private SortMenu() {
    Menu() {
      MenuItem({
        content: AppStrings.get('download_sort_added_desc'),
        symbolEndIcon: this.sortMode === NhDownloadSortMode.ADDED_DESC
          ? new SymbolGlyphModifier($r('sys.symbol.checkmark'))
          : undefined,
      })
        .onClick((): void => {
          this.setSortMode(NhDownloadSortMode.ADDED_DESC)
        })
      MenuItem({
        content: AppStrings.get('download_sort_added_asc'),
        symbolEndIcon: this.sortMode === NhDownloadSortMode.ADDED_ASC
          ? new SymbolGlyphModifier($r('sys.symbol.checkmark'))
          : undefined,
      })
        .onClick((): void => {
          this.setSortMode(NhDownloadSortMode.ADDED_ASC)
        })
      MenuItem({
        content: AppStrings.get('download_sort_title_asc'),
        symbolEndIcon: this.sortMode === NhDownloadSortMode.TITLE_ASC
          ? new SymbolGlyphModifier($r('sys.symbol.checkmark'))
          : undefined,
      })
        .onClick((): void => {
          this.setSortMode(NhDownloadSortMode.TITLE_ASC)
        })
      MenuItem({
        content: AppStrings.get('download_sort_title_desc'),
        symbolEndIcon: this.sortMode === NhDownloadSortMode.TITLE_DESC
          ? new SymbolGlyphModifier($r('sys.symbol.checkmark'))
          : undefined,
      })
        .onClick((): void => {
          this.setSortMode(NhDownloadSortMode.TITLE_DESC)
        })
    }
  }

  build() {
    Stack({ alignContent: Alignment.TopEnd }) {
      ForEach(this.departing, (item: DepartingTask) => {
        Image(item.pixels)
          .syncLoad(true)
          .width(item.width)
          .height(item.height)
          .position({ x: item.x, y: item.y })
          .opacity(this.departureOpacity)
          .hitTestBehavior(HitTestMode.None)
      })
      Column() {
        if (this.isLoading) {
          PageLoadingState({ text: AppStrings.get('download_loading') })
        } else if (this.errorMessage.length > 0) {
          PageErrorState({
            message: this.errorMessage,
            onRetry: (): void => {
              this.bootstrapQueue()
            },
          })
        } else if (this.tasks.length === 0) {
          PageEmptyState({ message: AppStrings.get('download_empty') })
        } else {
          this.QueueList()
        }
      }
      .width('100%')
      .height('100%')
      .id(this.transitionScope)
      .opacity(this.emptyOpacity)
      // The page owns the native sort menu and only opens it when the root
      // HDS action bridge requests the command.
      Row()
        .width(1)
        .height(1)
        .hitTestBehavior(HitTestMode.None)
        .bindMenu(this.sortMenuShown, this.SortMenu, appMenuOptions({
          placement: Placement.BottomRight,
          onDisappear: (): void => {
            this.sortMenuShown = false
          },
        }))
    }
    .width('100%')
    .height('100%')
    .backgroundColor(ThemeTokens.SURFACE)
    .bindSheet(this.batchExportSheetShown, this.BatchExportSheet(), appSheetOptions({
      detents: [SheetSize.MEDIUM, SheetSize.LARGE],
      showClose: false,
      onDisappear: (): void => {
        const format = this.pendingFormat
        this.pendingFormat = ''
        this.batchExportSheetShown = false
        if (format && this.mounted && this.active) void this.exportTasks(format)
      },
    }))
    .id('nextn-download-queue-root')
  }
}
