import { ContentSidePadding, CutoutRect, WindowCutoutLayout, contentSidePadding } from '../utils/ContentCutout'
import { AppStorageV2 } from '@kit.ArkUI'

/**
 * App-wide display and root-navigation metrics.
 *
 * The app deliberately keeps this state small: HDS navigation owns the
 * title/tab chrome while page content consumes only the remaining scroll
 * reserves. EntryAbility publishes window metrics; the root HDS container
 * publishes its resolved physical Split/Stack result. Reader stays out of
 * this contract because its immersive chrome has separate behavior.
 */
@ObservedV2
export class LayoutSafeAreaState {
  // Main-window dimensions are published in px by EntryAbility.  They are a
  // neutral geometry signal for a later tablet-layout phase; no consumer uses
  // them to switch navigation modes in this phase.
  @Trace mainWindowWidthPx: number = 0
  @Trace mainWindowHeightPx: number = 0
  @Trace topAvoidHeight: number = 0
  @Trace bottomAvoidHeight: number = 0
  @Trace cutoutLayout: WindowCutoutLayout | undefined = undefined
  @Trace systemTopAvoidHeight: number = 0
  @Trace keyboardHeight: number = 0
  // Last measured gallery collection width in vp. WaterFlow sections are
  // created before their first area callback, so a retained/remounted page
  // uses this current-window value to avoid a synthetic two-column frame.
  // EntryAbility invalidates it when the real window size changes.
  @Trace galleryContentWidth: number = 0
  // Policy can request NavigationMode.Auto, but only HDS knows whether the
  // current root width actually resolved to Split. Destination-level layout
  // must consume this signal instead of inferring physical mode from policy.
  @Trace rootNavigationSplit: boolean = false
  // A GalleryDetail destination can be recreated while its pane width remains
  // stable. Cache one measured width for each resolved root mode so a later
  // wide-detail implementation has a first-frame signal without treating a
  // Stack pane as a Split pane. Zero means unknown.
  @Trace galleryDetailStackContentWidth: number = 0
  @Trace galleryDetailSplitContentWidth: number = 0

  rememberedGalleryDetailContentWidth(rootNavigationSplit: boolean): number {
    return rootNavigationSplit
      ? this.galleryDetailSplitContentWidth
      : this.galleryDetailStackContentWidth
  }

  sidePadding(base: number, viewport?: CutoutRect, consumesSystemBars: boolean = true,
    bottomBarClearance: number = 0): ContentSidePadding {
    return this.cutoutLayout === undefined ? { left: base, right: base } :
      contentSidePadding(this.cutoutLayout, base, viewport, consumesSystemBars, bottomBarClearance)
  }
}

const LAYOUT_SAFE_AREA_V2_KEY: string = 'nextn_layout_safe_area'

/** Connect a ComponentV2 consumer to the single app-wide inset state. */
export function connectLayoutSafeArea(): LayoutSafeAreaState {
  return AppStorageV2.connect(
    LayoutSafeAreaState,
    LAYOUT_SAFE_AREA_V2_KEY,
    () => new LayoutSafeAreaState(),
  )!
}

/**
 * EntryAbility owns insets/window geometry; the root HDS container owns its
 * resolved split result. Keeping both publish points here leaves destination
 * pages read-only consumers of one reactive layout state.
 */
export class LayoutSafeAreaBridge {
  static publishMainWindowSizePx(widthPx: number, heightPx: number): void {
    const state: LayoutSafeAreaState = connectLayoutSafeArea()
    const width: number = Math.max(0, widthPx)
    const height: number = Math.max(0, heightPx)
    if (state.mainWindowWidthPx !== width) {
      state.mainWindowWidthPx = width
    }
    if (state.mainWindowHeightPx !== height) {
      state.mainWindowHeightPx = height
    }
  }

  static publishInsets(topAvoidHeight: number, bottomAvoidHeight: number,
    systemTopAvoidHeight: number = topAvoidHeight): void {
    const state = connectLayoutSafeArea()
    if (state.topAvoidHeight !== topAvoidHeight) {
      state.topAvoidHeight = topAvoidHeight
    }
    if (state.systemTopAvoidHeight !== systemTopAvoidHeight) {
      state.systemTopAvoidHeight = systemTopAvoidHeight
    }
    if (state.bottomAvoidHeight !== bottomAvoidHeight) {
      state.bottomAvoidHeight = bottomAvoidHeight
    }
  }

  static publishCutoutLayout(value: WindowCutoutLayout | undefined): void {
    const state = connectLayoutSafeArea()
    if (JSON.stringify(state.cutoutLayout) !== JSON.stringify(value)) state.cutoutLayout = value
  }

  static publishKeyboardHeight(keyboardHeight: number): void {
    const state: LayoutSafeAreaState = connectLayoutSafeArea()
    const normalizedHeight: number = Math.max(0, keyboardHeight)
    if (state.keyboardHeight !== normalizedHeight) {
      state.keyboardHeight = normalizedHeight
    }
  }

  static publishRootNavigationSplit(isSplitMode: boolean): void {
    const state: LayoutSafeAreaState = connectLayoutSafeArea()
    if (state.rootNavigationSplit !== isSplitMode) {
      state.rootNavigationSplit = isSplitMode
    }
  }

  static publishGalleryContentWidth(width: number): void {
    const state: LayoutSafeAreaState = connectLayoutSafeArea()
    const normalizedWidth: number = Math.max(0, width)
    if (state.galleryContentWidth !== normalizedWidth) {
      state.galleryContentWidth = normalizedWidth
    }
  }

  static publishGalleryDetailContentWidth(width: number, rootNavigationSplit: boolean): void {
    const state: LayoutSafeAreaState = connectLayoutSafeArea()
    const normalizedWidth: number = Math.max(0, width)
    if (rootNavigationSplit) {
      if (state.galleryDetailSplitContentWidth !== normalizedWidth) {
        state.galleryDetailSplitContentWidth = normalizedWidth
      }
      return
    }
    if (state.galleryDetailStackContentWidth !== normalizedWidth) {
      state.galleryDetailStackContentWidth = normalizedWidth
    }
  }

  static invalidateGalleryDetailContentWidths(): void {
    const state: LayoutSafeAreaState = connectLayoutSafeArea()
    if (state.galleryDetailStackContentWidth !== 0) {
      state.galleryDetailStackContentWidth = 0
    }
    if (state.galleryDetailSplitContentWidth !== 0) {
      state.galleryDetailSplitContentWidth = 0
    }
  }
}
