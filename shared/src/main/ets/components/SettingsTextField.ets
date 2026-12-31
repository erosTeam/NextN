import { ThemeTokens } from '../theme/ThemeTokens'

/** Standard full-width labeled text field used inside settings cards. */
@ComponentV2
export struct SettingsTextField {
  @Param inputId: string | undefined = undefined
  @Param label: ResourceStr = ''
  @Param value: string = ''
  @Param placeholder: ResourceStr = ''
  @Param inputType: InputType = InputType.Normal
  @Param isEnabled: boolean = true
  @Param inputHeight: number = 48
  @Param hidePadding: boolean = false
  @Param automaticInputFill: boolean = true
  @Event onSubmit?: () => void
  @Event onInputBlur?: () => void
  @Event onChange: (value: string) => void = (_value: string): void => {}
  @Local private fieldText: string = ''

  aboutToAppear(): void {
    this.fieldText = this.value
  }

  @Monitor('value')
  private onExternalValueChange(): void {
    if (this.value !== this.fieldText) {
      this.fieldText = this.value
    }
  }

  build() {
    Column({ space: ThemeTokens.SPACE_XS }) {
      Text(this.label)
        .fontSize(ThemeTokens.FONT_SIZE_CAPTION)
        .fontColor(ThemeTokens.TEXT_SECONDARY)
        .width('100%')
      TextInput({ text: this.fieldText, placeholder: this.placeholder })
        .id(this.inputId)
        .type(this.inputType)
        .width('100%')
        .height(this.inputHeight)
        .enableAutoFill(this.automaticInputFill)
        .fontSize(ThemeTokens.FONT_SIZE_BODY)
        .backgroundColor($r('sys.color.ohos_id_color_button_normal'))
        .borderRadius(ThemeTokens.LIST_ROW_RADIUS)
        .enabled(this.isEnabled)
        .onChange((value: string): void => {
          this.fieldText = value
          this.onChange(value)
        })
        .onSubmit(() => this.onSubmit?.())
        .onBlur(() => this.onInputBlur?.())
    }
    .width('100%')
    .padding(this.hidePadding ? 0 : {
      left: ThemeTokens.SPACE_MD,
      right: ThemeTokens.SPACE_MD,
      top: ThemeTokens.SPACE_SM,
      bottom: ThemeTokens.SPACE_SM,
    })
  }
}
