import { common } from '@kit.AbilityKit'
import { HdsNavDestination } from '@kit.UIDesignKit'
import {
  AppIconButton,
  AppSearchTitleState,
  AppStrings,
  CardEmptyState,
  CheckReceipt,
  ConciseListRow,
  GroupedListItemSection,
  GroupedListSection,
  LLM_SOURCE_TYPE_CODEX_OAUTH_EXPERIMENTAL,
  ListRowDivider,
  LlmCheckHistory,
  LlmConnectionCheck,
  LlmModelRoutes,
  LlmSourceConnection,
  LlmSourceProfileContract,
  MAX_LLM_MODEL_ID_CHARS,
  ProviderErrorState,
  ProviderLoadingState,
  PullRefreshListScaffold,
  SEARCH_TITLE_HEIGHT,
  SectionHeader,
  ThemeTokens,
  immersiveTitleBarWithSearch,
  appDateTime,
} from 'shared'
import { LlmModelDirectory, LlmSourceModelsRouteParams } from './LlmProviderUiHelper'

@ComponentV2
export struct LlmSourceModelsPage {
  @Local private editing: LlmSourceConnection = new LlmSourceConnection();
  @Local private manualRequested: boolean = false;
  private directory: LlmModelDirectory = new LlmModelDirectory();
  @Local private receipts: CheckReceipt[] = [];
  @Local private checking: string[] = [];
  private params: LlmSourceModelsRouteParams | null = null;
  private probes: Map<string, LlmConnectionCheck> = new Map<string, LlmConnectionCheck>();
  @Param hideBackButton: boolean = false
  private scroller: Scroller = new Scroller();
  private search: AppSearchTitleState = new AppSearchTitleState(
    $r('app.string.llm_model_search'), (): void => {
      this.manualRequested = false
      this.scroller.scrollEdge(Edge.Top)
    },
  );
  private active: boolean = false;

  aboutToAppear(): void {
    this.active = true
  }

  aboutToDisappear(): void {
    this.active = false
    this.search.dispose()
    this.stopProbe()
    this.directory.dispose()
  }

  private ctx(): common.UIAbilityContext {
    return this.getUIContext().getHostContext() as common.UIAbilityContext
  }

  private isCodex(): boolean {
    return this.editing.profile.sourceType === LLM_SOURCE_TYPE_CODEX_OAUTH_EXPERIMENTAL
  }

  private isPreset(): boolean {
    return this.editing.profile.providerPresetId.length > 0
  }

  private stopProbe(model?: string): void {
    if (model !== undefined) {
      this.probes.get(model)?.cancel()
      this.probes.delete(model)
    } else {
      this.probes.forEach((check: LlmConnectionCheck) => {
        check.cancel()
      })
      this.probes.clear()
    }
    this.checking = Array.from(this.probes.keys())
  }

  @Computed
  get visibleCatalogModels(): string[] {
    const q: string = this.search.keyword.trim().toLowerCase()
    return this.directory.models.filter((id: string): boolean =>
      id.toLowerCase().includes(q) &&
      LlmModelDirectory.manageable(this.editing.profile, id))
  }

  @Computed
  get proposedManualId(): string {
    const modelId: string = LlmSourceProfileContract.canonicalText(this.search.keyword, MAX_LLM_MODEL_ID_CHARS)
    return !this.directory.loading && !this.visibleCatalogModels.includes(modelId) &&
      !this.editing.profile.disabledModelIds.includes(modelId) ? modelId : ''
  }

  @Computed
  get manualModelIds(): string[] {
    // Previously disabled IDs remain manageable even when the directory no longer lists them.
    const keyword: string = this.search.keyword.trim().toLowerCase()
    const ids: string[] = this.editing.profile.disabledModelIds.filter((id: string): boolean =>
      !this.directory.models.includes(id) && id.toLowerCase().includes(keyword))
    if (this.manualRequested && this.proposedManualId.length > 0) {
      ids.push(this.proposedManualId)
    }
    return ids
  }

  @Computed
  get visibleModels(): string[] {
    return this.visibleCatalogModels.concat(this.manualModelIds)
  }

  @Computed
  get catalogStatusVisible(): boolean {
    return this.visibleCatalogModels.length === 0 && (this.manualModelIds.length === 0 ||
      this.directory.status === 'reader_translation_model_catalog_failed')
  }

