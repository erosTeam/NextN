import { common } from '@kit.AbilityKit'
import { preferences } from '@kit.ArkData'
import { TestLayoutIsolation } from './TestLayoutIsolation'
import {
  AnimationSpeed,
  MotionSettingsState,
  connectMotionSettings,
  normalizedAnimationSpeed,
  normalizedLayoutMotion,
} from '../state/MotionSettings'

/** Single persistence writer for the motion settings (animation speed and layout switch mode). */
export class MotionSettings {
  static readonly DEFAULT_SPEED: AnimationSpeed = AnimationSpeed.BALANCED

  /**
   * Restore saved motion preferences. Missing keys keep the defaults so existing users migrate
   * without a change in feel; invalid persisted values fall back to the default.
   */
  static async restore(context: common.UIAbilityContext): Promise<void> {
    try {
      const store: preferences.Preferences = await preferences.getPreferences(
        context,
        'nextn_layout',
      )
      const state: MotionSettingsState = connectMotionSettings()
      state.speed = normalizedAnimationSpeed(
        TestLayoutIsolation.getString('animation_speed') ??
        store.getSync('animation_speed', MotionSettings.DEFAULT_SPEED) as string,
      )
      state.layoutMotion = normalizedLayoutMotion(
        TestLayoutIsolation.getString('layout_motion') ??
        store.getSync('layout_motion', 'staggered') as string,
      )
    } catch (_error) {}
  }

  static async setSpeed(context: common.UIAbilityContext, speed: AnimationSpeed): Promise<void> {
    connectMotionSettings().speed = speed
    if (TestLayoutIsolation.isEnabled()) {
      TestLayoutIsolation.putString('animation_speed', speed)
      return
    }
    try {
      const store: preferences.Preferences = await preferences.getPreferences(
        context,
        'nextn_layout',
      )
      store.putSync('animation_speed', speed)
      store.flushSync()
    } catch (_error) {}
  }

  static async setLayoutMotion(
    context: common.UIAbilityContext,
    mode: string,
  ): Promise<void> {
    const normalized: string = normalizedLayoutMotion(mode)
    connectMotionSettings().layoutMotion = normalizedLayoutMotion(normalized)
    if (TestLayoutIsolation.isEnabled()) {
      TestLayoutIsolation.putString('layout_motion', normalized)
      return
    }
    try {
      const store: preferences.Preferences = await preferences.getPreferences(
        context,
        'nextn_layout',
      )
      store.putSync('layout_motion', normalized)
      store.flushSync()
    } catch (_error) {}
  }
}
