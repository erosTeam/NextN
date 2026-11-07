import { uiMaterial } from '@kit.ArkUI'
import { deviceInfo } from '@kit.BasicServicesKit'
import { ImmersiveMaterialSettings } from '../settings/ImmersiveMaterialSettings'

/**
 * Resolves API 26 native uiMaterial for app surfaces.
 * Native materials intentionally use semantic automatic grades; the user level setting only controls HDS material.
 */
export class AppPrompt {
  /** Operation feedback must not add a row to the page that owns the content. */
  static showToast(uiContext: UIContext, message: ResourceStr): void {
    try {
      uiContext.getPromptAction().showToast({ message: message })
    } catch (_error) {}
  }

  static systemMaterialSupported(): boolean {
    return deviceInfo.apiAvailable('26.0.0')
  }

  static searchSystemMaterial(): uiMaterial.Material | undefined {
    if (deviceInfo.apiAvailable('26.0.0')) {
      return ImmersiveMaterialSettings.systemMaterial(
        ImmersiveMaterialSettings.LEVEL_ADAPTIVE,
        uiMaterial.ImmersiveStyle.ULTRA_THIN,
        true,
      )
    }
    return undefined
  }

  static surfaceSystemMaterial(): uiMaterial.Material | undefined {
    if (deviceInfo.apiAvailable('26.0.0')) {
      return ImmersiveMaterialSettings.systemMaterial(
        ImmersiveMaterialSettings.LEVEL_ADAPTIVE,
        uiMaterial.ImmersiveStyle.THICK,
        false,
      )
    }
    return undefined
  }

  static modalSystemMaterial(): uiMaterial.Material | undefined {
    if (deviceInfo.apiAvailable('26.0.0')) {
      return ImmersiveMaterialSettings.systemMaterial(
        ImmersiveMaterialSettings.LEVEL_ADAPTIVE,
        uiMaterial.ImmersiveStyle.ULTRA_THICK,
        false,
      )
    }
    return undefined
  }

  /**
   * Sheet content must not paint over the API 26 system material owned by bindSheet.
   * Keep the caller's solid color as the pre-26 fallback.
   */
  static modalContentBackgroundColor(fallback: ResourceColor): ResourceColor {
    if (!AppPrompt.systemMaterialSupported()) {
      return fallback
    }
    return Color.Transparent
  }
}
