import { common } from '@kit.AbilityKit'
import { preferences } from '@kit.ArkData'
import { ReaderGallerySettings, ReaderLayoutPresets, commitReaderValues } from 'shared'
import { ReaderImageCropBounds } from '@reader-kit/core'

export class ReaderCropPreview {
  readonly release: () => void
  readonly uri: string
  readonly pageKey: string
  readonly width: number
  readonly height: number
  constructor(uri: string, pageKey: string, width: number, height: number, release: () => void) {
    this.release = release
    this.uri = uri
    this.pageKey = pageKey
    this.width = width
    this.height = height
  }
}

// The gallery template is a geometric guard, not a detector for artwork or covers.
export function readerCropMatchesPageShape(referenceRatio: number, ratio: number): boolean {
  return Number.isFinite(ratio) && ratio > 0 && referenceRatio > 0 &&
    Math.abs(Math.log(ratio / referenceRatio)) <= Math.log(1.12)
}

export class ReaderCropRule {
  readonly bounds: ReaderImageCropBounds
  readonly pageRatio: number
  constructor(bounds: ReaderImageCropBounds, pageRatio: number) {
    this.bounds = bounds
    this.pageRatio = pageRatio
  }

  sameBounds(bounds: ReaderImageCropBounds): boolean {
    return this.bounds.left === bounds.left && this.bounds.top === bounds.top &&
      this.bounds.right === bounds.right && this.bounds.bottom === bounds.bottom
  }

  static from(value: ReaderCropRule | null | undefined): ReaderCropRule | undefined {
    if (value === null || value === undefined || !Number.isFinite(value.pageRatio) || value.pageRatio <= 0) return undefined
    const bounds = value.bounds
    if (bounds === null || bounds === undefined ||
      [bounds.left, bounds.top, bounds.right, bounds.bottom].some((edge: number): boolean =>
        !Number.isFinite(edge) || edge < 0 || edge > 0.49) ||
      bounds.left + bounds.right > 0.75 || bounds.top + bounds.bottom > 0.75) return undefined
    return new ReaderCropRule(new ReaderImageCropBounds(bounds.left, bounds.top, bounds.right, bounds.bottom), value.pageRatio)
  }
}

export class ReaderCropEdits {
  templateChanged: boolean = false
  template: ReaderCropRule | undefined = undefined
  // A null value removes that page's override and restores normal inheritance.
  pages: Map<string, ReaderCropRule | null> = new Map()

  changed(): boolean { return this.templateChanged || this.pages.size > 0 }

  copy(): ReaderCropEdits {
    const result = new ReaderCropEdits()
    result.templateChanged = this.templateChanged
    result.template = this.template
    result.pages = new Map(this.pages)
    return result
  }
}


/** The route prefix already identifies one gallery. Keep per-page entries bounded for Preferences. */
export class ReaderManualCrop {
  private pages: Map<string, ReaderCropRule> = new Map()
  private galleryRule: ReaderCropRule | undefined = undefined

  static async load(context: common.UIAbilityContext, scope: ReaderGallerySettings): Promise<ReaderManualCrop> {
    const store = await preferences.getPreferences(context, 'nextn_settings')
    return ReaderManualCrop.read(store, scope.prefix + 'crop.')
  }

  private static read(store: preferences.Preferences, prefix: string): ReaderManualCrop {
    const result = new ReaderManualCrop()
    const all = store.getAllSync() as Record<string, preferences.ValueType>
    for (const key of Object.keys(all)) {
      if (!key.startsWith(prefix) || typeof all[key] !== 'string') continue
      try {
        const rule = ReaderCropRule.from(JSON.parse(all[key] as string) as ReaderCropRule)
        if (rule === undefined) continue
        const id = key.substring(prefix.length)
        if (id === 'template') result.galleryRule = rule
        else result.pages.set(id, rule)
      } catch (_) {
        // A damaged rule should not prevent opening other pages.
      }
    }
    return result
  }

  hasRules(): boolean { return this.galleryRule !== undefined || this.pages.size > 0 }
  pageRule(page: string): ReaderCropRule | undefined { return this.pages.get(page) }
  template(): ReaderCropRule | undefined { return this.galleryRule }
  rule(page: string): ReaderCropRule | undefined { return this.pageRule(page) ?? this.template() }

  static save(context: common.UIAbilityContext, scope: ReaderGallerySettings, edits: ReaderCropEdits,
    current: () => boolean): Promise<ReaderManualCrop> {
    return ReaderLayoutPresets.ordered(async (): Promise<ReaderManualCrop> => {
      const store = await preferences.getPreferences(context, 'nextn_settings')
      if (!current()) throw new Error('reader_crop_stale')
      const prefix = scope.prefix + 'crop.'
      const next = ReaderManualCrop.read(store, prefix)
      const values: Record<string, preferences.ValueType> = {}
      const remove: string[] = []
      if (edits.templateChanged) {
        next.galleryRule = edits.template
        if (edits.template) values[prefix + 'template'] = JSON.stringify(edits.template)
        else remove.push(prefix + 'template')
      }
      edits.pages.forEach((rule: ReaderCropRule | null, id: string): void => {
        if (rule) next.pages.set(id, rule)
        else {
          next.pages.delete(id)
          remove.push(prefix + id)
        }
      })
      next.pages.forEach((rule: ReaderCropRule, id: string): void => {
        // A zero frame exempts a page from the gallery template until that template is cleared.
        if (!next.galleryRule && !rule.bounds.applied()) {
          next.pages.delete(id)
          remove.push(prefix + id)
        } else if (edits.pages.has(id)) values[prefix + id] = JSON.stringify(rule)
      })
      commitReaderValues(store, values, remove)
      scope.inspectOverrides(store)
      return next
    })
  }
}
