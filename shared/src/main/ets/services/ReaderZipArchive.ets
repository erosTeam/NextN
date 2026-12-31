import { common } from '@kit.AbilityKit'
import { NhDownloadTask } from '../model/NhDownloadTask'
import { NhDownloadExportCacheService } from './NhDownloadExportCacheService'
import { util } from '@kit.ArkTS'
import { fileIo } from '@kit.CoreFileKit'
import { zlib } from '@kit.BasicServicesKit'
import { ReaderArchiveSource, ReaderZipEntry } from '../model/ReaderArchiveSource'

const ZIP_END_SIGNATURE: number = 0x06054b50
const ZIP_CENTRAL_SIGNATURE: number = 0x02014b50
const ZIP_LOCAL_SIGNATURE: number = 0x04034b50
const ZIP_END_SIZE: number = 22
const ZIP_CENTRAL_HEADER_SIZE: number = 46
const ZIP_LOCAL_HEADER_SIZE: number = 30
const ZIP_MAX_COMMENT_BYTES: number = 0xffff
const ZIP_MAX_DIRECTORY_BYTES: number = 16 * 1024 * 1024
const ZIP_MAX_PAGE_BYTES: number = 64 * 1024 * 1024

/** Reads single-disk ZIP32, with ordinary stored or deflated image entries. Refuse other containers without extracting files. */
export class ReaderZipArchive {
  static available(context: common.UIAbilityContext, task: NhDownloadTask): boolean {
    return task.isComplete() && NhDownloadExportCacheService.latestArchive(context, task.galleryId).length > 0
  }

  static async openExport(context: common.UIAbilityContext, task: NhDownloadTask): Promise<ReaderArchiveSource> {
    if (!task.isComplete()) throw new Error('archive_unavailable')
    const paths = NhDownloadExportCacheService.archives(context, task.galleryId)
    for (let index = 0; index < paths.length; index++) {
      try {
        // Snapshot only this task's older candidates. Opening a gallery must
        // never read image payloads, regardless of how many exports exist.
        const source = await ReaderZipArchive.checkedIndex(paths[index], task)
        return new ReaderArchiveSource(source.filePath, source.entries, source.size, source.modifiedAt,
          source.directoryOffset, paths.slice(index + 1))
      } catch (_) {
        // Keep the failed copy intact and try only this gallery's older files.
      }
    }
    throw new Error('archive_unavailable')
  }

  private static exportIndex(path: string): Promise<ReaderArchiveSource> {
    // Both NH writers emit an empty ZIP comment. A missing footer means
    // truncation here, so never scan backwards into the last image.
    return ReaderZipArchive.index(path, (name: string): boolean =>
      /^(?:page-)?[0-9]+\.[a-zA-Z0-9]{1,8}$/.test(name), false)
  }

  private static async checkedIndex(path: string, task: NhDownloadTask): Promise<ReaderArchiveSource> {
    const source = await ReaderZipArchive.exportIndex(path)
    if (source.entries.length !== task.pageCount) throw new Error('archive_count')
    for (let i = 0; i < task.pageCount; i++) {
      const name = source.entries[i].name.toLowerCase()
      const expected = String(i + 1).padStart(4, '0') + '.' + task.pageExtensions[i].toLowerCase()
      if (name !== expected && name !== 'page-' + expected) throw new Error('archive_order')
    }
    return source
  }

  // Archive names never become path components. Only private NH exports enter this cache.
  static async materialize(source: ReaderArchiveSource, index: number): Promise<string> {
    const entry = source.entries[index]
    if (!entry) throw new Error('archive_page_missing')
    const path = source.filePath + '.p' + index + entry.name.substring(entry.name.lastIndexOf('.')).toLowerCase()
    const bytes = await ReaderZipArchive.page(source, entry)
    // remove() can reclaim this gallery while read, CRC or close is pending.
    // Recheck the owner after the last await, before creating even a .part.
    const owner = fileIo.statSync(source.filePath)
    if (owner.size !== source.size || owner.mtime !== source.modifiedAt) throw new Error('archive changed')
    const temporary = path + '.part'
    try {
      const file = fileIo.openSync(temporary, fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC)
      try {
        if (fileIo.writeSync(file.fd, bytes) !== bytes.byteLength) throw new Error('archive_write')
      } finally {
        fileIo.closeSync(file)
      }
      fileIo.renameSync(temporary, path)
      return 'file://' + path
    } catch (error) {
      try { fileIo.unlinkSync(temporary) } catch (_) {}
      throw error as Error
    }
  }

