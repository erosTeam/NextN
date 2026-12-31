import { common } from '@kit.AbilityKit'
import {
  ReaderAsset, ReaderAssetKind, ReaderAssetProvider, ReaderCancellation, ReaderProcessingCancellation, ReaderImageInformation,
  ReaderImageCropBounds, ReaderImageCropSource, ReaderOriginalAssetPlan, ReaderPage,
  ReaderProcessedAssetVariant, ReaderVariantAssetPlan,
} from '@reader-kit/core'
import { ReaderFileInformation } from '@reader-kit/ui'
import {
  DiagnosticLogger, NhReaderSuperResolutionModel, ReaderPageCropService, ReaderSuperResolutionResult,
  ReaderSuperResolutionService, ReaderSuperResolutionTaskPriority,
} from 'shared'
import { connectNextNReaderSuperResolutionProbe } from './NextNReaderSuperResolutionProbe'

class NextNReaderVariantCropSource implements ReaderImageCropSource {
  private static sequence: number = 0
  private path: string
  private identity: string
  private strength: () => string

  constructor(path: string, strength: () => string) {
    this.path = path
    this.identity = `reader-shared-variant:${++NextNReaderVariantCropSource.sequence}`
    this.strength = strength
  }

  async read(): Promise<ReaderImageCropBounds> {
    const strength: string = this.strength()
    DiagnosticLogger.info('reader-crop', 'shared_detect', `identity=${this.identity} strength=${strength}`)
    const bounds = await ReaderPageCropService.detect(this.path, this.identity, strength)
    return new ReaderImageCropBounds(bounds.left, bounds.top, bounds.right, bounds.bottom)
  }
}

export class NextNReaderSuperResolutionConfiguration {
  enabled: boolean
  model: NhReaderSuperResolutionModel
  maxSourceHeight: number
  inputPercent: number
  viewportKey: string

  constructor(enabled: boolean, model: NhReaderSuperResolutionModel, maxSourceHeight: number,
    inputPercent: number = 100, viewportKey: string = '') {
    this.inputPercent = inputPercent
    this.viewportKey = viewportKey
    this.enabled = enabled
    this.model = model
    this.maxSourceHeight = maxSourceHeight
  }

  identity(): string {
    return `nextn-super-resolution:${this.model}:${this.maxSourceHeight}` + ':' + this.inputPercent + ':' + this.viewportKey
  }
}

class NextNReaderSuperResolutionPlan implements ReaderVariantAssetPlan {
  page: ReaderPage
  variant: ReaderProcessedAssetVariant = 'enhanced'
  identity: string
  private path: string
  private ownerKey: string
  private originalAvailable: boolean
  private strength: () => string
  private saveUri: string

  private crop: ReaderImageCropSource | null
  constructor(page: ReaderPage, identity: string, path: string, ownerKey: string, originalAvailable: boolean,
    strength: () => string, saveUri: string, crop: ReaderImageCropSource | null) {
    this.crop = crop
    this.page = page.copy()
    this.identity = identity
    this.path = path
    this.ownerKey = ownerKey
    this.originalAvailable = originalAvailable
    this.strength = strength
    this.saveUri = saveUri
  }

  release(): void { ReaderSuperResolutionService.releaseOwner(this.ownerKey) }

  async load(cancellation: ReaderCancellation, _forceReload: boolean): Promise<ReaderAsset> {
    cancellation.check()
    const facts = new ReaderImageInformation()
    facts.variant = 'enhanced'
    const asset = new ReaderAsset(`file://${this.path}`,
      (): void => { ReaderSuperResolutionService.releaseOwner(this.ownerKey) },
      new ReaderFileInformation(this.path, facts))
    asset.saveUri = this.saveUri
    asset.crop = this.crop ?? new NextNReaderVariantCropSource(this.path, this.strength)
    asset.originalAvailable = this.originalAvailable
    return asset
  }
}

/**
 * NextN owns enhancement configuration, source-file discovery and service lifetime.
 * reader-kit owns demand and receives an exact resolved recipe independent of native presentation.
 */
export class NextNReaderSuperResolutionProvider implements ReaderAssetProvider {
  private static sequence: number = 0
  cancellationMode: 'consumer-only' | 'transport'
  informationSupported: boolean
  prepareOriginal?: (page: ReaderPage, cancellation: ReaderCancellation) => Promise<ReaderOriginalAssetPlan>
  private preparationSequence: number = 0
  private preloadSource: ((page: ReaderPage, cancellation: ReaderCancellation) => Promise<ReaderAsset>) | null
  private provider: ReaderAssetProvider
  private context: common.UIAbilityContext
  private configuration: () => NextNReaderSuperResolutionConfiguration
  private sourcePaths: Map<string, string> = new Map<string, string>()
  private sourceSaveUris: Map<string, string> = new Map<string, string>()
  private ownerPrefix: string
  cropSource: ((page: ReaderPage, path: string) => ReaderImageCropSource) | null = null
  private cropStrength: () => string
  private targetWidth: (page: ReaderPage) => number

  constructor(context: common.UIAbilityContext, provider: ReaderAssetProvider,
    configuration: () => NextNReaderSuperResolutionConfiguration,
    cropStrength: () => string = (): string => '',
    preloadSource: ((page: ReaderPage, cancellation: ReaderCancellation) => Promise<ReaderAsset>) | null = null,
    targetWidth: (page: ReaderPage) => number = () => 0) {
    this.targetWidth = targetWidth
    this.preloadSource = preloadSource
    this.context = context
    this.provider = provider
    this.configuration = configuration
    this.cropStrength = cropStrength
    this.cancellationMode = provider.cancellationMode
    this.informationSupported = provider.informationSupported === true
    this.ownerPrefix = `reader-shared:${++NextNReaderSuperResolutionProvider.sequence}`
    if (provider.prepareOriginal !== undefined) {
      this.prepareOriginal = (page: ReaderPage, cancellation: ReaderCancellation): Promise<ReaderOriginalAssetPlan> => {
        cancellation.check()
        if (this.provider.prepareOriginal === undefined) throw new Error('reader_original_unavailable')
        return this.provider.prepareOriginal(page, cancellation)
      }
    }
  }

