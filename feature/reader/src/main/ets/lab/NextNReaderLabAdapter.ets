import { image } from '@kit.ImageKit'
import { NextNReaderImageFile } from './NextNReaderImageSaveDownload'
import { ReaderProcessingCancellation } from '@reader-kit/core'
import { ReaderCropRule, ReaderCropPreview, readerCropMatchesPageShape } from './ReaderManualCrop'
import { common } from '@kit.AbilityKit'
import { uniformTypeDescriptor as utd } from '@kit.ArkData'
import { fileIo, fileUri } from '@kit.CoreFileKit'
import { systemShare } from '@kit.ShareKit'
import { ReaderSystemSharePresentation, ReaderFileInformation } from '@reader-kit/ui'
import {
  NhApiClient, NhGalleryDetail, NhGalleryPage, ReaderImageCacheLease, ReaderImageCacheService, ReaderPageCropService,
} from 'shared'
import {
  ReaderCatalog, ReaderAssetProvider, ReaderPreloadHost, ReaderUnitKey, ReaderUnit, ReaderPage,
  ReaderCancellation, ReaderAsset, ReaderAssetKind, ReaderImageShareHost, ReaderAutoReadSourceHost,
  ReaderImageShareTarget, ReaderImageSharePresentation,
  ReaderImageInformation, ReaderImageCropBounds, ReaderImageCropSource,
  ReaderAssetFailure, ReaderAssetFailureClassifier,
} from '@reader-kit/core'
import { NextNReaderFailure } from './NextNReaderFailure'
import { NextNReaderProgressDetailProvider } from './NextNReaderProgressPersistence'
import { NextNNetworkReaderDataSource, NextNReaderDataSource } from './NextNReaderDataSource'
import { DiagnosticLogger } from 'shared'

const LOCAL_FIXTURE_WORK: string = '__rkit_local_fixture__'
const LOCAL_FIXTURE_PAGE_COUNT: number = 3
const LOCAL_FIXTURE_WIDTH: number = 1024
const LOCAL_FIXTURE_HEIGHT: number = 1536

function readerShareImageUtd(extension: string): string {
  const normalized: string = extension.trim().toLowerCase()
  if (normalized === 'jpg' || normalized === 'jpeg') return utd.UniformDataType.JPEG
  if (normalized === 'png') return utd.UniformDataType.PNG
  if (normalized === 'gif') return utd.UniformDataType.GIF
  if (normalized === 'bmp') return utd.UniformDataType.BMP
  return utd.UniformDataType.IMAGE
}

function readerShareAvailableFilePath(uri: string): string {
  if (!uri.startsWith('file://')) return ''
  const path = uri.substring('file://'.length)
  if (path.length === 0) return ''
  try {
    return fileIo.statSync(path).size > 0 ? path : ''
  } catch (_error) {
    return ''
  }
}

function readerShareImageUtdForPath(path: string): string {
  const extension = path.lastIndexOf('.')
  return extension >= 0 ? readerShareImageUtd(path.substring(extension + 1)) : utd.UniformDataType.IMAGE
}

class NextNReaderCropSource implements ReaderImageCropSource {
  private static sequence: number = 0
  private path: string
  private identity: string
  private manual: () => ReaderCropRule | undefined
  private automatic: () => boolean
  private strength: () => string
  constructor(path: string, strength: () => string, manual: () => ReaderCropRule | undefined,
    automatic: () => boolean) {
    this.manual = manual
    this.automatic = automatic
    this.path = path
    this.identity = `reader-lab-asset:${++NextNReaderCropSource.sequence}`
    this.strength = strength
  }
  async read(): Promise<ReaderImageCropBounds> {
    const rule = this.manual()
    if (rule) {
      if (!rule.bounds.applied()) return new ReaderImageCropBounds()
      let source: image.ImageSource | undefined = undefined
      try {
        source = image.createImageSource(this.path)
        const size = (await source.getImageInfo()).size
        return readerCropMatchesPageShape(rule.pageRatio, size.width / size.height)
          ? rule.bounds.copy() : new ReaderImageCropBounds()
      } catch (_) {
        return new ReaderImageCropBounds()
      } finally {
        await source?.release().catch((): void => {})
      }
    }
    if (!this.automatic()) return new ReaderImageCropBounds()
    const strength: string = this.strength()
    const bounds = await ReaderPageCropService.detect(this.path, this.identity, strength)
    // The applied insets are the observable result of the host strength, so the
    // trial compares real bounds instead of trusting the requested value.
    DiagnosticLogger.info('reader-crop', 'shared_detect',
      `identity=${this.identity} strength=${strength} bounds=${bounds.left},${bounds.top},${bounds.right},${bounds.bottom}`)
    return new ReaderImageCropBounds(bounds.left, bounds.top, bounds.right, bounds.bottom)
  }
}

