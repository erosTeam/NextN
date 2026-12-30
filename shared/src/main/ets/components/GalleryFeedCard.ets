import { BuilderNode, FrameNode, ColorMetrics, UIContext } from '@kit.ArkUI'
import { NhGallerySummary } from '../model/NhGallery'
import { GalleryDetailTransitionCoordinator } from '../navigation/GalleryDetailTransitionCoordinator'
import { GalleryHeadingRun, connectGalleryDetailTransition, GalleryDetailTransitionState } from '../state/GalleryDetailTransitionState'
import { connectGalleryListReorder, GalleryListReorderState } from '../state/GalleryListReorderState'
import { isGalleryFeedMode, isFeedRow, isFeedOverlay, ListMode } from '../state/BrowsePresentationState'
import { ThemeTokens } from '../theme/ThemeTokens'
import {
  CaptionField,
  CaptionRun,
  FeedBox,
  FeedInk,
  feedBoxIsContain,
  feedInk,
  feedModeUsesLetterbox,
} from '../state/GalleryFeedPlane'
import { FeedCaptionExit, FeedCardRig, FeedCommonUpdater } from './GalleryFeedMotionRig'
import { GalleryFeedThumbnail } from './GalleryFeedThumbnail'
import { GalleryListItem } from './GalleryListItem'
import { GalleryWaterfallCompactCard } from './GalleryWaterfallCompactCard'
import { connectLayoutSafeArea, LayoutSafeAreaState } from '../state/LayoutSafeAreaState'
import { GalleryMediumCard } from './GalleryMediumCard'
import { GalleryGridCard } from './GalleryGridCard'
import { GalleryWaterfallCard } from './GalleryWaterfallCard'
import {
  LANGUAGE_BADGE_TEXT_ANGLE,
  LANGUAGE_BADGE_COMPACT_TEXT_CENTER_X_RATIO,
  LANGUAGE_BADGE_COMPACT_TEXT_CENTER_Y_RATIO,
  GalleryLanguageCornerBadge,
} from './GalleryLanguageCornerBadge'

// The window retains this object and its keyed card across layout changes.
// The caption may change mode. The bitmap, clip and hit target never do.
export function feedCaptionMode(rigActive: boolean, tagLayoutMode: string, cardMode: string): string {
  return rigActive && tagLayoutMode.length > 0 ? tagLayoutMode : cardMode
}

export function feedShowsStaticCaption(rigActive: boolean, tagLayoutMode: string, cardMode: string,
  simple: boolean): boolean {
  if (simple) return false
  const mode = feedCaptionMode(rigActive, tagLayoutMode, cardMode)
  return !isFeedOverlay(cardMode) || (!isFeedOverlay(mode) && mode !== ListMode.SIMPLE_LIST)
}

export function feedCaptionMeasurementKey(rigActive: boolean, measureKey: string, captionMode: string): string {
  return !rigActive && measureKey.startsWith(captionMode + ':') ? measureKey : ''
}

export function feedHeadingMoving(rigActive: boolean, flightTravelling: boolean, boxTravelling: boolean,
  holdHeading: boolean): boolean {
  // holdHeading preserves handoff ink and measurement continuity after a window
  // layout transaction; it is not a visual flight and must leave the real,
  // interactive caption subtree in charge of fields and hit targets.
  return rigActive ? flightTravelling === true : boxTravelling === true && !holdHeading
}

export function feedHidesCompactTags(rigActive: boolean, headingMoving: boolean, tagLayoutMode: string): boolean {
  // The compact cover overlay must not mount a second tag set when the real
  // waterfall/list caption already owns the tags for this flight.
  return rigActive && headingMoving &&
    (tagLayoutMode === ListMode.WATERFALL || tagLayoutMode === ListMode.LIST)
}

interface RigExtraPos {
  x: number
  y: number
}

@ObservedV2
export class FeedCell {
  readonly id: string
  advancing: boolean = false
  readonly rig: FeedCardRig = new FeedCardRig()
  flightBox?: FeedBox = undefined
  @Trace rigEpoch: number = 0
  @Trace box: FeedBox
  @Trace leaving: boolean = false
  @Trace row: NhGallerySummary
  @Trace focused: boolean = false
  @Trace inMotion: boolean = false
  @Trace holdHeading: boolean = false
  @Trace captionExit?: FeedCaptionExit = undefined
  get captionHost(): FeedCommonUpdater { return this.captionExit?.host ?? this.rig.staticCaption }
  get captionClip(): FeedCommonUpdater { return this.captionExit?.clip ?? this.rig.tagClip }
  get captionWidth(): number { return this.captionExit?.width ?? this.rig.staticCaptionW }
  get cardTitle(): boolean {
    return this.rigEpoch >= 0 && this.inMotion && this.rig.active && this.rig.cardTitle
  }
  get cardTitleRuns(): string[] {
    return this.cardTitle ? this.rig.titleRunTexts : []
  }
  get naturalCaptionMode(): string {
    return this.captionExit?.mode ?? (this.rigEpoch >= 0 && this.inMotion && this.rig.active ?
      this.rig.naturalCaptionMode : '')
  }
  get mode(): string { return this.box.mode }
  get incoming(): string {
    if (!this.inMotion || this.targetKnown || !this.measureKey || this.measureKey.startsWith(this.mode + ':')) return ''
    return this.measureKey.split(':')[0]
  }
  get textWidth(): number { return this.box.width - this.box.textX }
  @Trace targetWidth: number
  @Trace targetKnown: boolean = false
  @Trace measureWidth: number
  @Trace measureKey: string
  @Trace viewedTime: string = ''

  constructor(id: string, box: FeedBox, key: string, row: NhGallerySummary, viewedTime: string = '') {
    this.row = row
    this.id = id
    this.box = box
    this.targetWidth = box.width
    this.measureWidth = box.width - box.textX
    this.measureKey = key
    this.viewedTime = viewedTime
  }
}

