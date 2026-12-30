import { common } from '@kit.AbilityKit'
import {
  AppStrings,
  NextNModalScaffold,
  NhBrowsePresentation,
  NhGalleryPage,
  PageEmptyState,
  ThumbnailGridMotionController, ThumbnailGridRect, computeThumbGridRect, computeThumbGridTotalHeight,
  THUMBNAIL_DEFAULT_LABEL_H, LayoutSafeAreaState, connectLayoutSafeArea, CutoutRect, viewportFromArea,
  BrowsePresentationState, connectBrowsePresentation, BrowsePresentationService, galleryColumnCount,
  clampGalleryColumnWidth,
  ReaderThumbnailTransitionCoordinator,
  ReaderThumbnailTransitionState,
  ReaderTrialEntrySource,
  ThemeTokens,
  connectReaderThumbnailTransition,
} from 'shared'
import { appSheetOptions } from 'shared'
import {
  GalleryVirtualPageThumbnailTile,
} from './GalleryVirtualPageThumbnail'
import { GalleryThumbnailsChromeState } from '../state/GalleryThumbnailsChromeState'

const THUMB_WINDOW_BUFFER_ROWS: number = 2
const THUMB_FOOTER_RESERVE_H: number = 0

interface WindowThumbEntry {
  image: NhGallerySummaryImage
  index: number
}

function isDirectUserScroll(source: ScrollSource): boolean {
  return source === ScrollSource.DRAG ||
    source === ScrollSource.FLING ||
    source === ScrollSource.OTHER_USER_INPUT ||
    source === ScrollSource.SCROLL_BAR ||
    source === ScrollSource.SCROLL_BAR_FLING
}

interface DetailThumbnailReadingPoint {
  page: number
  rowFraction: number
  viewportFraction: number
}

// NH supplies the entire page vector. Keep the route's zero-based source index
// while windowing the real tiles and retaining both endpoints of a column change.
@ComponentV2
export struct GalleryThumbnailGridContent {
  @Param initialPageIndex: number = 0
  @Event onReadingPoint?: (index: number) => void
  @Param galleryId: number = 0
  @Param pages: NhGalleryPage[] = []
  @Param chrome: GalleryThumbnailsChromeState = new GalleryThumbnailsChromeState()
  @Param scroller: Scroller = new Scroller()
  @Param bottomPadding: number = ThemeTokens.SPACE_XL
  @Param transitionScope: string = ''
  /** Preserve the live virtual-tile source; the host decides whether to claim it. */
  @Event onOpenPage?: (pageIndex: number, source: ReaderTrialEntrySource) => void
  /** Detail's wide pane may observe only its actual Grid scroll surface. */
  @Event onScrollTouch?: (event: TouchEvent) => void
  @Local itemCount: number = 0
  @Local jumpSheetShown: boolean = false
  @Local jumpPageText: string = ''
  @Local jumpError: string = ''

  private jumpSheetScroller: Scroller = new Scroller()
  private readerThumbnailTransition: ReaderThumbnailTransitionState = connectReaderThumbnailTransition()

  @Monitor('chrome.firstPageRequestVersion')
  onFirstPageRequested(): void {
    if (this.chrome.firstPageRequestVersion <= 0 || this.itemCount === 0) {
      return
    }
    this.jumpSheetShown = false
    this.jumpToIndex(0)
  }

  @Monitor('chrome.jumpPageRequestVersion')
  onJumpPageRequested(): void {
    if (this.chrome.jumpPageRequestVersion <= 0 || this.itemCount === 0) {
      return
    }
    this.jumpPageText = ''
    this.jumpError = ''
    this.jumpSheetShown = true
  }

  private normalizeJumpInput(value: string): string {
    return (value || '').replace(/[^0-9]/g, '')
  }

  private jumpRangeLabel(): string {
    return AppStrings.format('thumbnails_jump_range', [this.itemCount.toString()])
  }

  private confirmJump(): void {
    const pageNumber: number = Number.parseInt(this.jumpPageText, 10)
    if (Number.isNaN(pageNumber) || pageNumber <= 0 || pageNumber > this.itemCount) {
      this.jumpError = AppStrings.format('thumbnails_jump_invalid', [this.itemCount.toString()])
      return
    }
    const sourceIndex: number = pageNumber - 1
    this.jumpSheetShown = false
    this.jumpToIndex(sourceIndex)
  }

