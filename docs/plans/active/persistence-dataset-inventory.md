# Persistence Dataset Inventory

Status: active contract source.

Every Preferences key, RDB table, and filesystem persistence owner must have an explicit backup
decision. `plaintext` is included in ordinary backup, `encrypted-only` only in password-encrypted
backup, `localData` through the structured local-data section, and `excluded` never through app-data
backup. Cache/output exclusions are intentional, not omissions.

## Preferences stores

| Owner | Class | Backup | Sync | Notes |
| --- | --- | --- | --- | --- |
| `shared/src/main/ets/services/AppReleaseService.ets#APP_RELEASES_STORE` | store | excluded | excluded | Store name only |
| `shared/src/main/ets/services/LlmSourceSecretVault.ets#SECRET_STORE` | store | excluded | excluded | HUKS vault store name |
| `shared/src/main/ets/services/NhAccountSessionService.ets#ACCOUNT_STATE_STORE` | store | excluded | excluded | Derived account runtime markers |
| `shared/src/main/ets/services/ToriiCreditsService.ets#TORII_STORE` | store | excluded | excluded | Mixed Torii settings/secret/cache store |
| `shared/src/main/ets/services/ToriiWholePageSecretStore.ets#TORII_STORE` | store | excluded | excluded | Mixed Torii settings/secret/cache store |
| `shared/src/main/ets/settings/AccountListSettings.ets#ACCOUNT_STORE` | store | excluded | excluded | Store name only |
| `shared/src/main/ets/settings/ActionAlignmentSettings.ets#LAYOUT_STORE` | store | excluded | excluded | Store name only |
| `shared/src/main/ets/settings/AppColorFavoritesSettings.ets#APPEARANCE_STORE` | store | excluded | excluded | Store name only |
| `shared/src/main/ets/settings/BackGuardSettings.ets#BACK_GUARD_STORE` | store | excluded | excluded | Store name only |
| `shared/src/main/ets/settings/TranslationKeys.ets#VISUAL_STORE` | store | excluded | excluded | Shared configuration and credential store |
| `shared/src/main/ets/settings/TranslationKeys.ets#CACHE_STORE` | store | excluded | excluded | Device-local provider observations |
| `shared/src/main/ets/settings/CommentTranslationSettings.ets#SETTINGS_STORE` | store | excluded | excluded | Store name only |
| `shared/src/main/ets/settings/CoverBackgroundSettings.ets#LAYOUT_STORE` | store | excluded | excluded | Store name only |
| `shared/src/main/ets/settings/DiagnosticsSettings.ets#DIAGNOSTICS_STORE` | store | excluded | excluded | Store name only |
| `shared/src/main/ets/settings/GalleryDetailTransitionSettings.ets#LAYOUT_STORE` | store | excluded | excluded | Store name only |
| `shared/src/main/ets/settings/GalleryTitleSettings.ets#LAYOUT_STORE` | store | excluded | excluded | Store name only |
| `shared/src/main/ets/settings/HomeTabSettings.ets#LAYOUT_STORE` | store | excluded | excluded | Store name only |
| `shared/src/main/ets/settings/ImmersiveMaterialSettings.ets#APPEARANCE_STORE` | store | excluded | excluded | Store name only |
| `shared/src/main/ets/settings/LanguageSettings.ets#APPEARANCE_STORE` | store | excluded | excluded | Store name only |
| `shared/src/main/ets/settings/MangaRenderingServiceSettings.ets#RENDERING_SERVICE_STORE` | store | excluded | excluded | Store name only |
| `shared/src/main/ets/settings/NhClipboardLinkSettings.ets#LAYOUT_STORE` | store | excluded | excluded | Store name only |
| `shared/src/main/ets/settings/ReadButtonStyleSettings.ets#LAYOUT_STORE` | store | excluded | excluded | Store name only |
| `shared/src/main/ets/settings/ReaderLayoutPresets.ets#STORE_NAME` | store | excluded | excluded | Existing nextn_settings store |
| `shared/src/main/ets/settings/ReaderGallerySettings.ets#STORE_NAME` | store | excluded | excluded | Existing nextn_settings store |
| `shared/src/main/ets/constants/StorageKeys.ets#STORE_SETTINGS` | store | excluded | excluded | Existing nextn_settings store for reader preferences |
| `shared/src/main/ets/settings/MotionSettings.ets#nextn_layout` | store | excluded | excluded | Existing layout store |
| `shared/src/main/ets/state/ReaderDisplayState.ets#STORE_NAME` | store | excluded | excluded | Existing nextn_settings store |
| `shared/src/main/ets/settings/ReaderImageCacheSettings.ets#STORE_NAME` | store | excluded | excluded | Store name only |
| `shared/src/main/ets/settings/SafeModeSettings.ets#SAFE_MODE_STORE` | store | excluded | excluded | Store name only |
| `shared/src/main/ets/settings/ScreenOrientationSettings.ets#SCREEN_ORIENTATION_STORE` | store | excluded | excluded | Store name only |
| `shared/src/main/ets/settings/SearchTranslationSettings.ets#SETTINGS_STORE` | store | excluded | excluded | Store name only |
| `shared/src/main/ets/settings/SyncSettings.ets#SYNC_STORE` | store | excluded | excluded | Store name only |
| `shared/src/main/ets/settings/TabletLayoutSettings.ets#TABLET_LAYOUT_STORE` | store | excluded | excluded | Store name only |
| `shared/src/main/ets/settings/TagTranslationSettings.ets#SETTINGS_STORE` | store | excluded | excluded | Store name only |
| `shared/src/main/ets/settings/TextTranslationPromptProfileRepository.ets#SETTINGS_STORE` | store | excluded | excluded | Store name only |
| `shared/src/main/ets/settings/ThemeColorSettings.ets#APPEARANCE_STORE` | store | excluded | excluded | Store name only |
| `shared/src/main/ets/settings/ThemeSettings.ets#APPEARANCE_STORE` | store | excluded | excluded | Store name only |
| `shared/src/main/ets/settings/TranslationKeys.ets#SOURCE_STORE` | store | excluded | excluded | Store name only |
| `shared/src/main/ets/storage/NhCloudBlacklistRepository.ets#BLACKLIST_STORE` | store | excluded | excluded | Store name only |
| `entry/src/ohosTest/ets/test/TextTranslationPromptProfiles.test.ets#SETTINGS_STORE` | store | excluded | excluded | Test mirror of the production prompt-profile store |

