#!/usr/bin/env node
import assert from 'node:assert/strict'
import { compile, hostFixture, load, transitionState, ui } from './test_reader_host_actions.mjs'
import fs from 'node:fs'
import path from 'node:path'
import { fileURLToPath } from 'node:url'

const root = path.dirname(path.dirname(fileURLToPath(import.meta.url)))
const read = (relative) => fs.readFileSync(path.join(root, relative), 'utf8')
let failures = 0

function ok(name, condition) {
  if (!condition) {
    console.error(`[FAIL] ${name}`)
    failures += 1
  }
}

const settings = read('shared/src/main/ets/settings/GalleryDetailTransitionSettings.ets')
const settingsPage = read('feature/settings/src/main/ets/pages/SettingsPage.ets')
ok('detail mode and Reader thumbnail switch are independent durable settings',
  /DETAIL_MODE_KEY: string = 'gallery_detail_transition_mode'/.test(settings) &&
    /READER_THUMBNAIL_ENABLED_KEY: string = 'reader_thumbnail_transition_enabled'/.test(settings) &&
    /setMode\(context/.test(settings) && /setReaderThumbnailEnabled\([\s\S]*?context/.test(settings) &&
    /GalleryDetailTransitionMenu/.test(settingsPage) && /readerThumbnailEnabled/.test(settingsPage))

const collection = read('shared/src/main/ets/components/GalleryCollectionBody.ets')
const cardFiles = [
  'shared/src/main/ets/components/GalleryWaterfallCard.ets',
  'shared/src/main/ets/components/GalleryWaterfallCompactCard.ets',
  'shared/src/main/ets/components/GalleryCoverWallCard.ets',
  'shared/src/main/ets/components/GalleryMediumCard.ets',
  'shared/src/main/ets/components/GalleryListItem.ets',
]
const gridCard = read('shared/src/main/ets/components/GalleryGridCard.ets')
const galleryThumbnail = read('shared/src/main/ets/components/GalleryThumbnail.ets')
const galleryTransitionSourceSlot = read(
  'shared/src/main/ets/components/GalleryDetailTransitionSourceSlot.ets',
)
ok('all six browse presentations expose the real cover node to the transition',
  cardFiles.every((file) => {
    const source = read(file)
    return /@Param transitionCoverId: string = ''/.test(source) &&
      /surfaceId: this\.transitionCoverId/.test(source)
  }) &&
    /@Param transitionCoverId: string = ''/.test(gridCard) &&
    /surfaceId: this\.transitionCoverId/.test(gridCard) &&
    /@Param surfaceId: string = ''/.test(galleryThumbnail) &&
    /\.id\(this\.surfaceId\)/.test(galleryThumbnail) &&
    /GalleryDetailTransitionCoordinator\.open/.test(collection) &&
   (collection.match(/GalleryDetailTransitionSourceSlot\(\{/g) ?? []).length === 3 &&
   /sourceComponentId: this\.galleryDetailSourceId\(gallery\)/.test(collection) &&
   /(hidesSource\(this\.sourceComponentId|this\.transitionState\.sourceComponentId === this\.sourceComponentId)/.test(
     galleryTransitionSourceSlot,
   ))

const history = read('feature/user/src/main/ets/pages/HistoryPage.ets')
ok('history uses the same card and cover ownership contract',
  /GalleryDetailTransitionCoordinator\.open/.test(history) &&
    /transitionCoverId: this\.galleryDetailSourceCoverId\(item\)/.test(history) &&
    /\.id\(this\.galleryDetailSourceId\(item\)\)/.test(history))

const detailSections = read('feature/gallery/src/main/ets/components/GalleryDetailContentSections.ets')
const relatedCarousel = detailSections.slice(
  detailSections.indexOf('export struct GalleryRelatedCarousel'),
  detailSections.indexOf('export struct GalleryCommentPreviewCarousel'),
)
ok('related galleries use the shared thumbnail and nested transition ownership contract',
  /GalleryThumbnail\(\{[\s\S]*?surfaceId: this\.relatedSourceCoverId\(gallery\)/.test(detailSections) &&
    /GalleryDetailTransitionCoordinator\.open\(/.test(detailSections) &&
    /\.id\(this\.relatedSourceId\(gallery\)\)/.test(detailSections) &&
    /left: -HORIZONTAL_RAIL_EDGE_INSET/.test(relatedCarousel) &&
    !/\.translate\(\{ x: -HORIZONTAL_RAIL_EDGE_INSET \}\)/.test(relatedCarousel) &&
    /retainedTransitions: Map<string, GalleryDetailTransitionContext>/.test(
      read('shared/src/main/ets/navigation/GalleryDetailTransitionCoordinator.ets')) &&
    /activateRouteTransition\(fromTransitionToken\)/.test(read('entry/src/main/ets/pages/Index.ets')) &&
    /transitionToken: string = ''/.test(read('entry/src/main/ets/pages/Index.ets')))

const galleryState = read('shared/src/main/ets/state/GalleryDetailTransitionState.ets')
const galleryCoordinator = read('shared/src/main/ets/navigation/GalleryDetailTransitionCoordinator.ets')
const index = read('entry/src/main/ets/pages/Index.ets')

ok('stacked Gallery destinations retain route-local scroll and chrome ownership',
  /class GalleryRouteParams \{[\s\S]*?scroller: Scroller = new Scroller\(\)[\s\S]*?chrome: GalleryChromeState = new GalleryChromeState\(\)/.test(index) &&
    /scroller: this\.galleryParams\(param\)\.scroller/.test(index) &&
    /\.bindToScrollable\(\[this\.galleryParams\(param\)\.scroller\]\)/.test(index) &&
    !/private galleryScroller: Scroller = new Scroller\(\)/.test(index))
ok('seamless transition owns geometry and spatially-timed card/detail crossfade',
  /customNavContentTransition/.test(index) &&
    /GALLERY_DETAIL_OPEN_CARD_EXIT_END_PROGRESS: number = 0\.55/.test(index) &&
    /GALLERY_DETAIL_CLOSE_CARD_ENTRY_START_PROGRESS: number = 0\.55/.test(index) &&
    /crossfadeToDetail/.test(index) && /crossfadeToCard/.test(index))
ok('cover-expand transition keeps a rounded expanding card and separate cover flight',
  /GalleryDetailSourceCardRemainder/.test(index) &&
    /coverFlightVisible/.test(index) && /fallbackCoverVisible/.test(index) &&
    /\.borderRadius\(this\.galleryDetailTransition\.radius\)/.test(index) &&
    /prepareCoverPop/.test(index) && /syncDetailCoverTarget/.test(galleryCoordinator) &&
    /coverMaskVisible/.test(galleryState))
ok('cover-expand pop snapshots detail before native navigation unmount and masks its cover',
  /getSync\('nextn-root-navigation'/.test(index) &&
    /GalleryDetailSnapshotRemainder/.test(index) &&
    /detailSnapshotVisible/.test(galleryState) &&
    /detailSnapshot\.release/.test(galleryState))

const detail = read('feature/gallery/src/main/ets/pages/GalleryDetailPage.ets')
const thumbnailPage = read('feature/gallery/src/main/ets/pages/GalleryThumbnailsPage.ets')
const thumbnailGrid = read('feature/gallery/src/main/ets/components/GalleryThumbnailGridContent.ets')
const virtualThumbnail = read('feature/gallery/src/main/ets/components/GalleryVirtualPageThumbnail.ets')
const compactThumbnail = read('feature/gallery/src/main/ets/components/GalleryCompactPreviewTile.ets')
ok('NH all-thumbnails tiles use the independent decoded thumbnail aspect without stretching',
  !virtualThumbnail.includes('this.page.width') &&
    !virtualThumbnail.includes('this.page.height') &&
    /decodedThumbnailWidth/.test(virtualThumbnail) &&
    /decodedThumbnailHeight/.test(virtualThumbnail) &&
    /onImageInfo: \(width: number, height: number\)/.test(virtualThumbnail) &&
    /objectFit: ImageFit\.Contain/.test(virtualThumbnail))
ok('detail compact preview, detail grid, and all-thumbnails page share Reader transition scopes',
  /ReaderThumbnailTransitionCoordinator\.open/.test(detail) &&
    /transitionScope: this\.readerTransitionScope/.test(detail) &&
    /ReaderThumbnailTransitionCoordinator\.open/.test(thumbnailPage) &&
    /transitionScope: this\.transitionScope/.test(thumbnailPage) &&
    /ReaderThumbnailTransitionCoordinator\.sourceId/.test(thumbnailGrid) &&
    /sourceHidden\(this\.transitionSourceId\)/.test(virtualThumbnail) &&
    /sourceHidden\(this\.transitionSourceId\)/.test(compactThumbnail))

const readerState = read('shared/src/main/ets/state/ReaderThumbnailTransitionState.ets')
const readerCoordinator = read('shared/src/main/ets/navigation/ReaderThumbnailTransitionCoordinator.ets')
const reader = read('feature/reader/src/main/ets/pages/ReaderPage.ets')
const sharedReaderLab = read('feature/reader/src/main/ets/lab/NextNReaderLabPage.ets')
ok('Reader opening captures unclipped pixels and lets the flight proxy animate the corner radius',
  /sourceSnapshotId\(sourceComponentId: string\)/.test(readerCoordinator) &&
    /captureSourceImage\(\s*uiContext,\s*snapshotComponentId/.test(readerCoordinator) &&
    /sourceSnapshotId\(this\.transitionSourceId\)/.test(virtualThumbnail) &&
    /sourceSnapshotId\(this\.transitionSourceId\)/.test(compactThumbnail) &&
    /this\.proxyRadius = this\.openTargetRadius/.test(readerState) &&
    /this\.proxyRadius = this\.sourceRadius/.test(readerState))
ok('Reader can reverse an opening flight and closes only the image proxy',
  /reverseOpening\(/.test(readerCoordinator) && /openingCanReverse\(\)/.test(readerState) &&
    /ReaderCloseTransitionProxy/.test(reader) && /backdropOpacity/.test(reader) &&
    /closingProxyVisible/.test(reader) && /\.backgroundColor\(Color\.Transparent\)/.test(reader))
ok('Reader close reveals the retained Gallery surface below a root-owned image proxy',
  /rootProxyVisible\(\)/.test(readerState) &&
    /this\.overlayOpacity = 0/.test(readerState) &&
    /this\.state\.rootProxyVisible\(\)/.test(index) &&
    /this\.state\.readerSnapshot/.test(index) &&
    /this\.state\.closeTargetSnapshot/.test(index))
ok('Reader full-image decode does not block its background or navigation surface with a transition-only loader',
  !/ReaderOpeningLoadingOverlay/.test(reader) &&
    /readerOpeningProxyVisible/.test(reader) &&
    /ReaderTapOverlay/.test(reader) &&
    /notifyReaderImageReady/.test(reader))
ok('Reader fades the decoded image over an opaque opening thumbnail before releasing the proxy',
  /@Trace openingReaderImageOpacity: number = 1/.test(readerState) &&
    /this\.openingReaderImageOpacity = 0/.test(readerState) &&
    /startOpeningHandoff\(\): void[\s\S]*?this\.openingReaderImageOpacity = 1/.test(readerState) &&
    /readerImageOpacity\(page: number\): number/.test(readerState) &&
    /readerThumbnailTransition\.readerImageOpacity\(this\.pageIndex \+ 1\)/.test(reader) &&
    /private static startOpeningHandoff\([\s\S]*?animateTo\([\s\S]*?transition\.startOpeningHandoff\(\)/.test(
      readerCoordinator,
    ) &&
    (readerCoordinator.match(
      /ReaderThumbnailTransitionCoordinator\.startOpeningHandoff\(uiContext, transition\)/g,
    ) ?? []).length === 2)
// The flight hides the whole pager, including decode feedback. After arrival the shared
// entry keeps only the original hidden, so feedback can continue over the preview.
const { ReaderThumbnailTransitionState, ReaderThumbnailTransitionPhase: Phase } = transitionState(readerState)
const state = new ReaderThumbnailTransitionState()
const pages = [1, 2].map(number => ({ number, width: 900, height: 450, copy() { return { ...this } } }))
state.armReturn('grid', 'grid-page-0', '42', 0, pages[0], 1200, 2000)
const { ReaderEntryTransition, ReaderEntryTarget, ReaderEntryRect } = compile(ui('ReaderEntryTransition'))
const { ReaderRootEntryHandoff } = compile(ui('ReaderRootEntryHandoff'))
const { ReaderDisplayPart } = load('ReaderDisplayMap')
const { ReaderUnitKey } = load('ReaderContent')
const unit = new ReaderUnitKey('nh', '42', '42')
const part = new ReaderDisplayPart(unit, 'first', 0)
const entry = new ReaderEntryTransition(1, part)
const target = new ReaderEntryTarget(part)
const revision = { navigationRevision: 1, selectionId: 1, topologyRevision: 1 }
const asset = { requestId: 3, assetRequestId: 3, kind: 'original', phase: 'displayed', retainedUri: '' }
const selected = { slotId: 7, part, asset }
entry.update({ ...revision, phase: 'ready', frames: [selected] })
Object.assign(target, revision, { slotId: 7, requestId: 3, assetRequestId: 3,
  geometryReady: true, contentRect: new ReaderEntryRect(0, 0, 900, 450) })
entry.publishTarget(target)
let arrive, reveal, finish, notified
const lab = hostFixture(sharedReaderLab, ['openingContentOpacity', 'syncRootOwnedEntryTarget', 'hostRouteActive'],
  ['contentOpacity', 'entryTransition'])
Object.assign(lab, {
  request: { pageIndex: 0 }, readerThumbnailTransition: state, entryTransition: entry,
  rootOwnedEntryTarget: true, embedded: true, externalRouteActive: true, labVisibility: { foreground: true },
  rootEntryHandoff: new ReaderRootEntryHandoff(),
  rootEntryHandoffHost: () => ({
    authorizeDeparture: () => true, setOpeningTarget: () => true,
    startOpening(callback) { arrive = callback },
    revealOriginal(commit, done) { reveal = commit; finish = done },
    notifyReaderImageReady(page) { notified = page },
  }),
})
function selectedOpacity() {
  const { contentOpacity, entryTransition } = lab.inputs()
  return contentOpacity * (entryTransition?.opacity(part) ?? 1)
}
state.phase = Phase.OPENING
lab.syncRootOwnedEntryTarget()
assert.equal(lab.inputs().contentOpacity, 0, 'live pager during flight')
state.phase = Phase.OPEN_PROXY_HANDOFF
assert.equal(lab.inputs().contentOpacity, 0, 'live pager before arrival')
arrive()
state.phase = Phase.WAITING_READER_CONTENT
lab.syncRootOwnedEntryTarget()
assert.equal(reveal, undefined)
assert.equal(selectedOpacity(), 0, 'awaiting decode')
target.decodedReady = true
entry.publishTarget(target)
lab.syncRootOwnedEntryTarget()
assert.equal(selectedOpacity(), 0, 'awaiting reveal commit')
assert.equal(lab.inputs().entryTransition.hidesOriginal(selected), true)
reveal()
assert.equal(selectedOpacity(), 1)
assert.equal(lab.inputs().entryTransition.hidesOriginal(selected), false)
assert.equal(notified, undefined)
finish()
assert.equal(notified, 1)

// Stub only ArkUI measurements, frames and capture. Give the entry, current thumbnail,
// legacy surface and root different rectangles so the wrong owner cannot pass.
const frames = [], captures = []
const safeArea = { topAvoidHeight: 0 }
const rect = (x, y, width, height) => ({ windowOffset: { x, y }, size: { width, height } })
const current = rect(220, 330, 120, 60)
const rectangles = {
  'nextn-root-navigation': rect(130, 80, 1200, 2000),
  'legacy-reader-surface': rect(20, 40, 1100, 1800),
  'grid-page-0': rect(15, 25, 120, 60),
  'grid-page-1': current, 'grid-page-1-content': current,
  'live-second': rect(420, 300, 900, 1000),
  'legacy-route-7-page-1': rect(420, 300, 900, 1000),
}
const context = {
  px2vp: px => px,
  getComponentUtils: () => ({ getRectangleById: id => rectangles[id] }),
  getComponentSnapshot: () => ({ getSync(id, options) { captures.push(id); return { id, ...options } } }),
  postFrameCallback(callback) { frames.push(callback) },
}
const { ReaderThumbnailTransitionCoordinator } = compile(readerCoordinator, {
  '@kit.ArkUI': { FrameCallback: class {}, curves: { cubicBezierCurve() {} } },
  '../diagnostics/DiagnosticLogger': { DiagnosticLogger: { info() {} } },
  '../state/LayoutSafeAreaState': { connectLayoutSafeArea: () => safeArea },
  '../state/MotionSettings': {}, '../state/GalleryDetailTransitionSettingsState': {},
  '../state/ReaderThumbnailTransitionState': { connectReaderThumbnailTransition: () => state },
  '../theme/ThemeTokens': { ThemeTokens: { THUMB_RADIUS: 6 } }, '../utils/ScreenCorners': {},
})
const shell = hostFixture(index, ['prepareReaderDestinationClose', 'finishSharedReaderDestinationClose'], [],
  { ReaderThumbnailTransitionCoordinator, readerSourceStatusBarVisible: () => true })
let restored
Object.assign(shell, {
  readerThumbnailTransition: state, getUIContext: () => context,
  readerPresentationPending: true, readerPresentationFullscreen: false, readerPresentationChromeVisible: false,
  clearRecordedReaderPresentation() { this.readerPresentationPending = false },
  restoreAppStatusBar: () => new Promise(resolve => { restored = resolve }),
})
async function prepare(closeContext = null) {
  const result = {}
  restored = undefined
  shell.prepareReaderDestinationClose(42, closeContext, pages[1]).then(value => { result.ready = value })
  assert.equal(frames.length, 0, 'layout must wait for status bar restoration')
  restored()
  await new Promise(resolve => setImmediate(resolve))
  return result
}
const close = { unit, part: { sourceIndex: 1 }, captureComponentId: 'live-second', contentAspectRatio: 2 }
assert.equal((await prepare()).ready, true, 'opening can reverse without layout wait')
state.phase = Phase.OPEN
state.reportSourceVisibility('grid-page-0', true)
assert.equal((await prepare(close)).ready, false, 'only the entry thumbnail is visible')
assert.equal(state.currentIndex, 1)
async function frame() {
  assert.equal(frames.length, 1, 'expected another layout frame')
  frames.shift().onIdle(0)
  await new Promise(resolve => setImmediate(resolve))
}
state.reportSourceVisibility('grid-page-1', true)
state.phase = Phase.PREPARING_CLOSE
assert.equal((await prepare(close)).ready, false, 'a second close cannot start')
state.phase = Phase.OPEN
const moving = await prepare(close)
current.windowOffset.y = 310
await frame()
current.windowOffset.y = 330
await frame()
assert.equal(moving.ready, undefined, 'changed geometry restarts the wait')
await frame()
assert.equal(moving.ready, true, 'non-fullscreen needs no inset')

shell.readerPresentationPending = true
shell.readerPresentationFullscreen = true
const result = await prepare(close)
await frame()
await frame()
assert.equal(result.ready, undefined, 'no restored inset yet')
safeArea.topAvoidHeight = 36
await frame()
assert.equal(result.ready, undefined, 'only one stable frame')
await frame()
assert.equal(result.ready, true, 'unchanged retained target must settle')
shell.finishSharedReaderDestinationClose({ galleryId: 42 }, close, pages[1], result.ready)
assert.deepEqual(captures, ['live-second', 'grid-page-1-content'])
assert.deepEqual({ ...state.readerSnapshot.region }, { left: 0, top: 275, right: 900, bottom: 725 })
assert.deepEqual([state.proxyX, state.proxyY, state.proxyWidth, state.proxyHeight], [290, 495, 900, 450])
assert.deepEqual([state.closeTargetX, state.closeTargetY], [90, 250])
assert.equal(state.sourceComponentId, 'grid-page-1')

// If the captured rectangle becomes unusable, never collapse the proxy to zero.
for (const [width, height] of [[0, 450], [900, 0]]) {
  const fallback = new ReaderThumbnailTransitionState()
  fallback.prepareClose('grid-page-1', 1, pages[1], 1200, 2000, 90, 250, 120, 60, 6,
    state.readerSnapshot, 2, 290, 495, width, height, state.closeTargetSnapshot)
  assert.deepEqual([fallback.proxyWidth, fallback.proxyHeight], [1200, 600])
}

// Legacy publishes its own visible index and captures the route-scoped page on return.
const legacy = hostFixture(reader, ['onReaderSourceIndexChanged', 'startReaderCloseTransition',
  'currentTransitionPage', 'readerPageSnapshotId'], [], { ReaderThumbnailTransitionCoordinator })
Object.assign(legacy, {
  readerThumbnailTransition: state, getUIContext: () => context, galleryId: 42, detail: { pages },
  readerSnapshotScope: 'legacy', readerRouteEpoch: 7, visiblePageIndex: 0, zoomedPageIndex: -1,
  readerNavigationIndex: index => index, isDoublePageActive: () => false, isReaderImageLoaded: () => true,
  clearReaderTemporaryEnhancementOverride() {}, scrollThumbnailStripTo() {}, scheduleReaderPreload() {},
  scheduleReaderTranslationAuto() {}, awaitAutoReadForVisiblePage() {},
})
state.armReturn('grid', 'grid-page-0', '42', 0, pages[0], 1100, 1800)
state.rootCloseProxy = false
legacy.onReaderSourceIndexChanged(1)
legacy.startReaderCloseTransition()
assert.deepEqual(captures.slice(2), ['legacy-route-7-page-1', 'grid-page-1-content'])
assert.deepEqual([state.proxyX, state.proxyY], [400, 535])

ok('Shared Reader bridges host transition coordinator on open and closes from observed reader-kit frame',
  /ReaderThumbnailTransitionCoordinator\.open\(/.test(index) &&
    /sourceScope\(\): string/.test(read('shared/src/main/ets/navigation/ReaderTrialEntryRelay.ets')) &&
    /finishSharedReaderDestinationClose/.test(index) &&
    /context\.captureComponentId/.test(index) &&
    /context\.contentAspectRatio/.test(index) &&
    /readerThumbnailTransition\.updateCurrent/.test(index))

const loadReaderBlock = reader.slice(reader.indexOf('private async loadReader()'), reader.indexOf('private visiblePageText'))
const closeBlock = reader.slice(reader.indexOf('private requestReaderClose()'), reader.indexOf('private isCurrentRequest'))
ok('initial progress is never published at click, route request, or close',
  !/HistoryRepository\.saveProgress/.test(loadReaderBlock) &&
    !/persistProgress/.test(closeBlock) &&
    /publishInitialProgressIfSettled/.test(reader) &&
    /presentationSettledFor/.test(reader))

if (failures === 0) {
  console.log('OK gallery and Reader transition contract passed')
  process.exit(0)
}
console.error(`[FAIL] gallery and Reader transition contract: ${failures} failure(s)`)
process.exit(1)