@ObservedV2
export class GalleryFeedLayout {
  @Trace mode: string = ListMode.LIST
  @Trace rows: Map<string, NhGallerySummary> = new Map<string, NhGallerySummary>()
  @Trace revision: number = 0
  position?: (index: number) => number

  moving: boolean = false

  replace(rows: NhGallerySummary[]): void {
    const next = new Map<string, NhGallerySummary>()
    rows.forEach((row: NhGallerySummary): void => { next.set(row.id.toString(), row) })
    this.rows = next
    this.revision++
  }
}

interface CaptionInput {
  key: string
  gallery: NhGallerySummary
  width: number
}

// r35 f1377: a hidden sibling still had a layout at the visible origin.
// Layout the actual off-tree caption once. Blank, wrapped tags and fixed
// clipping belong to ListInfo, so the row footer cannot be inferred from
// cover height. FrameNode offsets are vp, constraints and sizes are px.
function captionPositions(node: FrameNode, x: number, y: number, parts: Map<string, CaptionField>): void {
  const id = node.getId()
  if (id && id.startsWith('feed-probe:')) {
    parts.set(id.slice('feed-probe:'.length), { x, y, size: 0, alpha: 1 })
  }
  const count = node.getChildrenCount()
  for (let i = 0; i < count; i++) {
    const child = node.getChild(i)
    if (!child) continue
    const pos = child.getPositionToParent()
    captionPositions(child, x + Number(pos.x), y + Number(pos.y), parts)
  }
}

export function measureFeedCaption(ui: UIContext, box: FeedBox, gallery: NhGallerySummary,
  parts?: Map<string, CaptionField>): number {
  const width = ui.vp2px(box.width - box.textX)
  const input: CaptionInput = { key: parts ? 'feed-probe' : '', gallery: gallery, width: box.width }
  const node = new BuilderNode<[CaptionInput]>(ui)
  try {
    if (box.mode === ListMode.LIST) {
      node.build(wrapBuilder<[CaptionInput]>(detachedListCaption), input)
    } else {
      node.build(wrapBuilder<[CaptionInput]>(detachedWaterfallCaption), input)
    }
    const root = node.getFrameNode()
    if (!root) return 0
    root.measure({ minSize: { width: width, height: 0 }, maxSize: { width: width, height: Infinity },
      percentReference: { width: width, height: 0 } })
    const size = root.getMeasuredSize()
    if (parts && root.layout) {
      root.layout({ x: 0, y: 0 })
      captionPositions(root, 0, 0, parts)
    }
    return size.width > 0 && Number.isFinite(size.height) && size.height > 0 ? ui.px2vp(size.height) : 0
  } catch (_error) {
    // Never cache an estimate as a measured height. The live caption
    // still reports a natural size when the actual mode reaches it.
    return 0
  } finally {
    node.dispose()
  }
}

export interface CachedTitleLayout {
  breaks: number[]
  visible: number
  mark?: CaptionRun
}

class CaptionLayout {
  value: string
  ink: FeedInk
  controller: TextController = new TextController()
  breaks: number[] = []
  visible: number
  mark?: CaptionRun

  constructor(value: string, ink: FeedInk) {
    this.value = value
    this.visible = value.length
    this.ink = ink
  }

  applyCached(cached: CachedTitleLayout): void {
    this.breaks = cached.breaks.slice()
    this.visible = cached.visible
    this.mark = cached.mark ? { value: cached.mark.value, ellipsis: cached.mark.ellipsis,
      x: cached.mark.x, y: cached.mark.y, alpha: cached.mark.alpha } : undefined
  }

  toCached(): CachedTitleLayout {
    return {
      breaks: this.breaks.slice(),
      visible: this.visible,
      mark: this.mark ? { value: this.mark.value, ellipsis: this.mark.ellipsis,
        x: this.mark.x, y: this.mark.y, alpha: this.mark.alpha } : undefined,
    }
  }

  measure(ui: UIContext, node: BuilderNode<[CaptionLayout]>): boolean {
    const width = ui.vp2px(this.ink.width)
    node.build(wrapBuilder<[CaptionLayout]>(detachedTitle), this)
    const root = node.getFrameNode()
    if (!root) return false
    root.measure({ minSize: { width, height: 0 }, maxSize: { width, height: Infinity },
      percentReference: { width, height: 0 } })
    root.layout({ x: 0, y: 0 })
    const layout = this.controller.getLayoutManager()
    const n = layout.getLineCount()
    if (!n) return false
    // Count the actual laid-out lines before pairing adds absent glyphs at
    // the opposite endpoint's coordinates. A reversal keeps its live slot.
    this.ink.runHeight = n * this.ink.line
    for (let i = 1; i < n; i++) this.breaks.push(layout.getLineMetrics(i).startIndex)
    if (n === this.ink.lines) {
      const bold = this.ink.style === ListMode.WATERFALL_COMPACT
      const natural = ui.getMeasureUtils().measureTextSize({ textContent: this.value, fontSize: this.ink.size,
        fontWeight: bold ? 500 : 400, constraintWidth: this.ink.width, lineHeight: this.ink.line })
      if (Number(natural.height) > Math.ceil(ui.vp2px(this.ink.line * n))) {
        const tail = GalleryHeadingRun.tail(ui, this.controller)
        if (tail.end <= 0 || tail.end >= this.value.length) return false
        this.visible = tail.end
        this.breaks.push(tail.end)
        this.mark = { value: '…', ellipsis: true, x: tail.x, y: this.ink.line * (n - 1), alpha: 1 }
      }
    }
    return true
  }

  split(ui: UIContext, cuts: number[]): CaptionRun[] {
    const result: CaptionRun[] = []
    let start = 0
    for (const end of cuts) {
      if (end === start) continue
      if (start >= this.visible) break
      const x = GalleryHeadingRun.left(ui, this.controller, start, end)
      if (x < 0) return []
      const y = this.ink.line * this.breaks.filter((n: number) => n <= start).length
      result.push({ value: this.value.slice(start, end), x, y, alpha: 1 })
      start = end
    }
    return result
  }
}

