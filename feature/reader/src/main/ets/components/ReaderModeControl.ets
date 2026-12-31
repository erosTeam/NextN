import { readerMenuOptions } from './ReaderMenuOptions'
import { SymbolGlyphModifier } from '@kit.ArkUI'
import { AppStrings, NhReaderMode, ThemeTokens, appMenuOptions, nhReaderModeLabel, nhReaderModeSymbol } from 'shared'

/** NextN's existing reader-direction control, shared by both reader backends. */
@ComponentV2
export struct ReaderModeControl {
  @Param blurEnabled: boolean = true
  @Param readerMode: NhReaderMode = NhReaderMode.PAGED
  @Param controlEnabled: boolean = true
  @Param supportsHorizontalContinuous: boolean = false
  @Event onModeChange: (mode: NhReaderMode) => void = (_mode: NhReaderMode): void => {}
  @Event onMenuVisible: (visible: boolean) => void = (_visible: boolean): void => {}
  @Local private modeShown: boolean = false

  private menuOptions(options: MenuOptions): MenuOptions {
    return this.blurEnabled ? appMenuOptions(options) : readerMenuOptions(options, false)
  }

  @Builder
  private ModeItem(mode: NhReaderMode) {
    MenuItem({
      content: nhReaderModeLabel(mode),
      symbolStartIcon: new SymbolGlyphModifier(nhReaderModeSymbol(mode)),
      symbolEndIcon: this.readerMode === mode
        ? new SymbolGlyphModifier($r('sys.symbol.checkmark')) : undefined,
    }).onClick((): void => { this.onModeChange(mode); this.modeShown = false })
  }

  @Builder
  private ModeMenu() {
    Menu() {
      this.ModeItem(NhReaderMode.PAGED)
      this.ModeItem(NhReaderMode.PAGED_RTL)
      this.ModeItem(NhReaderMode.PAGED_VERTICAL)
      this.ModeItem(NhReaderMode.VERTICAL)
      if (this.supportsHorizontalContinuous) {
        this.ModeItem(NhReaderMode.HORIZONTAL_CONTINUOUS_LTR)
        this.ModeItem(NhReaderMode.HORIZONTAL_CONTINUOUS_RTL)
      }
    }
  }

  build() {
    Button({ type: ButtonType.Circle }) {
      SymbolGlyph(nhReaderModeSymbol(this.readerMode))
        .fontSize(ThemeTokens.SYMBOL_SIZE_ROW)
        .fontColor([ThemeTokens.TEXT_ON_BRAND])
    }
    .width(44).height(44).backgroundColor(Color.Transparent).enabled(this.controlEnabled)
    .accessibilityText(AppStrings.format('settings_reader_layout_a11y', [nhReaderModeLabel(this.readerMode)]))
    .onClick((): void => { this.modeShown = true })
    .bindMenu(this.modeShown, this.ModeMenu, this.menuOptions({
      placement: Placement.TopRight,
      aboutToAppear: (): void => { this.onMenuVisible(true) },
      onDisappear: (): void => { this.modeShown = false; this.onMenuVisible(false) },
    }))
  }
}