## Preferences keys

| Owner | Class | Backup | Sync | Notes |
| --- | --- | --- | --- | --- |
| `shared/src/main/ets/services/AppReleaseService.ets#APP_RELEASES_CACHE_KEY` | remote-cache | excluded | excluded | Regenerable GitHub release cache |
| `shared/src/main/ets/services/LlmSourceSecretVault.ets#SECRET_ENVELOPE_KEY` | secret | encrypted-only | excluded | API keys and Codex OAuth records re-wrapped by target HUKS |
| `shared/src/main/ets/services/LlmSourceSecretVault.ets#PENDING_PROFILES_KEY` | recovery | excluded | excluded | Interrupted profile write undo record on this device only |
| `shared/src/main/ets/services/NhAccountSessionService.ets#ACCOUNT_PRESENT_KEY` | derived-runtime | excluded | excluded | Rebuilt from sealed sessions |
| `shared/src/main/ets/services/NhAccountSessionService.ets#AUTH_REFRESH_RETRY_AT_KEY` | runtime | excluded | excluded | Server cooldown timestamp |
| `shared/src/main/ets/services/ToriiCreditsService.ets#TORII_CREDITS_CACHE_KEY` | volatile-cache | excluded | excluded | API-key-scoped balance cache |
| `shared/src/main/ets/services/ToriiWholePageSecretStore.ets#TORII_CREDENTIAL_KEY` | secret | encrypted-only | excluded | Torii API credential |
| `shared/src/main/ets/settings/AccountListSettings.ets#ACCOUNT_IDS_KEY` | account-secret | encrypted-only | excluded | Saved account ownership list |
| `shared/src/main/ets/settings/AccountListSettings.ets#ACTIVE_ACCOUNT_ID_KEY` | account-secret | encrypted-only | excluded | Active saved-account identity |
| `shared/src/main/ets/settings/ActionAlignmentSettings.ets#ACTION_ALIGNMENT_MODE_KEY` | setting | plaintext | excluded | Action placement |
| `shared/src/main/ets/settings/AppColorFavoritesSettings.ets#FAVORITES_KEY` | setting | plaintext | excluded | Theme favorites |
| `shared/src/main/ets/settings/BackGuardSettings.ets#BACK_GUARD_ENABLED_KEY` | setting | plaintext | excluded | Home double-back exit guard toggle |
| `shared/src/main/ets/settings/TranslationKeys.ets#COMIC_TRANSLATION_ACTIVE_CONFIGURATION_ID` | setting | plaintext | excluded | Active configuration id |
| `shared/src/main/ets/settings/TranslationKeys.ets#COMIC_TRANSLATION_CONFIGURATIONS` | setting | plaintext | excluded | Named routes, endpoints, languages and model bindings without credentials |
| `shared/src/main/ets/settings/TranslationKeys.ets#COMIC_TRANSLATION_CONFIGURATION_SECRETS` | secret | encrypted-only | excluded | Per-configuration Torii, Koharu and Web credentials |
| `shared/src/main/ets/settings/TranslationKeys.ets#COMIC_TRANSLATION_KOHARU_TOKEN` | secret | encrypted-only | excluded | Koharu bearer token |
| `shared/src/main/ets/settings/TranslationKeys.ets#COMIC_TRANSLATION_KOHARU_URL` | setting | plaintext | excluded | Koharu url |
| `shared/src/main/ets/settings/TranslationKeys.ets#COMIC_TRANSLATION_MULTIMODAL_ASSIST` | setting | plaintext | excluded | Multimodal assist |
| `shared/src/main/ets/settings/TranslationKeys.ets#COMIC_TRANSLATION_RENDER_SERVICE_CREDENTIAL` | secret | encrypted-only | excluded | Manga Translator UI Web account |
| `shared/src/main/ets/settings/TranslationKeys.ets#COMIC_TRANSLATION_RENDER_SERVICE_URL` | setting | plaintext | excluded | Manga Translator UI endpoint |
| `shared/src/main/ets/settings/TranslationKeys.ets#COMIC_TRANSLATION_SOURCE_LANGUAGE` | setting | plaintext | excluded | Source language |
| `shared/src/main/ets/settings/TranslationKeys.ets#COMIC_TRANSLATION_TARGET_LANGUAGE` | setting | plaintext | excluded | Target language |
| `shared/src/main/ets/settings/TranslationKeys.ets#COMIC_TRANSLATION_TORII_FONT` | setting | plaintext | excluded | Torii font |
| `shared/src/main/ets/settings/TranslationKeys.ets#COMIC_TRANSLATION_TORII_LEGACY_BILLING_MODE` | retired-tombstone | excluded | excluded | Deleted on load |
| `shared/src/main/ets/settings/TranslationKeys.ets#COMIC_TRANSLATION_TORII_LEGACY_BYOK_MODEL` | retired-tombstone | excluded | excluded | Deleted on load |
| `shared/src/main/ets/settings/TranslationKeys.ets#COMIC_TRANSLATION_TORII_LEGACY_BYOK_PROVIDER` | retired-tombstone | excluded | excluded | Deleted on load |
| `shared/src/main/ets/settings/TranslationKeys.ets#COMIC_TRANSLATION_TORII_LEGACY_BYOK_SOURCE_PROFILE` | retired-tombstone | excluded | excluded | Deleted on load |
| `shared/src/main/ets/settings/TranslationKeys.ets#COMIC_TRANSLATION_TORII_MODEL` | setting | plaintext | excluded | Torii model |
| `shared/src/main/ets/settings/TranslationKeys.ets#COMIC_TRANSLATION_VISUAL_ROUTE` | setting | plaintext | excluded | Local, original sidecar, Torii, Koharu or Manga Translator UI |
| `shared/src/main/ets/settings/CommentTranslationSettings.ets#KEY_ENABLED` | setting | plaintext | excluded | Comment translation switch |
| `shared/src/main/ets/settings/CommentTranslationSettings.ets#KEY_FREE_ONLY` | setting | plaintext | excluded | Built-in Bing route preference |
| `shared/src/main/ets/settings/CommentTranslationSettings.ets#KEY_AUTO` | setting | plaintext | excluded | Auto translation |
| `shared/src/main/ets/settings/CommentTranslationSettings.ets#KEY_DISPLAY_MODE` | setting | plaintext | excluded | Translation display mode |
| `shared/src/main/ets/settings/CoverBackgroundSettings.ets#COVER_BACKGROUND_BLUR_KEY` | setting | plaintext | excluded | Cover blur |
| `shared/src/main/ets/settings/DiagnosticsSettings.ets#DIAGNOSTICS_ENABLED_KEY` | setting | plaintext | excluded | Diagnostics opt-in |
| `shared/src/main/ets/settings/DiagnosticsSettings.ets#DIAGNOSTICS_MIN_LEVEL_KEY` | setting | plaintext | excluded | Diagnostics level |
| `shared/src/main/ets/settings/GalleryDetailTransitionSettings.ets#DETAIL_MODE_KEY` | setting | plaintext | excluded | List-to-detail transition mode |
| `shared/src/main/ets/settings/GalleryDetailTransitionSettings.ets#LEGACY_DETAIL_ENABLED_KEY` | migration | plaintext | excluded | Legacy transition switch migration source |
| `shared/src/main/ets/settings/GalleryDetailTransitionSettings.ets#READER_THUMBNAIL_ENABLED_KEY` | setting | plaintext | excluded | Thumbnail-to-Reader transition switch |
| `shared/src/main/ets/settings/GalleryTitleSettings.ets#GALLERY_TITLE_JAPANESE_PRIMARY_KEY` | setting | plaintext | excluded | Title preference |
| `shared/src/main/ets/settings/HomeTabSettings.ets#HOME_TAB_AUTO_HIDE_KEY` | setting | plaintext | excluded | Tab behavior |
| `shared/src/main/ets/settings/ImmersiveMaterialSettings.ets#IMMERSIVE_MATERIAL_LEVEL_KEY` | setting | plaintext | excluded | Material preference |
| `shared/src/main/ets/settings/SubTabStyleSettings.ets#APPEARANCE_STORE` | store | excluded | excluded | Store name only |
| `shared/src/main/ets/settings/SubTabStyleSettings.ets#SUBTAB_STYLE_KEY` | setting | plaintext | excluded | Capsule default; preserve explicit underline |
| `shared/src/main/ets/settings/LanguageSettings.ets#LANGUAGE_KEY` | setting | plaintext | excluded | App language |
| `shared/src/main/ets/settings/MangaRenderingServiceSettings.ets#BASE_URL_KEY` | setting | plaintext | excluded | Rendering endpoint |
| `shared/src/main/ets/settings/MangaRenderingServiceSettings.ets#DETECTION_PROFILE_KEY` | setting | plaintext | excluded | Detector profile |
| `shared/src/main/ets/settings/MangaRenderingServiceSettings.ets#INPAINTING_PROFILE_KEY` | setting | plaintext | excluded | Inpainting profile |
| `shared/src/main/ets/settings/MangaRenderingServiceSettings.ets#ENABLED_KEY` | setting | plaintext | excluded | Rendering service switch |
| `shared/src/main/ets/settings/NhClipboardLinkSettings.ets#ENABLED_KEY` | device-consent | excluded | excluded | Device-local consent |
| `shared/src/main/ets/settings/NhClipboardLinkSettings.ets#CHANGE_COUNT_KEY` | runtime | excluded | excluded | Device clipboard cursor |
| `shared/src/main/ets/settings/ReadButtonStyleSettings.ets#READ_BUTTON_STYLE_KEY` | setting | plaintext | excluded | Reader action style |
| `shared/src/main/ets/services/ReaderPresentationService.ets#reader.ext.v1.*` | setting | plaintext | excluded | Spacing, continuous width and turn distance, enhancement input, persistent indicators. Legacy reader_settings remains authoritative for existing fields. |
| `shared/src/main/ets/settings/ReaderGallerySettings.ets#reader.gallery.v1.*` | setting | plaintext | excluded | Per-gallery layout, controls, display and paper overrides. The backup-only reader.overrideCount.v1 distinguishes an empty set from a legacy snapshot. |
| `shared/src/main/ets/settings/ReaderGallerySettings.ets#FAVORITE_KEY` | setting | plaintext | excluded | reader.favoriteSettings.v1 quick settings order |
| `shared/src/main/ets/settings/ReaderGallerySettings.ets#IMAGE_HOLD_KEY` | setting | plaintext | excluded | reader.ext.v1.imageLongPressEnabled defaults to true in older backups. Per-gallery overrides follow reader.gallery.v1.*. |
| `shared/src/main/ets/settings/ReaderLayoutPresets.ets#READER_PRESETS_KEY` | setting | plaintext | excluded | reader.layoutPresets.v1 count and ordered records, restored as a group. Rollback retains absent keys. |
| `shared/src/main/ets/constants/StorageKeys.ets#READER_CONTINUATION_ENABLED` | setting | plaintext | excluded | reading.continuationEnabled. Incoming page and route state remain in memory. |
| `shared/src/main/ets/settings/MotionSettings.ets#animation_speed` | setting | plaintext | excluded | Animation speed in nextn_layout |
| `shared/src/main/ets/settings/MotionSettings.ets#layout_motion` | setting | plaintext | excluded | Layout transition in nextn_layout. TestLayoutIsolation, fold state and session HD are memory-only. |
| `shared/src/main/ets/state/ReaderDisplayState.ets#KEY_DISPLAY_SETTINGS` | setting | plaintext | excluded | Reader display filters and brightness; transient previews are not stored |
| `shared/src/main/ets/settings/ReaderImageCacheSettings.ets#KEY_LIMIT_MB` | setting | plaintext | excluded | Cache size preference, not cache content |
| `shared/src/main/ets/settings/SafeModeSettings.ets#SAFE_MODE_UNLOCKED_KEY` | runtime | excluded | excluded | Device-local restricted-build escape marker |
| `shared/src/main/ets/settings/ScreenOrientationSettings.ets#SCREEN_ORIENTATION_KEY` | setting | plaintext | excluded | Orientation policy |
| `shared/src/main/ets/settings/SearchTranslationSettings.ets#KEY_TRANSLATE_ENABLED` | setting | plaintext | excluded | Search translation display policy |
| `shared/src/main/ets/settings/SyncSettings.ets#KEY_WEBDAV_URL` | credential-group | encrypted-only | excluded | Atomic WebDAV group |
| `shared/src/main/ets/settings/SyncSettings.ets#KEY_WEBDAV_USERNAME` | credential-group | encrypted-only | excluded | Atomic WebDAV group |
| `shared/src/main/ets/settings/SyncSettings.ets#KEY_WEBDAV_ENABLED` | credential-group | encrypted-only | excluded | Atomic WebDAV group |
| `shared/src/main/ets/settings/SyncSettings.ets#KEY_WEBDAV_PASSWORD` | credential-group | encrypted-only | excluded | Atomic WebDAV group |
| `shared/src/main/ets/settings/SyncSettings.ets#KEY_DATASET_READ_PROGRESS` | setting | plaintext | excluded | Sync selection |
| `shared/src/main/ets/settings/SyncSettings.ets#KEY_DATASET_VIEWED_HISTORY` | setting | plaintext | excluded | Sync selection |
| `shared/src/main/ets/settings/SyncSettings.ets#KEY_DATASET_SEARCH_HISTORY` | setting | plaintext | excluded | Sync selection |
| `shared/src/main/ets/settings/SyncSettings.ets#KEY_DATASET_QUICK_SEARCHES` | setting | plaintext | excluded | Sync selection |
| `shared/src/main/ets/settings/SyncSettings.ets#KEY_DATASET_HOME_SUBTABS` | setting | plaintext | excluded | Sync selection |
| `shared/src/main/ets/settings/SyncSettings.ets#KEY_DATASET_LOCAL_USER_TAGS` | setting | plaintext | excluded | Sync selection |
| `shared/src/main/ets/settings/SyncSettings.ets#KEY_DATASET_LOCAL_BLOCK` | setting | plaintext | excluded | Sync selection |
| `shared/src/main/ets/settings/SyncSettings.ets#KEY_DATASET_SETTINGS_TABLES` | setting | plaintext | excluded | Sync selection |
| `shared/src/main/ets/settings/SyncSettings.ets#KEY_LAST_RUN_AT` | runtime | excluded | excluded | Provider status |
| `shared/src/main/ets/settings/SyncSettings.ets#KEY_LAST_STATUS` | runtime | excluded | excluded | Provider status |
| `shared/src/main/ets/settings/SyncSettings.ets#KEY_LAST_DETAIL` | runtime | excluded | excluded | Provider status |
| `shared/src/main/ets/settings/TabletLayoutSettings.ets#TABLET_LAYOUT_KEY` | setting | plaintext | excluded | Tablet layout |
| `shared/src/main/ets/settings/TagTranslationSettings.ets#KEY_ENABLED` | setting | plaintext | excluded | Tag translation switch |
| `shared/src/main/ets/settings/TagTranslationSettings.ets#KEY_USE_CDN` | setting | plaintext | excluded | Translation source policy |
| `shared/src/main/ets/settings/TagTranslationSettings.ets#KEY_UPDATE_MODE` | setting | plaintext | excluded | Update mode |
| `shared/src/main/ets/settings/TagTranslationSettings.ets#KEY_INTRO_IMAGE_LEVEL` | setting | plaintext | excluded | Tag detail intro image policy |
| `shared/src/main/ets/settings/TextTranslationPromptProfileRepository.ets#KEY_CUSTOM_PROFILES` | setting | plaintext | excluded | Custom text-translation prompt profiles |
| `shared/src/main/ets/settings/TextTranslationPromptProfileRepository.ets#KEY_SELECTED_PROFILE` | setting | plaintext | excluded | Selected text-translation prompt profile |
| `shared/src/main/ets/settings/ThemeColorSettings.ets#THEME_COLOR_KEY` | setting | plaintext | excluded | Theme accent |
| `shared/src/main/ets/settings/ThemeSettings.ets#THEME_KEY` | setting | plaintext | excluded | Theme mode |
| `shared/src/main/ets/settings/TranslationKeys.ets#COMIC_TRANSLATION_LLM_MODEL` | setting | plaintext | excluded | Manga model |
| `shared/src/main/ets/settings/TranslationKeys.ets#COMIC_TRANSLATION_LLM_REASONING_EFFORT` | setting | plaintext | excluded | Manga reasoning effort |
| `shared/src/main/ets/settings/TranslationKeys.ets#COMIC_TRANSLATION_LLM_SOURCE_PROFILE` | setting | plaintext | excluded | Manga source |
| `shared/src/main/ets/settings/TranslationKeys.ets#COMMENT_TRANSLATION_LLM_MODEL` | setting | plaintext | excluded | Comment model |
| `shared/src/main/ets/settings/TranslationKeys.ets#COMMENT_TRANSLATION_LLM_REASONING_EFFORT` | setting | plaintext | excluded | Comment reasoning effort |
| `shared/src/main/ets/settings/TranslationKeys.ets#COMMENT_TRANSLATION_LLM_SOURCE_PROFILE` | setting | plaintext | excluded | Comment source |
| `shared/src/main/ets/settings/TranslationKeys.ets#LLM_PUBLIC_MODEL_ROUTES_CACHE` | volatile-cache | excluded | excluded | LLM public model routes cache |
| `shared/src/main/ets/settings/TranslationKeys.ets#LLM_SELECTED_MODEL_ROUTES_CACHE` | volatile-cache | excluded | excluded | LLM selected model routes cache |
| `shared/src/main/ets/settings/TranslationKeys.ets#LLM_SOURCE_CHECK_HISTORY` | volatile-cache | excluded | excluded | LLM source check history |
| `shared/src/main/ets/settings/TranslationKeys.ets#LLM_SOURCE_PROFILES` | setting | plaintext | excluded | Provider metadata including presets and disabled models |
| `shared/src/main/ets/settings/TranslationKeys.ets#LLM_SOURCE_QUOTA_CACHE` | volatile-cache | excluded | excluded | LLM source quota cache |
| `shared/src/main/ets/settings/TranslationKeys.ets#LLM_SOURCE_USAGE_CACHE` | volatile-cache | excluded | excluded | LLM source usage cache |
| `shared/src/main/ets/storage/NhCloudBlacklistRepository.ets#KEY_BLACKLIST_IDS` | account-cache | excluded | excluded | Refreshed from account API |
| `entry/src/ohosTest/ets/test/TextTranslationPromptProfiles.test.ets#KEY_CUSTOM_PROFILES` | setting | plaintext | excluded | Test mirror of the production custom prompt profiles key |
| `entry/src/ohosTest/ets/test/TextTranslationPromptProfiles.test.ets#KEY_SELECTED_PROFILE` | setting | plaintext | excluded | Test mirror of the production selected prompt profile key |

