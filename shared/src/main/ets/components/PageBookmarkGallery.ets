import { common } from '@kit.AbilityKit'
import { deviceInfo } from '@kit.BasicServicesKit'
import { ThemeTokens } from '../theme/ThemeTokens'
import { AppStrings } from '../i18n/AppStrings'
import { AppPrompt } from '../utils/AppPrompt'
import { PageBookmark, bookmarkImage } from '../storage/PageBookmarkFiles'
import { PageBookmarkRepository, pageBookmarkChanges } from '../storage/PageBookmarkRepository'
import { NextNModalScaffold } from './NextNModalScaffold'
import { BookmarkSelectionToolbar, bookmarkFeedback, bookmarkTransition, SELECTION_TOOLBAR_CLEARANCE } from './BookmarkSelectionToolbar'
import { CutoutRect, viewportFromArea } from '../utils/ContentCutout'
import { connectLayoutSafeArea, LayoutSafeAreaState } from '../state/LayoutSafeAreaState'

@ComponentV2
export struct PageBookmarkGallery {
  @Param blurEnabled: boolean = true
  @Local private listWidth: number = ThemeTokens.readerToolbarWidth(3, ThemeTokens.READER_TOOLBAR_COUNT_WIDTH)
  private layout: LayoutSafeAreaState = connectLayoutSafeArea()
  @Local private viewport: CutoutRect | undefined = undefined
  @Param marks: PageBookmark[] = []
  @Event missingImage: (mark: PageBookmark) => void = () => {}
  @Event openPage: (mark: PageBookmark) => void = () => {}
  @Event close: () => void = () => {}
  @Local private selected: number[] = []
  @Local private selecting: boolean = false
  @Local private busy: boolean = false
  @Local private menuIndex: number = -1
  @Local private columns: number = 3
  private scroller: Scroller = new Scroller()
  private filesDir: string = ''

  aboutToAppear(): void {
    this.filesDir = (this.getUIContext().getHostContext() as common.UIAbilityContext).filesDir
  }

  @Monitor('marks')
  private reconcile(): void {
    const pages = new Set(this.marks.map((mark: PageBookmark): number => mark.pageIndex))
    this.selected = this.selected.filter((index: number): boolean => pages.has(index))
    if (!pages.has(this.menuIndex)) this.menuIndex = -1
    if (!pages.size) this.finish()
  }

  private finish(): void {
    this.select([], false)
  }

  private select(pages: number[], active: boolean = true): void {
    this.getUIContext().animateTo(bookmarkFeedback(), (): void => {
      this.selected = pages
      this.selecting = active
    })
  }

  private tap(mark: PageBookmark): void {
    if (this.busy || this.menuIndex >= 0) return
    if (!this.selecting) {
      this.openPage(mark)
      return
    }
    this.select(this.selected.includes(mark.pageIndex) ?
      this.selected.filter((index: number): boolean => index !== mark.pageIndex) : this.selected.concat(mark.pageIndex))
  }

  private async remove(marks: PageBookmark[]): Promise<void> {
    if (this.busy || pageBookmarkChanges.restoring || !marks.length) return
    this.busy = true
    try {
      await PageBookmarkRepository.remove(this.getUIContext().getHostContext() as common.UIAbilityContext, marks)
      this.finish()
    } catch (_) {
      this.getUIContext().getPromptAction().showToast({ message: AppStrings.get('page_bookmark_failed') })
    } finally { this.busy = false }
  }

  @Builder
  private PageMenu(mark: PageBookmark) {
    Menu() {
      MenuItem({ content: AppStrings.get('page_bookmark_jump') })
        .onClick((): void => { this.menuIndex = -1; this.openPage(mark) })
      MenuItem({ content: AppStrings.get('download_select') })
        .onClick((): void => {
          this.menuIndex = -1
          this.select([mark.pageIndex])
        })
      MenuItem({ content: AppStrings.get('common_delete') })
        .contentFontColor($r('app.color.page_bookmark_danger'))
        .onClick((): void => { this.menuIndex = -1; void this.remove([mark]) })
    }
  }