// Measure the endpoint with its actual line budget, including truncation.
@Builder
function detachedTitle(input: CaptionLayout) {
  Text(input.value, { controller: input.controller })
    .fontSize(input.ink.size)
    .fontWeight(input.ink.style === ListMode.WATERFALL_COMPACT ? FontWeight.Medium : FontWeight.Normal)
    .maxLines(input.ink.lines)
    .textOverflow({ overflow: TextOverflow.Ellipsis })
    .lineHeight(input.ink.line)
    .width('100%')
}

export interface TitleRunPairCache {
  startHeight?: number
  endHeight?: number
  start: CaptionRun[]
  end: CaptionRun[]
}

export function measureTitleRuns(ui: UIContext, value: string, a?: FeedInk, b?: FeedInk,
  pairCache?: Map<string, TitleRunPairCache>, cacheKeyPrefix?: string): void {
  if (!a || !b || !a.alpha || !b.alpha || !value || value.includes('\n') ||
    (a.width === b.width && a.size === b.size && a.lines === b.lines && !a.runs)) return
  const pairKey = pairCache && cacheKeyPrefix && !a.runs ?
    cacheKeyPrefix + '|' + a.style + ':' + a.width.toFixed(1) + ':' + a.size + ':' + a.lines +
    '>' + b.style + ':' + b.width.toFixed(1) + ':' + b.size + ':' + b.lines : ''
  if (pairKey && pairCache) {
    const hit = pairCache.get(pairKey)
    if (hit) {
      a.runHeight = hit.startHeight
      b.runHeight = hit.endHeight
      a.runs = hit.start.map((r: CaptionRun): CaptionRun => {
        return { value: r.value, x: r.x, y: r.y, alpha: r.alpha, ellipsis: r.ellipsis }
      })
      b.runs = hit.end.map((r: CaptionRun): CaptionRun => {
        return { value: r.value, x: r.x, y: r.y, alpha: r.alpha, ellipsis: r.ellipsis }
      })
      return
    }
  }
  // A single line at both ends needs no detached paragraph.
  const wraps = (ink: FeedInk): boolean => {
    const measure = ui.getMeasureUtils()
    const weight = ink.style === ListMode.WATERFALL_COMPACT ? 500 : 400
    const full = measure.measureTextSize({ textContent: value, fontSize: ink.size, fontWeight: weight,
      constraintWidth: ink.width })
    const single = measure.measureTextSize({ textContent: value, fontSize: ink.size, fontWeight: weight })
    return Number(full.height) > Number(single.height)
  }
  if (!a.runs && !wraps(a) && !wraps(b)) return
  const left = new BuilderNode<[CaptionLayout]>(ui)
  const right = new BuilderNode<[CaptionLayout]>(ui)
  try {
    const from = new CaptionLayout(value, a)
    const to = new CaptionLayout(value, b)
    if (!to.measure(ui, right)) return
    if (a.runs) {
      let offset = 0
      for (const span of a.runs) {
        if (span.ellipsis) {
          from.mark = span
          continue
        }
        if (offset) from.breaks.push(offset)
        offset += span.value.length
      }
    } else if (!from.measure(ui, left)) return
    if (!from.breaks.length && !to.breaks.length) return
    const cuts = GalleryHeadingRun.cuts(value, from.breaks, to.breaks)
    const start = a.runs ? a.runs.filter((span: CaptionRun): boolean => !span.ellipsis) : from.split(ui, cuts)
    const end = to.split(ui, cuts)
    if (!start.length || !end.length) return
    // Fields visible at one end only use the same ownership as date and
    // uploader. Common text retains one glyph run and both actual origins.
    const absent = (span: CaptionRun): CaptionRun => {
      return { value: span.value, x: span.x, y: span.y, alpha: 0, ellipsis: span.ellipsis }
    }
    if (a.runs && start.some((r: CaptionRun, i: number) => i < end.length && r.value !== end[i].value)) return
    while (start.length < end.length) start.push(absent(end[start.length]))
    while (end.length < start.length) end.push(absent(start[end.length]))
    if (from.mark || to.mark) {
      start.push(from.mark ?? absent(to.mark!))
      end.push(to.mark ?? absent(from.mark!))
    }
    if (start.length === end.length) {
      a.runs = start
      b.runs = end
      if (pairKey && pairCache) {
        pairCache.set(pairKey, {
          startHeight: a.runHeight, endHeight: b.runHeight,
          start: start.map((r: CaptionRun): CaptionRun => {
            return { value: r.value, x: r.x, y: r.y, alpha: r.alpha, ellipsis: r.ellipsis }
          }),
          end: end.map((r: CaptionRun): CaptionRun => {
            return { value: r.value, x: r.x, y: r.y, alpha: r.alpha, ellipsis: r.ellipsis }
          }),
        })
      }
    }
  } catch (_) {
    // An unavailable layout keeps the regular Text path.
  } finally {
    left.dispose()
    right.dispose()
  }
}

// Natural caption measurement uses the destination width while the child is placed
// at the current animated width. The child owns its height constraints: ArkUI can retain the previous
// constraint even after a second measure with an omitted height (r25).
@ComponentV2
struct FeedCaption {
  @Require @Param available: number
  @Param flow: FeedCommonUpdater | undefined = undefined
  @Require @Param target: number
  @Require @Param measurement: string
  @Event measured: (key: string, height: number) => void = () => {}
  @BuilderParam content: () => void
  @Param targetKnown: boolean = false
  @Param room: number = 0
  @Param clearance: number = 0
  private shift: number = 0
  private stats: GalleryListReorderState = connectGalleryListReorder()

