import { FeedCardRig } from './GalleryFeedMotionRig'
import { GalleryHeadingFlight, connectGalleryDetailTransition, GalleryDetailTransitionState } from '../state/GalleryDetailTransitionState'
import { NhGallerySummary, NhTag } from '../model/NhGallery'
import { ThemeTokens } from '../theme/ThemeTokens'
import { AppStrings } from '../i18n/AppStrings'
import { NhLocalUserTagService } from '../services/NhLocalUserTagService'
import { CoverBackgroundState, connectCoverBackground } from '../state/CoverBackgroundState'
import { BrowsePresentationState, connectBrowsePresentation } from '../state/BrowsePresentationState'
import { connectLocalUserTags, NhLocalUserTagState } from '../state/NhLocalUserTagState'
import {
  TagTranslationSettingsState,
  connectTagTranslationSettings,
} from '../state/TagTranslationSettingsState'
import { EhImageKnifeImage } from './EhImageKnifeImage'
import { GalleryThumbnail } from './GalleryThumbnail'
import {
  EH_IMAGE_PRIORITY_LOW,
  EH_THUMBNAIL_CONNECT_TIMEOUT_MS,
  EH_THUMBNAIL_READ_TIMEOUT_MS,
} from '../services/ImagePipelineTypes'
import {
  GalleryLanguageCornerBadge,
  galleryLanguageCornerBadgeText,
} from './GalleryLanguageCornerBadge'
const WATERFALL_TAG_LIMIT: number = 8
const WATERFALL_COMPACT_TAG_STRIP_HEIGHT: number = 24
const WATERFALL_NO_TEXT_SHADOWS: Array<ShadowOptions> = []
const WATERFALL_COMPACT_TAG_TEXT_SHADOWS: Array<ShadowOptions> = [{
  radius: 2,
  color: '#CC000000',
  offsetX: 0,
  offsetY: 0,
}]

/**
 * Compact WaterFlow cards keep a different overlay subtree from CoverWall and
 * must not reuse each other's cached component instances.
 *
 * The current v2 summary already carries names resolved by the collection
 * catalog. This component renders them only in its compact, one-line overlay
 * grammar; it never issues per-card tag requests.
 */
export function galleryWaterfallCompactReuseId(gallery: NhGallerySummary): string {
  const imageShape: string = gallery.thumbnailUrl.length > 0 ? 'image' : 'no_image'
  const tagShape: string = gallery.tags.length > 0 ? 'tags' : 'no_tags'
  const languageShape: string = galleryLanguageCornerBadgeText(gallery.languageCode()).length > 0
    ? 'language'
    : 'plain'
  return `waterfall_compact_${imageShape}_${tagShape}_${languageShape}`
}

/**
 * Reduced-data counterpart of NextE's `GalleryWaterfallCard(compact: true)`.
 *
 * Like NextE, the card uses the source cover ratio as its WaterFlow height and
 * keeps title metadata directly on an image-gradient overlay. Missing summary
 * fields (category, rating and user metadata) remain absent instead of being
 * guessed or fetched from a card. Local user-tag colours are resolved from
 * the shared in-memory index without per-card requests.
 */
@ReusableV2
@ComponentV2
export struct GalleryWaterfallCompactCard {
  @Require @Param gallery: NhGallerySummary
  @Param selected: boolean = false
  @Param hideCompactTags: boolean = false
  @Param captionOnly: boolean = false
  @Param titleMoving: boolean = false
  @Param rigFields: FeedCardRig | undefined = undefined
  @Param reorderKey: string = ''
  @Local titleRoute: GalleryDetailTransitionState = connectGalleryDetailTransition()
  private headingController: TextController = new TextController()
  private headingId(): string {
    if (!this.transitionCoverId) return ''
    const flight = this.titleRoute.heading
    const id = this.transitionCoverId + '-heading'
    return flight.source === id && flight.text !== this.gallery.displayTitle() ? '' : id
  }
  @Param transitionCoverId: string = ''
  @Local hasThumbnailError: boolean = false
  @Local coverBackground: CoverBackgroundState = connectCoverBackground()
  @Local browsePresentation: BrowsePresentationState = connectBrowsePresentation()
  @Local tagTranslationSettings: TagTranslationSettingsState = connectTagTranslationSettings()
  @Local localUserTags: NhLocalUserTagState = connectLocalUserTags()
  private tagScroller: Scroller = new Scroller()
  @Event onOpen?: (galleryId: number) => void