  @Builder
  private Tile(mark: PageBookmark) {
    Stack({ alignContent: Alignment.BottomStart }) {
      if (bookmarkImage(this.filesDir, mark)) {
        Image('file://' + this.filesDir + '/' + mark.thumbPath)
          .width('100%').height('100%').objectFit(ImageFit.Contain)
          .interpolation(ImageInterpolation.Medium).draggable(false)
      } else {
        SymbolGlyph($r('sys.symbol.bookmark')).fontSize(ThemeTokens.FONT_SIZE_H2)
          .fontColor([ThemeTokens.TEXT_TERTIARY]).align(Alignment.Center).width('100%').height('100%')
          // The reader may already be several pages ahead. Ask only for
          // visible placeholders and use the repository's exact-row guard.
          .onVisibleAreaChange([0], (visible: boolean): void => { if (visible) this.missingImage(mark) })
      }
      Text('P' + (mark.pageIndex + 1))
        .fontSize(ThemeTokens.FONT_SIZE_CAPTION).fontWeight(FontWeight.Medium)
        .fontColor(ThemeTokens.TEXT_ON_BRAND).backgroundColor(ThemeTokens.BOOKMARK_PAGE_BADGE_BG)
        .borderRadius(ThemeTokens.RADIUS_ROUND)
        .padding({ left: ThemeTokens.SPACE_SM, right: ThemeTokens.SPACE_SM, top: 2, bottom: 2 })
        .margin(ThemeTokens.SPACE_XS)
      if (this.selecting) {
        Column() {
          SymbolGlyph(this.selected.includes(mark.pageIndex) ? $r('sys.symbol.checkmark_circle_fill') : $r('sys.symbol.circle'))
            .fontSize(ThemeTokens.FONT_SIZE_H2)
            .fontColor([this.selected.includes(mark.pageIndex) ? ThemeTokens.BRAND : ThemeTokens.TEXT_SECONDARY])
            .backgroundColor(ThemeTokens.BG_PRIMARY).borderRadius(ThemeTokens.RADIUS_ROUND)
        }.alignItems(HorizontalAlign.End).width('100%').height('100%').padding(ThemeTokens.SPACE_XS)
          .hitTestBehavior(HitTestMode.None).transition(bookmarkTransition())
      }
      // The outer columns are clipped at the viewport. Paint the whole stroke inside each tile.
      if (this.selecting && this.selected.includes(mark.pageIndex)) {
        Column().width('100%').height('100%')
          .border({ width: 2, color: ThemeTokens.BRAND, radius: ThemeTokens.RADIUS_COVER })
          .hitTestBehavior(HitTestMode.None)
      }
    }.layoutWeight(1).aspectRatio(0.75).clip(true).borderRadius(ThemeTokens.RADIUS_COVER)
      .backgroundColor(ThemeTokens.COVER_PLACEHOLDER)
      .accessibilityText('P' + (mark.pageIndex + 1))
      .onClick((): void => { this.tap(mark) })
      .gesture(LongPressGesture().onAction((): void => {
        if (!this.selecting && !this.busy) this.menuIndex = mark.pageIndex
      }))
      .bindContextMenu(this.menuIndex === mark.pageIndex && !this.selecting, this.PageMenu(mark), this.menuOptions(mark))
  }

  private menuOptions(mark: PageBookmark): ContextMenuOptions {
    const options: ContextMenuOptions = {
      onDisappear: (): void => { if (this.menuIndex === mark.pageIndex) this.menuIndex = -1 },
    }
    if (deviceInfo.apiAvailable('26.0.0')) options.systemMaterial = AppPrompt.surfaceSystemMaterial()
    return options
  }

  @Computed
  private get rows(): PageBookmark[][] {
    const result: PageBookmark[][] = []
    for (let i = 0; i < this.marks.length; i += this.columns) result.push(this.marks.slice(i, i + this.columns))
    return result
  }

  build() {
    NextNModalScaffold({
      title: AppStrings.get('page_bookmarks'), showConfirmAction: false, contentOwnsScrolling: true,
      scroller: this.scroller,
      onClose: (): void => { this.close() },
    }) {
      Stack({ alignContent: Alignment.Bottom }) {
        if (this.marks.length === 0) {
          Text(AppStrings.get('page_bookmark_empty')).fontColor(ThemeTokens.TEXT_SECONDARY)
            .width('100%').height('100%').textAlign(TextAlign.Center)
        } else {
          List({ space: ThemeTokens.SPACE_SM, scroller: this.scroller }) {
            ForEach(this.rows, (row: PageBookmark[]) => {
              ListItem() {
                Row({ space: ThemeTokens.SPACE_SM }) {
                  ForEach(row, (mark: PageBookmark) => {
                    this.Tile(mark)
                  }, (mark: PageBookmark): string => String(mark.pageIndex))
                  ForEach(new Array<number>(this.columns - row.length).fill(0), (_: number, i: number) => {
                    Blank().layoutWeight(1)
                  }, (_: number, i: number): string => i.toString())
                }.width('100%')
              }
            }, (row: PageBookmark[]): string => JSON.stringify(row) +
              row.map((item: PageBookmark): string => bookmarkImage(this.filesDir, item) ? '1' : '0').join(''))
          }.width('100%').height('100%').scrollBar(BarState.Off)
            .contentEndOffset(ThemeTokens.SPACE_XL + this.layout.bottomAvoidHeight +
              (this.selecting ? SELECTION_TOOLBAR_CLEARANCE : 0))
            // Self-scrolling NextN sheets delegate side insets to their content.
            .padding(this.layout.sidePadding(ThemeTokens.SPACE_MD, this.viewport, false))
            .onAreaChange((_old: Area, area: Area): void => {
              this.viewport = viewportFromArea(area)
              const sides = this.layout.sidePadding(ThemeTokens.SPACE_MD, this.viewport, false)
              const width = Number(area.width) - sides.left - sides.right
              if (width > 0) {
                this.listWidth = width
                this.columns = Math.max(3, Math.floor((width + ThemeTokens.SPACE_SM) / 112))
              }
            })
          if (this.selecting) {
            // A modifier on the full-screen custom component wraps the transparent
            // Stack in a hit-testable __Common__ that covers the bookmark tiles.
            BookmarkSelectionToolbar({
              busy: this.busy,
              count: this.selected.length, total: this.marks.length, availableWidth: this.listWidth,
              countText: AppStrings.format('page_bookmark_selected', [String(this.selected.length)]),
              blurEnabled: this.blurEnabled, bottomInset: this.layout.bottomAvoidHeight,
              toggleAll: (): void => {
                if (this.selecting && !this.busy) this.select(this.selected.length === this.marks.length ? [] :
                  this.marks.map((mark: PageBookmark): number => mark.pageIndex))
              },
              removeSelected: (): void => {
                if (this.selecting && this.selected.length) {
                  void this.remove(this.marks.filter((mark: PageBookmark): boolean => this.selected.includes(mark.pageIndex)))
                }
              },
              done: (): void => { if (!this.busy) this.finish() },
            })
          }
        }
      }.width('100%').height('100%')
    }
  }
}