  // Reader is an entry-owned overlay over the retained root destination. A
  // return from that overlay can invoke this lifecycle hook without changing
  // this route's page payload, so retain a value snapshot rather than issuing
  // a virtual-grid RELOAD solely because the content became visible again.
  private appliedPages: NhGalleryPage[] = []
  private hasAppliedPages: boolean = false

  aboutToAppear(): void {
    this.syncPages(this.pages)
  }

  @Monitor('pages')
  onPagesChanged(): void {
    this.syncPages(this.pages)
  }

  /**
   * Route recreation must still initialise the virtual Grid, while retained
   * Reader-overlay reentry must leave its source and scroll position intact.
   * Compare all render-relevant page fields so an explicit Detail/route page
   * update still reaches the IDataSource as one deliberate reload.
   */
  private syncPages(pages: NhGalleryPage[]): void {
    if (this.matchesAppliedPages(pages)) {
      return
    }
    this.setPages(pages)
    this.appliedPages = this.copyPages(pages)
    this.hasAppliedPages = true
  }

  private matchesAppliedPages(pages: NhGalleryPage[]): boolean {
    if (!this.hasAppliedPages || this.appliedPages.length !== pages.length) {
      return false
    }
    for (let index: number = 0; index < pages.length; index += 1) {
      if (!this.samePageData(this.appliedPages[index], pages[index])) {
        return false
      }
    }
    return true
  }

  private samePageData(left: NhGalleryPage, right: NhGalleryPage): boolean {
    return left.number === right.number &&
      left.extension === right.extension &&
      left.width === right.width &&
      left.height === right.height &&
      left.thumbnailUrl === right.thumbnailUrl &&
      left.thumbnailWidth === right.thumbnailWidth &&
      left.thumbnailHeight === right.thumbnailHeight
  }

  private copyPages(pages: NhGalleryPage[]): NhGalleryPage[] {
    return pages.map((page: NhGalleryPage): NhGalleryPage => {
      const copy: NhGalleryPage = new NhGalleryPage()
      copy.number = page.number
      copy.extension = page.extension
      copy.width = page.width
      copy.height = page.height
      copy.thumbnailUrl = page.thumbnailUrl
      copy.thumbnailWidth = page.thumbnailWidth
      copy.thumbnailHeight = page.thumbnailHeight
      return copy
    })
  }

  private setPages(pages: NhGalleryPage[]): void {
    // The source-array index is the Reader's canonical zero-based page index.

    this.itemCount = pages.length
    if (pages.length === 0) {
      this.jumpSheetShown = false
    }
  }

  @Builder
  private JumpSheet() {
    NextNModalScaffold({
      title: AppStrings.get('thumbnails_jump_page'),
      scroller: this.jumpSheetScroller,
      showConfirmAction: true,
      confirmText: AppStrings.get('thumbnails_jump_page'),
      confirmEnabled: this.jumpPageText.length > 0,
      onClose: (): void => {
        this.jumpSheetShown = false
      },
      onConfirm: (): void => {
        this.confirmJump()
      },
    }) {
      ListItem() {
        Column({ space: ThemeTokens.SPACE_SM }) {
          Text(this.jumpRangeLabel())
            .fontSize(ThemeTokens.FONT_SIZE_BODY)
            .fontColor(ThemeTokens.TEXT_SECONDARY)
            .width('100%')
          TextInput({
            text: this.jumpPageText,
            placeholder: this.jumpRangeLabel(),
          })
            .type(InputType.Number)
            .inputFilter('^[0-9]*$')
            .defaultFocus(true)
            .width('100%')
            .onChange((value: string): void => {
              this.jumpPageText = this.normalizeJumpInput(value)
              this.jumpError = ''
            })
            .onSubmit((): void => {
              this.confirmJump()
            })
          if (this.jumpError.length > 0) {
            Text(this.jumpError)
              .fontSize(ThemeTokens.FONT_SIZE_CAPTION)
              .fontColor(Color.Red)
              .width('100%')
          }
        }
        .width('100%')
        .padding({ top: ThemeTokens.SPACE_SM })
      }
    }
  }