  @Monitor('gallery')
  onGalleryChanged(): void {
    this.hasThumbnailError = false
    try {
      this.tagScroller.scrollTo({ xOffset: 0, yOffset: 0 })
    } catch (_error) {
    }
  }

  private coverRatio(): number {
    if (this.gallery.thumbnailWidth <= 0 || this.gallery.thumbnailHeight <= 0) {
      return ThemeTokens.GALLERY_GRID_COVER_RATIO
    }
    // Compact Waterfall intentionally preserves the source ratio rather than
    // clamping it like CoverWall. That is the source of its masonry rhythm.
    return this.gallery.thumbnailWidth / this.gallery.thumbnailHeight
  }

  private accessibilityLabel(): string {
    return AppStrings.format('gallery_card_a11y', [
      this.gallery.displayTitle(),
      AppStrings.format('gallery_meta_pages', [this.gallery.pageCount.toString()]),
    ])
  }

  private shouldBlurLetterboxBackground(): boolean {
    return this.coverBackground.blurLetterboxBackground &&
      this.gallery.thumbnailUrl.length > 0 &&
      !this.hasThumbnailError
  }

  private transitionCoverBackgroundId(): string {
    return this.transitionCoverId.length > 0 ? `${this.transitionCoverId}-background` : ''
  }


  private displayLabel(tag: NhTag): string {
    const translated: string = tag.displayName.trim()
    return this.tagTranslationSettings.enabled &&
      this.browsePresentation.showTranslatedTagLabels && translated.length > 0
      ? translated
      : tag.name
  }

  private tagAt(index: number): NhTag | undefined {
    const revision: number = this.localUserTags.revision
    const ordered: NhTag[] = revision >= 0
      ? NhLocalUserTagService.orderedTags(this.gallery.tags)
      : []
    if (
      !this.browsePresentation.showGalleryTags ||
      index < 0 ||
      index >= WATERFALL_TAG_LIMIT ||
      index >= ordered.length
    ) {
      return undefined
    }
    const tag: NhTag = ordered[index]
    return this.displayLabel(tag).trim().length > 0 ? tag : undefined
  }

  private tagLabelAt(index: number): string {
    const tag: NhTag | undefined = this.tagAt(index)
    return tag === undefined ? '' : this.displayLabel(tag)
  }

  private compactTagHasCustomColorAt(index: number): boolean {
    const tag: NhTag | undefined = this.tagAt(index)
    return tag !== undefined && NhLocalUserTagService.colorCode(tag.id).length > 0
  }

  private compactTagTextColorAt(index: number): ResourceColor {
    const tag: NhTag | undefined = this.tagAt(index)
    if (tag === undefined || NhLocalUserTagService.colorCode(tag.id).length === 0) {
      return ThemeTokens.TEXT_ON_BRAND
    }
    return NhLocalUserTagService.compactTextColor(tag.id)
  }

  private compactTagFontWeightAt(index: number): FontWeight {
    return this.compactTagHasCustomColorAt(index) ? FontWeight.Medium : FontWeight.Normal
  }

  private compactTagTextShadowsAt(index: number): Array<ShadowOptions> {
    return this.compactTagHasCustomColorAt(index)
      ? WATERFALL_COMPACT_TAG_TEXT_SHADOWS
      : WATERFALL_NO_TEXT_SHADOWS
  }

  @Builder
  private CompactTagTextAt(index: number) {
    if (this.tagAt(index) !== undefined) {
      Column() {
        Text(this.tagLabelAt(index))
        .id(this.reorderKey ? this.reorderKey + ':chip' + index : '')
        .attributeModifier(this.rigFields?.tags[index])
          .fontSize(ThemeTokens.FONT_SIZE_CAPTION)
          .fontColor(this.compactTagTextColorAt(index))
          .fontWeight(this.compactTagFontWeightAt(index))
          .textShadow(this.compactTagTextShadowsAt(index))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .lineHeight(ThemeTokens.TAG_LINE_HEIGHT)
      }
      .height(ThemeTokens.TAG_LINE_HEIGHT)
      .justifyContent(FlexAlign.Center)
      .clip(true)
    }
  }

