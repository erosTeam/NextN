import { ThemeTokens } from '../theme/ThemeTokens'

/** Standard inset divider between rows inside a grouped list section. */
@ComponentV2
export struct ListRowDivider {
  @Param insetStart: Length = ThemeTokens.SPACE_MD;

  build() {
    Divider()
      .strokeWidth(0.5)
      .color(ThemeTokens.DIVIDER)
      .margin({ left: this.insetStart })
  }
}