  private openPage(pageIndex: number, source: ReaderTrialEntrySource): void {
    if (pageIndex < 0 || pageIndex >= this.itemCount || !this.onOpenPage) {
      return
    }
    this.onOpenPage(pageIndex, source)
  }

  @Local private layout: LayoutSafeAreaState = connectLayoutSafeArea();
  @Local private listMode: BrowsePresentationState = connectBrowsePresentation();
  @Local private thumbnailReloadToken: number = 0;
  @Local private measuredWidth: number = 0;
  @Local private leftCutout: number = 0;
  @Local private rightCutout: number = 0;
  @Local private publishedTop: number = 0;
  @Local private publishedBottom: number = 0;
  @Local private retainedPages: number[] = [];
  private viewport: CutoutRect | undefined = undefined;
  private initialScrollY: number = 0;
  private fillsWindow: boolean = false;
  private readingPoint: DetailThumbnailReadingPoint | undefined = undefined;
  private updatingViewport: boolean = false;
  private pendingWindowScroll: number | undefined = undefined;
  private userScrolling: boolean = false;
  private pendingUserScroll: boolean = false;
  private readingScrollOffset: number = 0;
  @Local private viewportHeight: number = 0;
  @Local private scrollY: number = 0;
  @Local private scrollEnabled: boolean = true;
  @Local private nativeSpringEdges: number = EffectEdge.START | EffectEdge.END;
  @Local private layoutCols: number = 0;
  @Local private flightTargetCols: number = 0;
  @Local private flightContainerH: number = 0;
  @Local private motionEpoch: number = 0;
  @Local private tileLabelH: number = THUMBNAIL_DEFAULT_LABEL_H;
  private pinchStartW: number = 0;
  private pinchStartRawOverride: number = 0;
  private pinchStartCols: number = 0;
  private pinchStartCenterY: number = 0;
  private pinchCommitted: boolean = false;
  private pendingTargetScrollY: number = -1;
  private thumbMotion: ThumbnailGridMotionController = new ThumbnailGridMotionController();

  aboutToDisappear(): void {
    this.thumbMotion.reset()
  }

  private ctx(): common.UIAbilityContext {
    return this.getUIContext().getHostContext() as common.UIAbilityContext
  }

  private topPadding(): number {
    return this.measuredWidth > 0 ? this.publishedTop : this.layout.topAvoidHeight + ThemeTokens.TITLE_BAR_HEIGHT
  }

  private bottomReserve(): number {
    return this.measuredWidth > 0 ? this.publishedBottom : this.layout.bottomAvoidHeight + this.bottomPadding
  }

  private gridWidth(): number {
    return this.measuredWidth > 0 ? Math.max(1, this.measuredWidth - this.leftCutout - this.rightCutout) : 364
  }

  private effectiveMinWidth(): number {
    const overrideW: number = this.listMode.columnWidthFor(NhBrowsePresentation.THUMBNAIL)
    return overrideW > 0 ? overrideW : 112
  }

  private currentColumns(): number {
    return galleryColumnCount(
      this.gridWidth(),
      this.effectiveMinWidth(),
      ThemeTokens.SPACE_SM,
      ThemeTokens.SPACE_MD,
    )
  }

  private activeLayoutCols(): number {
    return this.layoutCols > 0 ? this.layoutCols : this.currentColumns()
  }

  private tileMotionId(img: NhGallerySummaryImage): string {
    return `all-thumbs-motion-${this.transitionScope}-${img.number}`
  }

  private pointAt(offset: number, columns: number): DetailThumbnailReadingPoint | undefined {
    const stride = this.cellRect(0, columns).height + ThemeTokens.SPACE_SM
    const line = offset + this.viewportHeight * 0.45 - this.topPadding()
    if (line < 0 || this.viewportHeight <= 0 || this.itemCount <= 0) return undefined
    const row = Math.floor(line / stride)
    const index = Math.min(this.itemCount - 1, row * columns + Math.floor(columns / 2))
    const item = this.pages[index]
    return item ? { page: item.number, rowFraction: Math.min(1, line / stride - Math.floor(index / columns)),
      viewportFraction: 0.45 } : undefined
  }

