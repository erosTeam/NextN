import { ReaderDisplayPolicy } from '@reader-kit/core'
import { NhReaderColumnMode, NhReaderMode, NhReaderPresentation, NhReaderSpreadLayout,
  isNhReaderContinuousMode, isNhReaderHorizontalContinuousMode } from 'shared'

/** Host enum mapping only. The shared session remains the pairing/anchor owner. */
export class NextNReaderInitialPolicy {
  static resolve(presentation: NhReaderPresentation, column: NhReaderColumnMode,
    layoutOverride: string | null = null, directionOverride: string | null = null): ReaderDisplayPolicy {
    const policy = new ReaderDisplayPolicy()
    NextNReaderInitialPolicy.applyMode(policy, presentation.mode, presentation.doublePageEnabled)
    policy.spreadLayout = presentation.spreadLayoutMode === NhReaderSpreadLayout.SPLIT ? 'split' : 'joined'
    policy.firstPageAlone = column === NhReaderColumnMode.EVEN_LEFT
    if (layoutOverride === 'continuous') {
      policy.layout = 'continuous'
      policy.pagingAxis = 'vertical'
      policy.continuousAxis = 'vertical'
    } else if (layoutOverride === 'single' || layoutOverride === 'spread') {
      policy.layout = layoutOverride
      policy.pagingAxis = 'horizontal'
    }
    if (directionOverride === 'ltr' || directionOverride === 'rtl') {
      policy.direction = directionOverride
    }
    return policy
  }

  static applyMode(policy: ReaderDisplayPolicy, mode: NhReaderMode, doublePageEnabled: boolean): void {
    const pagedHorizontal = mode === NhReaderMode.PAGED || mode === NhReaderMode.PAGED_RTL
    policy.layout = isNhReaderContinuousMode(mode) ? 'continuous' :
      pagedHorizontal && doublePageEnabled ? 'spread' : 'single'
    policy.pagingAxis = mode === NhReaderMode.PAGED_VERTICAL ? 'vertical' : 'horizontal'
    policy.continuousAxis = isNhReaderHorizontalContinuousMode(mode) ? 'horizontal' : 'vertical'
    policy.direction = mode === NhReaderMode.PAGED_RTL || mode === NhReaderMode.HORIZONTAL_CONTINUOUS_RTL ? 'rtl' : 'ltr'
  }

  static modeForPolicy(policy: ReaderDisplayPolicy): NhReaderMode {
    if (policy.layout === 'continuous') {
      if (policy.continuousAxis === 'vertical') return NhReaderMode.VERTICAL
      return policy.direction === 'rtl' ? NhReaderMode.HORIZONTAL_CONTINUOUS_RTL : NhReaderMode.HORIZONTAL_CONTINUOUS_LTR
    }
    if (policy.pagingAxis === 'vertical') return NhReaderMode.PAGED_VERTICAL
    return policy.direction === 'rtl' ? NhReaderMode.PAGED_RTL : NhReaderMode.PAGED
  }
}
