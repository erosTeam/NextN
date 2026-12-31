# NextN 开发规范（必读参考）

本文档是 NextN 仓库的强制参考规范。任何新增页面、共享组件、状态、
缓存或 UI 改动之前必须先读本文档，并保证本文档与实现同步更新。

## 0. UI 稳定性设计原则（强制）

这些规则来自 INC-001/004/005/006/007 的复盘，是“稳定功能反复被改坏”的
直接约束。违反任一条即视为事故，必须先登记再修复。

1. **组件身份只允许稳定身份 + 实际渲染内容。**
   ForEach key 禁止包含 epoch、revision、请求代际、时间戳、随机数、
   位置索引或成员数；key 变化必须对应真实的身份或渲染内容变化。
2. **数据源禁止因“等待中”状态剔除成员或整组。**
   加载/翻译/刷新期间需要隐藏时，用 `Visibility.Hidden` 保留几何槽位；
   禁止改变数组结构后让 key 连带变化（整组卸载重装）。
3. **常驻壳层。** 页面区块的外壳（卡片、轨道、标题行）一旦存在就必须常驻，
   loading/empty/error 只能在壳内原位替换内容，禁止整块 `if` 卸载。
4. **几何单一来源。** 间距、指示器位置、卡片高度只能由一个公式或一个 token
   推导；禁止手调魔法值、禁止用多次截图“试”到对齐。
5. **移植先逐行对照。** 从 NextE/ErosN 移植组件必须先
   `git diff --no-index` 逐行对照；禁止以“页面不需要”为由删除参考组件
   自身的行为（震动、底部刷新、挂载/卸载生命周期等）。
6. **静态先于构建。** 任何 UI 改动先证明组件树稳定（key 不变、壳层常驻、
   几何不变），再决定是否构建；禁止“安装→滑动→截图→改”的循环作为
   开发与验收方法。
7. **帧级证据要求。** 120Hz 屏幕单帧 8.3ms；`snapshot_display` 循环约
   3-4fps，不能证明单帧不存在。需要帧级证据时使用
   `displaySync.on('frame')`（API 11+）、`UIContext.postFrameCallback`
   （API 12+）、`AVScreenCaptureRecorder` 录屏后逐帧解码，或 DevEco
   Profiler 帧时间线。
8. **同页复查。** 一个可见缺陷修复后，先复查同一父树内的兄弟区域，再离开
   该页面；子组件“修复”不得跳过整页复查。
9. **文本输入必须组件化。** `TextInput` 所在的 `@Builder` 函数禁止把
   可变的输入值作为函数参数传递（如 `PasswordField(text, ...)`）——
   builder 参数变化会重建整个 TextInput 节点，每敲一个字符丢一次焦点、
   收一次输入法。输入值必须由组件自身的 `@Local` 持有
   （`@ComponentV2` 叶子组件或页面自身 `@Local`），builder 只读
   `this.xxx`；复用多个输入框时按稳定布尔/枚举分支，不传文本值。
   新增任何输入框前先 `rg -n -B8 "TextInput\\(" | grep "@Builder"`
   自查；构建通过不等于输入可用，必须真机连续输入两位以上字符验证
   焦点保持。
10. **HDS 菜单图标改动必须先做渲染对照实验。** 两次图标缩小事故的
   共同点：修改 `filterIcon`/`hasActiveFilters` 的取值来源或条件
   结构后，HDS 对该菜单项的渲染路径变化导致图标尺寸改变。因此任何
   触碰图标条件或其状态源的改动，落地前必须在真机截图对照图标
   bounds/像素（原状态 vs 改后，同一图标同一状态），确认尺寸不变
   才能合入；变了就先查渲染路径差异（类型推断、响应式对象依赖、
   SymbolGlyphModifier 分支），而不是试错式来回改。禁止用"冻结
   不许动"代替查因——那会让后续正当需求无法实现。

## 1. 仓库结构与依赖方向