  // A full-window Scroll can publish before the area notification. A detail preview pane owns
  // its own width and origin. Insets and window size can arrive separately during the same resize.
  @Monitor('layout.mainWindowWidthPx', 'layout.mainWindowHeightPx', 'layout.topAvoidHeight',
    'layout.bottomAvoidHeight', 'layout.cutoutLayout')
  windowGeometryChanged(): void {
    const viewport = this.viewport
    if (!viewport) return
    const ui = this.getUIContext()
    if (this.fillsWindow && !this.layout.rootNavigationSplit && this.layout.keyboardHeight <= 0) {
      this.updateViewport({ left: viewport.left, top: viewport.top,
        width: ui.px2vp(this.layout.mainWindowWidthPx), height: ui.px2vp(this.layout.mainWindowHeightPx) })
    } else {
      this.updateViewport(viewport)
    }
  }

  private areaChanged(area: Area): void {
    const viewport = viewportFromArea(area)
    if (!viewport) return
    const ui = this.getUIContext()
    this.fillsWindow = Math.round(ui.vp2px(viewport.width)) === this.layout.mainWindowWidthPx &&
      Math.round(ui.vp2px(viewport.height)) === this.layout.mainWindowHeightPx
    this.viewport = viewport
    this.updateViewport(viewport)
  }

  private updateViewport(viewport: CutoutRect, initial: boolean = false): void {
    const width = viewport.width
    const height = viewport.height
    if (width <= 0 || height <= 0 || this.updatingViewport) return
    const side = this.layout.sidePadding(0, viewport)
    const top = this.layout.topAvoidHeight + ThemeTokens.TITLE_BAR_HEIGHT
    const bottom = this.layout.bottomAvoidHeight + this.bottomPadding
    if (width === this.measuredWidth && height === this.viewportHeight && top === this.publishedTop &&
      bottom === this.publishedBottom && side.left === this.leftCutout && side.right === this.rightCutout) return
    const hadViewport = this.measuredWidth > 0
    const keepReadingPoint = hadViewport && this.layout.keyboardHeight <= 0
    const previousOffset = this.scrollY
    const columns = this.activeLayoutCols()
    const count = this.itemCount
    const stride = this.cellRect(0, columns).height + ThemeTokens.SPACE_SM
    const oldEntries = keepReadingPoint ? this.windowedEntries(false) : []
    if (!keepReadingPoint) this.readingPoint = undefined
    if (!hadViewport && this.initialPageIndex > 0 && this.initialPageIndex < this.pages.length) {
      this.readingPoint = { page: this.pages[this.initialPageIndex].number, rowFraction: 0.5, viewportFraction: 0.45 }
    } else if (keepReadingPoint && !this.readingPoint && previousOffset > 0.5) {
      this.readingPoint = this.pointAt(previousOffset, columns)
    }
    const point = this.readingPoint
    const index = point ? this.pages.findIndex((p: NhGalleryPage): boolean => p.number === point.page) : -1
    const nextGridWidth = Math.max(1, width - side.left - side.right)
    const nextColumns = galleryColumnCount(nextGridWidth, this.effectiveMinWidth(),
      ThemeTokens.SPACE_SM, ThemeTokens.SPACE_MD)
    const nextCell = computeThumbGridRect(Math.max(0, index), nextGridWidth, ThemeTokens.SPACE_MD,
      0, ThemeTokens.SPACE_SM, nextColumns, this.tileLabelH)
    const nextHeight = top + computeThumbGridTotalHeight(count, nextGridWidth, ThemeTokens.SPACE_MD,
      0, ThemeTokens.SPACE_SM, nextColumns, this.tileLabelH) + THUMB_FOOTER_RESERVE_H + bottom
    const target = Math.min(Math.max(0, nextHeight - height), Math.max(0, point && index >= 0 ?
      top + nextCell.y + point.rowFraction * (nextCell.height + ThemeTokens.SPACE_SM) - height * point.viewportFraction :
      previousOffset))
    const publish = (nextEpoch: number): void => {
      this.measuredWidth = width
      this.viewportHeight = height
      this.leftCutout = side.left
      this.rightCutout = side.right
      this.publishedTop = top
      this.publishedBottom = bottom
      this.layoutCols = 0
      this.flightTargetCols = 0
      this.flightContainerH = 0
      this.pendingTargetScrollY = -1
      this.motionEpoch = nextEpoch
      this.retainedPages = oldEntries.map((entry: WindowThumbEntry): number => entry.image.number)
      this.scrollY = target
      this.readingScrollOffset = target
      this.pendingWindowScroll = undefined
      if (!initial && Math.abs(target - previousOffset) > 0.01) {
        this.pendingWindowScroll = target
        this.scroller.scrollTo({ xOffset: 0, yOffset: target, animation: false })
      }
    }
    this.updatingViewport = true
    try {
      if (hadViewport) this.thumbMotion.publishWindowLayout(this.motionEpoch, publish)
      else publish(this.motionEpoch)
    } finally {
      this.updatingViewport = false
    }
  }

