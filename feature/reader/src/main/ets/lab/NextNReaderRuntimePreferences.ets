import { ReaderGallerySettings } from 'shared'
import { common } from '@kit.AbilityKit'
import { ReaderDisplayPolicy } from '@reader-kit/core'
import {
  NhReaderColumnMode,
  NhReaderSpreadLayout,
  ReaderPresentationService,
  ReaderSettingsRepository,
} from 'shared'
import { NextNReaderInitialPolicy } from './NextNReaderInitialPolicy'

/**
 * NextN-owned persistence adapter for neutral reader-kit menu intents.
 *
 * A policy contains both the active layout and dormant choices. Persist only
 * the field represented by the user's action so switching to vertical or
 * continuous mode does not erase the saved horizontal double-page choice.
 */
export class NextNReaderRuntimePreferences {
  static async applyLayout(context: common.UIAbilityContext, policy: ReaderDisplayPolicy, scope: ReaderGallerySettings | null = null): Promise<void> {
    await ReaderPresentationService.restore(context)
    const current = (scope?.mode.snapshot() ?? ReaderPresentationService.snapshot())
    const mode = NextNReaderInitialPolicy.modeForPolicy(policy)
    if (current.mode !== mode) await ReaderPresentationService.setMode(context, mode, scope)
    if (policy.layout === 'single' && policy.pagingAxis === 'horizontal' && current.doublePageEnabled) {
      await ReaderPresentationService.setDoublePageEnabled(context, false, scope)
    } else if (policy.layout === 'spread' && !current.doublePageEnabled) {
      await ReaderPresentationService.setDoublePageEnabled(context, true, scope)
    }
  }

  static async applyDirection(context: common.UIAbilityContext, policy: ReaderDisplayPolicy, scope: ReaderGallerySettings | null = null): Promise<void> {
    // Direction is dormant in the two vertical renderers.
    if (policy.layout === 'continuous' ? policy.continuousAxis === 'vertical' : policy.pagingAxis === 'vertical') return
    await NextNReaderRuntimePreferences.applyReadingMode(context, policy, scope)
  }

  /** The bottom mode menu changes mode without discarding the independent double-page choice. */
  static async applyReadingMode(context: common.UIAbilityContext, policy: ReaderDisplayPolicy, scope: ReaderGallerySettings | null = null): Promise<void> {
    await ReaderPresentationService.restore(context)
    const mode = NextNReaderInitialPolicy.modeForPolicy(policy)
    if ((scope?.mode.snapshot() ?? ReaderPresentationService.snapshot()).mode !== mode) {
      await ReaderPresentationService.setMode(context, mode, scope)
    }
  }

  static async applySpreadLayout(context: common.UIAbilityContext, policy: ReaderDisplayPolicy, scope: ReaderGallerySettings | null = null): Promise<void> {
    const layout = policy.spreadLayout === 'split' ? NhReaderSpreadLayout.SPLIT : NhReaderSpreadLayout.JOINED
    await ReaderPresentationService.restore(context)
    if ((scope?.mode.snapshot() ?? ReaderPresentationService.snapshot()).spreadLayoutMode !== layout) {
      await ReaderPresentationService.setSpreadLayout(context, layout, scope)
    }
  }

  static async applyFirstPageAlone(
    context: common.UIAbilityContext,
    galleryId: number,
    policy: ReaderDisplayPolicy,
  ): Promise<void> {
    const mode = policy.firstPageAlone ? NhReaderColumnMode.EVEN_LEFT : NhReaderColumnMode.ODD_LEFT
    if (await ReaderSettingsRepository.columnMode(context, galleryId) !== mode) {
      await ReaderSettingsRepository.saveColumnMode(context, galleryId, mode)
    }
  }

  static async applyCrop(
    context: common.UIAbilityContext,
    policy: ReaderDisplayPolicy,
    enabled: boolean, scope: ReaderGallerySettings | null = null): Promise<void> {
    await ReaderPresentationService.restore(context)
    const current = (scope?.mode.snapshot() ?? ReaderPresentationService.snapshot())
    if (policy.layout === 'continuous') {
      if (current.cropBordersContinuous !== enabled) {
        await ReaderPresentationService.setCropBordersContinuous(context, enabled, scope)
      }
    } else if (current.cropBordersPaged !== enabled) {
      await ReaderPresentationService.setCropBordersPaged(context, enabled, scope)
    }
  }
}
