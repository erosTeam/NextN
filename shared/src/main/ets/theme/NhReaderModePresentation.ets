import { AppStrings } from '../i18n/AppStrings'
import { NhReaderMode } from '../model/NhReaderSettings'
import { AppPrompt } from '../utils/AppPrompt'

export function nhReaderModeLabel(mode: NhReaderMode): string {
  switch (mode) {
    case NhReaderMode.PAGED_RTL:
      return AppStrings.get('settings_reader_mode_paged_rtl')
    case NhReaderMode.PAGED_VERTICAL:
      return AppStrings.get('settings_reader_mode_paged_vertical')
    case NhReaderMode.VERTICAL:
      return AppStrings.get('settings_reader_mode_vertical')
    case NhReaderMode.HORIZONTAL_CONTINUOUS_LTR:
      return AppStrings.get('settings_reader_mode_horizontal_continuous_ltr')
    case NhReaderMode.HORIZONTAL_CONTINUOUS_RTL:
      return AppStrings.get('settings_reader_mode_horizontal_continuous_rtl')
    default:
      return AppStrings.get('settings_reader_mode_paged')
  }
}

export function nhReaderModeSymbol(mode: NhReaderMode): Resource {
  switch (mode) {
    case NhReaderMode.PAGED_RTL:
      return $r('sys.symbol.arrow_left_and_square')
    case NhReaderMode.PAGED_VERTICAL:
      return $r('sys.symbol.single_page_flipping')
    case NhReaderMode.VERTICAL:
      return $r('sys.symbol.scroll_vertical')
    case NhReaderMode.HORIZONTAL_CONTINUOUS_LTR:
      return $r('sys.symbol.arrow_right_to_line')
    case NhReaderMode.HORIZONTAL_CONTINUOUS_RTL:
      return $r('sys.symbol.arrow_left_to_line')
    default:
      return $r('sys.symbol.arrow_right_and_square')
  }
}

export function showNhReaderEntryDirection(context: UIContext, mode: NhReaderMode): void {
  AppPrompt.showToast(context, nhReaderModeLabel(mode))
}