  static async index(filePath: string, isImage: (path: string) => boolean,
    allowComment: boolean = true): Promise<ReaderArchiveSource> {
    const file = await fileIo.open(filePath, fileIo.OpenMode.READ_ONLY)
    try {
      const stat = await fileIo.stat(file.fd)
      if (stat.size < ZIP_END_SIZE) throw new Error('ZIP footer missing')
      // NH exports have no ZIP comment. Read only the footer for this common
      // case, including small archives whose whole file fits inside 64 KiB.
      let tailBytes = ZIP_END_SIZE
      let tail = new DataView(await ReaderZipArchive.read(file.fd, stat.size - tailBytes, tailBytes))
      if (tail.getUint32(0, true) !== ZIP_END_SIGNATURE || tail.getUint16(20, true) !== 0) {
        if (!allowComment) throw new Error('ZIP footer missing')
        tailBytes = Math.min(stat.size, ZIP_MAX_COMMENT_BYTES + ZIP_END_SIZE)
        tail = new DataView(await ReaderZipArchive.read(file.fd, stat.size - tailBytes, tailBytes))
      }
      const footer = ReaderZipArchive.findFooter(tail)
      const count = tail.getUint16(footer + 10, true)
      const directoryBytes = tail.getUint32(footer + 12, true)
      const directoryOffset = tail.getUint32(footer + 16, true)
      if (tail.getUint16(footer + 4, true) !== 0 || tail.getUint16(footer + 6, true) !== 0 ||
        tail.getUint16(footer + 8, true) !== count || count === 0 || count === 0xffff ||
        directoryBytes > ZIP_MAX_DIRECTORY_BYTES ||
        directoryOffset + directoryBytes !== stat.size - tailBytes + footer) {
        throw new Error('ZIP directory needs system extraction')
      }
      const directory = new DataView(await ReaderZipArchive.read(file.fd, directoryOffset, directoryBytes))
      const entries = ReaderZipArchive.imageEntries(directory, count, directoryOffset, isImage)
      if (entries.length === 0) throw new Error('ZIP has no readable images')
      return new ReaderArchiveSource(filePath, entries, stat.size, stat.mtime, directoryOffset)
    } finally {
      await fileIo.close(file)
    }
  }

  static async page(source: ReaderArchiveSource, entry: ReaderZipEntry): Promise<ArrayBuffer> {
    try {
      return await ReaderZipArchive.readPage(source, entry)
    } catch (error) {
      const index = source.entries.indexOf(entry)
      if (index < 0) throw error as Error
      for (const path of source.fallbackPaths) {
        try {
          const candidate = await ReaderZipArchive.exportIndex(path)
          if (!ReaderZipArchive.samePages(source, candidate)) continue
          return await ReaderZipArchive.readPage(candidate, candidate.entries[index])
        } catch (_) {
          // Try another matching copy for this page only. Never change the route.
        }
      }
      throw error as Error
    }
  }

  private static samePages(source: ReaderArchiveSource, candidate: ReaderArchiveSource): boolean {
    // Old CBZ exports prefix names with "page-". Compare every source identity
    // in order, without decoding or prefetching any neighbouring page.
    return candidate.entries.length === source.entries.length &&
      candidate.entries.every((item: ReaderZipEntry, index: number): boolean => {
        const expected = source.entries[index]
        return item.name.toLowerCase().replace(/^page-/, '') === expected.name.toLowerCase().replace(/^page-/, '') &&
          item.bytes === expected.bytes && item.crc === expected.crc
      })
  }

  private static async readPage(source: ReaderArchiveSource, entry: ReaderZipEntry): Promise<ArrayBuffer> {
    const file = await fileIo.open(source.filePath, fileIo.OpenMode.READ_ONLY)
    try {
      const stat = await fileIo.stat(file.fd)
      if (stat.size !== source.size || stat.mtime !== source.modifiedAt) throw new Error('archive changed')
      const header = new DataView(await ReaderZipArchive.read(file.fd, entry.offset, ZIP_LOCAL_HEADER_SIZE))
      const dataOffset = entry.offset + ZIP_LOCAL_HEADER_SIZE + header.getUint16(26, true) + header.getUint16(28, true)
      if (header.getUint32(0, true) !== ZIP_LOCAL_SIGNATURE || header.getUint16(8, true) !== entry.method ||
        (header.getUint16(6, true) & 1) !== 0 || dataOffset + entry.packedBytes > source.directoryOffset) {
        throw new Error('ZIP page header invalid')
      }
      const packed = await ReaderZipArchive.read(file.fd, dataOffset, entry.packedBytes)
      const bytes = entry.method === 0 ? packed : await ReaderZipArchive.inflate(packed, entry.bytes)
      const checksum = await zlib.createChecksum()
      const crc = await checksum.crc32(0, bytes)
      if (bytes.byteLength !== entry.bytes || (crc >>> 0) !== entry.crc) throw new Error('ZIP page checksum invalid')
      return bytes
    } finally {
      await fileIo.close(file)
    }
  }

