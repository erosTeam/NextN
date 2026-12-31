import { ContentSidePadding, CutoutRect, viewportFromArea, LayoutSafeAreaState, connectLayoutSafeArea } from 'shared'
import { AppStorageV2 } from '@kit.ArkUI'
import {
  AppStrings,
  appMotion,
  MotionPolicy,
  NhDownloadTaskProjection,
  ThemeTokens,
} from 'shared'

/**
 * Keep the HDS mirror the same height as the lifecycle header rendered by the
 * queue ListItemGroup. Both headers toggle the same view state, never the queue.
 */
export const DOWNLOAD_PINNED_GROUP_HEADER_HEIGHT: number =
  ThemeTokens.FONT_SIZE_BODY + ThemeTokens.SPACE_MD + ThemeTokens.SPACE_XS

const DOWNLOAD_PINNED_GROUP_HEADER_KEY: string = 'nextn_download_pinned_group_header'

/** One localized label source for both the scrolling and pinned group header. */
export function downloadTaskGroupTitle(group: number): string {
  if (group === NhDownloadTaskProjection.PAUSED) {
    return AppStrings.get('download_status_paused')
  }
  if (group === NhDownloadTaskProjection.RETRY) {
    return AppStrings.get('download_group_failed')
  }
  if (group === NhDownloadTaskProjection.COMPLETE) {
    return AppStrings.get('download_status_complete')
  }
  return AppStrings.get('download_status_downloading')
}

/** UI-only bridge between Downloads List geometry and the root HDS slot. */
@ObservedV2
export class DownloadPinnedGroupHeaderState {
  @Trace folded: number = 0

  isFolded(group: number): boolean {
    return (this.folded & (1 << group)) !== 0
  }

  private foldSerial: number = 0
  foldTransitioning: boolean = false

  toggle(group: number, ui: UIContext): void {
    if (group < 0 || group >= NhDownloadTaskProjection.GROUP_COUNT) return
    const serial = ++this.foldSerial
    this.foldTransitioning = MotionPolicy.animated()
    if (!this.foldTransitioning) {
      this.folded ^= 1 << group
      return
    }
    ui.animateTo({
      duration: appMotion().duration(300),
      curve: Curve.EaseInOut,
      onFinish: (): void => {
        if (serial === this.foldSerial) this.foldTransitioning = false
      },
    }, (): void => { this.folded ^= 1 << group })
  }

  @Trace group: number = -1
  @Trace count: number = 0
  @Trace visible: boolean = false
  /** Window Y of the title surface below which a crossed group is mirrored. */
  @Trace pinSurfaceTopY: number = -1
}

export function connectDownloadPinnedGroupHeader(): DownloadPinnedGroupHeaderState {
  return AppStorageV2.connect(
    DownloadPinnedGroupHeaderState,
    DOWNLOAD_PINNED_GROUP_HEADER_KEY,
    (): DownloadPinnedGroupHeaderState => new DownloadPinnedGroupHeaderState(),
  )!
}

// The HDS mirror supplies window insets. The scrolling copy inherits list insets.
@ComponentV2
export struct DownloadGroupCaption {
  @Require @Param state: DownloadPinnedGroupHeaderState
  @Require @Param group: number
  @Require @Param count: number
  @Param sides: ContentSidePadding = { left: ThemeTokens.SPACE_SM, right: ThemeTokens.SPACE_SM }

  build() {
    Row({ space: ThemeTokens.SPACE_XS }) {
      Text(downloadTaskGroupTitle(this.group))
        .fontSize(ThemeTokens.FONT_SIZE_BODY)
        .fontColor(ThemeTokens.BRAND)
        .fontWeight(FontWeight.Medium)
      Text(`${this.count}`)
        .fontSize(ThemeTokens.FONT_SIZE_TINY)
        .fontColor(ThemeTokens.TEXT_ON_BRAND)
        .fontWeight(FontWeight.Medium)
        .padding({
          left: ThemeTokens.SPACE_XS,
          right: ThemeTokens.SPACE_XS,
          top: ThemeTokens.SPACE_XS / 2,
          bottom: ThemeTokens.SPACE_XS / 2,
        })
        .borderRadius(ThemeTokens.RADIUS_ROUND)
        .backgroundColor(ThemeTokens.BRAND)
      Blank()
      SymbolGlyph($r('sys.symbol.chevron_down'))
        .fontSize(ThemeTokens.FONT_SIZE_BODY)
        .fontColor([ThemeTokens.TEXT_SECONDARY])
        .rotate({ angle: this.state.isFolded(this.group) ? 0 : 180 })
    }
    .width('100%')
    .height('100%')
    .padding(this.sides)
    .alignItems(VerticalAlign.Center)
    .accessibilityGroup(true)
    .accessibilityRole(AccessibilityRoleType.BUTTON)
    .accessibilityDescription(this.state.isFolded(this.group) ?
      $r('app.string.download_group_expand') : $r('app.string.download_group_collapse'))
    .onClick((): void => { this.state.toggle(this.group, this.getUIContext()) })
  }
}

@ComponentV2
export struct DownloadPinnedGroupHeader {
  @Param state: DownloadPinnedGroupHeaderState = new DownloadPinnedGroupHeaderState()

  @Local private viewport: CutoutRect | undefined = undefined
  @Local private layout: LayoutSafeAreaState = connectLayoutSafeArea()

  private captionSides(): ContentSidePadding {
    const inset = ThemeTokens.LIST_HORIZONTAL_PADDING + ThemeTokens.SPACE_SM
    return this.viewport ? this.layout.sidePadding(inset, this.viewport) : { left: inset, right: inset }
  }

  build() {
    Column() {
      if (this.state.visible) {
        DownloadGroupCaption({
          state: this.state, group: this.state.group, count: this.state.count, sides: this.captionSides(),
        })
      }
    }
    .width('100%')
    .height(DOWNLOAD_PINNED_GROUP_HEADER_HEIGHT)
    .onAreaChange((_old: Area, area: Area): void => { this.viewport = viewportFromArea(area) })
  }
}

@Builder
export function DownloadPinnedGroupHeaderCCBuilder(state: DownloadPinnedGroupHeaderState) {
  DownloadPinnedGroupHeader({ state: state })
}