  private onViewportScrolled(): void {
    if (this.updatingViewport) return
    const offset = Math.max(0, this.scroller.currentOffset().yOffset)
    const userScroll = this.pendingUserScroll
    this.pendingUserScroll = false
    const ui = this.getUIContext()
    if (this.pendingWindowScroll !== undefined) {
      this.pendingWindowScroll = undefined
      if (!userScroll) {
        this.scrollY = offset
        this.readingScrollOffset = offset
        return
      }
    }
    const moved = offset - this.readingScrollOffset
    // Like GalleryFeedCanvas, count genuine scroll against the window's published offset.
    // A clamp or pixel rounding belongs to layout, even when the viewport changes in two passes.
    if (Math.abs(ui.vp2px(moved)) > 1) {
      const point = this.readingPoint
      if (point && userScroll && this.viewportHeight > 0) {
        point.viewportFraction -= moved / this.viewportHeight
        if (point.viewportFraction < 0 || point.viewportFraction > 1) this.readingPoint = undefined
      } else if (point) {
        this.readingPoint = undefined
      }
      this.readingScrollOffset = offset
      this.retainedPages = []
    }
    if (this.scrollY === offset) return
    this.scrollY = offset
    const anchor = this.pointAt(offset, this.activeLayoutCols())
    if (anchor && this.onReadingPoint) {
      this.onReadingPoint(this.pages.findIndex((p: NhGalleryPage): boolean => p.number === anchor.page))
    }
  }

  private cellRect(index: number, cols: number): ThumbnailGridRect {
    return computeThumbGridRect(
      index,
      this.gridWidth(),
      ThemeTokens.SPACE_MD,
      0,
      ThemeTokens.SPACE_SM,
      cols,
      this.tileLabelH,
    )
  }

  private gridHeight(count: number, cols: number): number {
    return computeThumbGridTotalHeight(
      count,
      this.gridWidth(),
      ThemeTokens.SPACE_MD,
      0,
      ThemeTokens.SPACE_SM,
      cols,
      this.tileLabelH,
    )
  }

  private totalContentHeight(): number {
    const count: number = this.itemCount
    const activeH: number = this.flightContainerH > 0
      ? this.flightContainerH
      : this.gridHeight(count, this.activeLayoutCols())
    return this.topPadding() + activeH + THUMB_FOOTER_RESERVE_H + this.bottomReserve()
  }

  private visibleRange(count: number, cols: number, viewY: number, viewH: number): number[] {
    if (count <= 0) {
      return [0, -1]
    }
    const safeCols: number = Math.max(1, cols)
    const gap: number = ThemeTokens.SPACE_SM
    const cell: ThumbnailGridRect = this.cellRect(0, safeCols)
    const rowStride: number = Math.max(1, cell.height + gap)
    const topPad: number = this.topPadding()
    const relTop: number = Math.max(0, viewY - topPad)
    const relBottom: number = Math.max(relTop, viewY + Math.max(viewH, 600) - topPad)
    const firstRow: number = Math.max(0, Math.floor(relTop / rowStride) - THUMB_WINDOW_BUFFER_ROWS)
    const lastRow: number = Math.ceil(relBottom / rowStride) + THUMB_WINDOW_BUFFER_ROWS
    const start: number = Math.max(0, firstRow * safeCols)
    const end: number = Math.min(count - 1, (lastRow + 1) * safeCols - 1)
    return [start, end]
  }

