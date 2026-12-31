import { common } from '@kit.AbilityKit'
import { HdsNavDestination } from '@kit.UIDesignKit'
import {
  AppSearchTitleState,
  AppStrings,
  CardEmptyState,
  ConciseListRow,
  GroupedListItemSection,
  GroupedListSection,
  LLM_SOURCE_TYPE_CODEX_OAUTH_EXPERIMENTAL,
  ListRowDivider,
  LlmModelRoutes,
  LlmSourceConnection,
  LlmSourceProfile,
  LlmSourceProfileContract,
  LlmSourceProfileRepository,
  LlmSourceProfilesState,
  LlmSourceSecretStore,
  MAX_LLM_MODEL_ID_CHARS,
  ProviderErrorState,
  ProviderLoadingState,
  PullRefreshListScaffold,
  SEARCH_TITLE_HEIGHT,
  SectionHeader,
  ThemeTokens,
  immersiveTitleBarWithSearch,
  connectLlmSourceProfiles,
} from 'shared'
import { LlmModelDirectory, LlmModelPickerRouteParams } from './LlmProviderUiHelper'

@ComponentV2
export struct LlmModelPickerPage {
  @Local private sources: LlmSourceProfilesState = connectLlmSourceProfiles();
  @Local private connection: LlmSourceConnection = new LlmSourceConnection();
  @Local private selectedModelId: string = '';
  @Local private requireImage: boolean = false;
  @Local private manualRequested: boolean = false;
  private directory: LlmModelDirectory = new LlmModelDirectory();
  @Local private loadingConnection: boolean = false;
  @Local private connectionLoadFailed: boolean = false;
  @Local private selecting: boolean = false;
  private sourceProfileId: string = '';
  private onSelect: (modelId: string, profile: LlmSourceProfile) => Promise<boolean> = async () => false;
  @Param hideBackButton: boolean = false
  private scroller: Scroller = new Scroller();
  private search: AppSearchTitleState = new AppSearchTitleState(
    $r('app.string.llm_model_search'), (): void => {
      this.manualRequested = false
      this.scroller.scrollEdge(Edge.Top)
    },
  );
  @Param stack: NavPathStack = new NavPathStack()
  private active: boolean = false;

  aboutToAppear(): void {
    this.active = true
  }

  aboutToDisappear(): void {
    this.active = false
    this.search.dispose()
    this.directory.dispose()
  }

  private ctx(): common.UIAbilityContext {
    return this.getUIContext().getHostContext() as common.UIAbilityContext
  }

  private choiceProblem(id: string): string {
    return LlmModelDirectory.choiceProblem(this.connection.profile, id, this.requireImage)
  }

  @Computed
  get visibleModels(): string[] {
    const q: string = this.search.keyword.trim().toLowerCase()
    return this.directory.models.filter((id: string): boolean =>
      this.choiceProblem(id).length === 0 && id.toLowerCase().includes(q))
  }

  @Computed
  get proposedManualId(): string {
    const modelId: string = LlmSourceProfileContract.canonicalText(this.search.keyword, MAX_LLM_MODEL_ID_CHARS)
    // A directory match already gives the exact ID its own action.
    return this.connection.profile.sourceProfileId.length > 0 && !this.directory.loading &&
      !this.visibleModels.includes(modelId) ? modelId : ''
  }

  @Computed
  get manualModelIds(): string[] {
    const modelId: string = this.proposedManualId
    return this.manualRequested && modelId.length > 0 ? [modelId] : []
  }

  private async loadAndFetch(): Promise<void> {
    if (this.loadingConnection) {
      return
    }
    this.loadingConnection = true
    this.connectionLoadFailed = false
    try {
      if (this.sources.loadFailed || this.sources.loading) {
        await LlmSourceProfileRepository.restore(this.ctx())
        if (!this.active) {
          return
        }
        if (this.sources.loadFailed) {
          this.connectionLoadFailed = true
          return
        }
      }
      const profile = this.sources.findById(this.sourceProfileId)
      if (profile === null) {
        this.directory.status = 'llm_source_missing'
        return
      }
      const connection: LlmSourceConnection = new LlmSourceConnection()
      connection.profile = profile.copy()
      if (profile.sourceType !== LLM_SOURCE_TYPE_CODEX_OAUTH_EXPERIMENTAL) {
        connection.apiKey = await LlmSourceSecretStore.readApiKey(this.ctx(), this.sourceProfileId, profile.accountIdentityHash)
        LlmModelRoutes.bindConnection(connection.profile, connection.apiKey)
        LlmModelRoutes.restoreSelected(this.ctx(), connection.profile, this.selectedModelId)
      }
      if (!this.active) {
        return
      }
      this.connection = connection
    } catch (_) {
      if (this.active) {
        this.connectionLoadFailed = true
      }
      return
    } finally {
      this.loadingConnection = false
    }
    await this.fetchCatalog(false)
  }

