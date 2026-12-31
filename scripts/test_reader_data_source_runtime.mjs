import assert from 'node:assert/strict'
import fs from 'node:fs'
import path from 'node:path'
import { compile, hostFixture, load } from './test_reader_host_actions.mjs'
import { fileURLToPath } from 'node:url'

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..')

class Cancellation {
  cancelled = false
  cancel() { this.cancelled = true }
  check() { if (this.cancelled) throw new Error('reader_request_cancelled') }
}

function detail(id, marker) {
  return {
    id,
    marker,
    pages: [{ extension: 'jpg' }, { extension: 'png' }],
    copy() { return detail(this.id, this.marker) },
  }
}

let downloaded = null
let remote = null
const calls = []
const shared = {
  DownloadQueueService: {
    async localReaderDetail(context, galleryId) {
      calls.push(`download:${context.name}:${galleryId}`)
      return downloaded
    },
    localPageUri(context, galleryId, pageIndex, extension) {
      calls.push(`local:${context.name}:${galleryId}:${pageIndex}:${extension}`)
      return `file:///download/${galleryId}/${pageIndex}.${extension}`
    },
  },
  NhApiClient: {
    async detail(galleryId) {
      calls.push(`network:${galleryId}`)
      return remote
    },
  },
  NhGalleryDetail: class {},
  NhGalleryPage: class {},
}

const dataSource = compile(fs.readFileSync(path.join(root,
  'feature/reader/src/main/ets/lab/NextNReaderDataSource.ets'), 'utf8'), {
  '@kit.AbilityKit': {}, '@reader-kit/core': { ReaderCancellation: Cancellation }, shared,
})
const { NextNProductionReaderDataSource: Production, NextNNetworkReaderDataSource: Network } = dataSource
const context = { name: 'ctx' }

downloaded = detail(42, 'download')
remote = detail(42, 'network')
calls.length = 0
let source = new Production(context, detail(42, 'seed'))
assert.equal((await source.openDetail(42, new Cancellation())).marker, 'download')
assert.deepEqual(calls, ['download:ctx:42'])

downloaded = null
calls.length = 0
source = new Production(context, detail(42, 'seed'))
assert.equal((await source.openDetail(42, new Cancellation())).marker, 'seed')
assert.deepEqual(calls, ['download:ctx:42'])
// The route seed is one-shot; a second open must not retain it.
assert.equal((await source.openDetail(42, new Cancellation())).marker, 'network')
assert.deepEqual(calls, ['download:ctx:42', 'download:ctx:42', 'network:42'])

calls.length = 0
source = new Production(context, detail(7, 'wrong-seed'))
assert.equal((await source.openDetail(42, new Cancellation())).marker, 'network')
assert.deepEqual(calls, ['download:ctx:42', 'network:42'])

calls.length = 0
assert.equal(source.localPageUri(detail(42, 'page'), 1), 'file:///download/42/1.png')
assert.equal(source.localPageUri(detail(42, 'page'), -1), '')
assert.equal(source.localPageUri(detail(42, 'page'), 2), '')
assert.deepEqual(calls, ['local:ctx:42:1:png'])

calls.length = 0
const network = new Network()
assert.equal((await network.openDetail(42, new Cancellation())).marker, 'network')
assert.equal(network.localPageUri(detail(42, 'page'), 0), '')
assert.deepEqual(calls, ['network:42'])

downloaded = detail(42, 'download')
const cancelled = new Cancellation()
shared.DownloadQueueService.localReaderDetail = async () => {
  cancelled.cancel()
  return downloaded
}
await assert.rejects(() => new Production(context, null).openDetail(42, cancelled), /reader_request_cancelled/)

const adapterSource = fs.readFileSync(
  path.join(root, 'feature/reader/src/main/ets/lab/NextNReaderLabAdapter.ets'),
  'utf8',
)
assert.ok(adapterSource.indexOf('this.source.localPageUri(detail, page.sourceIndex)') <
  adapterSource.indexOf("if (kind === 'thumbnail')"), 'verified downloads must precede remote thumbnails')
const shareSource = adapterSource.slice(adapterSource.indexOf('async prepare(target:'),
  adapterSource.indexOf('async load(page:', adapterSource.indexOf('async prepare(target:')))
assert.ok(shareSource.indexOf('this.source.localPageUri(detail, target.sourceIndex)') <
  shareSource.indexOf('ReaderImageCacheService.cacheKey(detail.id, detail.mediaId, source.number, source.extension)'),
  'verified downloads must precede network/cache share preparation')
