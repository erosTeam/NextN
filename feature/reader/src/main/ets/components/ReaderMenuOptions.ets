import { uiMaterial } from '@kit.ArkUI'
import { deviceInfo } from '@kit.BasicServicesKit'
import { AppPrompt } from 'shared'

// Preserve the native popup's lifecycle and haptic callbacks in either material.
export function applyReaderMaterial(options: ContextMenuOptions, blur: boolean): void {
  if (deviceInfo.apiAvailable('26.0.0')) {
    options.systemMaterial = blur ? AppPrompt.surfaceSystemMaterial() : uiMaterial.Material.empty
    options.colorMode = AnchoredColorMode.FOLLOW_TARGET
  }
  if (!blur) {
    options.backgroundBlurStyle = BlurStyle.NONE
    options.backgroundColor = $r('sys.color.background_primary')
  }
}

export function readerMenuOptions(options: MenuOptions, blur: boolean): MenuOptions {
  applyReaderMaterial(options, blur)
  return options
}