  private fetchCatalog(pull: boolean = false): Promise<void> {
    if (this.connectionLoadFailed) {
      return this.loadAndFetch()
    }
    if (this.loadingConnection || this.connection.profile.sourceProfileId.length === 0) {
      return Promise.resolve()
    }
    return this.directory.refresh(this.ctx(), this.connection, pull, (models: string[]) => {
      if (!models.length || models.some((id: string): boolean => !this.choiceProblem(id))) {
        return
      }
      const remaining = models.filter((id: string): boolean => !this.connection.profile.modelDisabled(id))
      this.directory.status = remaining.length === 0
        ? 'llm_model_blocked'
        : (remaining.some((id: string): boolean => this.choiceProblem(id) === 'llm_no_vision_models')
          ? 'llm_no_vision_models' : 'llm_no_model_api')
    }, () => {
      if (this.visibleModels.length > 0) {
        this.getUIContext().getPromptAction().showToast({
          message: $r('app.string.reader_translation_model_catalog_failed'),
        })
      }
    })
  }

  private async pickModel(modelId: string): Promise<void> {
    const trimmed: string = modelId.trim()
    if (!this.active || this.selecting || !trimmed || this.choiceProblem(trimmed).length > 0) {
      return
    }
    this.selecting = true
    try {
      if (await this.onSelect(trimmed, this.connection.profile) && this.active) {
        this.stack.pop()
      }
    } catch (error) {
      if (this.active) {
        this.getUIContext().getPromptAction().showToast({
          message: $r('app.string.llm_binding_save_failed', (error as Error).message),
        })
      }
    } finally {
      this.selecting = false
    }
  }

  @Builder
  private ChoiceRow(id: string) {
    if (this.choiceProblem(id).length > 0) {
      ConciseListRow({
        title: AppStrings.get(this.choiceProblem(id)),
        isEnabled: false,
        wrapTitle: true,
        showChevron: false,
      })
    } else {
      ConciseListRow({
        title: id,
        isEnabled: !this.selecting,
        wrapTitle: true,
        showChevron: false,
        trailingIcon: this.selectedModelId === id ? $r('sys.symbol.checkmark') : undefined,
        trailingIconColor: ThemeTokens.BRAND,
        trailingIconAction: () => {
          void this.pickModel(id)
        },
        action: () => {
          void this.pickModel(id)
        },
      })
    }
  }

  @Builder
  private ModelRows() {
    Repeat<string>(this.visibleModels)
      .each((row: RepeatItem<string>) => {
        ListItem() {
          Column() {
            this.ChoiceRow(row.item)
            if (row.index < this.visibleModels.length - 1) {
              ListRowDivider({ insetStart: ThemeTokens.SPACE_LG })
            }
          }.width('100%')
        }
      })
      .key((model: string) => model)
      .virtualScroll({ totalCount: this.visibleModels.length, reusable: false })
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
          if (this.visibleModels.length > 0) {
            GroupedListItemSection({ content: () => {
              this.ModelRows()
            } })
          } else if (this.directory.showSpinner || this.loadingConnection) {
            ListItem() {
              ProviderLoadingState({ expand: false })
            }
          } else if (this.connectionLoadFailed || this.directory.status === 'reader_translation_model_catalog_failed') {
            ListItem() {
              ProviderErrorState({
                message: this.connectionLoadFailed
                  ? $r('app.string.reader_translation_settings_load_failed') : AppStrings.get(this.directory.status),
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
                  this.ChoiceRow(modelId)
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
      $r('app.string.llm_binding_model'), this.search.slot(this.getUIContext()),
    ))
    .bindToScrollable([this.scroller])
    .backgroundColor($r('sys.color.ohos_id_color_sub_background'))
    .onBackPressed(() => this.selecting)
    .onReady((context: NavDestinationContext) => {
      const params: LlmModelPickerRouteParams | null =
        context.pathInfo.param as LlmModelPickerRouteParams | null
      if (params === null) {
        return
      }
      this.sourceProfileId = params.sourceProfileId
      this.selectedModelId = params.selectedModelId
      this.requireImage = params.requireImage
      this.onSelect = params.onSelect
      void this.loadAndFetch()
    })
  }
}