```text
entry（shell：HdsNavigation / HdsTabs / NavPathStack / 全部路由）
  -> feature/home, feature/search, feature/gallery, feature/reader,
     feature/user, feature/download, feature/settings
  -> shared（组件、状态、存储、服务、网络、模型、主题 token）
```

规则：

1. `shared` 不得依赖任何 feature；feature 之间不得互相 import，
   跨功能协调只允许通过 `entry` 的路由/意图回调。
2. 新增能力先判断归属：页面在 `feature/*/pages`，可复用 UI 在
   `shared/components`，跨页面状态在 `shared/state`，持久化在
   `shared/storage`，业务服务在 `shared/services`，网络在
   `shared/network`，DTO 在 `shared/model`。
3. feature 只暴露 `Index.ets` barrel；entry 只消费 barrel。

## 2. 共享组件清单与使用边界

新增 UI 前必须先查 `shared/src/main/ets/Index.ets` 的导出清单。已有
共享组件能满足需求时禁止页面手写等价结构或重新复制样式。

### 2.1 画廊列表 / 卡片族

| 组件 | 布局模式 | 标签 | 说明与边界 |
| --- | --- | --- | --- |
| `GalleryCollectionBody` | 所有 | 由卡片决定 | 画廊集合的统一父树：刷新、分页 footer、密度分支、安全区。调用方只传数据、请求代际与回调。当前调用方：Home、Popular、Search、Favorites |
| `GalleryListItem` | `SIMPLE_LIST` | 无 | NextE 紧凑简单行（72×102），元数据行不承载标签 |
| `GalleryMediumCard` | `LIST` | 有（`GalleryTagStrip`） | 中等列表卡，固定/自适应封面高度 |
| `GalleryGridCard` | `COVER_GRID` | 无 | 封面网格卡：语言角标 + 页数覆盖 + 标题 + 上传日期/收藏数（页数只出现在封面右下角，meta 行不重复）。富标签属于瀑布流，不属于网格 |
| `GalleryWaterfallCard` | `WATERFALL` | 有 | 常规瀑布流卡 |
| `GalleryWaterfallCompactCard` | `WATERFALL_COMPACT` | 有 | 紧凑瀑布流卡 |
| `GalleryCoverWallCard` | `COVER_WALL` | 无 | 封面优先的瀑布墙 |
| `GalleryTagStrip` | LIST/瀑布 | — | 标签条组件。`displayName` 为空时回退 `name`；受 `showGalleryTags` 与 `showTranslatedTagLabels` 控制 |
| `GalleryLanguageCornerBadge` | 网格/瀑布 | — | 由 `tagIds` 推导语言角标，不发请求 |

重要事实（2026-08-16 真机 + RDB 验证）：

- 全局浏览布局默认值已改为 `waterfall`（只影响全新/未知持久化值，
  已安装用户的保存值不会被迁移）。收藏页标题栏现在有「列表视图」
  快捷菜单（搜索/列表视图两个动作），选择任意模式即写入全局
  `BrowsePresentationState.mode`，收藏/搜索/历史随之切换。
- 网格卡下方不再显示 `#id`，也不重复封面右下角的页数；优先显示
  列表 JSON 提供的上传日期（`upload_date`），否则显示收藏数
  （`num_favorites`，心形 + 数字）。收藏缓存中 25/25 条画廊都带完整
  `tags` 与 `tagIds`；收藏页显示网格时无标签是设计（同 NextE
  `GalleryGridCard`），不是标签数据丢失。

### 2.1.1 列表顶部间距契约（单点所有者）

- 所有画廊集合页的列表顶部间距只由 `GalleryCollectionBody` 计算：
  `effectiveTopPadding() = 调用方 topPadding + ThemeTokens.GALLERY_LIST_TOP_GAP`。
- 调用方的 `topPadding` 只允许表示本页固定的头部占用（来源选择条、
  搜索框）；不得在页面里写列表顶部魔法值。