  private windowedEntries(includeRetained: boolean = true): WindowThumbEntry[] {
    // Reading vm.itemCount subscribes @ComponentV2 to page loads/appends cleanly.
    const count: number = this.itemCount
    if (count <= 0) {
      return []
    }
    const baseRange: number[] = this.visibleRange(count, this.activeLayoutCols(), this.scrollY, this.viewportHeight)
    let start: number = baseRange[0]
    let end: number = baseRange[1]
    if (this.flightTargetCols > 0) {
      const targetY: number = this.pendingTargetScrollY >= 0 ? this.pendingTargetScrollY : this.scrollY
      const targetRange: number[] = this.visibleRange(count, this.flightTargetCols, targetY, this.viewportHeight)
      start = Math.min(start, targetRange[0])
      end = Math.max(end, targetRange[1])
    }
    const items: NhGallerySummaryImage[] = this.pages
    const safeEnd: number = Math.min(end, items.length - 1)
    const out: WindowThumbEntry[] = []
    for (let i: number = start; i <= safeEnd; i++) {
      out.push({ image: items[i], index: i })
    }
    if (includeRetained) {
      for (const page of this.retainedPages) {
        const index = this.pages.findIndex((p: NhGalleryPage): boolean => p.number === page)
        if (index >= 0 && (index < start || index > safeEnd) && index < items.length) {
          out.push({ image: items[index], index })
        }
      }
      out.sort((a: WindowThumbEntry, b: WindowThumbEntry): number => a.index - b.index)
    }
    return out
  }

  private computeAnchoredTargetScrollY(baseCols: number, targetCols: number, count: number): number {
    if (this.scrollY <= 0.5 || count <= 0) {
      return 0
    }
    const topPad: number = this.topPadding()
    const gap: number = ThemeTokens.SPACE_SM
    const fingerY: number = this.pinchStartCenterY > 0 ? this.pinchStartCenterY : this.viewportHeight * 0.45
    const baseCell: ThumbnailGridRect = this.cellRect(0, baseCols)
    const rowStride: number = Math.max(1, baseCell.height + gap)
    const relY: number = Math.max(0, this.scrollY + fingerY - topPad)
    const anchorRow: number = Math.max(0, Math.floor(relY / rowStride))
    const anchorIndex: number = Math.min(count - 1, anchorRow * Math.max(1, baseCols))
    const baseAnchor: ThumbnailGridRect = this.cellRect(anchorIndex, baseCols)
    const targetAnchor: ThumbnailGridRect = this.cellRect(anchorIndex, targetCols)
    const frac: number = Math.max(0, Math.min(1, (this.scrollY + fingerY - topPad - baseAnchor.y) / Math.max(1, baseAnchor.height)))
    const newTotalContentH: number = topPad + this.gridHeight(count, targetCols) + THUMB_FOOTER_RESERVE_H + this.bottomReserve()
    const maxScroll: number = Math.max(0, newTotalContentH - Math.max(1, this.viewportHeight))
    const rawTarget: number = topPad + targetAnchor.y + frac * targetAnchor.height - fingerY
    return Math.max(0, Math.min(maxScroll, rawTarget))
  }

