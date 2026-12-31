import { ReaderArchiveSource, ReaderZipArchive } from 'shared'
import { common } from '@kit.AbilityKit'
import { ReaderCancellation } from '@reader-kit/core'
import { DownloadQueueService, NhApiClient, NhGalleryDetail, NhGalleryPage } from 'shared'

/**
 * NextN-owned page-material boundary.
 *
 * The shared Reader consumes only ReaderCatalog/ReaderAssetProvider. Selection
 * between a completed download, a route-scoped Detail seed and the NH network
 * remains a host concern behind this interface.
 */
export interface NextNReaderDataSource {
  downloaded?: boolean
  openDetail(galleryId: number, cancellation: ReaderCancellation): Promise<NhGalleryDetail>
  localPageUri(detail: NhGalleryDetail, pageIndex: number): string
  archivePage?(pageIndex: number): Promise<string>
  archiveBookmarkUri?(pageIndex: number): string | undefined
}

/** Debug/Lab behavior: no production route seed and no download ownership. */
export class NextNNetworkReaderDataSource implements NextNReaderDataSource {
  async openDetail(galleryId: number, cancellation: ReaderCancellation): Promise<NhGalleryDetail> {
    cancellation.check()
    const detail: NhGalleryDetail = await NhApiClient.detail(galleryId)
    cancellation.check()
    return detail
  }

  localPageUri(_detail: NhGalleryDetail, _pageIndex: number): string { return '' }
}

/**
 * Production selection order matches the legacy Reader without moving any NH
 * storage or network concern into reader-kit.
 */
export class NextNProductionReaderDataSource implements NextNReaderDataSource {
  downloaded: boolean = false
  private context: common.UIAbilityContext
  private detailSeed: NhGalleryDetail | null

  private archive: ReaderArchiveSource | null
  private pending: Map<number, Promise<string>> = new Map<number, Promise<string>>()
  private materialized: Map<number, string> = new Map<number, string>()

  constructor(context: common.UIAbilityContext, detailSeed: NhGalleryDetail | null,
    archive: ReaderArchiveSource | null = null) {
    this.archive = archive
    this.context = context
    this.detailSeed = detailSeed === null ? null : detailSeed.copy()
  }

  async openDetail(galleryId: number, cancellation: ReaderCancellation): Promise<NhGalleryDetail> {
    cancellation.check()
    const downloaded: NhGalleryDetail | null = await DownloadQueueService.localReaderDetail(this.context, galleryId)
    cancellation.check()
    this.downloaded = false
    if (downloaded !== null && downloaded.id === galleryId && downloaded.pages.length > 0) {
      this.downloaded = true
      this.detailSeed = null
      console.info('[NextNReaderDataSource] detail_source=download')
      return downloaded
    }
    if (this.archive !== null) throw new Error('archive_task_missing')
    const seeded: NhGalleryDetail | null = this.takeSeed(galleryId)
    if (seeded !== null) {
      console.info('[NextNReaderDataSource] detail_source=route_seed')
      return seeded
    }
    console.info('[NextNReaderDataSource] detail_source=network')
    const detail: NhGalleryDetail = await NhApiClient.detail(galleryId)
    cancellation.check()
    return detail
  }

  localPageUri(detail: NhGalleryDetail, pageIndex: number): string {
    if (detail.id <= 0 || pageIndex < 0 || pageIndex >= detail.pages.length) return ''
    const page: NhGalleryPage = detail.pages[pageIndex]
    return DownloadQueueService.localPageUri(this.context, detail.id, pageIndex, page.extension)
  }

  // An unopened archive page has no thumbnail source. Only non-archive
  // routes may fall through to the separate download directory.
  archiveBookmarkUri(index: number): string | undefined {
    return this.archive === null ? undefined : this.materialized.get(index) ?? ''
  }

  async archivePage(index: number): Promise<string> {
    if (this.archive === null) return ''
    const existing = this.pending.get(index)
    if (existing) return existing
    const job = ReaderZipArchive.materialize(this.archive, index)
    this.pending.set(index, job)
    try {
      const uri = await job
      this.materialized.set(index, uri)
      return uri
    } finally {
      this.pending.delete(index)
    }
  }

  private takeSeed(galleryId: number): NhGalleryDetail | null {
    const seed: NhGalleryDetail | null = this.detailSeed
    this.detailSeed = null
    if (seed === null || seed.id !== galleryId || seed.pages.length === 0) return null
    return seed.copy()
  }
}