export class NextNReaderLabAdapter implements ReaderCatalog, ReaderAssetProvider, ReaderPreloadHost, ReaderImageShareHost,
  ReaderAutoReadSourceHost, ReaderAssetFailureClassifier, NextNReaderProgressDetailProvider {
  cancellationMode: 'consumer-only' | 'transport' = 'consumer-only'
  informationSupported: boolean = true

  classify(error: Error): ReaderAssetFailure {
    return NextNReaderFailure.from(error)
  }
  private context: common.UIAbilityContext
  private details: Map<string, NhGalleryDetail> = new Map()
  private source: NextNReaderDataSource
  private cropStrength: () => string

  constructor(context: common.UIAbilityContext, source?: NextNReaderDataSource,
    cropStrength: () => string = (): string => '') {
    this.context = context
    this.source = source ?? new NextNNetworkReaderDataSource()
    this.cropStrength = cropStrength
  }

  /** Current unit metadata for the optional host progress adapter only. */
  progressDetail(work: string): NhGalleryDetail | null {
    return this.details.get(work) ?? null
  }

  // Retry a missing bookmark tile from the same local source only. Never
  // schedule a network fetch, a variant or a new archive extraction here.
  bookmarkFile(unit: ReaderUnitKey, index: number, pageKey: string): string {
    const detail = this.details.get(unit.unit)
    const page = detail?.pages[index]
    if (!this.source.downloaded || !detail || !page || pageKey !== detail.id + ':' + page.number) return ''
    return this.source.archiveBookmarkUri?.(index) ?? this.source.localPageUri(detail, index)
  }

  transitionPage(work: string, sourceIndex: number): NhGalleryPage | null {
    return this.details.get(work)?.pages[sourceIndex]?.copy() ?? null
  }

  async open(key: ReaderUnitKey, cancellation: ReaderCancellation): Promise<ReaderUnit> {
    cancellation.check()
    if (key.scope === 'nh' && key.unit === key.work && key.work === LOCAL_FIXTURE_WORK) {
      console.info('[NextNReaderLabFixture] open')
      return new ReaderUnit(key, 'Reader local fixture', LOCAL_FIXTURE_PAGE_COUNT)
    }
    const id = Number(key.work)
    if (key.scope !== 'nh' || key.unit !== key.work || !Number.isSafeInteger(id) || id <= 0) {
      throw new Error('invalid_nh_unit')
    }
    const detail = await this.source.openDetail(id, cancellation)
    cancellation.check()
    if (detail.id !== id || detail.pages.length === 0) throw new Error('invalid_nh_detail')
    this.details.set(key.unit, detail)
    this.onLocalGallery(this.source.downloaded === true)
    return new ReaderUnit(key, detail.title, detail.pages.length)
  }

  async page(unit: ReaderUnit, index: number, cancellation: ReaderCancellation): Promise<ReaderPage> {
    cancellation.check()
    if (unit.key.work === LOCAL_FIXTURE_WORK) {
      console.info(`[NextNReaderLabFixture] page source=${index}`)
      if (index < 0 || index >= LOCAL_FIXTURE_PAGE_COUNT) throw new Error('missing_reader_fixture_page')
      const fixture = new ReaderPage(unit.key, `fixture:${index}`, index)
      fixture.width = LOCAL_FIXTURE_WIDTH
      fixture.height = LOCAL_FIXTURE_HEIGHT
      fixture.thumbnail.width = LOCAL_FIXTURE_WIDTH
      fixture.thumbnail.height = LOCAL_FIXTURE_HEIGHT
      return fixture
    }
    const detail = this.details.get(unit.key.unit)
    const source = detail?.pages[index]
    if (source === undefined || detail === undefined) throw new Error('missing_nh_page')
    const page = new ReaderPage(unit.key, `${detail.id}:${source.number}`, index)
    page.width = source.width
    page.height = source.height
    page.thumbnail.width = source.thumbnailWidth
    page.thumbnail.height = source.thumbnailHeight
    return page
  }

  adjacent(_unit: ReaderUnit, _direction: 'next' | 'previous'): ReaderUnitKey | null { return null }

  onLocalGallery: (downloaded: boolean) => void = () => {}
  remotePreloadAllowed: () => boolean = () => true
  manualCropRule: (page: ReaderPage) => ReaderCropRule | undefined = () => undefined
  automaticCropEnabled: () => boolean = () => true

  cropSource(page: ReaderPage, path: string): ReaderImageCropSource {
    return new NextNReaderCropSource(path, this.cropStrength,
      (): ReaderCropRule | undefined => this.manualCropRule(page), this.automaticCropEnabled)
  }

  async cropPreview(unit: ReaderUnit, index: number, cancellation: ReaderCancellation): Promise<ReaderCropPreview> {
    const page = await this.page(unit, index, cancellation)
    const asset = await this.load(page, 'original', cancellation, false)
    const local = new NextNReaderImageFile()
    try {
      cancellation.check()
      const path = await local.prepare(asset.uri, this.context.cacheDir)
      cancellation.check()
      const file = await fileIo.open(path, fileIo.OpenMode.READ_ONLY)
      try {
        const source = image.createImageSource(file.fd)
        try {
          const size = (await source.getImageInfo()).size
          cancellation.check()
          if (size.width <= 0 || size.height <= 0) throw new Error('reader_crop_missing_size')
          return new ReaderCropPreview(fileUri.getUriFromPath(path), page.key, size.width, size.height, (): void => {
            local.release()
            asset.release()
          })
        } finally { await source.release() }
      } finally { await fileIo.close(file) }
    } catch (error) {
      local.release()
      asset.release()
      throw error as Error
    }
  }

  async preload(page: ReaderPage, cancellation: ReaderCancellation): Promise<void> {
    cancellation.check()
    if (page.unit.work === LOCAL_FIXTURE_WORK) {
      console.info(`[NextNReaderPreload] source=${page.sourceIndex} result=fixture-skip`)
      return
    }
    const detail = this.details.get(page.unit.unit)
    const source = detail?.pages[page.sourceIndex]
    if (detail === undefined || source === undefined) throw new Error('missing_nh_preload_asset')
    if (this.source.localPageUri(detail, page.sourceIndex).length > 0 || this.source.downloaded) {
      console.info(`[NextNReaderPreload] source=${page.sourceIndex} result=local-skip`)
      return
    }
    if (!this.remotePreloadAllowed()) return
    const url = NhApiClient.imageUrl(detail.mediaId, page.sourceIndex, source.extension)
    const cacheKey = ReaderImageCacheService.cacheKey(detail.id, detail.mediaId, source.number, source.extension)
    await ReaderImageCacheService.load(this.context, url, cacheKey, false)
    cancellation.check()
    console.info(`[NextNReaderPreload] source=${page.sourceIndex} result=ready`)
  }

  /** A retained source file for processing; this does not create a native image owner. */
  async preloadAsset(page: ReaderPage, cancellation: ReaderCancellation): Promise<ReaderAsset> {
    const asset = await this.load(page, 'original', cancellation, false)
    if (cancellation.isCancelled()) { asset.release(); cancellation.check() }
    return asset
  }

  /** Resolve one automatic-reading target without changing thumbnail availability. */
  async prepareAutoReadSource(page: ReaderPage, cancellation: ReaderCancellation): Promise<ReaderPage> {
    cancellation.check()
    if (page.unit.work === LOCAL_FIXTURE_WORK) {
      const resolved = page.copy()
      resolved.bodySourceReady = true
      return resolved
    }
    const detail = this.details.get(page.unit.unit)
    const source = detail?.pages[page.sourceIndex]
    if (detail === undefined || source === undefined) throw new Error('missing_nh_auto_read_source')
    if (this.source.localPageUri(detail, page.sourceIndex).length > 0) {
      const resolved = page.copy()
      resolved.bodySourceReady = true
      return resolved
    }
    const url = NhApiClient.imageUrl(detail.mediaId, page.sourceIndex, source.extension)
    const cacheKey = ReaderImageCacheService.cacheKey(detail.id, detail.mediaId, source.number, source.extension)
    await ReaderImageCacheService.load(this.context, url, cacheKey, false)
    cancellation.check()
    console.info(`[NextNReaderAutoReadSource] source=${page.sourceIndex} result=ready`)
    const resolved = page.copy()
    resolved.bodySourceReady = true
    return resolved
  }

  async prepare(target: ReaderImageShareTarget, cancellation: ReaderCancellation): Promise<ReaderImageSharePresentation> {
    cancellation.check()
    const detail = this.details.get(target.unit.key.unit)
    const source = detail?.pages[target.sourceIndex]
    if (detail === undefined || source === undefined) throw new Error('missing_nh_share_page')
    const title = `${target.unit.title} ${target.sourceIndex + 1}`
    let record: systemShare.SharedRecord
    if (target.variant === 'translated') {
      const translatedPath = readerShareAvailableFilePath(target.uri)
      if (translatedPath.length === 0) throw new Error('missing_nh_translated_share_file')
      cancellation.check()
      console.info('[NextNReaderShare] source=translated')
      record = { utd: readerShareImageUtdForPath(translatedPath), label: 'IMAGE', title, description: title,
        uri: fileUri.getUriFromPath(translatedPath) }
    } else {
      const archived = await this.source.archivePage?.(target.sourceIndex)
      cancellation.check()
      const downloadedUri: string = archived || this.source.localPageUri(detail, target.sourceIndex)
      if (downloadedUri.length > 0) {
        cancellation.check()
        const downloadedPath: string = downloadedUri.startsWith('file://')
          ? downloadedUri.substring('file://'.length)
          : downloadedUri
        console.info('[NextNReaderShare] source=download')
        record = { utd: readerShareImageUtd(source.extension), label: 'IMAGE', title, description: title,
          uri: fileUri.getUriFromPath(downloadedPath) }
      } else {
        const url = NhApiClient.imageUrl(detail.mediaId, target.sourceIndex, source.extension)
        const key = ReaderImageCacheService.cacheKey(detail.id, detail.mediaId, source.number, source.extension)
        const result = await ReaderImageCacheService.load(this.context, url, key, false)
        cancellation.check()
        if (result.localPath.length > 0 && result.bytes > 0) {
          console.info('[NextNReaderShare] source=cache')
          record = { utd: readerShareImageUtd(source.extension), label: 'IMAGE', title, description: title,
            uri: fileUri.getUriFromPath(result.localPath) }
        } else {
          console.info('[NextNReaderShare] source=hyperlink')
          record = { utd: utd.UniformDataType.HYPERLINK, title, content: url }
        }
      }
    }
    return new ReaderSystemSharePresentation(this.context, new systemShare.SharedData(record), {
      selectionMode: systemShare.SelectionMode.SINGLE, previewMode: systemShare.SharePreviewMode.DEFAULT,
    })
  }

  async load(page: ReaderPage, kind: ReaderAssetKind, cancellation: ReaderCancellation, forceReload: boolean): Promise<ReaderAsset> {
    cancellation.check()
    if (page.unit.work === LOCAL_FIXTURE_WORK) {
      console.info(`[NextNReaderLabFixture] load source=${page.sourceIndex} kind=${kind}`)
      return this.loadFixture(page, cancellation)
    }
    const detail = this.details.get(page.unit.unit)
    const source = detail?.pages[page.sourceIndex]
    if (detail === undefined || source === undefined) throw new Error('missing_nh_asset')
    const archived = await this.source.archivePage?.(page.sourceIndex)
    cancellation.check()
    const localUri: string = archived || this.source.localPageUri(detail, page.sourceIndex)
    if (localUri.length > 0) {
      const localPath: string = localUri.startsWith('file://') ? localUri.substring('file://'.length) : localUri
      const facts = new ReaderImageInformation()
      facts.variant = 'source'
      const asset = new ReaderAsset(localUri, () => {}, new ReaderFileInformation(localPath, facts))
      if (localPath.length > 0) asset.crop = this.cropSource(page, localPath)
      return asset
    }
    // A queued processing request can be promoted before it reaches the network.
    // Local archives and user-visible demand always pass.
    if (cancellation instanceof ReaderProcessingCancellation && cancellation.priority === 'prefetch' &&
      !this.remotePreloadAllowed()) {
      cancellation.cancel()
      cancellation.check()
    }
    if (kind === 'thumbnail') return new ReaderAsset(source.thumbnailUrl)
    const url = NhApiClient.imageUrl(detail.mediaId, page.sourceIndex, source.extension)
    const cacheKey = ReaderImageCacheService.cacheKey(detail.id, detail.mediaId, source.number, source.extension)
    const result = await ReaderImageCacheService.load(this.context, url, cacheKey, forceReload)
    // Core releases a late result; the cache file remains owned by the existing service.
    const facts = new ReaderImageInformation()
    facts.bytes = result.bytes
    facts.variant = 'source'
    const lease: ReaderImageCacheLease = ReaderImageCacheService.retain(result)
    const asset = new ReaderAsset(result.displayUri,
      (): void => { ReaderImageCacheService.release(this.context, lease) },
      new ReaderFileInformation(result.localPath, facts),
      (): void => { ReaderImageCacheService.markPresented(lease) })
    if (result.localPath.length > 0) asset.crop = this.cropSource(page, result.localPath)
    return asset
  }

  private async loadFixture(page: ReaderPage, cancellation: ReaderCancellation): Promise<ReaderAsset> {
    const rawFile = page.sourceIndex % 2 === 0 ? 'comic_translation_live_eval_page_01.jpg' :
      'comic_translation_live_eval_page_02.jpg'
    let bytes: Uint8Array
    try {
      bytes = await this.context.resourceManager.getRawFileContent(rawFile)
    } catch (error) {
      console.error(`[NextNReaderLabFixture] rawfile_failed source=${page.sourceIndex} error=${String(error)}`)
      throw error as Error
    }
    cancellation.check()
    const path = `${this.context.cacheDir}/rkit-local-fixture-${page.sourceIndex}.jpg`
    let file: fileIo.File | null = null
    try {
      file = fileIo.openSync(path, fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC)
      const written = fileIo.writeSync(file.fd, bytes.buffer, { length: bytes.byteLength })
      if (written !== bytes.byteLength) throw new Error('reader_fixture_write_incomplete')
    } finally {
      if (file !== null) fileIo.closeSync(file)
    }
    cancellation.check()
    console.info(`[NextNReaderLabFixture] ready source=${page.sourceIndex} bytes=${bytes.byteLength}`)
    const facts = new ReaderImageInformation()
    facts.bytes = bytes.byteLength
    facts.width = LOCAL_FIXTURE_WIDTH
    facts.height = LOCAL_FIXTURE_HEIGHT
    facts.variant = 'source'
    return new ReaderAsset(`file://${path}`, () => {}, new ReaderFileInformation(path, facts))
  }
}