  private applyPinch(scale: number): void {
    if (this.pinchCommitted || this.measuredWidth <= 0) {
      return
    }
    const next: number = clampGalleryColumnWidth(this.pinchStartW * scale)
    const cols: number = galleryColumnCount(
      this.gridWidth(),
      next,
      ThemeTokens.SPACE_SM,
      ThemeTokens.SPACE_MD,
    )
    if (cols !== this.pinchStartCols) {
      this.pinchCommitted = true
      const baseCols: number = this.activeLayoutCols()
      if (this.layoutCols <= 0) {
        this.layoutCols = baseCols
      }
      const count: number = this.itemCount
      const targetScrollY: number = this.computeAnchoredTargetScrollY(baseCols, cols, count)
      const scrollDelta: number = targetScrollY - this.scrollY
      this.pendingTargetScrollY = targetScrollY
      this.flightTargetCols = cols

      // Collect the union of base and target windows so every incoming tile is already mounted
      // during flight (zero dark loading spinners on 2->3).
      const baseRange: number[] = this.visibleRange(count, baseCols, this.scrollY, this.viewportHeight)
      const targetRange: number[] = this.visibleRange(count, cols, targetScrollY, this.viewportHeight)
      const startIdx: number = Math.min(baseRange[0], targetRange[0])
      const items: NhGallerySummaryImage[] = this.pages
      const endIdx: number = Math.min(Math.max(baseRange[1], targetRange[1]), items.length - 1)
      const ids: string[] = []
      const baseRects: Map<string, ThumbnailGridRect> = new Map()
      const targetRects: Map<string, ThumbnailGridRect> = new Map()
      for (let i: number = startIdx; i <= endIdx; i++) {
        const img: NhGallerySummaryImage = items[i]
        const id: string = this.tileMotionId(img)
        ids.push(id)
        const baseR: ThumbnailGridRect = this.cellRect(i, baseCols)
        const nextR: ThumbnailGridRect = this.cellRect(i, cols)
        baseRects.set(id, baseR)
        targetRects.set(id, {
          x: nextR.x,
          y: nextR.y - scrollDelta,
          width: nextR.width,
          height: nextR.height,
        })
      }

      const oldTotalH: number = this.gridHeight(count, baseCols)
      const newTotalH: number = this.gridHeight(count, cols)
      this.flightContainerH = Math.max(oldTotalH, newTotalH)
      this.listMode.setColumnWidthFor(NhBrowsePresentation.THUMBNAIL, next)
      const runEpoch: number = this.motionEpoch
      this.thumbMotion.playFromRestToTarget(
        this.getUIContext(),
        ids,
        baseRects,
        targetRects,
        runEpoch,
        (): void => {
          const finalScrollY: number = this.pendingTargetScrollY
          const nextEpoch: number = this.motionEpoch + 1
          this.layoutCols = 0
          this.flightTargetCols = 0
          this.flightContainerH = 0
          this.pendingTargetScrollY = -1
          this.motionEpoch = nextEpoch
          this.thumbMotion.releaseOldEpochs(nextEpoch)
          if (finalScrollY >= 0 && Math.abs(finalScrollY - this.scrollY) > 0.5) {
            this.scrollY = finalScrollY
            this.scroller.scrollTo({ xOffset: 0, yOffset: finalScrollY })
          }
        },
      )
      this.getUIContext()
        .getPromptAction()
        .showToast({
          message:
            cols > this.pinchStartCols
              ? AppStrings.get('column_density_more')
              : AppStrings.get('column_density_fewer'),
          duration: 800,
        })
    } else if (this.layoutCols <= 0) {
      this.listMode.setColumnWidthFor(NhBrowsePresentation.THUMBNAIL, next)
    }
  }

  private jumpToIndex(index: number): void {
    const rect = this.cellRect(index, this.activeLayoutCols())
    const offset = Math.max(0, Math.min(rect.y, this.totalContentHeight() - this.viewportHeight))
    this.readingPoint = undefined
    this.retainedPages = []
    this.scroller.scrollTo({ xOffset: 0, yOffset: offset, animation: false })
  }