  @Builder
  private CompactTags() {
    if (this.browsePresentation.showGalleryTags && this.gallery.tags.length > 0) {
      Scroll(this.tagScroller) {
        Row({ space: ThemeTokens.SPACE_XS }) {
          this.CompactTagTextAt(0)
          this.CompactTagTextAt(1)
          this.CompactTagTextAt(2)
          this.CompactTagTextAt(3)
          this.CompactTagTextAt(4)
          this.CompactTagTextAt(5)
          this.CompactTagTextAt(6)
          this.CompactTagTextAt(7)
        }
        .alignItems(VerticalAlign.Center)
      }
      .scrollable(ScrollDirection.Horizontal)
      .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: true })
      // Keep handing continued drags to the pager at either edge. Spring motion alone must never select a tab.
      .nestedScroll({
        scrollForward: NestedScrollMode.SELF_FIRST,
        scrollBackward: NestedScrollMode.SELF_FIRST,
      })
      .scrollBar(BarState.Off)
      .align(Alignment.Start)
      .width('100%')
      .height(WATERFALL_COMPACT_TAG_STRIP_HEIGHT)
      .renderGroup(true)
    }
  }

  @Builder
  private Cover() {
    Stack({ alignContent: Alignment.Center }) {
      if (this.shouldBlurLetterboxBackground()) {
        EhImageKnifeImage({
          src: this.gallery.thumbnailUrl,
          widthValue: '100%',
          heightValue: '100%',
          objectFit: ImageFit.Cover,
          priority: EH_IMAGE_PRIORITY_LOW,
          connectTimeoutMs: EH_THUMBNAIL_CONNECT_TIMEOUT_MS,
          readTimeoutMs: EH_THUMBNAIL_READ_TIMEOUT_MS,
        })
          .id(this.transitionCoverBackgroundId())
          .blur(ThemeTokens.COVER_BG_BLUR_RADIUS)
          .renderGroup(true)
      }
      GalleryThumbnail({
        src: this.gallery.thumbnailUrl,
        widthValue: '100%',
        heightValue: '100%',
        objectFit: ImageFit.Contain,
        surfaceId: this.transitionCoverId,
        onErrorStateChange: (failed: boolean): void => {
          this.hasThumbnailError = failed
        },
      })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(ThemeTokens.COVER_PLACEHOLDER)
    .brightness(this.selected ? 0.86 : 1)
  }

  @Builder
  private BottomOverlay() {
    Column({ space: ThemeTokens.SPACE_XS }) {
      if (!this.hideCompactTags) {
        this.CompactTags()
      }
      Text(this.gallery.displayTitle(), { controller: this.headingController })
        .onAppear((): void => {
          if (this.transitionCoverId) GalleryHeadingFlight.layouts.set(this.headingController, (): string => this.headingId())
        })
        .onDisAppear((): void => { GalleryHeadingFlight.layouts.delete(this.headingController) })
        .id(this.headingId() || (this.reorderKey ? this.reorderKey + ':title' : ''))
        .visibility(this.titleMoving || (this.titleRoute.heading.omit.length > 0 &&
          this.titleRoute.heading.omit === this.headingId()) ? Visibility.Hidden : Visibility.Visible)
        .attributeModifier(this.rigFields?.title)
        .fontSize(ThemeTokens.FONT_SIZE_BODY)
        .fontColor(ThemeTokens.TEXT_ON_BRAND)
        .fontWeight(FontWeight.Medium)
        .lineHeight(ThemeTokens.LINE_HEIGHT_BODY)
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({
      left: ThemeTokens.SPACE_SM,
      right: ThemeTokens.SPACE_SM,
      top: ThemeTokens.SPACE_XL,
      bottom: ThemeTokens.SPACE_SM,
    })
    .linearGradient({
      direction: GradientDirection.Bottom,
      colors: [
        [Color.Transparent, 0.0],
        [ThemeTokens.OVERLAY_SCRIM, 1.0],
      ],
    })
  }

  build() {
    if (this.captionOnly) {
      this.BottomOverlay()
    } else {
      this.StandaloneCard()
    }
  }

  @Builder
  private StandaloneCard() {
    Stack({ alignContent: Alignment.BottomStart }) {
      this.Cover()
      this.BottomOverlay()
      GalleryLanguageCornerBadge({ languageCode: this.gallery.languageCode() })
        .position({ right: 0, top: 0 })
    }
    .width('100%')
    .aspectRatio(this.coverRatio())
    .borderRadius(ThemeTokens.RADIUS_CARD)
    .backgroundColor(this.selected ? $r('app.color.navigation_item_selected') : ThemeTokens.CARD_BACKGROUND)
    .clip(true)
    .accessibilityText(this.accessibilityLabel())
    .onClick((): void => {
      if (this.onOpen) {
        this.onOpen(this.gallery.id)
      }
    })
  }
}