- 需要新增画廊集合页时，只传 `topPadding`（无固定头部则传 0），
  共享的 12vp 顶距自动生效，禁止复制样式或手调。

### 2.2 列表 / 设置组语法

| 组件 | 用途 |
| --- | --- |
| `NextNSectionHeader` | 设置组标题，统一左对齐 |
| `NextNGroupedListSection` | 分组卡片容器（圆角、裁剪、内边距） |
| `NextNListRow` | HDS 单行（标题/副标题/后缀/开关/箭头），禁止再包一层 Material 风格图标卡 |
| `NextNModalScaffold` | 半模态/弹层脚手架，标题 + 滚动区 + 关闭 |
| `appSheetOptions` / `appMenuOptions` | `bindSheet` / `bindMenu` 的统一包装；不要页面内自造菜单/弹层锚点 |
| `NextNHdsCapsuleBarButton` / `NextNHdsTitleBar` | HDS 标题栏按钮/标题栏封装 |
| `AppSearchField` / `AppColorPicker` | 搜索输入 / 颜色选择器 |

### 2.3 页面骨架与刷新

| 组件 | 用途 |
| --- | --- |
| `PullRefreshListScaffold` / `PullRefreshGridScaffold` / `PullRefreshWaterFlowScaffold` | 根/停留页面统一滚动 + 下拉刷新 + 分页尾巴 |
| `SecondaryListScaffold` / `SecondaryGridScaffold` / `SecondaryWaterFlowScaffold` | 推入式目的地列表骨架 |
| `RetainedSubtabHost` / `SubTabBar` | 保留式子标签宿主（当前仅 Home 的 最新/热门） |
| `PageLoadingState` / `PageErrorState` / `PageEmptyState` | 三态页面 |
| `LoadingFooter` | 固定的分页状态与重试位置 |
| `NhArkWebSessionTransportHost` | 不可见的同源 ArkWeb 宿主，承载鉴权 v2 读取；调用方不能传任意 origin/UA/Cookie |

横纵可拖动容器使用 `.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: true })`，短内容也能回弹。刷新骨架按 `onNativeSpringEdgesChange` 只让出接管边，保留半模态和次级网格、瀑布流的渐变模糊。连续阅读正文沿用跨章交接，紧凑弹窗仅防键盘溢出的自适应表单沿用原行为。浮动指示条随实际有符号偏移移动，业务锚点只用有效范围。瀑布流标签沿用 SELF_FIRST，滑到边缘后继续拖动可交给外层分页切分类。松手回弹本身不得改选。半模态列表上拉时仅在可展开的中档向外层交接，满档在原生渐变标题下回弹，下拉仍可交给弹窗。

刷新或操作失败时保持已显示内容、列表高度与索引，禁止在正文临时插入错误文字或重试按钮。
整页或原有独立状态区无法加载时沿用错误态，通用页面用 `PageErrorState`。已有内容时用短提示，需完整阅读的
操作结果用对话框。分页失败留在原页尾，字段校验留在对应表单内。

## 3. 状态与数据链路（唯一所有者）

跨页面状态一律使用 AppStorageV2 连接器（`shared/state`），由单一
`@ObservedV2` 类持有：

- `BrowsePresentationState`：全局浏览布局/标签显示/密度。Home 另有
  `HomeSourceState` 每源覆盖，写入走 `HomeSourcePresentationRepository`。
- `AccountSessionState` / `AccountProfileState`：会话与档案发布。
- `TagTranslationState`：本地词典状态；`NhTagCatalogService` 负责解析
  与重贴标签，页面不得自行维护标签副本。
- `CatalogPreferencesState`、`ContentFilterState`、`DownloadQueueState`、
  `ReadingHistoryState`、`LayoutSafeAreaState` 等按域名各有一个状态类。

### 3.1 标签链路