  onMeasureSize(_self: GeometryInfo, children: Measurable[], _constraints: ConstraintSizeOptions): SizeResult {
    if (!children[0]) return { width: this.available, height: 0 }
    // This is the drawing width only. Never cache it as a destination.
    const available = this.flow?.renderWidth(this.available) ?? this.available
    // The first waterfall frame can have less room than both tag rows.
    // Never inherit that temporary height when measuring either width.
    // Only the destination's natural height goes into the plane cache.
    // Always leave this same child measured at its actual drawing width.
    const key = this.measurement
    // During motion the target width is constant. Once sampled, only
    // remeasure the drawing width. At rest the single real measure still
    // observes later title/tag changes.
    // A wrapping title can acquire an extra line between column widths.
    // Spend only the gap above the caption, never the image or neighbour.
    const place = (size: SizeResult): SizeResult => {
      this.shift = Math.min(this.clearance, Math.max(0, Number(size.height) - this.room))
      return size
    }
    if (this.stats?.feedTick) this.stats.feedMeasures++
    if (key.length > 0 && (!this.targetKnown || this.target === available)) {
      if (this.stats?.feedTick && this.target !== available) this.stats.feedExtraMeasures++
      const size = children[0].measure({ minWidth: this.target, maxWidth: this.target, minHeight: 0, maxHeight: Infinity })
      const height = Number(size.height)
      Promise.resolve().then((): void => this.measured(key, height))
      if (this.target === available) return place(size)
    }
    return place(children[0].measure({ minWidth: available, maxWidth: available, minHeight: 0, maxHeight: Infinity }))
  }

  onPlaceChildren(_self: GeometryInfo, children: Layoutable[], _constraints: ConstraintSizeOptions): void {
    children[0]?.layout({ x: 0, y: -this.shift })
  }

  build() {
    this.content()
  }
}

@ComponentV2
export struct GalleryFeedCard {
  @Param selectedGalleryId: number = 0
  @Local private layout: LayoutSafeAreaState = connectLayoutSafeArea()
  @Require @Param feed: GalleryFeedLayout;
  @Require @Param scope: string;
  @Local private detailTransition: GalleryDetailTransitionState = connectGalleryDetailTransition()
  @Require @Param cell: FeedCell
  @Event measured: (key: string, height: number) => void = () => {}
  private reorder: GalleryListReorderState = connectGalleryListReorder()

  aboutToAppear(): void {
    if (!this.rigActive) {
      this.cell.rig.applyRest(this.cell.box, this.selected(), this.cardColor())
    }
  }

  @Computed
  get gallery(): NhGallerySummary {
    return this.feed.rows.get(this.cell.id) ?? this.cell.row
  }

  @Computed
  get rigActive(): boolean {
    return this.cell.rigEpoch >= 0 && this.cell.inMotion && this.cell.rig.active
  }

  // flightBox is a plain field, so a @Computed here would cache the ink of the
  // card's first flight forever. Read the current flight on every render.
  get flightInk(): FeedInk {
    const box = this.cell.flightBox ?? this.cell.box
    return box.ink ?? feedInk(box, 0, 0)
  }

  get ink(): FeedInk {
    return this.rigActive ? this.flightInk : (this.cell.box.ink ?? feedInk(this.cell.box, 0, 0))
  }

  private titleColor(): ResourceColor {
    return this.tint($r('sys.color.font_primary'), ThemeTokens.TEXT_ON_BRAND, this.ink.compact ?? 0)
  }

  private titleWeight(): number {
    const compact = Math.max(0, Math.min(1, this.ink.compact ?? 0))
    return Math.round(400 + 100 * compact)
  }

  @Builder
  private MovingTitle(value: string, index: number) {
    Text(value)
      .fontSize(this.rigActive ? this.cell.rig.baseTitleSize : this.ink.size)
      .lineHeight(this.rigActive ?
        (this.cell.rig.baseTitleLine > 0 ? this.cell.rig.baseTitleLine : undefined) : this.ink.line)
      .maxLines(this.rigActive ? (index < 0 ? this.cell.rig.baseTitleLines : 1) :
        (index < 0 ? this.ink.lines : 1))
      .textOverflow({ overflow: index < 0 ? TextOverflow.Ellipsis : TextOverflow.Clip })
      .fontColor(this.titleColor())
      .fontWeight(this.titleWeight())
      .position(this.cell.cardTitle ?
        (index < 0 ?
          { x: this.cell.rig.title.baseX, y: this.cell.rig.title.baseY } :
          { x: this.cell.rig.titleRuns[index].baseX, y: this.cell.rig.titleRuns[index].baseY }) :
        { x: this.ink.x + (this.ink.runs?.[index]?.x ?? 0),
          y: this.ink.y + (this.ink.runs?.[index]?.y ?? 0) })
      .width(this.rigActive ? (index < 0 ? this.cell.rig.baseTitleW : undefined) :
        (index < 0 ? this.ink.width : undefined))
      .attributeModifier(this.cell.cardTitle ?
        (index < 0 ? this.cell.rig.title : this.cell.rig.titleRuns[index]) : undefined)
      .opacity(index < 0 ? this.cell.rig.title.alpha : this.cell.rig.titleRuns[index].alpha)
      .hitTestBehavior(HitTestMode.None)
      .accessibilityLevel('no')
  }

  private keyForWork(): string {
    return `${this.scope}:${this.cell.id}`
  }

  private naturalCaptionMode(): string {
    return this.cell.naturalCaptionMode
  }

  private captionMode(): string {
    return this.naturalCaptionMode() || feedCaptionMode(this.rigActive, this.cell.rig.tagLayoutMode, this.cardMode)
  }

  private showsStaticCaption(): boolean {
    return this.naturalCaptionMode() === ListMode.LIST || feedShowsStaticCaption(this.rigActive, this.cell.rig.tagLayoutMode, this.cardMode, this.simple())
  }

  // The plane publishes a new box on every tick. Static layout branches,
  // source IDs and heading ownership change only at their own boundaries.
  @Computed
  get cardMode(): string {
    return this.rigActive && this.cell.rig.rigMode ? this.cell.rig.rigMode : this.cell.mode
  }

