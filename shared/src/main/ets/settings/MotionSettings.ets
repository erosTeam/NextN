import { commitReaderValues } from './ReaderLayoutPresets'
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
    if (TestLayoutIsolation.isEnabled()) {
      TestLayoutIsolation.putString('animation_speed', speed)
    } else {
      const store = await preferences.getPreferences(context, 'nextn_layout')
      const values: Record<string, preferences.ValueType> = {}
      values['animation_speed'] = speed
      commitReaderValues(store, values)
    }
    connectMotionSettings().speed = speed
  }

  static async setLayoutMotion(
    context: common.UIAbilityContext,
    mode: string,
  ): Promise<void> {
    const normalized: string = normalizedLayoutMotion(mode)
    if (TestLayoutIsolation.isEnabled()) {
      TestLayoutIsolation.putString('layout_motion', normalized)
    } else {
      const store = await preferences.getPreferences(context, 'nextn_layout')
      const values: Record<string, preferences.ValueType> = {}
      values['layout_motion'] = normalized
      commitReaderValues(store, values)
    }
    connectMotionSettings().layoutMotion = normalizedLayoutMotion(normalized)
  }
}
