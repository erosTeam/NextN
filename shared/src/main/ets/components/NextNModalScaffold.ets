import { deviceInfo } from '@kit.BasicServicesKit'
import { BottomBuilderParams, HdsNavigation, HdsNavigationTitleMode, IconStyleMode, ScrollEffectType, BlurStrategy, hdsMaterial } from '@kit.UIDesignKit'
import { ContentSidePadding, CutoutRect, viewportFromArea } from '../utils/ContentCutout'
import { AppPrompt } from '../utils/AppPrompt'
import { ThemeTokens } from '../theme/ThemeTokens'
import { connectLayoutSafeArea, LayoutSafeAreaState } from '../state/LayoutSafeAreaState'

/**
 * NextE AppModalScaffold port for NextN sheets. The HDS navigation binds to
 * the actual List scroller; callers supply ListItem children rather than
 * nesting another generic Scroll host under an HDS title bar.
 */
@ComponentV2
export struct NextNModalScaffold {
  @BuilderParam content: () => void
  @Param title: ResourceStr = ''
  @Param titleBottom?: BottomBuilderParams = undefined
  @Param enableComponentSafeArea: boolean = true
  /** Kept opt-in so existing modal surfaces retain their established host colour. */
  @Param contentBackgroundColor: ResourceColor = ThemeTokens.SURFACE
  @Param contentHorizontalPadding: number = ThemeTokens.SPACE_MD
  @Param closeInMenu: boolean = false
  @Param footerReserveHeight: number = 0
  @Param contentOwnsScrolling: boolean = false
  @Param expandable: boolean = false
  private sheetHeightPx: number = 0
  @Local private allowExpansion: boolean = false
  @Param scroller: Scroller = new Scroller()
  @Param closeIcon: Resource = $r('sys.symbol.xmark')
  @Param closeIconStyle: IconStyleMode = IconStyleMode.SMALL
  @Param confirmLoading: boolean = false
  // Keep save/remove controls in the HDS modal title cluster, exactly as the
  // established NextE AppModalScaffold does.  Individual sheets therefore do
  // not invent full-width Material-style action buttons inside their content.
  @Param showConfirmAction: boolean = false
  @Param confirmIcon: Resource = $r('sys.symbol.checkmark')
  @Param confirmText: ResourceStr = ''
  @Param confirmEnabled: boolean = true
  @Param showSecondaryAction: boolean = false
  @Param secondaryIcon: Resource = $r('sys.symbol.trash')
  @Param secondaryText: ResourceStr = ''
  @Param secondaryEnabled: boolean = true
  @Event onClose?: () => void
  @Event onConfirm?: () => void
  @Event onSecondary?: () => void
  layout: LayoutSafeAreaState = connectLayoutSafeArea()

  @Local private bodyViewport: CutoutRect | undefined = undefined