assert.match(adapterSource, /\[NextNReaderShare\] source=download/)
assert.match(adapterSource, /function readerShareImageUtd\(extension: string\): string/)
assert.match(adapterSource, /utd: readerShareImageUtd\(source\.extension\), label: 'IMAGE'/)
assert.match(adapterSource, /this\.source\.openDetail\(id, cancellation\)/)
assert.match(adapterSource, /new ReaderFileInformation\(result\.localPath, facts\)/)
assert.match(adapterSource, /ReaderImageCacheService\.retain\(result\)/)
assert.match(adapterSource, /ReaderImageCacheService\.release\(this\.context, lease\)/)
assert.match(adapterSource, /ReaderImageCacheService\.markPresented\(lease\)/)
assert.match(adapterSource, /implements ReaderCatalog, ReaderAssetProvider, ReaderPreloadHost/)
assert.match(adapterSource,
  /async preload\(page: ReaderPage, cancellation: ReaderCancellation\): Promise<void>[\s\S]*?this\.source\.localPageUri\(detail, page\.sourceIndex\)[\s\S]*?ReaderImageCacheService\.load\(this\.context, url, cacheKey, false\)/)
const pageSource = fs.readFileSync(
  path.join(root, 'feature/reader/src/main/ets/lab/NextNReaderLabPage.ets'),
  'utf8',
)
// Exercise the production catalog and adapter through the session created by the host.
// Keep image decoding out of the fixture so only preloading can request the second local URI.
const core = load('ReaderSession')
const { ReaderPagedSession } = load('ReaderPagedSession')
const adapter = compile(adapterSource, {
  '@kit.ImageKit': {}, './ReaderManualCrop': {}, './NextNReaderImageSaveDownload': {},
  '@kit.ArkData': {}, '@kit.CoreFileKit': {}, '@kit.ShareKit': {}, '@reader-kit/ui': {},
  '@reader-kit/core': core, shared, './NextNReaderFailure': {}, './NextNReaderDataSource': dataSource,
})
class Stub {}
const host = hostFixture(pageSource, ['aboutToAppear', 'ownsTrialWindow', 'preloadAllowed', 'readerPreloadDepth'], ['preloadDepth'], {
  readerRemotePreloadAllowed: wifiOnly => !wifiOnly,
  ...adapter, ...dataSource, ...core, ReaderPagedSession,
  connectReaderOverlayNavigation: () => ({ consumeDetailSeed: () => null }),
  connectNextNReaderLabContextProbe: () => ({ deliver() {} }),
  connectNextNReaderTranslationProbe: () => ({ bindAction() {} }),
  ReaderKeepScreenOn: Stub, ReaderMediaActions: Stub, ReaderSystemImageSaveHost: Stub,
  NextNReaderProgressPersistence: Stub, NextNReaderImageShareHost: Stub, NextNReaderSuperResolutionProvider: Stub,
  NextNReaderTranslationProvider: class {
    async load(page) { return new core.ReaderAsset('file:///image/' + page.key) }
  },
}, 'ReaderSurface', ['NextNBookmarkSession'])
Object.assign(host, {
  gazePageTurn: { onStateChange() {} },
  request: { productionSources: true, work: '42', readingChrome: true }, labRequest: null, entryTransition: null,
  getUIContext: () => ({ getHostContext: () => ({ ...context, applicationInfo: { debug: false } }) }),
  readerDisplay: { load() {} }, readerPresentation: { preloadPages: 0 }, rootEntryHandoff: { reset() {} },
  notifyEntrySettled() {}, restoreComicVisualRouteIdentity() {}, progressWrites: { open: () => 1 },
  initializeSession(_context, session) { this.session = session },
})
shared.DownloadQueueService.localReaderDetail = async () => downloaded
calls.length = 0
host.aboutToAppear()
const { session } = host
assert.ok(session instanceof ReaderPagedSession)
assert.equal(host.inputs().preloadDepth, 0)
host.readerPresentation.preloadPages = 10
host.readerPresentation.preloadWifiOnly = true
host.wifi = false
host.localGallery = false
assert.equal(host.inputs().preloadDepth, 0)
host.wifi = true
assert.equal(host.inputs().preloadDepth, 10)
host.wifi = false
host.readerPresentation.preloadWifiOnly = false
host.readerPresentation.preloadPages = 1
session.setNeighborPreload(false)
session.setPreloadDepth(host.inputs().preloadDepth)
await session.open(host.unitKey)
await new Promise(resolve => setImmediate(resolve))
assert.equal(session.snapshot().unit.pageCount, 2)
assert.equal(host.adapter.progressDetail('42'), downloaded)
assert.deepEqual(calls, ['local:ctx:42:1:png'])
host.readerPresentation.preloadWifiOnly = true
assert.equal(host.inputs().preloadDepth, 1, 'completed downloads stay available after Wi-Fi loss')
session.close()

console.log('PASS production Reader data source, local-page precedence and shared preload wiring')