  private fetchCatalog(pull: boolean = false, cached?: string[]): Promise<void> {
    return this.directory.refresh(this.ctx(), this.editing, pull, (models: string[]) => {
      this.params?.onRememberModels(models)
      if (models.length > 0 && !models.some((id: string): boolean =>
        LlmModelDirectory.manageable(this.editing.profile, id))) {
        this.directory.status = 'llm_no_model_api'
      }
    }, () => {
      if (this.visibleModels.length > 0) {
        this.toast($r('app.string.reader_translation_model_catalog_failed'))
      }
    }, cached)
  }

  private setModelEnabled(id: string, enabled: boolean): void {
    const trimmed: string = id.trim()
    if (!this.active || trimmed.length === 0) {
      return
    }
    const disabled: boolean = this.editing.profile.modelDisabled(trimmed)
    if (disabled !== enabled) {
      return
    }
    if (!enabled) {
      this.stopProbe(trimmed)
    }
    const next: LlmSourceConnection = this.editing.copy()
    if (enabled) {
      next.profile.disabledModelIds = next.profile.disabledModelIds.filter(
        (model: string): boolean => model !== trimmed,
      )
    } else {
      next.profile.disabledModelIds.push(trimmed)
    }
    this.editing = next
    this.params?.onUpdateDisabled(next.profile.disabledModelIds)
  }

  private receipt(model: string): CheckReceipt | undefined {
    for (let i: number = 0; i < this.receipts.length; i++) {
      if (this.receipts[i].model === model) {
        return this.receipts[i]
      }
    }
    return undefined
  }

  private checkSummary(model: string): string {
    const item: CheckReceipt | undefined = this.receipt(model)
    if (item === undefined) {
      return AppStrings.get('llm_check_pending')
    }
    return AppStrings.get('llm_check_' + item.result) +
      (item.elapsed >= 0 ? ' · ' + item.elapsed + ' ms' : '')
  }

  private canTryModel(model: string): boolean {
    return this.active && !this.isCodex() && !this.probes.has(model) &&
      !LlmModelDirectory.choiceProblem(this.editing.profile, model, false)
  }

  private confirmTrial(model: string): void {
    if (!this.canTryModel(model)) {
      return
    }
    if (this.isPreset() && this.editing.apiKey.trim().length === 0) {
      this.toast($r('app.string.llm_check_missing'))
      return
    }
    const last: CheckReceipt | undefined = this.receipt(model)
    const header: string = last !== undefined
      ? AppStrings.get('llm_check_last') + ' · ' + appDateTime(last.at) +
        '\n' + this.checkSummary(model) + '\n\n'
      : ''
    this.getUIContext().showAlertDialog({
      title: AppStrings.get('llm_check_trial'),
      message: header + AppStrings.formatValues('llm_check_prompt', model),
      primaryButton: { value: AppStrings.get('common_cancel'), action: () => {} },
      secondaryButton: {
        value: AppStrings.get('llm_check_trial'),
        action: () => {
          void this.runTrial(model)
        },
      },
    })
  }

  private async runTrial(model: string): Promise<void> {
    if (!this.canTryModel(model)) {
      return
    }
    const check: LlmConnectionCheck = new LlmConnectionCheck()
    this.probes.set(model, check)
    this.checking = Array.from(this.probes.keys())
    const start: number = Date.now()
    let result: string = 'network'
    try {
      result = await check.run(this.editing.copy(), model)
    } catch (_) {
      result = 'network'
    } finally {
      if (this.probes.get(model) === check) {
        this.probes.delete(model)
        this.checking = Array.from(this.probes.keys())
        if (this.active) {
          if (result !== 'invalid' && result !== 'missing' && result !== 'manual') {
            const receipt: CheckReceipt = {
              model: model,
              result: result,
              at: Date.now(),
              elapsed: Math.max(0, Date.now() - start),
            }
            this.receipts = LlmCheckHistory.record(this.receipts, receipt)
            this.params?.onRememberCheck(receipt)
          }
          this.toast(model + ' · ' + AppStrings.get('llm_check_' + result))
        }
      }
    }
  }

  private toast(message: ResourceStr): void {
    this.getUIContext().getPromptAction().showToast({ message: message })
  }

