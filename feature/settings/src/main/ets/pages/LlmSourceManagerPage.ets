import { common } from '@kit.AbilityKit'
import { HdsNavDestination } from '@kit.UIDesignKit'
import {
  AppStrings,
  CardEmptyState,
  ConciseListRow,
  GroupedListSection,
  LLM_SOURCE_TYPE_CODEX_OAUTH_EXPERIMENTAL,
  ListRowDivider,
  ProviderErrorState,
  ProviderLoadingState,
  LlmSourceProfile,
  LlmSourceProfileRepository,
  LlmSourceProfilesState,
  SecondaryListScaffold,
  ThemeTokens,
  connectLlmSourceProfiles,
  immersiveTitleBarAction,
  immersiveTitleBarWithActions,
} from 'shared'
import { LlmSourceDetailRouteParams, llmProviderIcon } from './LlmProviderUiHelper'

export { LlmSourceDetailRouteParams }

@ComponentV2
export struct LlmSourceManagerPage {
  @Local private sources: LlmSourceProfilesState = connectLlmSourceProfiles();
  @Param hideBackButton: boolean = false
  private scroller: Scroller = new Scroller();
  @Param stack: NavPathStack = new NavPathStack()

  private sourceDisplayName(sourceProfileId: string): string {
    return this.sources.findById(sourceProfileId)?.displayName ?? ''
  }

  private openSource(sourceProfileId: string): void {
    if (this.sources.loading || this.sources.loadFailed) {
      return
    }
    const params: LlmSourceDetailRouteParams = new LlmSourceDetailRouteParams()
    params.sourceProfileId = sourceProfileId
    this.stack.pushPathByName('llmSourceDetail', params)
  }

  private openNewSource(): void {
    this.openSource('')
  }

  @Builder
  private ProviderMark(id: string) {
    if (llmProviderIcon(id) !== undefined) {
      Image(llmProviderIcon(id))
        .width(22)
        .height(22)
        .objectFit(ImageFit.Contain)
    } else {
      SymbolGlyph($r('sys.symbol.cloud'))
        .fontSize(22)
        .fontColor([$r('sys.color.font_secondary')])
    }
  }

  build() {
    HdsNavDestination() {
      SecondaryListScaffold({
        scroller: this.scroller,
        bottomPadding: ThemeTokens.SPACE_XL,
        alwaysEnableEdgeSpring: true,
      }) {
        if (this.sources.loadFailed) {
          ListItem() {
            ProviderErrorState({
              message: $r('app.string.reader_translation_settings_load_failed'),
              expand: false,
              retryAction: () => {
                const context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext
                void LlmSourceProfileRepository.restore(context)
              },
            })
          }
        }
        if (this.sources.profiles.length === 0 && this.sources.loading) {
          ListItem() {
            ProviderLoadingState({ expand: false })
          }
        } else if (this.sources.profiles.length === 0 && !this.sources.loadFailed) {
          ListItem() {
            CardEmptyState({
              message: $r('app.string.llm_sources_empty'),
              expand: false,
            })
          }
        } else if (this.sources.profiles.length > 0) {
          ListItem() {
            GroupedListSection() {
              ForEach(
                this.sources.profiles,
                (profile: LlmSourceProfile, index: number) => {
                  if (index > 0) {
                    ListRowDivider()
                  }
                  ConciseListRow({
                    title: this.sourceDisplayName(profile.sourceProfileId),
                    wrapTitle: true,
                    isEnabled: !this.sources.loading && !this.sources.loadFailed,
                    prefixActsAsLeading: true,
                    prefixPaddingLeft: ThemeTokens.SPACE_MD,
                    prefixBuilderParam: () => {
                      this.ProviderMark(
                        profile.sourceType === LLM_SOURCE_TYPE_CODEX_OAUTH_EXPERIMENTAL
                          ? 'codex'
                          : profile.providerPresetId,
                      )
                    },
                    action: () => {
                      this.openSource(profile.sourceProfileId)
                    },
                  })
                },
                (profile: LlmSourceProfile) =>
                  `${profile.sourceProfileId}/${profile.sourceRevision}`,
              )
            }
          }
        }
      }
    }
    .bindToScrollable([this.scroller])
    .hideBackButton(this.hideBackButton)
    .titleBar(immersiveTitleBarWithActions(
      AppStrings.get('llm_sources_title'),
      [
        immersiveTitleBarAction(
          AppStrings.get('llm_source_add'),
          $r('sys.symbol.plus'),
          !this.sources.loading && !this.sources.loadFailed,
          () => {
            this.openNewSource()
          },
        ),
      ],
    ))
    .backgroundColor($r('sys.color.ohos_id_color_sub_background'))
  }
}