## LocalDataStore tables

| Owner | Class | Backup | Sync | Notes |
| --- | --- | --- | --- | --- |
| `reading_history` | local-data | localData | WebDAV | Progress and viewed history |
| `search_history` | local-data | localData | WebDAV | Search history |
| `search_quick` | local-data | localData | WebDAV | Pinned searches |
| `tag_translations` | cache | excluded | excluded | Downloaded translation dictionary |
| `tag_translation_meta` | cache | excluded | excluded | Dictionary metadata |
| `nh_tag_catalog` | remote-cache | excluded | excluded | Regenerable tag catalog |
| `nh_gallery_detail_cache` | remote-cache | excluded | excluded | Regenerable detail cache |
| `reader_page_bookmarks` | local-data | localData | excluded | Active scoped page bookmarks. Missing legacy section preserves existing rows. Explicit empty list clears. Thumbnail paths are device local. |
| `reader_settings` | local-data | localData | excluded | Device-local reader preferences |
| `account_session` | secret | encrypted-only | excluded | Portable backup carries only verified API-key envelopes and target-HUKS re-wraps them; rotating access/refresh cookies, sessionid, CF state and browser UA stay device-local and are excluded |
| `account_session_owner` | account-secret | encrypted-only | excluded | Non-secret saved-account id committed atomically with the active encrypted envelope; portable restore derives it only from one unambiguous active payload match |
| `account_profile` | account-secret | encrypted-only | excluded | Active and saved display profiles |
| `account_session_verification` | runtime | excluded | excluded | Recovery decision marker |
| `download_queue` | operational | excluded | excluded | Device download task state |
| `download_settings` | local-data | localData | excluded | Device-local download preferences |
| `content_filter_rules` | local-data | localData | WebDAV | User rules |
| `browse_presentation_settings` | local-data | localData | excluded | Device-local browse presentation |
| `catalog_preferences` | local-data | localData | excluded | Device-local catalog query preferences |
| `home_subtabs` | local-data | localData | WebDAV | Custom home subtabs |
| `local_user_tags` | local-data | localData | WebDAV | Local tag color, weight, Hidden, and tombstones |
| `local_user_tag_settings` | local-data | localData | WebDAV | Local tag filtering threshold and tombstone |
| `home_subtab_selection` | local-data | localData | excluded | Device-local selected home subtab |
| `comic_translation_document_cache` | cache | excluded | excluded | Regenerable translation document cache |
| `comment_translation_cache` | cache | excluded | excluded | Regenerable comment translations |
| `nh_gallery_list_cache` | remote-cache | excluded | excluded | Regenerable list cache |

