import {
  AppStrings,
  CatalogPreferencesState,
  HomeSubtabState,
  HomeSourceVisualIndexState,
  HOME_SUBTAB_LATEST_UUID,
  HOME_SUBTAB_POPULAR_UUID,
  HomeSourceBridge,
  NhHomeSubtabProfile,
  NhSearchLanguage,
  NhSearchOptions,
  SafeModeState,
  SubTabBar,
  SubTabCapsuleSurface,
  ImmersiveMaterialSettingsState,
  connectImmersiveMaterialSettings,
  CutoutRect,
  LayoutSafeAreaState,
  connectLayoutSafeArea,
  viewportFromArea,
  SubTabStyleSettings,
  SubTabStyleState,
  connectSubTabStyle,
  SubtabTransitionBridge,
  SUBTAB_TRANSITION_SCOPE_HOME,
  TabItem,
  ThemeDisplayState,
  ThemeTokens,
  connectCatalogPreferences,
  connectHomeSubtabs,
  connectHomeSourceVisualIndex,
  connectSafeMode,
  connectThemeDisplay,
} from 'shared'

/**
 * The unified Home source selector, pinned by Index in HDS `bottomBuilder`.
 * It intentionally contains no remote state: RetainedSubtabHost owns the
 * native transition and each retained source page owns its data lifecycle.
 */
@ComponentV2
export struct HomeSourceBar {
  @Local tabStyle: SubTabStyleState = connectSubTabStyle()
  @Local safeMode: SafeModeState = connectSafeMode()
  @Local homeSubtabs: HomeSubtabState = connectHomeSubtabs()
  @Local visual: HomeSourceVisualIndexState = connectHomeSourceVisualIndex()
  @Local catalogPreferences: CatalogPreferencesState = connectCatalogPreferences()
  @Local themeDisplay: ThemeDisplayState = connectThemeDisplay()

  private latestTabTitle(): string {
    const sort: string = NhSearchOptions.sortLabel(this.catalogPreferences.browseSort)
    if (this.catalogPreferences.browseLanguage === NhSearchLanguage.ALL) {
      return sort
    }
    const language: string = NhSearchOptions.languageLabel(this.catalogPreferences.browseLanguage)
    return `${sort}（${language}）`
  }

  private tabs(): TabItem[] {
    const tabs: TabItem[] = []
    this.homeSubtabs.visibleProfiles().forEach((profile: NhHomeSubtabProfile): void => {
      if (profile.uuid === HOME_SUBTAB_LATEST_UUID) {
        tabs.push(new TabItem(profile.uuid, this.latestTabTitle()))
      } else if (profile.uuid === HOME_SUBTAB_POPULAR_UUID) {
        tabs.push(new TabItem(profile.uuid, AppStrings.get('home_source_popular')))
      } else {
        tabs.push(new TabItem(profile.uuid, profile.name))
      }
    })
    return tabs
  }

  private selectedIndex(): number {
    const items: TabItem[] = this.tabs()
    for (let index: number = 0; index < items.length; index++) {
      if (items[index].key === this.homeSubtabs.selectedUuid) {
        return index
      }
    }
    return 0
  }

  /** Keep the cached HDS bottomBuilder subscribed to effective theme changes. */
  private themeTracked(color: ResourceColor): ResourceColor {
    return this.themeDisplay.effectiveDark ? color : color
  }

  @Local private viewport: CutoutRect | undefined = undefined
  @Local private layout: LayoutSafeAreaState = connectLayoutSafeArea()
  @Local private immersiveMaterial: ImmersiveMaterialSettingsState = connectImmersiveMaterialSettings()

  private isCapsule(): boolean {
    return SubTabStyleSettings.isCapsule(this.tabStyle.style)
  }

  build() {
    Row() {
      SubTabBar({
        tabs: this.tabs(),
        fadeCapsuleEdges: !this.safeMode.restricted(),
        visualIndex: this.visual.value,
        selectedIndex: this.selectedIndex(),
        onSelect: (index: number): void => {
          const items: TabItem[] = this.tabs()
          if (index < 0 || index >= items.length || items[index].key === this.homeSubtabs.selectedUuid) {
            return
          }
          SubtabTransitionBridge.request(SUBTAB_TRANSITION_SCOPE_HOME, items[index].key)
        },
      })
        .layoutWeight(1)
      if (!this.safeMode.restricted()) {
        Button({ type: ButtonType.Circle }) {
          SymbolGlyph($r('sys.symbol.list_square'))
            .fontSize(ThemeTokens.FONT_SIZE_TITLE)
            .fontColor([this.themeTracked($r('sys.color.font_secondary'))])
        }
        .width(28)
        .height(28)
        .margin({
          left: this.isCapsule() ? 0 : ThemeTokens.SPACE_XS,
          right: this.isCapsule() ? ThemeTokens.SPACE_MD : ThemeTokens.SPACE_SM,
        })
        .attributeModifier(new SubTabCapsuleSurface(this.isCapsule(), this.immersiveMaterial.level))
        .backgroundColor(this.isCapsule() ? this.themeTracked(SubTabCapsuleSurface.fill()) : Color.Transparent)
        .alignSelf(SubTabStyleSettings.isCapsule(this.tabStyle.style) ? ItemAlign.Center : ItemAlign.Start)
        .offset({ y: SubTabStyleSettings.isCapsule(this.tabStyle.style) ? 0 : -2 })
        .onClick((): void => {
          HomeSourceBridge.requestManageSubtabs()
        })
      }
    }
    .width('100%')
    .height('100%')
    .padding(this.viewport ? this.layout.sidePadding(0, this.viewport, false) : { left: 0, right: 0 })
    .onAreaChange((_old: Area, area: Area): void => { this.viewport = viewportFromArea(area) })
    .alignItems(VerticalAlign.Center)
  }
}

@Builder
export function HomeSourceBarCCBuilder(_arg: Object) {
  HomeSourceBar()
}