```text
NhApiClient.parseGalleryPage
  -> parseGallerySummary（只填 tagIds）
  -> NhTagCatalogService.enrich（RDB 目录 + 远程 tagsByIds 批量 + 本地词典）
  -> gallery.tags（name 为规范查询值，displayName 为可选展示值）
  -> GalleryTagStrip / 各卡片渲染（displayName 为空回退 name）
```

缓存恢复的标签**保留** `displayName`，水合必须先用
`NhTagCatalogService.refreshLocalDisplayLabels` 重新贴本地词典再入帧；
词典修订路径会再次贴标签自校正。禁止任何持久缓存清空展示标签后直接上屏。

### 3.2 列表缓存链路

`GalleryListCacheRepository`（`nh_gallery_list_cache`，schema v20）只缓存
首页第一页快照，展示用：

- Home：`loadOnceWithCachedRows()` 先读缓存原位填充，再 `loadFirstPage(keepUsableRows)`。
- Favorites：`applyPublishedAccountSession()` → `loadPublishedAccountPage()`
  → `hydrateCachedFavorites()` 立即用缓存填充 → `loadFirstPage(keepUsableRows)`。
- 有可用快照时不得进入全屏“正在检查账户会话”状态；
  `isResolvingSessionState = !accountSession.initialized`。
- 收藏缓存键 `favorites:v1:default`，登出时 `clearPrefix('favorites:v1:')`。
- 每次成功的第一页响应都会覆盖保存；缓存失败不影响网络结果。

### 3.3 详情/阅读/下载链路