  private contentSides(): ContentSidePadding {
    // The native sheet already owns vertical insets. Only protect the measured List.
    const base = this.contentHorizontalPadding
    return this.bodyViewport ? this.layout.sidePadding(base, this.bodyViewport, false) : { left: base, right: base }
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      HdsNavigation() {
        if (this.contentOwnsScrolling) {
          this.content()
        } else {
          List({ space: ThemeTokens.SPACE_SM, scroller: this.scroller }) {
            this.content()

            ListItem() {
              Column() {
                Blank()
                  .height(this.layout.bottomAvoidHeight + ThemeTokens.SPACE_MD + this.footerReserveHeight)
              }
              .width('100%')
            }
            .width('100%')
          }
          .height('100%')
          .width('100%')
          .backgroundColor(AppPrompt.modalContentBackgroundColor(this.contentBackgroundColor))
          .padding(this.contentSides())
          .onAreaChange((_old: Area, area: Area): void => { this.bodyViewport = viewportFromArea(area) })
          .scrollBar(BarState.Off)
          // Keep outgoing rows visible beneath the native HDS title gradient.
          .clip(false)
          .cachedCount(3, true)
          .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: true })
          .nestedScroll({
            // Hand off upward drags only while the sheet can expand. At full height the
            // list must spring under the HDS title without pulling the title off screen.
            scrollForward: this.allowExpansion ?
              NestedScrollMode.SELF_FIRST : NestedScrollMode.SELF_ONLY,
            scrollBackward: NestedScrollMode.SELF_FIRST,
          })
        }
      }
      .titleBar({
        enableComponentSafeArea: this.enableComponentSafeArea,
        // Keep the first row sharp at rest. HDS fades in the gradient
        // as content scrolls under the title.
        style: {
          systemMaterialEffect: deviceInfo.apiAvailable('6.1.0') ? {
            materialType: hdsMaterial.MaterialType.ADAPTIVE,
            materialLevel: hdsMaterial.MaterialLevel.ADAPTIVE,
          } : undefined,
          blurStrategy: BlurStrategy.ENABLE,
          scrollEffectOpts: {
            enableScrollEffect: true,
            scrollEffectType: ScrollEffectType.GRADIENT_BLUR,
          },
        },
        content: {
          bottomBuilder: this.titleBottom,
          title: {
            mainTitle: this.title,
          },
          subIcon: this.closeInMenu ? undefined : {
            content: {
              label: 'modal_close',
              icon: this.closeIcon,
              isEnabled: !this.confirmLoading,
              type: this.closeIconStyle,
              action: (): void => {
                if (this.onClose) {
                  this.onClose()
                }
              },
            },
          },
          menu: {
            value: this.menuItems(),
            maxCount: this.menuItems().length,
          },
        },
      })
      .titleMode(HdsNavigationTitleMode.MODAL)
      .bindToScrollable([this.scroller])
      .width('100%')
      .height('100%')
    }
    .width('100%')
    .height('100%')
    .onSizeChange((_old: SizeOptions, size: SizeOptions): void => {
      if (this.expandable) this.sheetHeightPx = this.getUIContext().vp2px(Number(size.height))
    })
    .onTouch((event: TouchEvent): void => {
      if (!this.expandable || event.type !== TouchType.Down) return
      // CONTINUOUS resizes during the drag. Switching ownership halfway cancels expansion.
      // Sample the 60% MEDIUM detent once per gesture, allowing one pixel for rounding.
      this.allowExpansion = this.sheetHeightPx <= this.layout.mainWindowHeightPx * 0.6 + 1
    })
    .backgroundColor(AppPrompt.modalContentBackgroundColor(this.contentBackgroundColor))
  }

  private menuItems(): Record<string, Object>[] {
    const items: Record<string, Object>[] = []
    if (this.closeInMenu) {
      const closeAction: Record<string, Object> = {
        'label': 'modal_close',
        'icon': this.closeIcon,
        'isEnabled': !this.confirmLoading,
        'type': this.closeIconStyle,
        'action': (): void => {
          if (this.onClose) {
            this.onClose()
          }
        },
      }
      items.push({ 'content': closeAction })
    }
    if (this.showSecondaryAction) {
      const secondaryAction: Record<string, Object> = {
        'label': this.secondaryText,
        'icon': this.secondaryIcon,
        'isEnabled': this.secondaryEnabled && !this.confirmLoading,
        'type': IconStyleMode.SMALL,
        'action': (): void => {
          if (this.onSecondary) {
            this.onSecondary()
          }
        },
      }
      const secondaryItem: Record<string, Object> = { 'content': secondaryAction }
      items.push(secondaryItem)
    }
    if (this.showConfirmAction) {
      const confirmAction: Record<string, Object> = {
        'label': this.confirmText,
        'icon': this.confirmIcon,
        'isEnabled': this.confirmEnabled && !this.confirmLoading,
        'type': IconStyleMode.SMALL,
        'action': (): void => {
          if (this.onConfirm) {
            this.onConfirm()
          }
        },
      }
      const confirmItem: Record<string, Object> = { 'content': confirmAction }
      items.push(confirmItem)
    }
    return items
  }
}