  @Builder
  private ThumbnailGrid() {
    Scroll(this.scroller) {
      Stack({ alignContent: Alignment.TopStart }) {
        ForEach(
          this.windowedEntries(),
          (entry: WindowThumbEntry) => {
            Stack({ alignContent: Alignment.TopStart }) {
              GalleryVirtualPageThumbnailTile({
                galleryId: this.galleryId, page: entry.image, pageIndex: entry.index,
                explicitWidth: this.cellRect(entry.index, this.activeLayoutCols()).width,
                transitionSourceId: ReaderThumbnailTransitionCoordinator.sourceId(this.transitionScope, entry.index),
                imageMotion: this.thumbMotion.imageModifierFor(this.tileMotionId(entry.image), this.motionEpoch),
                labelMotion: this.thumbMotion.labelModifierFor(this.tileMotionId(entry.image), this.motionEpoch),
                radiusMotion: this.thumbMotion.radiusModifierFor(this.tileMotionId(entry.image), this.motionEpoch),
                onOpen: (index: number, source: ReaderTrialEntrySource): void => { this.openPage(index, source) },
              })
            }
            .width(this.cellRect(entry.index, this.activeLayoutCols()).width)
            .height(this.cellRect(entry.index, this.activeLayoutCols()).height)
            .position({
              x: this.leftCutout + this.cellRect(entry.index, this.activeLayoutCols()).x,
              y: this.topPadding() + this.cellRect(entry.index, this.activeLayoutCols()).y,
            })
            .onVisibleAreaChange([0, 1], (visible: boolean, ratio: number): void => {
              this.readerThumbnailTransition.reportSourceVisibility(
                ReaderThumbnailTransitionCoordinator.sourceId(this.transitionScope, entry.index),
                visible && ratio >= 0.999)
            })
            .id(this.tileMotionId(entry.image))
            .attributeModifier(this.thumbMotion.modifierFor(this.tileMotionId(entry.image), this.motionEpoch))
          },
          (entry: WindowThumbEntry) => `${entry.image.number}`,
        )
      }
      .width('100%')
      .height(this.totalContentHeight())
      .clip(false)
    }
    .scrollable(ScrollDirection.Vertical)
    .initialOffset({ yOffset: this.initialScrollY })
    .enableScrollInteraction(this.scrollEnabled)
    .backToTop(true)
    .scrollBar(BarState.Off)
    .width('100%')
    .height('100%')
    .edgeEffect(this.nativeSpringEdges === 0 ? EdgeEffect.None : EdgeEffect.Spring, {
      alwaysEnabled: true,
      effectEdge: this.nativeSpringEdges || EffectEdge.END,
    })
    .clip(false)
    .onAreaChange((_oldValue: Area, area: Area) => this.areaChanged(area))
    .onDidScroll(() => this.onViewportScrolled())
    .onScrollStop(() => { this.userScrolling = false })
    .onWillScroll((_xOffset: number, _yOffset: number, _state: ScrollState, source: ScrollSource) => {
      if (isDirectUserScroll(source)) {
        if (!this.userScrolling) this.readingPoint = undefined
        this.userScrolling = true
        this.pendingUserScroll = true
      }
    })
    .onTouch((event: TouchEvent): void => { this.onScrollTouch?.(event) })
    .gesture(
      PinchGesture({ fingers: 2 })
        .onActionStart((event: GestureEvent) => {
          this.pinchStartRawOverride = this.listMode.columnWidthFor(NhBrowsePresentation.THUMBNAIL)
          this.pinchStartW = this.effectiveMinWidth()
          this.pinchStartCols = this.currentColumns()
          this.pinchStartCenterY = event.pinchCenterY
          this.pinchCommitted = false
        })
        .onActionUpdate((event: GestureEvent) => {
          this.applyPinch(event.scale)
        })
        .onActionEnd(() => {
          BrowsePresentationService.setColumnWidth(this.ctx(), NhBrowsePresentation.THUMBNAIL, this.effectiveMinWidth()).catch((): void => {})
          this.pinchCommitted = false
        })
        .onActionCancel(() => {
          const nextEpoch: number = this.motionEpoch + 1
          this.layoutCols = 0
          this.flightTargetCols = 0
          this.flightContainerH = 0
          this.pendingTargetScrollY = -1
          this.listMode.setColumnWidthFor(NhBrowsePresentation.THUMBNAIL, this.pinchStartRawOverride)
          this.thumbMotion.reset()
          this.motionEpoch = nextEpoch
          this.thumbMotion.releaseOldEpochs(nextEpoch)
          this.pinchCommitted = false
        }),
    )
  }

  build() {
    Column() {
      if (this.itemCount === 0) {
        PageEmptyState({ message: AppStrings.get('thumbnails_empty') })
      } else {
        this.ThumbnailGrid()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(ThemeTokens.SURFACE)
    .bindSheet($$this.jumpSheetShown, this.JumpSheet(), appSheetOptions({
      detents: [SheetSize.MEDIUM],
      showClose: false,
    }))
  }
}