  async load(page: ReaderPage, kind: ReaderAssetKind, cancellation: ReaderCancellation,
    forceReload: boolean): Promise<ReaderAsset> {
    const asset = await this.provider.load(page, kind, cancellation, forceReload)
    if (kind === 'original') {
      const key = this.pageIdentity(page)
      const path = NextNReaderSuperResolutionProvider.localPath(asset.uri)
      const saveUri = asset.saveUri.length > 0 ? asset.saveUri : asset.uri
      if (path.length > 0 && saveUri.length > 0) {
        this.sourcePaths.set(key, path)
        this.sourceSaveUris.set(key, saveUri)
      } else {
        this.sourcePaths.delete(key)
        this.sourceSaveUris.delete(key)
      }
    }
    return asset
  }

  async prepareVariant(page: ReaderPage, variant: ReaderProcessedAssetVariant, identity: string,
    cancellation: ReaderCancellation): Promise<ReaderVariantAssetPlan> {
    cancellation.check()
    const configuration = this.configuration()
    if (variant !== 'enhanced' || !configuration.enabled || configuration.identity() !== identity) {
      throw new Error('reader_variant_unavailable')
    }
    const key = this.pageIdentity(page)
    const ownerKey = `${this.ownerPrefix}:task:${++this.preparationSequence}:${page.unit.scope}:${page.unit.work}:${page.unit.unit}:${page.key}:${identity}`
    const detach = cancellation.onCancel((): void => {
      console.info(`[NextNSharedSuperResolution] cancelled source=${page.sourceIndex} identity=${identity}`)
      connectNextNReaderSuperResolutionProbe().deliver(
        this.context, page.unit.work, page.sourceIndex, 'cancelled', identity)
      ReaderSuperResolutionService.releaseOwner(ownerKey)
    })
    const promotion = cancellation instanceof ReaderProcessingCancellation
      ? cancellation.onPromotion((): void => ReaderSuperResolutionService.promoteOwner(ownerKey)) : (): void => {}
    let sourceAsset: ReaderAsset | null = null
    let retained: boolean = false
    try {
      if (this.preloadSource !== null) {
        sourceAsset = await this.preloadSource(page, cancellation)
        cancellation.check()
        const path = NextNReaderSuperResolutionProvider.localPath(sourceAsset.uri)
        if (sourceAsset.notice !== null || path.length === 0) throw new Error('reader_variant_source_unavailable')
        this.sourcePaths.set(key, path)
        this.sourceSaveUris.set(key, sourceAsset.saveUri)
      }
      const sourcePath = this.sourcePaths.get(key) ?? ''
      const saveUri = this.sourceSaveUris.get(key) ?? ''
      if (sourcePath.length === 0 || saveUri.length === 0) throw new Error('reader_variant_source_unavailable')
      console.info(`[NextNSharedSuperResolution] prepare source=${page.sourceIndex} identity=${identity}`)
      const probe = connectNextNReaderSuperResolutionProbe()
      probe.deliver(this.context, page.unit.work, page.sourceIndex, 'prepare', identity)
      await probe.pauseBeforeProcess(this.context, page.unit.work, page.sourceIndex, cancellation)
      cancellation.check()
      const result: ReaderSuperResolutionResult = await ReaderSuperResolutionService.process(
        this.context,
        sourcePath,
        ownerKey,
        true,
        configuration.model,
        configuration.maxSourceHeight,
        cancellation instanceof ReaderProcessingCancellation && cancellation.priority === 'prefetch'
          ? ReaderSuperResolutionTaskPriority.PREFETCH : ReaderSuperResolutionTaskPriority.CURRENT,
        configuration.inputPercent, this.targetWidth(page),
      )
      cancellation.check()
      if (this.configuration().identity() !== identity || !this.configuration().enabled || !result.applied) {
        throw new Error(`reader_variant_not_applied:${result.reason}`)
      }
      const path = NextNReaderSuperResolutionProvider.localPath(result.displayUri)
      if (path.length === 0) throw new Error('reader_variant_output_unavailable')
      console.info(`[NextNSharedSuperResolution] applied source=${page.sourceIndex} identity=${identity}`)
      connectNextNReaderSuperResolutionProbe().deliver(
        this.context, page.unit.work, page.sourceIndex, 'applied', identity)
      retained = true
      return new NextNReaderSuperResolutionPlan(page, identity, path, ownerKey,
        this.provider.prepareOriginal !== undefined, this.cropStrength, saveUri, this.cropSource?.(page, path) ?? null)
    } catch (error) {
      console.warn(`[NextNSharedSuperResolution] unavailable source=${page.sourceIndex} identity=${identity} error=${String(error)}`)
      connectNextNReaderSuperResolutionProbe().deliver(
        this.context, page.unit.work, page.sourceIndex, 'unavailable', identity)
      throw error as Error
    } finally {
      detach(); promotion(); sourceAsset?.release()
      if (!retained) ReaderSuperResolutionService.releaseOwner(ownerKey)
    }
  }

  private pageIdentity(page: ReaderPage): string {
    return JSON.stringify([page.unit.scope, page.unit.work, page.unit.unit, page.key, page.sourceIndex])
  }

  private static localPath(uri: string): string {
    return uri.startsWith('file://') ? uri.substring('file://'.length) : ''
  }
}