  @Builder
  private TrialButton(model: string) {
    if (!this.isCodex() && LlmModelRoutes.api(this.editing.profile, model).length > 0) {
      AppIconButton({
        icon: this.receipt(model) === undefined
          ? $r('sys.symbol.waveform_path_ecg_magnifyingglass')
          : (this.receipt(model)?.result === 'model'
            ? $r('sys.symbol.checkmark_circle')
            : $r('sys.symbol.exclamationmark_circle')),
        labelText: AppStrings.get('llm_check_trial') + ' ' + model + ' · ' + this.checkSummary(model),
        buttonSize: ThemeTokens.LIST_ROW_ACTION_SIZE,
        iconSize: ThemeTokens.FONT_SIZE_H2,
        tint: $r('sys.color.font_primary'),
        loading: this.checking.includes(model),
        isEnabled: !this.editing.profile.modelDisabled(model),
        action: () => {
          this.confirmTrial(model)
        },
      })
    }
  }

  @Builder
  private ModelRow(model: string) {
    ConciseListRow({
      title: model,
      wrapTitle: true,
      hasSwitch: true,
      showChevron: false,
      titlePreviewBuilder: () => {
        this.TrialButton(model)
      },
      checked: !this.editing.profile.modelDisabled(model),
      switchAction: (enabled: boolean) => {
        this.setModelEnabled(model, enabled)
      },
    })
  }

  @Builder
  private ModelRows() {
    Repeat<string>(this.visibleCatalogModels)
      .each((row: RepeatItem<string>) => {
        ListItem() {
          Column() {
            this.ModelRow(row.item)
            if (row.index < this.visibleCatalogModels.length - 1) {
              ListRowDivider({ insetStart: ThemeTokens.SPACE_LG })
            }
          }.width('100%')
        }
      })
      .key((model: string) => model)
      .virtualScroll({ totalCount: this.visibleCatalogModels.length, reusable: false })
  }

  build() {
    HdsNavDestination() {
      Column() {
        PullRefreshListScaffold({
          scroller: this.scroller,
          titleSlotHeight: SEARCH_TITLE_HEIGHT,
          listSpace: ThemeTokens.SPACE_MD,
          onRefresh: (): Promise<void> => this.fetchCatalog(true),
        }) {
          if (this.visibleCatalogModels.length > 0) {
            GroupedListItemSection({ content: () => {
              this.ModelRows()
            } })
          } else if (this.catalogStatusVisible) {
            if (this.directory.showSpinner) {
              ListItem() {
                ProviderLoadingState({ expand: false })
              }
            } else if (this.directory.status === 'reader_translation_model_catalog_failed') {
              ListItem() {
                ProviderErrorState({
                  message: AppStrings.get(this.directory.status),
                  retryLabel: $r('app.string.common_retry'),
                  expand: false,
                  retryAction: () => {
                    void this.fetchCatalog(false)
                  },
                })
              }
            } else if (!this.directory.loading && this.directory.status.length > 0 && this.search.keyword.trim().length === 0) {
              ListItem() {
                CardEmptyState({ message: AppStrings.get(this.directory.status), expand: false })
              }
            }
          }
          if (this.proposedManualId.length > 0 || this.manualModelIds.length > 0) {
            ListItem() {
              SectionHeader({
                title: $r('app.string.llm_model_manual_section'),
                actionLabel: !this.manualRequested && this.proposedManualId.length > 0
                  ? $r('app.string.llm_model_manual_prepare') : undefined,
                action: () => {
                  this.manualRequested = true
                },
              })
            }
            ForEach(this.manualModelIds, (modelId: string) => {
              ListItem() {
                GroupedListSection() {
                  this.ModelRow(modelId)
                }
              }
            }, (modelId: string): string => modelId)
          }
        }
      }
      .width('100%')
      .height('100%')
    }
    .hideBackButton(this.hideBackButton)
    .titleBar(immersiveTitleBarWithSearch(
      $r('app.string.llm_model_available'), this.search.slot(this.getUIContext()),
    ))
    .bindToScrollable([this.scroller])
    .backgroundColor($r('sys.color.ohos_id_color_sub_background'))
    .onReady((context: NavDestinationContext) => {
      const params: LlmSourceModelsRouteParams | null =
        context.pathInfo.param as LlmSourceModelsRouteParams | null
      if (params === null) {
        return
      }
      this.params = params
      this.editing = params.connection.copy()
      this.receipts = params.receipts.slice()
      void this.fetchCatalog(false, params.cachedModels)
    })
  }
}
