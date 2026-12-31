import { common } from '@kit.AbilityKit'
import {
  AppStrings,
  CheckReceipt,
  ComicTranslationModelCatalogService,
  DefaultComicModelCatalogHttpTransport,
  LlmModelRoutes,
  LLM_SOURCE_TYPE_CODEX_OAUTH_EXPERIMENTAL,
  LlmProviderPreset,
  LlmSourceConnection,
  LlmSourceProfile,
  findLlmProviderPreset,
} from 'shared'

export class LlmSourceDetailRouteParams {
  sourceProfileId: string = ''
}

export class LlmSourceModelsRouteParams {
  connection: LlmSourceConnection = new LlmSourceConnection()
  cachedModels: string[] | undefined = undefined
  receipts: CheckReceipt[] = []
  onRememberModels: (models: string[]) => void = () => {}
  onRememberCheck: (receipt: CheckReceipt) => void = () => {}
  onUpdateDisabled: (ids: string[]) => void = () => {}
}

export class LlmModelPickerRouteParams {
  sourceProfileId: string = ''
  selectedModelId: string = ''
  requireImage: boolean = false
  onSelect: (modelId: string, profile: LlmSourceProfile) => Promise<boolean> = async () => false
}

// Koma shares one directory between management and choice. NextN keeps the
// destination stack and passes a copy of the current connection to each page.
@ObservedV2
export class LlmModelDirectory {
  @Trace models: string[] = []
  @Trace loading: boolean = false
  @Trace showSpinner: boolean = false
  @Trace status: string = ''
  private generation: number = 0
  private timer: number = -1
  private pending?: Promise<void>

  static choiceProblem(profile: LlmSourceProfile, id: string, requireImage: boolean): string {
    if (profile.modelDisabled(id)) {
      return 'llm_model_blocked'
    }
    if (profile.sourceType === LLM_SOURCE_TYPE_CODEX_OAUTH_EXPERIMENTAL) {
      return ''
    }
    if (!LlmModelRoutes.api(profile, id)) {
      return 'llm_no_model_api'
    }
    return requireImage && !LlmModelRoutes.acceptsImage(profile, id) ? 'llm_no_vision_models' : ''
  }

  // Management must always show a disabled ID to allow recovery. A consumer
  // must satisfy the same checks for an exact manual ID and a directory row.
  static manageable(profile: LlmSourceProfile, id: string): boolean {
    return profile.modelDisabled(id) || !LlmModelDirectory.choiceProblem(profile, id, false)
  }

  dispose(): void {
    this.generation++
    clearTimeout(this.timer)
    this.pending = undefined
    this.showSpinner = false
    this.loading = false
  }

  refresh(
    context: common.UIAbilityContext,
    source: LlmSourceConnection,
    pull: boolean,
    onLoaded: (models: string[]) => void,
    onFailure: () => void,
    cached?: string[],
  ): Promise<void> {
    if (this.pending !== undefined) {
      return this.pending
    }
    if (!source.profile.capabilities.modelCatalog) {
      this.status = 'llm_manual_id'
      return Promise.resolve()
    }
    const generation = ++this.generation
    this.status = ''
    this.loading = true
    if (!pull && this.models.length === 0) {
      this.timer = setTimeout(() => {
        if (generation === this.generation && this.loading) {
          this.showSpinner = true
        }
      }, 250)
    }
    const task = this.fetch(context, source, cached)
      .then((models: string[]) => {
        if (generation !== this.generation) {
          return
        }
        this.models = models
        if (models.length === 0) {
          this.status = 'comment_translation_models_empty'
        }
        onLoaded(models)
      })
      .catch(() => {
        if (generation === this.generation) {
          // A failed pull keeps both the visible list and the draft's last good directory.
          this.status = 'reader_translation_model_catalog_failed'
          onFailure()
        }
      })
      .finally(() => {
        if (generation === this.generation) {
          clearTimeout(this.timer)
          this.showSpinner = false
          this.loading = false
          this.pending = undefined
        }
      })
    this.pending = task
    return task
  }

  private async fetch(
    context: common.UIAbilityContext, source: LlmSourceConnection, cached?: string[],
  ): Promise<string[]> {
    const codex = source.profile.sourceType === LLM_SOURCE_TYPE_CODEX_OAUTH_EXPERIMENTAL
    if (!codex) {
      LlmModelRoutes.bindConnection(source.profile, source.apiKey)
    }
    if (cached !== undefined) {
      return cached.slice()
    }
    if (codex) {
      return ComicTranslationModelCatalogService.fetchSource(context, source.profile.sourceProfileId)
    }
    return ComicTranslationModelCatalogService.fetchDraftApi(
      source, new DefaultComicModelCatalogHttpTransport(), context,
    )
  }
}

export function llmProviderName(preset: LlmProviderPreset): string {
  if (preset.id === 'glm-cn') {
    return AppStrings.get('llm_provider_glm_cn')
  }
  if (preset.id === 'zai') {
    return AppStrings.get('llm_provider_zai')
  }
  return preset.name
}

export function llmProfileProviderName(profile: LlmSourceProfile): string {
  if (profile.sourceType === LLM_SOURCE_TYPE_CODEX_OAUTH_EXPERIMENTAL) {
    return AppStrings.get('llm_source_type_codex')
  }
  const preset: LlmProviderPreset | undefined = findLlmProviderPreset(profile.providerPresetId)
  return preset !== undefined ? llmProviderName(preset) : ''
}

export function llmProviderIcon(id: string): Resource | undefined {
  if (id === 'openai') {
    return $r('app.media.llm_openai')
  }
  if (id === 'deepseek') {
    return $r('app.media.llm_deepseek')
  }
  if (id === 'glm-cn') {
    return $r('app.media.llm_glm_cn')
  }
  if (id === 'zai') {
    return $r('app.media.llm_zai')
  }
  if (id === 'kimi') {
    return $r('app.media.llm_kimi')
  }
  if (id === 'gemini') {
    return $r('app.media.llm_gemini')
  }
  if (id === 'command-code') {
    return $r('app.media.llm_command_code')
  }
  if (id === 'opencode-go') {
    return $r('app.media.llm_opencode_go')
  }
  if (id === 'openrouter') {
    return $r('app.media.llm_openrouter')
  }
  if (id === 'siliconflow') {
    return $r('app.media.llm_siliconflow')
  }
  if (id === 'codex') {
    return $r('app.media.llm_codex')
  }
  return undefined
}
