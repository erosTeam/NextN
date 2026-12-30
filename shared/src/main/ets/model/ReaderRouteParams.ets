import { ReaderArchiveSource } from './ReaderArchiveSource'
import { NextNReaderBackend } from '../state/NextNReaderBackendSelectionState'

/**
 * Typed payload for the private full-window Reader navigation stack.
 *
 * Keeping this in shared lets the entry shell open Reader without retaining
 * its route on the adaptive root navigation stack.
 */
export class ReaderRouteParams {
  archive: ReaderArchiveSource | null = null
  galleryId: number = 0
  initialPageIndex: number = -1
  /** Snapshotted by the NextN shell; reader-kit never selects an app backend. */
  backend: NextNReaderBackend = NextNReaderBackend.LEGACY
  /**
   * Assigned by the overlay owner for every presentation. It is intentionally
   * not a persisted route argument: it only lets a Reader consume a matching
   * in-memory detail snapshot exactly once.
   */
  routeEpoch: number = 0

  constructor(galleryId: number = 0, initialPageIndex: number = -1, routeEpoch: number = 0,
    backend: NextNReaderBackend = NextNReaderBackend.LEGACY, archive: ReaderArchiveSource | null = null) {
    this.archive = archive
    this.galleryId = galleryId
    this.initialPageIndex = initialPageIndex >= 0 ? Math.floor(initialPageIndex) : -1
    this.routeEpoch = routeEpoch > 0 ? Math.floor(routeEpoch) : 0
    this.backend = backend
  }
}