## Filesystem persistence owners

| Owner | Class | Backup | Sync | Notes |
| --- | --- | --- | --- | --- |
| `entry/src/ohosTest/ets/test/ReaderProductionBackendTrial.test.ets` | temporary | excluded | excluded | Test-only Reader state snapshot in the app cache directory |
| `feature/reader/src/main/ets/lab/NextNReaderLabAdapter.ets` | temporary | excluded | excluded | Lab fixture staging files |
| `feature/reader/src/main/ets/lab/NextNReaderLabPage.ets` | temporary | excluded | excluded | Temporary staging files read when copying a page image to the local pasteboard |
| `shared/src/main/ets/diagnostics/DiagnosticsLogFileSink.ets` | diagnostics | excluded | excluded | Device-local logs |
| `shared/src/main/ets/services/ComicLocalVisualBackend.ets` | temporary | excluded | excluded | Derived work files |
| `shared/src/main/ets/services/ComicRenderedPageRepository.ets` | cache | excluded | excluded | Regenerable rendered pages |
| `shared/src/main/ets/services/ComicTranslationModelService.ets` | model-cache | excluded | excluded | Downloadable local model |
| `shared/src/main/ets/services/ComicTranslationLiveEvaluationService.ets` | temporary | excluded | excluded | Temporary evaluation fixture copies |
| `shared/src/main/ets/services/KoharuWholePageRenderBackend.ets` | cache | excluded | excluded | Rendered pages |
| `shared/src/main/ets/services/MangaTranslatorUiWholePageBackend.ets` | cache | excluded | excluded | Rendered pages |
| `shared/src/main/ets/services/DownloadQueueService.ets` | download | excluded | excluded | Downloaded user media is outside settings backup |
| `shared/src/main/ets/services/MangaRenderingServiceArchive.ets` | temporary | excluded | excluded | Imported/rendering archive work files |
| `shared/src/main/ets/services/MangaRenderingServiceBackend.ets` | temporary | excluded | excluded | Rendering work files |
| `shared/src/main/ets/services/DownloadExportService.ets` | user-export | excluded | excluded | User exports in private handoff cache |
| `shared/src/main/ets/services/ReaderZipArchive.ets` | temporary | excluded | excluded | Checked page cache owned by the same gallery as the ZIP or CBZ |
| `shared/src/main/ets/storage/PageBookmarkFiles.ets` | cache | excluded | excluded | Regenerated page bookmark thumbnails |
| `shared/src/main/ets/storage/PageBookmarkThumbnail.ets` | temporary | excluded | excluded | Thumbnail staging files |
| `shared/src/main/ets/services/NhDownloadCbzExportService.ets` | user-export | excluded | excluded | Explicit CBZ export |
| `shared/src/main/ets/services/NhDownloadExportCacheService.ets` | temporary | excluded | excluded | Export staging cache |
| `shared/src/main/ets/services/NhTorrentFileExportService.ets` | user-export | excluded | excluded | Explicit torrent export |
| `shared/src/main/ets/services/ReaderImageCacheService.ets` | cache | excluded | excluded | Regenerable reader images |
| `shared/src/main/ets/services/ReaderSuperResolutionModelService.ets` | model-cache | excluded | excluded | Downloadable model |
| `shared/src/main/ets/services/ReaderSuperResolutionService.ets` | temporary | excluded | excluded | Derived image work files |
| `shared/src/main/ets/services/TagTranslationUpdateService.ets` | temporary | excluded | excluded | Download staging file |
| `shared/src/main/ets/services/ToriiWholePageContextStore.ets` | cache | excluded | excluded | Regenerable Torii continuation context |
| `shared/src/main/ets/services/ToriiWholePageLiveEvaluationService.ets` | temporary | excluded | excluded | Evaluation artifacts |
| `shared/src/main/ets/services/ToriiWholePageRenderBackend.ets` | temporary | excluded | excluded | Torii render work files |
| `shared/src/main/ets/sync/WebDavSyncService.ets` | recovery-artifact | excluded | excluded | Local raw manifest snapshots retained only for corruption recovery |
| `shared/src/main/ets/settings/DiagnosticsFileExport.ets` | user-export | excluded | excluded | Explicit diagnostics export |