  private static findFooter(tail: DataView): number {
    for (let offset = tail.byteLength - ZIP_END_SIZE; offset >= 0; offset--) {
      if (tail.getUint32(offset, true) === ZIP_END_SIGNATURE &&
        offset + ZIP_END_SIZE + tail.getUint16(offset + 20, true) === tail.byteLength) return offset
    }
    throw new Error('ZIP footer invalid')
  }

  private static imageEntries(directory: DataView, count: number, directoryOffset: number,
    isImage: (path: string) => boolean): ReaderZipEntry[] {
    const entries: ReaderZipEntry[] = []
    const names = new Set<string>()
    const decoder = util.TextDecoder.create('utf-8', { fatal: true, ignoreBOM: true })
    let offset = 0
    for (let i = 0; i < count; i++) {
      if (offset + ZIP_CENTRAL_HEADER_SIZE > directory.byteLength ||
        directory.getUint32(offset, true) !== ZIP_CENTRAL_SIGNATURE) throw new Error('ZIP entry invalid')
      const nameLength = directory.getUint16(offset + 28, true)
      const nameOffset = offset + ZIP_CENTRAL_HEADER_SIZE
      const next = nameOffset + nameLength + directory.getUint16(offset + 30, true) +
        directory.getUint16(offset + 32, true)
      if (nameLength === 0 || next > directory.byteLength) throw new Error('ZIP entry truncated')
      const name = decoder.decodeToString(new Uint8Array(directory.buffer, nameOffset, nameLength))
        .replace(/\\/g, '/')
      if (isImage(name)) {
        const method = directory.getUint16(offset + 10, true)
        const crc = directory.getUint32(offset + 16, true)
        const packed = directory.getUint32(offset + 20, true)
        const bytes = directory.getUint32(offset + 24, true)
        const local = directory.getUint32(offset + 42, true)
        if ((method !== 0 && method !== 8) || (directory.getUint16(offset + 8, true) & 1) !== 0 ||
          directory.getUint16(offset + 34, true) !== 0 || packed <= 0 || bytes <= 0 ||
          Math.max(bytes, packed) > ZIP_MAX_PAGE_BYTES || local + ZIP_LOCAL_HEADER_SIZE + packed > directoryOffset ||
          (method === 0 && packed !== bytes) || names.has(name)) throw new Error('ZIP image needs system extraction')
        names.add(name)
        entries.push(new ReaderZipEntry(name, method, crc, packed, bytes, local))
      }
      offset = next
    }
    if (offset !== directory.byteLength) throw new Error('ZIP directory length mismatch')
    return entries
  }

  private static async read(fd: number, offset: number, length: number): Promise<ArrayBuffer> {
    const data = new ArrayBuffer(length)
    if (await fileIo.read(fd, data, { offset: offset, length: length }) !== length) throw new Error('ZIP read incomplete')
    return data
  }

  private static async inflate(packed: ArrayBuffer, bytes: number): Promise<ArrayBuffer> {
    const zip = await zlib.createZip()
    const output = new ArrayBuffer(bytes + 1)
    const stream: zlib.ZStream = {
      nextIn: packed, availableIn: packed.byteLength,
      nextOut: output, availableOut: output.byteLength,
    }
    await zip.inflateInit2(stream, -15)
    try {
      const result = await zip.inflate(stream, zlib.CompressFlushMode.FINISH)
      // HarmonyOS writes into nextOut. Some platform builds do not copy the native
      // counters back into ZStream; verify the actual bytes with the entry CRC.
      if (result !== zlib.ReturnStatus.STREAM_END) throw new Error(`ZIP inflate status ${result}`)
      return (stream.nextOut ?? output).slice(0, bytes)
    } finally {
      await zip.inflateEnd(stream)
    }
  }
}