  // flightBox is a plain field, so @Computed would cache stale values across flights.
  get headingMoving(): boolean {
    return feedHeadingMoving(this.rigActive, this.cell.flightBox?.travelling === true,
      this.cell.box.travelling === true, this.cell.holdHeading)
  }

  private row(): boolean {
    return isFeedRow(this.cardMode)
  }

  private simple(): boolean {
    return this.cardMode === ListMode.SIMPLE_LIST
  }

  private wall(): boolean {
    return this.cardMode === ListMode.COVER_WALL
  }

  private rigFieldPos(baseX: number, baseY: number): RigExtraPos {
    return { x: baseX - this.cell.rig.fieldBaseMetaX, y: baseY - this.cell.rig.fieldBaseMetaY }
  }

  // Real nodes for fields absent from the mounted endpoint card (cross-mode
  // one-sided fields) and real split title runs. Native target fields stay in
  // the endpoint component; this layer never duplicates a native field.
  @Builder
  private RigExtras(owner: string) {
    if (this.rigActive && !this.naturalCaptionMode()) {
      if (!this.cell.cardTitle && this.cell.rig.titleRunTexts.length > 0 &&
        this.cell.rig.titleRuns.length >= this.cell.rig.titleRunTexts.length) {
        ForEach(this.cell.rig.titleRunTexts, (text: string, index: number) => {
          Text(text)
            .position(this.rigFieldPos(this.cell.rig.titleRuns[index].baseX,
              this.cell.rig.titleRuns[index].baseY))
            .fontSize(this.cell.rig.baseTitleSize)
            .fontColor($r('sys.color.font_primary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Clip })
            .attributeModifier(this.cell.rig.titleRuns[index])
        }, (_text: string, index: number): string => String(index))
      }
    }
  }

  private selected(): boolean {
    return this.selectedGalleryId === this.gallery.id
  }

  private grid(): boolean {
    return this.cardMode === ListMode.COVER_GRID
  }

  private source(): string {
    return GalleryDetailTransitionCoordinator.sourceId(this.scope, this.cardMode, this.cell.id)
  }

  private hidden(): boolean {
    return this.detailTransition.hidesSource(this.source(), this.layout.rootNavigationSplit)
  }

  private ratio(): number {
    return this.cell.box.coverWidth / this.cell.box.coverHeight
  }

  // R74 menu 317–320: the caption has already moved right, but its
  // former lower slot is still reserved for layout and reversal. Paint
  // the two real children, never the unoccupied corner below the cover.
  private sideCaption(): boolean {
    return this.cardMode === ListMode.LIST && this.cell.box.height > this.cell.box.coverHeight
  }

  // R76 menu 6: switching back to a lower caption leaves the old side
  // column in the interpolated bounds. It is not part of the cover.
  private splitSurface(): boolean {
    return this.headingMoving || this.sideCaption() || (!this.row() && !isFeedOverlay(this.cardMode) &&
      this.cell.box.width > this.cell.box.coverWidth)
  }

  private captionGap(): number {
    return this.splitSurface() && !this.row() ?
      Math.max(0, this.cell.box.textY - this.cell.box.coverHeight - this.cell.box.insetY) : 0
  }

  private cardColor(): ResourceColor {
    return this.selected() ? $r('app.color.navigation_item_selected') :
      this.simple() ? Color.Transparent : $r('app.color.surface_container')
  }

  // Keep the taller reversal reserve on the host, not on the painted
  // surface. Otherwise the lower two original corners snap in at rest.
  private paintedHeight(): number {
    if (this.headingMoving && this.ink.list > 0 && this.ink.surfaceHeight !== undefined) {
      return Math.max(this.cell.box.coverHeight, this.ink.metaY + this.ink.surfaceHeight)
    }
    return this.cell.box.height
  }

  private radius(): number {
    if (this.headingMoving && this.ink.list > 0) {
      return ThemeTokens.RADIUS_MD * this.ink.list + ThemeTokens.RADIUS_CARD * this.ink.regular +
        (this.ink.tile - this.ink.regular) * ThemeTokens.GALLERY_GRID_CARD_RADIUS
    }
    if (this.simple()) return 0
    if (this.row()) return ThemeTokens.RADIUS_MD
    return this.grid() || this.wall() ? ThemeTokens.GALLERY_GRID_CARD_RADIUS : ThemeTokens.RADIUS_CARD
  }

  // At rest the card clips the left pair in a list and the top pair in
  // waterfall. Those edges separate in flight (R119 1132). Carry exactly
  // those corners on the cover itself, including its fill and badges. The
  // original inner thumbnail still rounds its own bottom edge separately.
  private movingCoverEdge(): boolean {
    return this.headingMoving && this.ink.regular > 0 && (this.ink.list > 0 || this.ink.simple > 0)
  }

  private coverCorners(): BorderRadiuses | number {
    if (!this.movingCoverEdge()) {
      return this.grid() ? ThemeTokens.THUMB_RADIUS : 0
    }
    // R121 849–850: the simple row has only the rounded thumbnail, no
    // square card fill. Carry its corners and clear backing on reversal too.
    const simple = ThemeTokens.THUMB_RADIUS * this.ink.simple
    const left = ThemeTokens.RADIUS_MD * this.ink.list
    const top = ThemeTokens.RADIUS_CARD * this.ink.regular
    return { topLeft: left + top + simple, topRight: top + simple, bottomLeft: left + simple, bottomRight: simple }
  }

  private coverFill(): ResourceColor {
    if (!this.splitSurface()) return Color.Transparent
    if (this.movingCoverEdge() && this.ink.simple > 0 && !this.selected()) {
      return this.tint(Color.Transparent, this.cardColor(), 1 - this.ink.simple)
    }
    return this.cardColor()
  }

  // Single persistent cover subtree across rest and motion so GalleryFeedThumbnail /
  // EhImageKnifeImage never unmount or re-trigger loading spinners.
  @Builder
  private Cover() {
    // The current cover rect is the only visible boundary: a real native
    // clip(true)+borderRadius host moves with the live width/height, while the
    // legacy max frame stays inside it only as a coordinate canvas for the
    // measured image/background/overlay/badge poses.
    Stack({ alignContent: Alignment.TopStart }) {
      Stack({ alignContent: Alignment.TopEnd }) {
        Stack({ alignContent: Alignment.TopStart }) {
          GalleryFeedThumbnail({
            url: this.gallery.thumbnailUrl,
            retainCoverBitmap: true,
            feedSlot: true,
            feedRigActive: this.rigActive,
            feedClipId: this.keyForWork() + ':clip',
            feedBgUpdater: this.cell.rig.coverBg,
            feedKeepLetterbox: this.rigActive ? this.cell.rig.keepLetterbox :
              (feedModeUsesLetterbox(this.cell.box.mode) && feedBoxIsContain(this.cell.box)),
            feedImageUpdater: this.cell.rig.image,
            feedCachedImageUpdater: this.cell.rig.cachedImage,
            feedOverlayUpdater: this.cell.rig.coverOverlay,
            feedBaseImageWidth: this.rigActive ? this.cell.rig.baseImgW : 0,
            feedBaseImageHeight: this.rigActive ? this.cell.rig.baseImgH : 0,
            feedCanvasWidth: this.cell.rig.cover.renderCanvasWidth(this.cell.box.coverWidth),
            feedCanvasHeight: this.cell.rig.cover.renderCanvasHeight(this.cell.box.coverHeight),
            coverRatio: this.ratio(),
            sourceWidth: this.gallery.thumbnailWidth,
            sourceHeight: this.gallery.thumbnailHeight,
            feedBox: this.cell.box,
            containFit: feedModeUsesLetterbox(this.cell.box.mode) ? feedBoxIsContain(this.cell.box) : true,
            letterboxBackground: feedModeUsesLetterbox(this.cell.box.mode),
            radius: 0,
            surfaceId: GalleryDetailTransitionCoordinator.sourceCoverId(this.scope, this.cardMode, this.cell.id),
          })
            .brightness(isFeedOverlay(this.cardMode) && this.selected() ? 0.86 : 1)
        }
        .width(this.cell.rig.cover.renderBoundaryWidth(this.cell.box.coverWidth))
        .height(this.cell.rig.cover.renderBoundaryHeight(this.cell.box.coverHeight))
        .position({ x: 0, y: 0 })
        .clip(true)
        .borderRadius(this.cell.rig.thumbClip.renderBorderRadius())
        .attributeModifier(this.cell.rig.thumbClip)
        if (this.rigActive ? this.cell.rig.hasCompactOverlay : this.cardMode === ListMode.WATERFALL_COMPACT) {
          Stack({ alignContent: Alignment.BottomStart }) {
            GalleryWaterfallCompactCard({ gallery: this.gallery, captionOnly: true,
              titleMoving: this.cell.cardTitle, transitionCoverId: this.source() + '-cover',
              reorderKey: this.keyForWork(),
              hideCompactTags: feedHidesCompactTags(this.rigActive, this.headingMoving, this.cell.rig.tagLayoutMode),
              rigFields: this.rigActive && this.cell.rig.tagLayoutMode.length === 0 ? this.cell.rig : undefined })
          }
          .width(this.cell.rig.compactOverlay.renderWidth(this.cell.box.coverWidth))
          .height(this.cell.rig.compactOverlay.renderHeight(this.cell.box.coverHeight))
          .translate({ x: this.cell.rig.compactOverlay.renderX(), y: this.cell.rig.compactOverlay.renderY() })
          .scale({
            x: this.cell.rig.compactOverlay.renderScaleX(),
            y: this.cell.rig.compactOverlay.renderScaleY(),
            centerX: this.cell.rig.compactOverlay.renderScaleCenterX(),
            centerY: this.cell.rig.compactOverlay.renderScaleCenterY(),
          })
          .opacity(this.cell.rig.compactOverlay.renderAlpha())
          .attributeModifier(this.cell.rig.compactOverlay)
          .hitTestBehavior(HitTestMode.Transparent)
        }
        if (!this.row()) {
          if (this.grid() || this.wall()) {
            Stack({ alignContent: Alignment.TopStart }) {
              GalleryLanguageCornerBadge({ languageCode: this.gallery.languageCode(),
                textCenterXRatio: LANGUAGE_BADGE_COMPACT_TEXT_CENTER_X_RATIO,
                textCenterYRatio: LANGUAGE_BADGE_COMPACT_TEXT_CENTER_Y_RATIO })
            }
            .translate({ x: this.cell.rig.badge.renderX(), y: this.cell.rig.badge.renderY() })
            .opacity(this.cell.rig.badge.renderAlpha())
            .attributeModifier(this.cell.rig.badge)
            .hitTestBehavior(HitTestMode.None)
          } else {
            Stack({ alignContent: Alignment.TopStart }) {
              GalleryLanguageCornerBadge({ languageCode: this.gallery.languageCode() })
            }
            .translate({ x: this.cell.rig.badge.renderX(), y: this.cell.rig.badge.renderY() })
            .opacity(this.cell.rig.badge.renderAlpha())
            .attributeModifier(this.cell.rig.badge)
            .hitTestBehavior(HitTestMode.None)
          }
          if (!isFeedOverlay(this.cardMode) && this.gallery.pageCount > 0) {
            Text(""+ this.gallery.pageCount + "P")
              .fontSize(ThemeTokens.FONT_SIZE_TINY)
              .fontColor(ThemeTokens.TEXT_ON_BRAND)
              .backgroundColor(ThemeTokens.OVERLAY_SCRIM)
              .padding({ left: 7, right: 7, top: 3, bottom: 3 })
              .borderRadius(ThemeTokens.RADIUS_ROUND)
              .margin(ThemeTokens.SPACE_XS)
              .alignSelf(ItemAlign.End)
              .attributeModifier(this.cell.rig.coverCount)
              .hitTestBehavior(HitTestMode.None)
          }
        }
      }
      .width(this.cell.rig.cover.renderCanvasWidth(this.cell.box.coverWidth))
      .height(this.cell.rig.cover.renderCanvasHeight(this.cell.box.coverHeight))
      .position({ x: 0, y: 0 })
    }
    .position(this.rigActive ? { x: this.cell.rig.cover.baseX, y: this.cell.rig.cover.baseY } :
      { x: this.cell.box.insetX, y: this.cell.box.insetY })
    .translate({ x: this.cell.rig.cover.renderX(), y: this.cell.rig.cover.renderY() })
    .width(this.cell.rig.cover.renderBoundaryWidth(this.cell.box.coverWidth))
    .height(this.cell.rig.cover.renderBoundaryHeight(this.cell.box.coverHeight))
    .backgroundColor(this.cell.rig.cover.renderBackground(Color.Transparent))
    .clip(true)
    .borderRadius(this.cell.rig.cover.renderBorderRadius())
    .opacity(this.cell.rig.cover.renderAlpha())
    .id(this.grid() ? this.source() : this.keyForWork() + ':cover')
    .visibility(this.grid() && this.hidden() ? Visibility.Hidden : Visibility.Visible)
    .attributeModifier(this.cell.rig.cover)
  }

  private tint(from: ResourceColor, to: ResourceColor, amount: number): ResourceColor {
    if (amount <= 0) return from
    if (amount >= 1) return to
    try {
      const b = ColorMetrics.resourceColor(to)
      if (from === Color.Transparent) return ColorMetrics.rgba(b.red, b.green, b.blue, amount * b.alpha / 255).color
      const a = ColorMetrics.resourceColor(from)
      const mix = (start: number, end: number): number => Math.round(start + (end - start) * amount)
      return ColorMetrics.rgba(mix(a.red, b.red), mix(a.green, b.green), mix(a.blue, b.blue),
        mix(a.alpha, b.alpha) / 255).color
    } catch (_) {
      // Let ArkUI resolve the original resource during a theme reload.
      return from
    }
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      if ((this.rigActive && (!this.simple() || this.cell.rig.isListFlight)) ||
        (!this.rigActive && !this.simple() && !isFeedOverlay(this.cardMode))) {
        // The single caption backing for rest and flight. Its reserved layout size
        // (baseMetaW/baseMetaH) is clipped every frame to the card's actual
        // metaWidth/height, opacity and four corners by `captionSurface`.
        Column()
          .width(this.rigActive ? this.cell.rig.baseMetaW : this.ink.metaWidth)
          .height(this.rigActive ? this.cell.rig.baseMetaH :
            Math.max(0.1, this.cell.box.height - (this.ink.metaY - (!this.row() ? Math.max(0, this.cell.box.textY - this.cell.box.coverHeight - this.cell.box.insetY) : 0)), this.row() ? this.cell.box.coverHeight : 0))
          .backgroundColor(this.rigActive ? this.cell.rig.cardBgResource : this.cardColor())
        .position(this.rigActive ? { x: this.cell.rig.captionSurface.baseX, y: this.cell.rig.captionSurface.baseY } :
          { x: this.ink.metaX, y: this.ink.metaY - (!this.row() ? Math.max(0, this.cell.box.textY - this.cell.box.coverHeight - this.cell.box.insetY) : 0) })
        .translate({ x: this.cell.rig.captionSurface.renderX(), y: this.cell.rig.captionSurface.renderY() })
        .clipShape(this.cell.rig.captionSurface.renderShape())
        .opacity(this.cell.rig.captionSurface.renderAlpha())
        .borderRadius(0)
        .clip(false)
        .attributeModifier(this.cell.rig.captionSurface)
          .hitTestBehavior(HitTestMode.None)
      }
      this.Cover()
      // A caption child cannot cross the cover's clip or escape its fading
      // overlay. Only the shared title travels as a sibling of this real cover.
      if (this.cell.cardTitle) {
        if (this.cell.cardTitleRuns.length > 0) {
          ForEach(this.cell.cardTitleRuns, (text: string, index: number) => {
            this.MovingTitle(text, index)
          }, (text: string, index: number): string => index + ':' + text)
        } else {
          this.MovingTitle(this.gallery.displayTitle(), -1)
        }
      }
      if (this.simple() || this.naturalCaptionMode() === ListMode.SIMPLE_LIST) {
        Stack({ alignContent: Alignment.TopStart }) {
          GalleryListItem({ gallery: this.gallery, captionOnly: true, titleMoving: this.cell.cardTitle, transitionCoverId: this.source() + '-cover', reorderKey: this.keyForWork(),
            rigFields: this.rigActive && !this.naturalCaptionMode() ? this.cell.rig : undefined })
          this.RigExtras(ListMode.SIMPLE_LIST)
        }
          .width(Math.max(0, this.naturalCaptionMode() ? this.cell.captionWidth :
            this.rigActive ? this.cell.rig.baseMetaW : this.ink.metaWidth))
          .backgroundColor(Color.Transparent)
          .position(this.rigActive || this.cell.captionExit ? { x: this.cell.captionHost.baseX, y: this.cell.captionHost.baseY } :
            { x: this.ink.metaX, y: this.ink.metaY })
          .translate({ x: this.cell.captionHost.renderX(), y: this.cell.captionHost.renderY() })
          .opacity(this.cell.captionHost.renderAlpha())
          .attributeModifier(this.cell.captionHost)
          .hitTestBehavior(this.cell.captionExit ? HitTestMode.BLOCK_DESCENDANTS : HitTestMode.Default)
          .accessibilityLevel(this.cell.captionExit ? 'no-hide-descendants' : 'auto')
      } else if (this.showsStaticCaption()) {
        // The real caption component stays mounted through flight and landing.
        // Same-layout waterfall tags stay in the native Scroll at the live
        // width. Cross-mode tags retain their endpoint motion modifiers.
        Stack({ alignContent: Alignment.TopStart }) {
          Stack({ alignContent: Alignment.TopStart }) {
            FeedCaption({ available: this.rigActive || this.cell.captionExit ? this.cell.captionWidth : this.ink.metaWidth,
              flow: this.rigActive && this.cell.rig.flowingTags ? this.cell.captionClip : undefined,
              target: this.cell.measureWidth,
              targetKnown: this.rigActive ? true : this.cell.targetKnown,
              room: !this.rigActive && this.cell.inMotion && !this.row() && !this.grid() ? this.cell.box.height - this.cell.box.textY : 0,
              clearance: !this.rigActive && this.cell.inMotion && !this.row() && !this.grid() ? ThemeTokens.SPACE_SM : 0,
              measurement: feedCaptionMeasurementKey(this.rigActive, this.cell.measureKey, this.captionMode()),
              measured: this.measured }) {
              Row() {
                if (this.captionMode() === ListMode.LIST) {
                  GalleryMediumCard({ gallery: this.gallery, captionOnly: true, titleMoving: this.cell.cardTitle, transitionCoverId: this.source() + '-cover',
                    listContentWidth: this.cell.targetWidth, reorderKey: this.keyForWork(),
                    rigFields: this.rigActive && !this.naturalCaptionMode() ? this.cell.rig : undefined })
                } else if (this.captionMode() === ListMode.COVER_GRID) {
                  GalleryGridCard({ gallery: this.gallery, captionOnly: true, titleMoving: this.cell.cardTitle, transitionCoverId: this.source() + '-cover', reorderKey: this.keyForWork(),
                    rigFields: this.rigActive && !this.naturalCaptionMode() ? this.cell.rig : undefined })
                } else if (this.captionMode() !== ListMode.SIMPLE_LIST) {
                  GalleryWaterfallCard({ gallery: this.gallery, captionOnly: true, titleMoving: this.cell.cardTitle, transitionCoverId: this.source() + '-cover', reorderKey: this.keyForWork(),
                    rigFields: this.rigActive && !this.naturalCaptionMode() ? this.cell.rig : undefined })
                }
              }
              .width('100%')
              .alignItems(VerticalAlign.Top)
              .id(this.keyForWork() + ':caption')
            }
            this.RigExtras(this.captionMode())
          }
          .width(this.naturalCaptionMode() ? this.cell.captionWidth :
            this.rigActive ? this.cell.captionClip.renderWidth(this.cell.rig.baseMetaW) : this.ink.metaWidth)
          .constraintSize({ minHeight: this.rigActive ? this.cell.rig.baseMetaH : 0 })
          .clipShape(this.cell.captionClip.renderShapeOrOpen())
          .attributeModifier(this.cell.captionClip)
        }
        .padding({ top: 0 })
        .width(this.naturalCaptionMode() ? this.cell.captionWidth :
            this.rigActive ? this.cell.rig.baseMetaW : this.ink.metaWidth)
        .constraintSize({ minHeight: !this.rigActive && this.sideCaption() ? this.cell.box.coverHeight : 0 })
        .backgroundColor(Color.Transparent)
        // Only the backing captionSurface paints the card bottom and top gap;
        // staticCaption always anchors at the real content origin (metaX, metaY).
        .position(this.rigActive || this.cell.captionExit ? { x: this.cell.captionHost.baseX, y: this.cell.captionHost.baseY } :
          { x: this.ink.metaX, y: this.ink.metaY })
        .translate({ x: this.cell.captionHost.renderX(), y: this.cell.captionHost.renderY() })
        .opacity(this.cell.captionHost.renderAlpha())
        .attributeModifier(this.cell.captionHost)
        .hitTestBehavior(this.cell.captionExit ? HitTestMode.BLOCK_DESCENDANTS : HitTestMode.Default)
        .accessibilityLevel(this.cell.captionExit ? 'no-hide-descendants' : 'auto')
      }
      if (this.rigActive || this.simple()) {
        Column()
          .width(this.rigActive ? this.cell.rig.hostW : this.cell.box.width)
          .height(ThemeTokens.SIMPLE_DIVIDER)
          .backgroundColor(ThemeTokens.DIVIDER)
          .position({ x: 0, y: 0 })
          .attributeModifier(this.cell.rig.divider)
          .hitTestBehavior(HitTestMode.None)
      }
    }
    .width(this.rigActive ? this.cell.rig.hostW : this.cell.box.width)
    .height(this.rigActive ? this.cell.rig.hostH : this.paintedHeight())
    .backgroundColor(Color.Transparent)
    .border({ width: 0 })
    .id(this.grid() ? this.keyForWork() + ':body' : this.source())
    .borderRadius(0)
    .clip(false)
    .visibility(!this.grid() && this.hidden() ? Visibility.Hidden : Visibility.Visible)
  }
}

@Builder
function detachedListCaption(input: CaptionInput) {
  Row() {
    GalleryMediumCard({ gallery: input.gallery, captionOnly: true, reorderKey: input.key, listContentWidth: input.width })
  }
  .width('100%')
  .alignItems(VerticalAlign.Top)
}

// The generated @ReusableV2 call needs a ViewV2 receiver. A Row or an
// @Builder branch still dispatches it on the detached BuilderNode (R60).
@ComponentV2
struct WaterfallCaptionHost {
  @Require @Param input: CaptionInput

  build() {
    GalleryWaterfallCard({ gallery: this.input.gallery, captionOnly: true, reorderKey: this.input.key })
  }
}

@Builder
function detachedWaterfallCaption(input: CaptionInput) {
  Row() {
    WaterfallCaptionHost({ input: input })
  }
  .width('100%')
  .alignItems(VerticalAlign.Top)
}
