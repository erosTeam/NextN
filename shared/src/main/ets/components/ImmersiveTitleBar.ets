import { BottomBuilderParams } from '@kit.UIDesignKit'
import { nextNHdsTitleBar } from './NextNHdsTitleBar'

export function immersiveTitleBar(mainTitle: ResourceStr): Record<string, Object> {
  const title: Record<string, Object> = { 'mainTitle': mainTitle }
  const content: Record<string, Object> = { 'title': title }
  return nextNHdsTitleBar(content)
}

/** Build one native HDS title-bar menu entry without repeating the untyped wrapper records. */
export function immersiveTitleBarAction(
  label: ResourceStr,
  icon: Resource,
  isEnabled: boolean,
  action: () => void,
): Record<string, Object> {
  const item: Record<string, Object> = {
    'label': label,
    'icon': icon,
    'isEnabled': isEnabled,
    'action': action,
  }
  return { 'content': item }
}

/** Convenience for a title plus one or more native HDS title-bar actions. */
export function immersiveTitleBarWithActions(
  mainTitle: ResourceStr,
  actions: Record<string, Object>[],
  maxCount: number = actions.length,
): Record<string, Object> {
  const title: Record<string, Object> = { 'mainTitle': mainTitle }
  const menu: Record<string, Object> = { 'value': actions, 'maxCount': maxCount }
  const content: Record<string, Object> = { 'title': title, 'menu': menu }
  return nextNHdsTitleBar(content)
}

/** Keep page-owned actions in the native title and the shared search field in its bottom slot. */
export function immersiveTitleBarWithSearch(
  mainTitle: ResourceStr,
  searchSlot: BottomBuilderParams,
  menu?: Record<string, Object>,
): Record<string, Object> {
  const title: Record<string, Object> = { 'mainTitle': mainTitle }
  const content: Record<string, Object> = { 'title': title, 'bottomBuilder': searchSlot }
  if (menu !== undefined) {
    content['menu'] = menu
  }
  return nextNHdsTitleBar(content)
}
