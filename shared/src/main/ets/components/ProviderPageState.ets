import { ThemeTokens } from '../theme/ThemeTokens'

/** Centered full-pane loading spinner (V2Next ProviderLoadingState). */
@ComponentV2
export struct ProviderLoadingState {
  @Param expand: boolean = true

  build() {
    Column() {
      LoadingProgress()
        .width(ThemeTokens.LOADING_SIZE)
        .height(ThemeTokens.LOADING_SIZE)
    }
    .justifyContent(FlexAlign.Center)
    .width('100%')
    .layoutWeight(this.expand ? 1 : 0)
  }
}

/** Centered error message + capsule retry (V2Next ProviderErrorState). */
@ComponentV2
export struct ProviderErrorState {
  @Param message: ResourceStr = $r('app.string.common_load_failed')
  @Param retryLabel: ResourceStr = $r('app.string.common_retry')
  @Param expand: boolean = true
  @Event retryAction?: () => void

  build() {
    Column({ space: ThemeTokens.SPACE_SM }) {
      Text(this.message)
        .fontSize(ThemeTokens.FONT_SIZE_BODY)
        .fontColor($r('sys.color.font_secondary'))
        .textAlign(TextAlign.Center)
      Button(this.retryLabel)
        .type(ButtonType.Capsule)
        .height(ThemeTokens.TEXT_ACTION_HEIGHT)
        .constraintSize({ minWidth: ThemeTokens.TEXT_ACTION_MIN_WIDTH })
        .padding({ left: ThemeTokens.TEXT_ACTION_HORIZONTAL_PADDING, right: ThemeTokens.TEXT_ACTION_HORIZONTAL_PADDING })
        .fontColor(ThemeTokens.TEXT_ON_BRAND)
        .backgroundColor(ThemeTokens.BRAND)
        .fontSize(ThemeTokens.FONT_SIZE_BODY)
        .onClick(() => {
          if (this.retryAction) {
            this.retryAction()
          }
        })
    }
    .justifyContent(FlexAlign.Center)
    .width('100%')
    .padding(ThemeTokens.SPACE_XL)
    .layoutWeight(this.expand ? 1 : 0)
  }
}

/** Centered empty-content message (V2Next CardEmptyState). */
@ComponentV2
export struct CardEmptyState {
  @Param message: ResourceStr = $r('app.string.common_no_content')
  @Param expand: boolean = true

  build() {
    Column() {
      Text(this.message)
        .fontSize(ThemeTokens.FONT_SIZE_BODY)
        .fontColor($r('sys.color.font_secondary'))
        .textAlign(TextAlign.Center)
        .width('100%')
        .padding(ThemeTokens.SPACE_LG)
    }
    .justifyContent(FlexAlign.Center)
    .width('100%')
    .layoutWeight(this.expand ? 1 : 0)
  }
}