- 详情：`NhGalleryDetailCacheService` 公共 DTO 快照 + 再验证；显式刷新
  绕过两层缓存。普通布局与双栏遵循 [页面骨架与刷新](#23-页面骨架与刷新)。
  有可用详情缓存时后台再验证失败静默，通过现有标题栏菜单「重新加载」重试。
  涉及详情加载的界面验收须覆盖只有列表快照、已有详情缓存和完全无快照三种失败
  状态，以及重新加载成功后的恢复。
- 阅读：`ReaderImageCacheService` 私有页字节缓存，`*.part` 原子提升。
  全局布局仍从 `ReaderSettingsRepository` 读取，`ReaderGallerySettings` 只覆盖单本显式修改的字段。
  跟随全局后，开关回填不能重新创建覆盖。主动套用命名预设时则须写入完整布局。
  书内模型管理走设置表单的原生子路由。单本文件管理不得替换全局模型选择。
  连续阅读时，实时进度用于接续，长按实际命中的页用于单页收藏和图片复制。嵌入式阅读器按宿主路由判断可写性。
  图片长按操作菜单默认开启，独立于阅读控件模糊。沿用双击选项的全局和单本偏好、备份与跟随全局规则，旧备份缺全局键时开启，不进入布局预设或 RDB 同步。关闭时由共享 ReaderSurface 忽略图片长按和松手误触，保留更多中的图片操作与 HD 长按。预载只限制远程提前读取，网络切换不能阻断当前页或下载。
  文件预载先更新页数，再更新原生窗口并刷新处理策略。原生上限 5 页，5 到 10 之间的变更也须重新计算文件需求，独立的自动翻译下一页策略保留。
  缓存超限时原图可以是 HTTPS。复制及裁边预览仅在需要时下载该目标到临时文件，随操作或预览释放。图片信息弹窗沿用阅读控件模糊偏好。
  新阅读偏好沿用 `reader.ext.v1.` 和单本覆盖。布局预设只新增分页缩放和起点，旧预设缺项保持现值。
  书内、快捷和全局行在控件和回调执行时读取当前状态，避免普通 Builder 参数保留首次值。智控缺键默认开启，明确关闭仍生效，仅支持设备显示和订阅。书内遮罩期间停用音量翻页。
  裁边使用当前单页选中且有画面的整帧。设置可能暂停进度确认，编辑器不依赖进度回报，也不写进度或清临时 HD。编辑动作须随预览解码及草稿实时更新。
  页书签沿用 Koma 3b3a9494c 的 PageBookmarkGallery，普通长按打开单项菜单，多选时短按切换。菜单回调重查面板和原记录。书签和裁边共用原生悬浮栏，拦触层透明，不强制反色或添加背板（Koma e19bd66c0）。
  手动裁边按画廊和原页键保存，优先使用单页规则，再用比例相符的画廊模板。跟随全局清除单本裁边。
  眼动仅在主动启用且阅读路由前台有效时按需申请相机，离开或关闭即释放，图像帧只在本机内存处理。
  接续仅传作品 ID 和页索引，目标端拿到非空目录后才可替换当前阅读器。
- 下载：`DownloadQueueRepository` / `DownloadQueueService` 持久队列，
  `context.filesDir` 私有文件。
  单项原生堆叠菜单与多选格式面板共用画廊格式、完成条件和导出器。单项提示开始，批量逐项更新实际完整任务进度，进入系统分享前结束生成进度。分享取消或失败不改变下载状态。
  两路都沿用 NH 首次校验时的逐页大小，不能把校验后变短的源当作完整页。先写同目录临时文件，核实源长度、写入返回值和成品长度再无覆盖发布，残包不能成为候选。本端两代写入器均无 ZIP 注释，打开只核固定尾记录、目录和页序，截断即试旧包，损坏页按需回退同画廊且整套页序、长度与 CRC 相符的旧包。
  `ReaderZipArchive` 只打开当前已完成任务对应且页序匹配的私有 CBZ/ZIP 缓存，缓存消失后仍走原下载入口。
  冷启恢复时跳过在用画廊，清除遗留的 .part，成品满 24 小时才回收。Stat.mtime 按秒换算为毫秒后与 Date.now() 比较。
- 恢复前先暂停自动同步，等待阅读显示设置和书签的待处理写入完成。单页收藏和命名预设区分旧备份缺项与显式空列表。书签写入前在本机保留含墓碑、时间戳与缩略图路径的原行，整次恢复提交后才清理旧图。失败只回滚已写入的书签，不重放便携备份。
  失败时恢复各存储和运行态，并单独报告回滚失败。字段归属见[持久化清单](plans/active/persistence-dataset-inventory.md)。

- 漫画翻译编辑器保存和切换配置共用写入队列，离开再进入须等旧写入结束。回滚逐项尝试，任一存储失败都不能跳过其余存储的恢复，不能报告完整回滚或输出凭据。未编辑的 Web 账户不随普通设置重写。

## 4. 强制规则

1. 新增 UI 前先查 `shared/Index.ets`；已有组件可用就复用，禁止新造。
2. 同一关系出现在多处时，只保留一个状态/服务所有者，所有视图派生。
3. 页面不得复制共享组件的结构或样式；设置列表、半模态、菜单、标题栏
   必须走第 2 节组件。
4. 显示标签的持久缓存不得清空 `displayName`；任何冷启动/水合路径必须先
   `refreshLocalDisplayLabels` 再入帧，禁止用显示层回调掩盖数据源丢失。
5. 首帧/过渡/图片换源改动必须同态真机对照验收；稳定功能退化必须登记
   `docs/qa/nextn-incident-register.md` 后再修链路。
4. 做“相似组件/相似文案”修改时，用 `rg` 按共享组件名扫描全部调用处，
   一次覆盖所有页面，禁止只修单点后宣称完成。
5. 标签相关文案：`displayName` 是可选展示值，`name` 是规范查询值；
   界面文案使用中性中文，不得生造“译名”“翻译数据库”等术语。
6. 可见 UI 改动前先在 `docs/qa/nextn-ui-change-ledger.md` 记录
   用户指令/参考证据、父树边界、改动前后与验证计划；改完必须真机
   同态对比 NextE 参考，构建成功不等于验收。
7. UI 短文案不加末尾句号。Toast、设置项标题/副标题、提示、错误、
   空态、按钮、标签等**单句**短文案，四语 value 一律不得以句号
   （`。`／`．`／`.`）结尾；只有多句段落（确认对话框正文、About
   声明、模型详情等）保留句末标点，`*_accessibility` 朗读串不算
  可见 UI、按语音处理。新增或修改文案后必须自查：
  `rg -n --pcre2 '"value"\s*:\s*"[^"]*[。．]\s*"' entry/src/main/resources --glob string.json`，
  每个命中都要能归类为"多句段落"或"无障碍朗读串"，否则就是违规。
  .ets 中会显示给用户的硬编码错误串（`throw new Error(...)`、
  `failureMessage` 回退）同样适用；自查命令
  `rg -n --pcre2 "[\"'][^\"'\n]*[a-zA-Z]\\.[\"']" -g '*.ets'`，
  命中需归类为 LLM 提示词、日志、存储前缀或多句段落，否则违规。

## 5. 维护约定

- 新增或修改共享组件后，必须同步更新第 2 节清单（用途、边界、调用方）。
- 修改状态/缓存链路后，必须同步更新第 3 节描述。
- 每次“全面检查”先从本文档清单出发，逐项核对调用处，再把结论写回
  本文档或 QA 台账，防止下次重新扫描。
- 本文档与 `docs/architecture.md` 共同构成架构参考；冲突时以
  `docs/controls/nextn-execution-integrity.md` 的行为约束为准。

## 6. 版本步进与发版

先核对远端 Release、tag、已有 prepare 提交和对应变更范围，再确定本次目标版本；不能只对工作区
当前版本机械加一。历史遗漏不代表模块版本可以不更新。

一次发版必须同步核对：

- `AppScope/app.json5` 的 `versionName` 和 `versionCode`；正常升级递增 code，修正发布时保留已分配
  code 的兼容性，不把用户设备的安装版本倒退。
- 根、`entry/`、`feature/*`、`shared/` 的全部 `oh-package.json5`，以及存在时的根 `package.json`。
- 关于页的备用版本文字，以及 `changelog/vX.Y.Z.md`；日志覆盖上一正确 Release 以来的用户可见变化。
- CI 读取的版本、tag、HAP 内 `module.json` 的版本、附件文件名和 Release 正文。

更新日志必须以该项目上一正式发布版本到本次发布版本的最终差异为依据：先比较两个版本的 tag、
源码与用户可见行为，再编写日志。不能把本次会话、提交列表或开发过程当作版本差异。
新增功能按最终能力描述；开发期间对它做过的图标、布局、动画调整及返工合并到该功能中，不冒充
旧版缺陷或独立改进。上一版本已有且最终行为未变的功能、已撤回方案、测试和内部实现细节不写入
面向用户的日志；不得补写没有版本差异证据的效果。分别核对 NextE、NextN 的基线，仓库日志与
Release 正文保持一致。版本基线用于内部核对，不在日志正文增加“相较 vX.Y.Z”等前缀。

宿主包的 version 必须等于 app 的 versionName。`third_party/` 独立共享库保持自身版本；不因宿主
发版改共享库。历史说明、测试样本和依赖版本不能进行全仓字符串替换。

CI 从 `AppScope/app.json5` 读取发布版本。推送前运行 `node scripts/test_release_version_contract.mjs`；
该检查还须在 CI 中实际执行。NextN 同时运行 build.yml 中的其他既有检查。

main 推送触发构建；包含完整发布修正的提交通过检查后，再推送匹配的 `vX.Y.Z` tag，触发 Release
模式的 unsigned HAP 构建与发布。核对精确提交的 Actions 结果，下载实际 Release 附件，验证包内
版本、摘要和正文后才算发布完成。

错误 tag、Release 和附件按本次授权范围清理、修正并重新发布。不能因当前工具权限不足就编造
“禁止删除或重发”的项目规则；纠错方式以实际发布状态和用户指令为准。
