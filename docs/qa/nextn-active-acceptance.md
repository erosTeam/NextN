# 当前运行验收

本次同步界面的旧验收结论全部撤销。下方原始观察只用于历史对照，未列新证据的路径均待复验。

## 2027-01-02　跟页纸纹通过，滑块读数修后未复验

- NextN 747851bc 临时接入 reader-kit f188729，签名 Release adf7c279bfbf。从下载列表正文进入生产共享阅读器，第 1 页关闭纸纹与强度为零时均与原图一致，窄幅自动滚动时留白和页图同步移动。总管亲审分页短拖实拍，确认底边净留白纸纹与页图精准同步（95 px = 95 px），撤销上边纸纹错位的误报。跟页纸纹本项通过，未确认全部接缝、缩放、长按相位与滤镜组合。
- 原实拍中，纸纹强度两端互拖后数字停在上次值，关闭重开才更新。本次已修正多参数 @Builder 按值传入读数的问题，拖动时从有效设置动态取值，修后未实拍复验。
- 实录和恢复读回在本机 `.hvigor/outputs/nextn-4235/`。原验机结束时已恢复可见设置和超时，临时代码及子模块已还原。

## 2027-01-01　图片长按开关与列表回弹

直屏测试机，NextN 1.0.9 签名 Release，reader-kit 1522d4bc。证据根为 `.hvigor/outputs/hold-spring-6b2a/<device>/not-applicable/portrait-1260x2720/qa/`。fixed 包 012ad41be473，boundary 包 d4041f3d65b5 在其后补充标签手势说明。只记录下列实际场景。

- fixed 的 `default`、`return`、`second` 从下载进入共享分页 2/2。开启时按住出现收缩、放大及图片菜单。关闭后重启仍为关闭，连续原片的图片纹理未见缩放、虚化或菜单，松手没弹工具栏。随后单击中央，再经更多、图片操作打开第 2 页图片信息。两次长按 HD 分别提示本次阅读已关闭、开启超分。全局恢复开启后重入，图片菜单再次出现。收屏后的预览曾遮住右下按钮，`resume` 前台检查停止，`return` 退出分享遮层，未分享。
- boundary 的 `scope` 仅见快捷页，不能判定有无覆盖。`scopefix` 从布局页读到原本跟随全局，常规页单本关闭后按住松手未出菜单，清除本轮覆盖，`inherited.png` 读回跟随全局。
- `default` 的两页短缩略图条两次越界回位，仍为 2/2。`browse` 的胶囊栏、预览、相关作品、日志版本栏和正文均有越界再回位。首个详情无评论。`labels` 的设备脚本没有 awk，`feedback` 在第二个详情的 10 条评论上补录往返。`browse` 快速左甩标签至末端时，手势交给外层翻到相邻分类，按用户确认保留。`labels` 已还原原分类并复测，短拉两次松手时分类保持、标签回位。
- boundary 进入旧阅读器后，`legacy` 底部缩略图左右越界均回原处，页码仍为 2/2。此样本的旧缩略图图像显示占位，判读依据是选框和页号。脚本误认后台标签仍可点击，点成双页，`legacyfix` 恢复单页与第 2 页。`legacyread` 读回新阅读器（默认）。实际只临时调整设置，没有进行文件分享。
- 对照 `previous` 原安装包和 `title`，首次启用短列表回弹后，上拉使标题和关闭按钮一起退出视口，收尾截图无法复现过程。
- 原包 `oldtag` 可从内容区上拉展开。固定由列表处理上拉的 `modal` 和按实时高度切换的 `expand` 都未能展开。末版 `latch`（3c0facf7da93）按下时确定档位，标签详情的列表上沿从 1296 px 到 357 px，满档继续上拉后保持 357 px。原片 `h6nlatch-tag-1798745244.mp4` 中展开后标题位置稳定，正文回位。单档 `h6nlatch-header-1798745324.mp4` 的完整标题和关闭按钮未离开视口，正文三次在标题下渐隐并回位，首行恢复清晰。
- 未覆盖所有双档调用方、刷新组合、连续正文、折叠屏及真实旧备份导入和跨端同步。次级 Grid、WaterFlow 脚手架仅有定义和导出，未找到可走的产品入口。旧备份缺键、作用域和重置只在离线读写用例中一起验证。
- `original` 覆盖装回入场时间记录对应的本地签名包，读回 1.0.9、debug=false，未卸载或清空数据。无法读取设备原包哈希。末次读回休眠及原超时，已释放租约。普通浏览产生的历史与缓存未清理。

## b0217da1 主仓续作（2026-12-31，已收口本地提交，保留未验边界）

本机根目录 `.hvigor/outputs/`。以下路径均相对于此目录。`本轮离线目录/` 是离线产物目录名，不代表 折叠屏测试机 设备结果。入场差异在该目录的 `incoming.diff`、`untracked.tar`，两处用户文件由 `protected.sha1` 校验。

- 离线下载的 `runtime/selection-after.log` 复现重分组将 [1,3] 排成 [3,1]，`runtime/selection-final.log` 用原断言重验。两条外仓夹具的首次失败保留。
- `runtime/test_koma_reader_initial_policy_runtime.mjs.log` 仍失败。旧脚本取首类，实际 KomaReaderCropTarget 位于 KomaReaderLabPage 前，未取得宿主方法。本轮未改此夹具或 Koma。
- `runtime/test_nexte_reader_restore_result_runtime.mjs.log` 由 ec8445fd 的 ReaderLayoutPresets 引入 @kit.ArkTS 后首次失败。补运行环境后，`runtime/restore-{arkts,core,native,host}.log` 分别记录共享裁边、增强库、旧调用签名、缺宿主依赖。NextE 5d670e51 已分开传布局和方向，Index 的调试入口同时传 request 和 labRequest。按真实入口接线，取具名宿主与 NextE 自带 reader-kit，替身只提供平台、存储和外围依赖。`runtime/restore-recheck.log` 原断言通过，涵盖真实还原、迁移、失效、初始化和关闭，不代表设备结果。
- `continuation.log` 使用本端发送、接收、准备和打开方法，隔离系统与目录。过期结果未覆盖新请求，旧阅读器退场后按较短目录收边，空目录及准备中关闭接续保留当前阅读。未实测跨设备传输。
- `queue-runtime.log` 在临时目录运行页面单项及批量五格式导出，系统面板为替身。单项只发开始提示，批量更新 1/2、2/2，跳过未完成项。取消、失败后重入与关闭读回仅验证方法回调。真机弹窗和本机面板待核。
- `build-8.log` 增量签名完成。含裁边英文 Frame 和三语中键短标签，四套资源各 1687 键，见 `runtime/crop-locales8.log`。签名与摘要在 `直屏测试机目录/verify8.log`、`signed8.sha256`。本端预设名字首次聚焦、点按、键盘输入保存与重开待实测，onDidAppear 的调用本身不作通过依据。
- `export-before.log`、`shrink-before.log` 与 `export-v6.log`、`shrink-v6.log`、`containers-v6.log` 对照真实导出方法，文件系统和 taskpool 由宿主适配。覆盖 CBZ、ZIP、EPUB、HTMLZ、PDF 写入不足、源提前结束、首检后源缩短、异常、重名、发布失败和缓存回读。独立检查四种容器各条目 CRC 与 PDF 对象偏移，未替代系统分享实测。
- `truncated-v6.log` 打开截断包读 22 字节即换旧包，正常打开只读尾记录和目录。第二页数据损坏跳过异源候选，从相符旧包恢复，第三页仍用主包。`reclaim-injected.log` 和 `reclaim-after.log` 记录同页双请求在 read、checksum、close 期间调用原 remove 和 reclaimGallery 的前后差异。队列持久层为替身，真实临时目录中原先回收后重建 .p0.jpg，修正后为空。缺图复用本路由已读页，未访问下载旁路。
- `rollback-disk-before-full.log` 和 `rollback-disk-full.log` 使用隔离磁盘 SQLite、JPEG 和实际备份本地段导入导出，后段失败由假存储触发。仅偏好和旧备份缺段时原本各写两次，现零写。显式空段及替换后失败读回原时钟、墓碑、原图路径和字节。成功提交后才移除废弃图片。未操作用户库，未验证进程死亡。
- `comic-before.log`、`comic-after.log`、`comic-switch-before.log`、`comic-switch-after.log` 使用页面保存、消失、重读和切换方法与配置类，存储均为虚构值。旧写入延迟后再次编辑再退出重开、切换后返回均读到新值。原来恢复首项失败会跳过后续项，修正后其余项全部尝试，故障项仍未恢复，操作返回失败。`preset-host.log` 覆盖预设重排读回、写失败回退、旧格式应用及单书重置，不代表原生拖动已验。
- `llm-binding.log` 在隔离目录调用模型目录和绑定仓库方法，模拟连接与存储。延迟旧请求没有覆盖新目录，刷新失败保留旧目录。漫画与评论各试连接错配、版本过期和禁用项，分别在绑定的三个键和刷新操作注入一次故障，旧值可读，随后可重写、解除。没有调用实际供应商。
- `row-runtime.log` 用隔离状态执行 ReaderPreferenceRow 选项、开关与 ReaderPresentationService、ReaderGallerySettings 写入和回填。缩放、起点、双击缩放与间隔、仅 Wi-Fi、音量键反转、智控键、眼动和模糊分别核对全局、单书、重开、重置和回填。关闭音量键翻页时反转不可编辑且原值保留。间隔写入失败未替换原值。此处不含硬件触发与实际界面。
- `crop-runtime.log` 的第一轮注入使用了非产品枚举 gentle，保留记录。`crop-strength.log` 改用 reader-kit 实际枚举 conservative 和 strong。原页、增强及翻译复用本端适配器裁边源，分页、纵向连续和横向连续读到对应强度。核对画廊模板、不同宽高比、单页覆盖、零边距豁免、取消覆盖、暂停及双页。图像尺寸、自动检测结果和存储为隔离替身。
- `未授权离线设备目录/qa/idle01/` 实测休眠，安装证书异签，未唤醒或覆盖。`备用测试机目录/qa/` 的 idle01、idleData 为同签预检，未确定可用下载。queue01 在系统解锁阶段因本机未配置设备凭据停止，安装和页面路径未执行。sleepCheck 读回 SLEEP，超时 600000 ms、覆盖 10000 ms。两台各自目录根的 `release.log` 均为 released，status 退出码 1。

### 直屏测试机 本轮实机记录

证据根 `.hvigor/outputs/直屏测试机目录/qa/`。直屏测试机，1260×2720，debug 1.0.9（12），HAP SHA-256 `97897cc6e9acee308e562eaa905a6bb1fa082521ebc16ee4da989228ff3c55c5`。按路径核 `protocol-manifest.json`、`runner.log`、`run-metadata.json`、`device.log`、`route.status` 和原件。以下不作整体验收判定。

- `idle01` 两次休眠和同签。原超时 120000 ms，覆盖值 10000 ms。`downloads01` 完成覆盖安装，前台 NextN；未取得布局和内层退出记录，失败。`downloads02` 的 `cancel-formats.png`、`canceled.png`、`one-formats.png`、`one-busy.png`、`one-panel.png` 和 `nb021-single-1798716736.mp4` 记录五格式展开、取消、重开及 46 页单项 CBZ 普通开始提示、本机面板。原脚本误认面板包名，实际窗口仍为 nextn0，布局有 share_card；内层 1。`batch03` 再次唤醒时面板已不在，未执行后续动作，内层 1。
- `batch04` 运行时 TCP 断开，原 runner 的 pack、receive、restore 虽退出零，正文均为 E001005，恢复读回失败。保留 TCP 租约后另锁同机 USB，`idleTransport` 核对型号、签名、安装时间、焦点窗口 502 和原现场。原设备脚本已结束。`batchRecovery` 取回同一路径原件，shell.status、route.status 均为 0，device.log 末尾为 ROUTE_DONE 与 ROUTE_EXIT=0；补恢复并读回覆盖值 10000 ms。
- `batchRecovery/nb021-reentry-1798717015.mp4` 单项 #686744 CBZ 本机面板返回再开五格式，`nb021-batch-1798717075.mp4` 选 #556817、#673999，取消格式选择后再次导出 ZIP，60–63 秒可见弹窗由第 1 / 2 项刷新到第 2 / 2 项，`film/center-01.jpg` 和 `center-05.jpg` 为同片局部。原图 `multi-panel.png` 显示 2 个文件，`multi-queue.png`、`reenter-formats.png`、`queue.png` 记录返回重入和退出选择。未外发。两路五种格式均见菜单，真机实际生成范围为单项 CBZ 与批量 ZIP。没有把离线其余格式记为设备结果。

- `marks05` 从下载 #556817 第 46/46 页进入。原 `empty.png` 为 0，自建 P1–P15（`added`）。两段原片 `nb021-original-1798717599.mp4`、`nb021-opposite-1798717905.mp4` 共 1015、1028 帧。按时间核对原片并看原图。浅色和深色在明暗缩略图上均可见原生轮廓，正文和图标随主题变色，滚动时底图透入材质，未见额外黑矩形。零选禁用的删除图标和文字明显变淡。原分辨率局部见 `film/light-native.png`、`film/dark-native.png`。
- 同目录两套文件前缀为 `original` 和 `opposite`。长按 P1 开菜单并选择后，one、blocked、long 均为 1，计数区触控没有选到底图，多选中长按 P2 没有新增选中。two、zero、nine、ten、nineAgain、all 对应 2、0、9、10、9、15。滚动 last 可见末行 P15 和底部留白，top 回首行，finished 退栏，reopenedgrid 重进。点在计数区不等于已验证全部透明空隙。
- `marks05` 宿主 820 秒超时，首包止于 cleanupmenu，runner 原超时已恢复。`idleCheck05` 只读确认原脚本仍在运行，未重发删除。后续 `marks05-early/restored.json`（位于 直屏测试机目录 根下）记录第 46/46 页，设备锁屏时未找到界面入口，内层返回 1。
- `marks05/film/*-roll-*.jpg` 按两段原片的 130–155 秒顺序放大检查浮栏局部，包含滑到底部、回滚、点击完成和退场。深色模式压在亮图上时白色文字以及图标的对比度减弱，品牌色“完成”在部分帧偏淡，轮廓仍随底图明暗变化。未据此增加底色、强制反色或改全局材质。
- `marksReturn` 收回原脚本的 `clearedReopen.png`、`restored.png`、`route.status` 及 `device.log`。日志止于 STOP missing 界面、ROUTE_EXIT=1，无 shell.status。另跑 `marksRestore06`，重开 `restoredReader.png` 为 46/46，`persisted.png`、`empty.png` 显示页书签 (0) 并再次打开为空，`returned.png` 已回下载，重进界面 `readback.png` 确认深色模式跟随系统。该次 shell.status、route.status 和 ROUTE_EXIT 均为 0，超时恢复读回。
- `idleHandoff01/run-metadata.json` 逐项核实本轮五个录屏的设备相册副本已移除，保留本机原片。交接前 SLEEP，超时 120000 ms、覆盖 10000 ms。20:03:51 交接。上级产物根 `直屏测试机目录/usb-release1.log` 和 `current-release1.log` 分别为 USB、TCP 的 released 回执，status 各退出 1。`others-200420.log` 记录 未授权离线设备、未授权离线设备、备用测试机 再连接后仍 Offline，均释租。

- `idleRestart01` 接回后两次休眠、安装时间与指纹一致。`presets07` 的 `opened86171.png`、`focus86171.png` 及同名布局显示输入框触摸前后均有焦点，输入法区域空白，未取得数字键。原片 `nb021-create-1798719683.mp4`，内层 STOP noKey 8，返回 1。
- `presetResume08` 从空草稿取消重开。两次新建和一次改名在触摸后仍无数字按键，三次均使用 uiInput text，未把它当作软键盘按键实测。原片 `nb021-create-1798719799.mp4`、`nb021-sort-1798720099.mp4`。原图 direction、options、applied、persisted、reset 对应从右向左、两项可选、套用 86171 恢复从左向右、重进读回和恢复全局。management、edit861713、renamed、sorted、reopened 记录将 86171 改为 861713，原生拖动后重开仍为 86172 在前、861713 在后。仅删自建，count 和 readback 均为未创建，returned 回下载。shell.status、route.status 和 ROUTE_EXIT 均为 0。
- `idleHandoff02` 读回三份本轮原片的设备相册副本已移除、SLEEP，120000 ms 和 10000 ms。20:32:33 第二次交接，`直屏测试机目录/usb-release2.log`、`current-release2.log` 两份 released，status 各退出 1。

- `adjacent09` 内层 0，跨页跳转取证失败。保留 `input.sh` 中按全文匹配 2 / 2 的误判。原片 `nb021-focus-1798720553.mp4` 和 adjacent、shown、focused、unfocused、page、same、opposite、anotherPage、one、jumpPosition 显示上页聚焦、邻页模糊与关闭后复原。图片信息分别为 1、2，收藏、重开和点击的都是 P1。shown 的无 ID 下载行在 [358,572] 仍为 2 / 2，前台页码和滑块在点击前后均为 1 / 2 和 1。上级目录 `neighbor-local.log` 按可见控件 ID 回放，拒绝了该次跳转。zero 与 restored 记录已删除自建项、恢复 2 / 2、从左到右和跟随全局。

- `crop10` 经应用语言菜单依次选简体中文、English、日本語，均从下载 #686744 进书内设置和裁边。`zh`、`en`、`ja` 各自的 editor、original、frame 三张原图和 `film/*-bar.png` 原尺寸局部显示「查看原图 / 显示裁框、套用画廊」「Original / Frame、Gallery」「原画像 / 枠を表示、全ページ」，无截断。原片 `nb021-zhcrop-1798721019.mp4`、`nb021-encrop-1798721178.mp4`、`nb021-jacrop-1798721336.mp4` 各 269、268、266 帧。三次取消均读到前台页码 2 / 2、滑块 2。未保存裁框。`priorLanguage` 与 `readback` 均为跟随系统，`check` 回下载，内层 0。只记录本机当时字号和三动作布局。

- `neighbor11` 失败，`check.png` 同时出现「画像操作」和「页书签 (0)」，内层因未找到「图片操作」退出 1，未写书签。语言行恢复后的同进程仍有混排。`LanguageSettings.apply` 从 d8291aac 起直接更新 AppStrings，reader-kit 的 ReaderChrome:715、916 用 `$r`，未改公共语言逻辑或共享依赖。
- `neighbor12` 从原现场按控件 ID 进入。`adjacent` 常驻页码 1 / 2，`shown` 工具栏 1 / 2、滑块 1。收栏复核 1 / 2 后长按下页 (630,2242)，`focused` 上页模糊、下页清晰，`unfocused` 复原。`page` 是第 2 页，`same` 显示取消收藏此页，`opposite` 上页仍为收藏此页，`anotherPage` 是第 1 页。两页信息均为 JPEG、增强图 5040×7060。`markCount` 进度仍为 1 / 2、滑块 1，`one` 仅 P2 且缩略图相符。点击后 `jumpPosition` 工具栏 2 / 2、滑块 2，收栏后 `afterJump` 常驻 2 / 2。`removed` 仅删除自建 P2，重开 `zero` 与 `restored` 读回 0 书签、2 / 2、单页从左到右、跟随全局，`check` 回下载。原片 `nb021-focus-1798721614.mp4` 共 1210 帧，内层 0。

- `edge13` 仅重启 NextN，未清数据。下载 #556817 原书签 0，`added` 记录本次自建 P1–P15。`selected` 的完成按钮右界为 1010，origBounds 右界为 1023。在 y=2512 分别点 x=1020、1033，位于可点未选 P15 的 [844,2470][1221,2720] 内。`gap`、`padding` 和 `film/*-edge.png` 核对两次均落在文字、图标右侧留白，计数保持 1，仅 P1 有勾。`clearedSelection` 反选后 0，删除禁用。`done` 退栏，点 P8 后 `page8` 前台页码 8 / 46、滑块 8，`reopened` 缩略图与 P8 内容相符。仅删除本次 15 张，`clearedReopen` 空，`persisted` 和 `absent` 为 46 / 46、滑块 46、页书签 (0)，内层 0。`nb021-blank-1798722290.mp4` 共 485 帧。

- `neighbor12/focused` 同一菜单出现中文「收藏此页」和日文「画像情報」。`page`、`anotherPage` 标题和正文为日文，普通退出阅读器重开后 `zero` 仍混排。宿主 `NextNReaderLabPage.bookmarkLabel` 走 AppStrings 覆盖语言，`ReaderChrome` 与 `ReaderSurface:1036` 用 `$r`，后者正文从 `ReaderSurface:889` 读宿主资源管理器。对照 5555745a 前的 bdfca32f 至 568657df，图片信息标题和正文的取词方式未变。`edge13` 冷启动后进程从 10956 改为 63629，`menuLanguage` 恢复中文。
- `locale14/coldLanguage` 读回跟随系统，#686744 连续从下载进入、退出再进入。first 和 second 各自的 actions、menu、info 均为中文「图片操作」「收藏此页」「图片信息 · 第 2 页」，正文、确定按钮也恢复中文。两次 2 / 2、滑块 2、书签 0，均返回下载。原片 `nb021-lang-1798722618.mp4` 共 858 帧，内层 0。`system-locale` 返回 1002，`system-language` 为空。未操作系统语言。结果指向同进程的资源状态与应用覆盖值不同步，不能确认具体缓存层或归因于本轮绑定。

- `keyboard15` 为不录屏的键盘对照，未输入任何内容。`opened`、`touched` 的 `nextn-preset-name` 为可见、启用、可点且 focused=true，`searchTouched` 的下载搜索框 `nextn-app-search-field-0` 也为 focused=true。触摸后均出现原生编辑菜单，输入法区域均为灰色，无可辨识按键。`cancelled` 仍未创建，`returned` 已关闭搜索，内层 0。不能据此推断实体设备屏幕上是否有被采集隐藏的按键，未验证触摸软键录入，未变更系统输入法。

- `settings16` 从我的进入全局阅读，`top` 为未创建预设，分页缩放适应屏幕、起始位置自动。`volumeBefore` 音量键翻页关、反转禁用，`volumePressed` 开启后反转可用且未选，`volumeRestored` 关闭后再禁用，退回重进 `volumeReadback` 保持原值。`nb021-global-1798722949.mp4` 共 1153 帧，内层 0。没有尝试硬件按键、摄像头授权或修改其余开关。

- `archive17/options` 冷启后没有归档入口，内层 1，`nb021-archive-1798723111.mp4` 80 帧。此前 `batchRecovery/retry.files` 和 `multi.files` 有刚生成的 CBZ、ZIP。`EntryAbility:279` → `restoreAtBootstrap` → `DownloadQueueService.restoreInternal:575` → `pruneExpired`，a55ecaea 的过期判断将秒当作毫秒。SDK `@kit.CoreFileKit` 引入 `@ohos.file.fs.d.ts:4909` 所示 Stat.mtime。`本轮离线目录/cold-ttl-before.log` 用真实导出和回收方法、秒级 stat 的隔离文件系统复现 1 秒和 86399 秒均被清除。仅换算单位后 `cold-ttl-after.log` 读回两包各两页的原始字节，满 86400 秒与遗留 .part 回收，在用项跳过，结束使用后可回收，无关文件保留。
- `tour18` 由下载封面、历史记录分别进入 #686744，返回后对应行仍显示，历史时间从 21:19 到 21:21，未回写旧时间。`nb021-queue-1798723180.mp4` 535 帧，`nb021-history-1798723261.mp4` 480 帧。内层 0。预览和评论同时有「查看全部」，`thumbs.png` 实为评论空页，未输入或提交，不能作全页缩略图证据。

- 归档时间修正后 `本轮离线目录/build-9.log` 是同版本增量签名，50 项执行、71 项复用。`直屏测试机目录/verify9.log` 首次验证参数大小写错误，`verify9-retry.log` 用 `-outCertChain` 通过，证书链同 build 8。`signed9.sha256` 为 `41f91baf2f9b2ab450bd490c4d0581c9de3de752e2360b6253880b7e3dda6d56`。以下从 archive19 起使用此包。
- `archive19` 同签覆盖后 `before.files` 空。单项导出 #686744 CBZ 和 #556817 ZIP，仅本机分享面板返回。`createdCbz-panel`、`createdZip-panel` 可见文件名。`processBefore` 13876 → `processAfter` 15246，`generated.files` 与 `cold.files` 相同，分别 429306 及 14673890 字节。两次通过「阅读导出归档」，`cbzbar`、`zipbar` 显示 2 / 2 和 46 / 46、滑块 2 和 46，`cbzinfo`、`zipinfo` 为第 2、46 页增强图。`zipread.files` 两个包外仅有 2 页与 6 页本地化缓存，`finalQueue` 仍七项已完成。`nb021-new-1798723382.mp4` 627 帧、`nb021-reopen-1798723495.mp4` 835 帧，内层 0。实机冷启只验证未过期文件保留，整天边界和异常清理由隔离方法验证。

- `preview20` 仅补缺失的全页预览。`detail` 上预览标题中线 y=1786，点击同一行的查看全部 (1070,1787)。`allPages` 为独立预览页，两张图标号 1、2，布局含 all-thumbnails 对应第 0、1 项。`detailAgain` 返回详情，`returned` 回下载，内层 0。`nb021-thumbnails-1798723787.mp4` 227 帧。各条原片都保留在对应目录，`film` 含按帧时间和顺序的缩略图，关键节点另看截图或原尺寸局部，未将每一帧都按原尺寸检查。
- `idleHandoff03/run-metadata.json` 按 archive19 生成前、冷启前后与读页后的目录记录，仅移除名称、类型和字节数匹配的两份本轮导出和八个派生页。读回目录仅有 . 和 ..，未删下载或清空应用数据。14 份本轮录屏经文件名和 URI 核对后移除相册副本，逐份回执 absent。SLEEP，超时 120000 ms、覆盖 10000 ms。

- `idleReturnFiles` 对比设备脚本和取回包的 SHA-256，按本机包内文件名回收设备临时副本。最初 19 个目录读回不存在，downloads01 的 out 仍有迟到的两份文件。`idleLate01` 取回 `route.status` 为 143 和 `check.png` 浏览页，补充首包失败记录。`idleReturnLast` 比对原件后回收该目录并读回不存在。共 20 个目录，本机原件保留。末次 SLEEP，120000 ms 和 10000 ms。21:33:04 复核 `直屏测试机目录/usb-release3.log` 与 `current-release3.log` 均为 released，status 均退出 1。未操作 折叠屏测试机 或 HDC 服务。
- 本端交回前复核 `直屏测试机目录/e-prior-213313`，NextE 963cd8a73369ec0d501a4a4905d4ea65857cd07d 工作区已跟踪差异 SHA-1 为 f3ffd30087ea7ab9a3209632cbad5f1290475ae4，另两份未跟踪组件摘要在同一记录。入口对照见 `本轮离线目录/entry-map.txt`。未把本端结果外推到其他设备、未实测的材质档位、硬件控制、全部列表布局、详情旧菜单失效、真实供应商与用户库、跨设备或进程死亡恢复。

- 已补齐 `persistence-dataset-inventory.md` CI 门禁登记与 `ReaderCropEditor` 加载态禁用保存保护；双版本 Node 下全部 6 项 CI 门禁通过。直屏测试机完成单协议手动裁边复验：切页加载瞬间三按钮变灰禁用，拖动后可保存，放弃返回无草稿残留；保留原安装数据，已恢复休眠并释租。既有未验边界仍保留。

## 同步重验（2026-12-31）

197 的本次原片在 `.hvigor/outputs/ui-ace2/device197__ALN-AL80/not-applicable/portrait-1260x2720/qa/`。从下载进入阅读，safe 修正手势区重叠、长按删除颜色。night、touch 是短按不生效的反例。direct 短按第二项后计数从 1 变 2，反选回 1，空选 0，完成后可跳页。rows 仅证明该次有 15 张且末行可滚出，contrast 只验证了暗色空白区域。读回、补图、复杂背景的判断须另看后续批次。

- 3f7eda132310 的 readback 由下载 #686744 新增 P2 后直接删除，退出菜单数为 0，重开为空。后段创建两项预设，脚本找错跟随全局的位置。manage 从「布局」恢复跟随全局，从我的 → 阅读 → 阅读预设将 78051 改名为 780513，将 78052 拖到首位，退出重进仍为首位，两项清除后返回显示未创建。
- 未改 `NextE/scripts/test_page_bookmarks.mjs` 的任何预期。借用该脚本和内存 SQLite，将仓储、缩略图和文件实现切换为本仓三份源码。beforeRestore.log 与 afterRestore.log 记录第 65 行在恢复期间的快照读取由抛错到通过。此项不验证本仓数据库升级。snapshot/deferred.log 使用本仓代码、SQLite 和模拟的编码与文件操作，覆盖异步补图、恢复与去重、顺序读取及删除紧接读取。

- 3b79e27b77bb 的 matrix 经 15 页连续收藏，darkfirst、darklast、lightfirst、lightlast 的图标和计数清晰，但原尺寸可见内部色块两侧垂直断开。该包只作反例。af866727deba 的 radius 从同一下载创建两张，darkfirst 观察外圈，darkblocked 点计数区仍为 1，darkboth 与 darkminus 点第二张后为 2 和 1，darkzero 删除禁用。系统返回直接关闭面板，darkdone 为阅读器，脚本随后查找 P1 失败。round 接原现场复原跟随系统，lightfirst 至 lightlast 复测，lightdone 留在普通图库。仅删除两张试加书签，reopened 为空，restored 恢复 46/46。此次两张下方为空，压图重测在 NextE 同实现的 237 上完成。

## 裁边与单页书签悬浮栏宽度（2026-12-31，旧结论已撤销）

197（ALN-AL80），1260×2720，密度 3.25。NextN 同签增量覆盖 debug 1.0.9（12），包 SHA-256 前缀 `73b473c3a610`。从普通下载已完成列表进入 #686744 第 2/2 页。原始证据在 `.hvigor/outputs/reader-toolbar-f885/device197__ALN-AL80/not-applicable/portrait-1260x2720/qa/` 的 `before`、`after` 和 `final`。

- 裁边整图画面中，悬浮栏可见宽度从 1184 px 收至 618 px，左右各留 321 px。点原「查看原图」位置的空白处无动作。保存初始禁用，拖动裁框后启用，能切到原图再切回裁框。放弃草稿后重开，保存恢复禁用。
- 单页书签多选栏的控件宽度从 1260 px 收至 839 px，中心偏右 0.5 px。原生浅色材质与底色之间没有可独立辨认的边缘，「已选 1」状态下整行可见文字跨度从 1021 px 收至 677 px。点原「完成」位置的空白处未退出。取消全选再全选，计数 1 → 0 → 1，空选时删除禁用。点完成退出多选，取消试加的书签，返回下载列表。
- `final/run-metadata.json` 最终读回 SLEEP，默认超时 120000 ms，覆盖值 10000 ms。`reader-toolbar-f885/release.log` 确认已释租。

本轮未实际保存裁边草稿或批量删除书签。单页作品、双页显示模式、英日文和大字体未实机验收。两动作 132 vp 仅核算了宽度函数，英日文资源仅离线检查。

## 普通共享阅读器十二组同步（2026-12-31，197，分包验证）

ALN-AL80 竖屏 1260×2720，NextN 1.0.9（12）debug，从下载已完成列表进入 #686744（共 2 页）。以下场景均在 `.hvigor/outputs/reader-sync-1231/qa75/device197__ALN-AL80/not-applicable/portrait-1260x2720/qa/`。三包同签覆盖二包，只增量复测下列路径。

### 二包 `afaabdbdb671`

- `press` 进度在第 1 页，长按可见的第 2 页，页面缩小浮起、背景虚化，取消后回位。`mark` 只收藏第 2 页，第 1 页仍可收藏，再长按第 2 页可取消并实际取消。`clear` 关闭阅读控件模糊后仍有聚焦和菜单。`copy` 双页选择右侧后出现复制成功提示。
- `speed` 纵向连续匀速滚动在两页样本上移到末端。`neye` 开启眼动后申请相机权限，拒绝后显示不可用，`nstop/end` 关闭后提示消失。
- `general` 仅 Wi-Fi、双击间隔和双击开关仍显示旧值，开启音量翻页后反转行仍灰。`switch/reload` 重开才显示仅 Wi-Fi 开、500 ms、双击关。`nentry` 连续切回单页，已显示第 1 页整图，点自定义裁边仍提示需完整单页。上述两处反例见三包复测。

### 三包 `e50cd3ab8b31`（QA3）

- `candidate` 从连续改为从左到右单页，选适应宽度、右侧起点，进入第 2 页裁边。`napply` 第 2 页套用画廊模板，第 1 页设单页例外，保存重开保留。`nreset` 核对例外后跟随全局，两页均恢复完整裁框。
- `nfinalprefs` 同一面板内预载 5→10 页、仅 Wi-Fi 开启、双击间隔 500→300 ms、双击缩放关→开均即时回显。启用音量翻页并反转，面板内按音量减仍在第 2 页，关闭面板后减到第 1 页、加回第 2 页。关闭阅读控件模糊后图片信息卡为实色。
- `ninfo` 第 2 页点 HD 临时切回原图，进入裁边直接取消。`before` 和 `after` 均显示第 2 页 WEBP 源图片 1280×1793，再点 HD，`verified` 显示 JPEG 增强图片 5040×7060。
- `nclose` 跟随全局后读回预载 5 页、双击 300 ms、仅 Wi-Fi 关。双击实际放大，退回下载重进仍为第 2/2 页，正文与放大前一致，书内仍跟随全局，最后返回下载列表。`final/run-metadata.json` 记录清理本轮远端临时文件，末次读回 SLEEP、默认超时 120000 ms、覆盖值 10000 ms。`qa75/release-final.log` 记录 11:41:18 释租。

### 验证边界与本地检查

两页下载样本只验证了预载设置回显，未在机确认网络切换与远程预载量。硬件智控、振感、真人眼动、旧版阅读器面板挡键和跨应用粘贴的图片内容也未在机确认。相机仅测了拒权路径，获权后关闭眼动、离开阅读器或触发应用锁时能否停机仍待验证。

本地结果见 `.hvigor/outputs/reader-sync-1231/qa3/suite-final.log` 和同目录日志。Kit 选测 117 项通过，宿主回放覆盖预载 5→10 补页、10→0 不再发出旧需求及策略更新顺序。29 个项目脚本中 23 个通过，以下 6 个与 `.hvigor/outputs/n12/` 二包基线同位失败，保留原断言。

- `test_reader_auto_read_source_contract.mjs` 和 `test_reader_failure_presentation.mjs` 仍匹配旧的会话构造写法。`test_reader_root_entry_monitor_contract.mjs` 的两处入口监听匹配失败。`test_reader_super_resolution_recording_rehearsal_runtime.mjs` 未匹配到诊断参数传递。
- `test_reader_trial_entry_host_runtime.mjs` 找不到 `ReaderEntryClaim` 源码片段。`test_reader_trial_entry_runtime.mjs` 第 3–15 子项读取未定义对象的 `copy` 时报错。

## 非全屏阅读状态栏图标（2026-12-31，237）

从下载首行进入共享阅读器，展开竖屏 1320×2120，第 1/56 页。前后均为同签 debug 1.0.9（12），设置为黑色背景、全屏关闭。以下为北京时间。整屏原图和布局在 `.hvigor/outputs/nextn-koma/device237__VDE-AL00/unfolded/portrait-1320x2120/acceptance/`，各截图场景的回执为同目录 `run-metadata.json`。

- 原包 `470bec14…`。09:42:53 起 `contrast-origin/original.png` 记录原全屏开启。`contrast-before/off.png` 已关闭全屏。工具栏收起时，09:44:19 的 `fit.png` 顶部为黑边，双击后 09:44:29 的 `zoom.png` 和收起工具栏后的 `hidden.png` 均在浅图上保留白色图标，右侧难辨。再次双击的 `fit-again.png` 是同页深色区域。
- 单次签名增量构建后同签覆盖，安装输入 SHA-256 为 `468011f4572e4d4682116ec4b93958c1bc66339fdd0d198c28fee0f7c84c9298`。`contrast-after/` 的 `off.png` 保持相同设置。09:47:05 `zoom.png` 浅图深色图标，09:47:14 `tools.png` 展开工具栏变白，09:47:24 `hidden.png` 收起后恢复深色，09:47:29 `dark.png` 同页深图变白。09:48:07 `exit.png` 回到下载列表，浅底深色图标。
- 09:48:17–09:48:36 `contrast-film/NextN-contrast-film-1231.mp4` 从下载进入再返回，录屏编码 1196×1920。按 `decode/frame-timeline.tsv`，3.360 秒图标变深，5.069 秒开工具栏变白，6.504 秒收起变深，7.821 秒深图变白，16.047 秒已恢复列表深色图标。缩放中可短暂沿用前一颜色（如帧 153–157），沿用取样器的 180 ms 静止等待。录屏与设备侧清理见 `summary.json`、`command-ledger.json`。
- `contrast-restore/` 冷启后 `fullscreen.png` 状态栏已隐藏，`position.png` 展开工具栏读回 1/56，09:50:00 `saved.png` 确认黑色背景、全屏开启。退出到下载页，09:50:23 读回睡眠和原 10000 ms，09:50:36 释租。保留修复包及正常使用记录。构建、宿主操作与转场检查、释租回执在 `.hvigor/outputs/nextn-koma/contrast-1231/`。本次只验上述路径，未重跑旧阅读器或其他设备。

## 历史记录返回后的行内容（2026-12-31，197）

证据根为 `.hvigor/outputs/nextn-201-ui/device197__ALN-AL80/`，竖屏路径在 `not-applicable/portrait-1260x2720/ui/`。201 存量签名不同，未覆盖、未启动，已释租。以下均为 197 实测。

- 原包 `bb64fd79…`。从我的 → 历史记录 → #686370 → 详情 → 查看全部 → 第 5 页返回，`history-repro/immediate.png` 首行仍为 1/11、05:01，`reopen.png` 才变为 5/11、05:05。首行读回第 1 页后，`prebuild/same.png` 仍显示 5/11，冷启显示 1/11。行顺序能变，同 ID 行的内容未更新。
- 同签覆盖 1.0.9（12）debug，SHA-256 为 `470bec144ce99e77d2c929c8d4534d7abf0adec5b1881ff960119724f489148a`。构建、签名和本地包见 `fix/`，安装结果、包版本及指纹见 `moved/run-metadata.json`。包摘要按安装输入计算，设备端无权直接读取 HAP。
- 换序。沿原入口，`moved/before.png` 第 2 行 1/11、05:07，`five.png` 读到 5/11，返回和重进的 `immediate.png`、`reopen.png` 及同名布局均为首行 5/11、05:10。
- 原位。首次 `v-same` 滚动后点击落在“查看全部”上方，未进入阅读器。改用详情首屏的同一按钮，`v-stationary/frames/` 的 f0 为首行 5/11、05:11，f143 为阅读器 1/11。退场快照 f257 仍显示旧值，交还列表的 f258 已是 1/11、05:12。`stationary/immediate` 和 `reopen` 一致，两种路径首行边界均为 [39,397][1221,723]。另见 `v-reorder` 的两次封面进退及重排，`same/confirm`、`cancel`、`scroll`、`return` 的长按删除取消与滚动返回。未实际删除历史。
- 账户历史、首页子标签和诊断检查通过。`test_gallery_reader_transition_contract.mjs` 仍报 4 项阅读器断言失败，抽取改前 `ee72a749` 的脚本和所读文件复跑，失败输出相同。未修改测试。

原包另验首页胶囊、列表详情往返、历史阅读、预览和全部缩略图、下载封面进详情与行进入阅读，原片及关键帧见 `v-list`、`v-history`、`v-preview`、`v-thumb`、`v-download`。`history-detail` 和 `all-thumbs` 的 HDC 截图临时路径在校验前已清理，回执被拒，保留现场。用默认后端在 `history-repro` 和 `thumb-check` 复核。双栏截图见 `not-applicable/portrait-1260x2720_to_landscape-2720x1260/ui/rotate-grid/`，系统模拟方向 90°、270° 时右栏分别为三列、四列，避开右、左挖孔。未实测物理转动、双指缩放或 ohosTest 进程隔离。普通设置的快速与关闭冷启保持，优雅与同步已读回，网格密度滑块使首页两列变三列再恢复，见 `fast-off`、`columns`。

恢复。修复包冷启后 `final/history` 读回 #686370 为 1/11、#686744 为 2/2。`final/prefs.png`、`density.json` 读回均衡、错峰、胶囊、自动旋转及原列宽 151。未改系统旋转锁。保留普通浏览记录、使用时间和修复包，未清数据。已回桌面，`retire` 读回竖屏 1260×2720、睡眠和原 10000 ms 覆盖值，197 已释租。

## NextE 六处补齐（2026-12-31，197，部分验收）

用户指定同步目标，执行时按当时 Git 选取 NextE `ec8445fd` 对照 NextN `e61fed61`，实际集成基线为 `7c531603`。改动范围见[界面记录](nextn-ui-change-ledger.md)。证据根为 `.hvigor/outputs/nextn-koma/six-1231/`，下列设备场景在 `device197__ALN-AL80/not-applicable/portrait-1260x2720/qa/`。横屏以场景内显示读回为准。

- 首包 `190fa6cd…`。在 `queue`、`filter` 中，已完成组可从普通及吸顶组头收展，排序由添加时间最新切至标题 A 到 Z，再恢复原顺序。`sheets` 的供应商选择与漫画翻译新建配置弹层均经系统模拟 90° 和 270° 横屏，居中显示，回到 0° 后取消。未实测物理旋转、正文与挖孔实际相交、键盘编辑或保存。首包 `fold-film` 第 540 帧在收藏首载时误显“还没有收藏”。`build.log` 另有 GalleryCollectionBody 布局监听未绑定状态的警告。
- 末包 `build-final.log` 签名构建成功，上述监听警告未再出现。`candidate.sha256` 的安装输入为 `187bbb460cb06177d77d5cc6cf7a02c798a234bc1d94b92eb7fde7e13acfb7c1`，`final-start` 记录覆盖安装成功，读回 debug 1.0.9（12）。`final-film` 从下载切到收藏，出现加载指示后展示列表，本次未见首包误报。收藏与浏览均有进入详情及返回画面，另见 `final-return` 的收藏、详情和返回截图。未实测双栏、转场中断和连续快速重进。
- 末包 `final-film`、`fast-film`、`off-film` 记录均衡与错峰、快速与错峰、快速与关闭下的下载分组收展和滚动。排序切换见 `final-film`、`off-film`。`fast-off/filtered` 显示“没有匹配的下载”，关闭筛选后恢复列表。未证明指定关键词精确命中、下载进度与筛选并发更新、搜索页和收藏页清空最后一行或后台切换布局的真机效果。
- `check-final.log` 的宿主方法检查通过，覆盖侧边避让计算、折叠与队列更新合并、详情帧回调与取消、画布离场和收藏缓存时序。`tests.log` 共 16 项，15 通过、1 失败。`scripts/test_download_queue_integrity_contract.mjs:76` 要求 `download_delete_task` 与“删除下载”同在一行，中文资源实际分行。`baseline-integrity.log` 在基线也报同一断言，留存脚本和输入与 `7c531603` 一致。未改测试或资源。
- 恢复见 `settings-restored`。对照 `final-return/prefs`，恢复均衡、错峰，冷启后仍为原值，方向为自动旋转，下载首行与原最新排序一致。录屏后该场景结束时仍为唤醒、覆盖值 180000 ms。收尾受检协议 `restore-power` 写前已读到睡眠，故跳过写入。复读与初始 `display-check` 一致，默认 120000 ms、覆盖 10000 ms、旋转 0°、1260×2720。保留末包及正常使用记录。10:23:59 释租，见根目录 `lease-release.log`。

## NextE 至 ec8445fd 的 Koma 同步（2026-12-31，部分验收）

以 f1a67cc5 为基线，分批签名增量构建并同签覆盖。末包为 dca4c076 对应的 debug HAP，SHA-256 为 `bb64fd7945969b22f453f3b6867ef502f26fe8ebffca99e2072a49a19f9f4526`。早期场景使用同轮较早的组合包，不能视为末包全部重跑。原图、布局、录屏和协议回执在 `.hvigor/outputs/nextn-koma/` 下各设备的 `acceptance` 目录。

- 197 竖屏。创建预设后冷启读回，修复“更多操作”资源名外露后删除测试项。评论、漫画、标签、供应商设置可达。独立测试连接冷启后可见且凭据遮罩，删除并再次冷启恢复原列表。见 `preset-restart`、`preset-localized`、`removed-advanced`、`translate-entry` 和 `fixture-restart`、`fixture-restored`。未发起真实供应商请求。
- 197 末包。进度 2/2 时长按上方可见的第 1 页收藏，第 2 页仍可收藏，第 1 页可取消。已取消并恢复跟随全局，冷启仍是原方向和页码。见 `neighbor-save13`、`neighbor-clear13` 和 `restore13`。
- 237 展开竖屏。下载进入阅读，单页收藏、缩略图跳回、取消、纸张和快捷项恢复，见 `bookmark-save`、`bookmark-back`、`bookmark-remove`、`reset-book`、`quick-restore`。下载分组折叠与展开、批量生成 CBZ 至系统分享、取消分享、导出归档首尾页见 `fold-check`、`batch-video`、`batch-result`、`archive-boundary`、`archive-last`。未向外发送文件。
- 237 末包。模型管理的系统返回和标题返回均保留常规分段与原滚动位置。浏览列表两次进入详情并返回，原卡片位置保留。见 `route13`、`arrow13`、`gallery-video13`。导出缓存目录回读为空，归档入口消失，原下载仍从 1/56 打开，见 `export-list13` 和 `export-clean13`。
- 两机均未卸载或清空应用，普通浏览与使用时间按应用规则记录。两机 `power13` 均读回睡眠和原 10000 ms 覆盖值，已释租。

237 命名框和下载搜索未成功输入，197 命名通过。真实系统跨机接续、旧阅读器全流程、物理旋转与折叠切换、在线模型安装和翻译、设备整库恢复未验。备份回滚、接续载荷和目录边界另用实际代码与受控依赖执行。

**原脚本失败记录。** 按各提交的原脚本、源码及 reader-kit 指针复跑。四项宿主脚本的原始结果另见本机 `/tmp/nextn-koma-f1a67cc5/run13.summary`，当时单独执行的方法不计作完整脚本通过。

- `f1a67cc5`。数据源、宿主动作、点击分区分别卡在会话构造、设置回调、点击策略的源码匹配。初始化先缺少 `isNhReaderContinuousMode`。画廊转场脚本只有根代理开场一项失败。
- `ee72a749` 和 `c6216751`。前三项同上。初始化补齐模式依赖后停在关闭时正文透明度的旧表达式。转场共四项失败，新增三项分别涉及按代理宿主换算截图坐标、按当前页解析返回目标、区分反向开场与普通关闭的布局等待。

**宿主运行时复核（2026-12-31）。** 在 `c6216751` 应用源码上完整运行 `test_reader_{initial_policy_runtime,data_source_runtime,tap_zone_handoff_runtime,host_actions}.mjs` 和 `test_gallery_reader_transition_contract.mjs`，五项通过。共享库入场、连续加载和预处理相关测试通过。仅在 Node 中执行真实方法和回调，窗口测量、截图及帧回调由夹具提供。沿用上方已归档的普通入口机验范围，未新增构建、设备操作或画面结论。

- 与 NextE `ec8445fd` 的关闭分支对照，普通根代理隐藏正文，按钮合成期间及旧版自身代理保留正文。NextN 开场飞行时隐藏分页内容与解码反馈，到位后由共享入场状态控制原图，解码完成仍须等显示回调。翻页后按当前页截图并返回可见缩略图。全屏恢复状态栏边距后需连续两帧稳定，位置无需变化。
- 实际会话从模拟下载服务读取详情并预载下一页，设置保留画廊范围。点击分区经 `ReaderSurface.pageTap` 验证 NextN、NextE 的策略和 Koma `3b3a9494c` 的直接回调。自 `32ee03b6` 起预翻译由共享会话调度，下一页无需先显示。零图片预载下，当前页成功或失败都只预处理后一页，失败保留当前页错误。
- 反证只替换进程内读取的代码。恢复 `3ac216b6^` 的开场分支或 `f1a67cc5` 的关闭表达式均被拦截。漏减偏移得到横坐标 420，预期 290。裁切顶边改为 0，预期 275。复用入口缩略图、放行零尺寸、忽略布局变化、强制目标移动、断开预载或自动翻译等错误也均触发断言。

## 公共半模态滚动透底（2026-11-08）

- 237 展开竖屏复测「我的 → 界面 → 主题色 → 自定义」。橙色预览圆点上滚后在确认按钮背后呈渐变模糊，回顶首行清晰，关闭回到界面设置。保留原选色，恢复设备电源。
- 本轮验收覆盖上述普通弹层。完整过程记录在各项目产物目录，三款 App 的结果见 Koma 当前工作单。

## 公共半模态标题渐变恢复（2026-11-03）

- 用户明确要求三个App恢复为规避深色透明问题而关闭的半模态标题渐变。本次只给 NextNModalScaffold 恢复 HDS 渐变，并由滚动偏移控制生效；保留现有按钮、尺寸、内容和关闭动作。历史原页面标题栏滚动缺陷及其暂停范围不由此重开。
- 当前主仓签名 Release 已构建，237 VDE-AL00 展开竖屏1320×2120，通过普通“我的→界面→主题色→自定义”检查浅色打开、滚动、回顶及深色初始状态。首行零偏移清晰，滚动后标题下方呈渐变，回顶恢复清晰。深色初始未见露底。取消返回原界面，原外观偏好逐字恢复，系统浅色、原10000ms与睡眠恢复并释租。
- 原始证据和候选在 `.hvigor/outputs/modal-gradient-20261103/`；哈希、安装回执、浅深色截图及恢复结果均保留。当前构建包含工作区原有Reader修改，本次不改动或提交它们；此结果只覆盖上述设置弹层，其他半模态由公共实现同步，不称逐项实测。

## 同一共享主线接入（2026-11-02，具名路径）

- 用户明确同意 N/E/K 固定同一 main 提交并接入所列主线样式、手势与跨章行为；当前共同版本193ad1f。采用和职责依据只见 [共同工作单](../plans/active/shared-reader-replacement-work-order.md)。
- 237 VDE-AL00展开竖屏1320×2120，NextN1.0.8/code11签名debug：普通完整下载→共享阅读→系统分享取消→关闭返回通过；最终核心修复后，连续两次同页重载、真实滑动1→2、关闭返回及队列/历史/模式恢复通过。初始重载黑屏和禁用菜单反例保留，未通过修改期望放行。
- 临时源码和测试包已恢复，正常120000ms超时且无override、设备释租。原件在NextE `.hvigor/outputs/shared-crop-unification/`。跨章、其他来源和Koma设备路径未由本次样本验收；既有具名结果继续保持原边界。

## 已采用v3与普通入场组合（2026-10-26）

- 用户已明确采用两候选；当前Kit a9d7c641保留e3f3cc1加载交接，197实际签名Release38227006B/1.0.7code10。158完整244编码帧的普通进入/返回/重入已顺审，真实动画与原生完成才放行全屏；短返回本机未形成在途取消，不扩大结论。
- 161同686734实际连续12/34；162普通及六组8000反向完整595帧已审，未见整页短空。163原LTR1/34、另一记录2/201及2/2保持，164原7项下载读回。顺序暖缓存样本不是FPS或全内容接受。
- 原件仍沿本仓reader-loading-background-20261011/.../shared-mutual/adopted197-nextn-*；Koma租约反例及修复、NextE组合各自保留，精确提交/CI和唯一剩余队列取Koma CURRENT_STATUS.md。

## 模式切换的加载反馈（2026-10-25）

- 仅加载修复v2，Kit e3f3cc1（与所测7334B补丁相同）；N签名Release38223466B/1.0.7/code10，197 ALN-AL80竖屏1260×2720。145同686734原1/34，分页→连续→分页全169帧已审；原114仍有既有反馈，122原图已显示且反馈退出。
- 147普通首缩略图飞行→缓存原图→返回全91帧已审，原29/31另看；没有自然请求等待，不以此替代原缩略图加载验收。148正常返回历史，原1/34与另一原记录2/201保持，原7下载及桌面读回。
- 原件沿本仓`reader-loading-background-20261011/.../shared-mutual/mode-loading2197-nextn-*`。E/K分宿主记录；只同步共同加载修复，缓存候选v3源码已撤出、补丁保留，未采用。Legacy/异常/全屏入场不扩认。

## 上栏实际显示时序（2026-10-25）

- 共同57c65de、N签名38225452B/1.0.7code10；197 ALN-AL80竖屏1260×2720，从普通历史686734进入原1/34。119完整61编码帧/2联系表及原4/5/6、18/19/20亲审：两次先状态栏，上栏出现位置稳定，正常Back同详情。120返回原7下载及桌面。
- 原113下移和117阶段日志保留；API回执早于原生area，不能以一帧推断显示完成。诊断10行已撤；当前共同层统一完成信号、零区域可用及取消，原因/取舍见Kit Consumer contract。外观、偏好和读位保持。
- 只接受上述具名显隐与返回，非入场动效或全屏总项完成；零区域真实窗口及快速在途取消未验。E/K及精确CI各自记录，完整未完成队列仍为Koma CURRENT_STATUS.md。

## 连续跳页阶段诊断与恢复（2026-10-25）

- N101普通历史686734/34页→连续滑块1→17→1，100帧/3联系表已顺序审阅。目标等待保留加载反馈；source16默认获取48ms、enhanced1ms，增强资源04:42:28.269→有效呈现回执.554；source17为.266→.504。只将等待定位到文件获取后，尚未区分全部解码、几何与呈现成本；N068相邻短缺页和性能总体仍OPEN。
- 8行临时Core身份日志已从Root及N消费目录精确撤下，补丁保留在`.hvigor/outputs/reader-gap-phase-diagnostics/temporary-shared-core.patch`。103明确安装原稳定38205248B，105普通重开读回LTR和1/34，107原7项完成下载及既有2/2保持，108回原桌面。未改缓存、网络、质量或预载深度。
- 原片、原始PTS、阶段日志及恢复回执保留在`reader-loading-background-20261011/.../shared-mutual/gap-phase-nextn-*`。唯一工作队列与时间线仍为Koma CURRENT_STATUS.md；本轮未新增共享产品代码，不扩大任何宿主性能验收。


更新时间：2026-10-24。此页记录实际证据，不能产生任务、授权或全产品通过结论。
用户已要求记录 N/E 原渐变问题后返回 Koma；当时持续任务为 Koma 首版 App 与中文源，唯一队列为 `/Users/honjow/git/Koma-production-20261010/docs/CURRENT_STATUS.md`。N/E 原渐变缺陷仍 OPEN 并暂停，旧自动唤醒和历史“下一步”不能恢复它。2026-10-14 用户新增要求检查并处理 NextE/NextN 未提交修改，已完成本地提交及历史 WIP 保存；此事不恢复原渐变设备调查。Reader 历史队列见 [共同工作单](../plans/active/shared-reader-replacement-work-order.md)。
用户禁止 DevEco IDE、工程信任/自动签名授权及独立诊断 App；已明确允许的现有 HDC 诊断和 Koma 现有命令行构建、签名、安装各限其原授权范围。原问题根因与未修复边界见下文及[事件记录](nextn-original-gradient-incident-20261013.md)。

## 连续单元渲染输入收敛（2026-10-24）

- cdb9c22仅收敛稳定原图单元的渲染输入；加载/解码/替换/错误/pending入场继续使用当前帧，Core选择与租约不变。544项检查及三宿主签名构建完成。
- 197明确安装N38205248B/1.0.7code10。同686734/34页12起点六组8000反向，061→067 Cell808→85，主线程最大38.032→20.362ms、>33.34ms2→0；顺序暖缓存，不是FPS或性能总项通过。
- 068全284帧/8联系表已按序亲审，快速往返正文连续，滑块17与原生条选中17一致。跳页时相邻页短暂空缺保留待查；070亲核原LTR1/34，071原7项完成下载保持。E/K独立结果见[共同工作单](../plans/active/shared-reader-replacement-work-order.md)。

## 普通阅读不排队空入场测量（2026-10-24）

- bb2a80d仅在排队前提前已有无入场/已结束条件；538项检查和三宿主构建完成。197 N38201451B普通缩略图进入/原图/返回059全95帧已审，062原LTR1/34、063原7下载保持。
- 同34页第12页六组反向061均值5.877ms、最大38.032ms、2帧>33.34ms，顺序暖缓存，不是FPS或性能全通过。E新105页原图交接、K默认签名恢复及数据保持结果见[共同工作单](../plans/active/shared-reader-replacement-work-order.md)。

## 隐藏缩略条工作暂停（2026-10-24，c9494dd有限实测）

- NextN签名Release38201434B/1.0.7code10已明确覆盖197。同Non-H686734/34页、第12页起、六组8000速度反向：042→050隐藏Rail/Tile更新93/304→0/0；宿主frame_slice均值9.492→6.115ms，最大51.843→48.364ms，>33.34ms18→5。顺序暖缓存样本，不是clean AB或显示FPS，性能仍OPEN。
- 051全424帧/12联系表按序亲审；053–055实际选页、滑块与隐藏再开对齐成立。056原LTR勾选与1/34亲核，057回原7项完成下载、686744仍2/2。原图、命令与PTS沿本仓`reader-loading-background-20261011/.../shared-mutual/continuous-nextn-*`。
- Kit537项检查及三宿主签名构建完成；可见样式、加载反馈、转场与Legacy保持。E/K独立结果见[共同工作单](../plans/active/shared-reader-replacement-work-order.md)，完整未完成队列仍为Koma CURRENT_STATUS.md。本次依赖采用及精确CI另记。

## 缩略图到原图交接（2026-10-24，4bf42eb具名验证）

- **失败保留**：E022第120帧仍是放大低清图且进度已退；原4a4659d的交接接受结论撤回。它只修复请求等待期，解码回调时entry仍把原图opacity设为0。旧录屏与CI保留，不能抵消该反例。
- **共同修复**：4bf42eb由现有entry的匹配页/slot/load和原图透明度决定隐藏期；解码后仍隐藏时保留加载反馈，原有reveal放行原图时一同退出。没有新宿主遮罩、延时或转场/样式/缓存改动；保留可读旧图及终止错误的既有分支。反例检查先失败，修改后相关43项及全536项通过。
- **197普通入口**：N38202032B/1.0.7code10与E38178566B/1.3.6code42均明确安装。E027实际Non-H4277955全151帧/5联系表；N032实际Non-H686734全269帧/8联系表，均按顺序亲审并另看原91/92：91低清预览+原加载面板，92清晰原图且面板退出，正常返回同缩略图。E022误判不再沿用；只接受这两个具名入口。
- **构建与边界**：N/E/K签名Release完成；K没有entry preview输入，仅构建不称K缩略图验收。E现有CI preflight通过。其他模式、Legacy和自然异常未由本轮接受。原件沿NextN `.hvigor/outputs/reader-loading-background-20261011/.../shared-mutual/thumbnail-reveal-*`，命令/原始PTS/全部解码帧保留，哈希关闭。
- **状态**：共同4bf及N/E已同步，N a0211fa7精确CI40092801190、E26a447c2精确CI40092801362均成功；唯一未完成队列仍是Koma CURRENT_STATUS.md。N033已普通返回原Downloads、原686744仍2/2；034已正常返回E画廊与Koma原书架，原4212986未操作。

## 缩略图等待原图的加载反馈（2026-10-24，旧4a记录，交接结论已撤回）

下列旧帧判定已被用户反例否决；当前结果见上方4bf具名验证。

共同4a4659d由当前原图就绪状态决定反馈，预览不再关闭它。N签名Release1.0.7/code10/default产品38202576B，010明确安装成功；E及K同实现构建成功，各宿主接受范围分别记录。

197原N688588/009真实等待无指示器已复现。修复N686370/014从普通Non-H列表→详情首缩略图→Reader→Back，全255帧/8联系表按序亲审；41–81原面板保留，82起原图可读且无面板，60/82原帧另审，原返回正常。未清缓存、改网络、偏好或转场。016将原686744恢复2/2，024确认原7项完成下载和2/2并回Koma书架。023错误包名启动留在E，未作为N恢复证据。

原件在`.hvigor/outputs/reader-loading-background-20261011/device197__ALN-AL80/not-applicable/portrait-1260x2720/shared-mutual/thumbnail-loading-*`。此为上述入口加载/呈现/返回结果，不外推其他布局、Legacy或异常。唯一未完成队列继续Koma工作单，不以本次通过停止其余工作。

## 连续末页在设置暂停后的目标保留（2026-10-23，具名路径）

Kit `d8b568d` 保留宿主设置/后台暂停前的显式页目标，真实用户滚动、导航改变或销毁仍按原规则释放。NextN pin `25a085a2` 已推 main，精确 CI `39959270115` completed/success；Release 1.0.7/code10/default 产品 38201134B 于197的018明确覆盖成功。

普通下载既有686744 Non-H：019原LTR2/2；020切连续并显式选择末页2、打开宿主设置；021不修改关闭仍2/2，整图已亲审；022 LTR→连续往返仍2/2；023恢复原LTR后普通返回重开仍2/2原图亲审；024回原7项完成下载。未改增强偏好、翻译、布局或动画。该两页只证明具名暂停/模式往返及返回保位，不能外推长列表性能、Legacy、所有设置或真实进程死亡。

原件沿 `.hvigor/outputs/continuous-reader-performance/device197__ALN-AL80/not-applicable/portrait-1260x2720/sheet-target-*`，哈希关闭。同一197显示override和租约由Koma主执行者继续使用，完整未完成队列仍在 `/Users/honjow/git/Koma/docs/CURRENT_STATUS.md`，不由本次局部通过停止工作或复活原渐变任务。

## 连续图像面积回调去重（2026-10-23，有限受影响路径）

共同 Kit `42e8713` 对纯位置变化且尺寸相同的 `onAreaChange` 不再重建图像变换；真尺寸变化保留原缩放 reflow。测试校正后继 `df052f4` 与其产品源码相同，全530项通过。NextN采用提交 `b27dcab5` 已推main，精确CI `39939956932` 成功；本轮未改变N的处理服务、手势、菜单或动画。

197（ALN-AL80，竖屏1260×2720）009实际覆盖38209064B/default产品Release1.0.7/code10。普通下载进入现成NonH686744，原LTR2/2；012切连续后013六对快速往返、双击放大及平移，231原始帧/7联系表和180/194/230原图已按序亲审，无图片空白或中央加载覆盖。014正常菜单重置缩放，015恢复LTR2/2，016普通返回重开仍2/2，017回原7项完成下载；未改增强偏好、未开启翻译或上传。现成两页只覆盖这些功能，不证明长列表快速性能或所有内容通过。

原件：`.hvigor/outputs/continuous-reader-performance/device197__ALN-AL80/not-applicable/portrait-1260x2720/shared-area-*`。同一197跨宿主租约和86400000ms显示override仍由Koma主执行者继续持有，不能把017返回下载称整个设备场景结束。当前完整剩余队列仍在 `/Users/honjow/git/Koma/docs/CURRENT_STATUS.md`；旧渐变问题不复活。

## 共享图片与加载互斥（2026-10-20，普通具名路径）

Kit `3a7b56d`，N `7e6ad50a`、E `cdc03d52`；197正常保留数据覆盖安装N1.0.7/code10、E1.3.6/code42。ALN-AL80竖屏1260×2720，从普通下载封面进入详情后点阅读，N686744实际2→1→2、E4212986实际13→14→13，均Back回原详情。N210帧和E695帧连续录像全区间顺序审阅，进入边界另看原帧；正文出现时中央图片准备层已退出，后续翻页和返回未见该层覆盖正文。仅接受本次具名路径，不接受所有布局/Legacy/异常重入或全软件。

本次checked设备执行关闭哈希计算，回执 `artifactHashesEnabled:false`、摘要null；未清数据、缓存或改偏好。原片、PTS和全部解码帧位于 `.hvigor/outputs/reader-loading-background-20261011/device197__ALN-AL80/not-applicable/portrait-1260x2720/shared-mutual/`。最终返回原7项已完成的下载页；电源读回系统Timeout=120000ms、无OverrideTimeout，租约已释放。恢复与后续动作见[共同工作单](../plans/active/shared-reader-replacement-work-order.md)；局部结果不构成发版验收。

## 可选居中纵向悬浮按钮（2026-10-20，具名路径已验证）

- 用户范围：移植 NextE 的同一可选布局，保留默认底部导轨；纵向阅读胶囊与下方独立收藏同为 46vp 宽，保留原字号、16vp 可见边距和左右屏外切换。
- NextN 签名构建成功，语言资源和设置备份检查通过。237 为 lab-foldable / VDE-AL00、展开竖屏 1320×2120；两种材质的完整切边录像、阅读进入/返回及收藏路径已验证。P9999 临时显示样本在光感/实心均未拆开数字、未截断或加宽；NextE 的 P1000/P9999 验证与本地提交 `4015188c` 单列于其本仓证据。
- 源码样本已撤销；正常包 SHA-256 `448e6581670f084b7073b7b7b85029697048fb7d39f440a91155b2737b3c10ac` 已安装并从普通入口冷启动。恢复底部导轨、光感材质、智感握姿及未收藏状态；最终回执显示系统 Timeout=120000ms、无 OverrideTimeout。未注入持久进度。
- 原始证据：`.hvigor/outputs/gallery-centered-fab/`，最终安装恢复回执位于 `lab-foldable__VDE-AL00/unfolded/portrait-1320x2120/validation/final-production-restored-001/`。短高度回退仅完成源码边界核对，不包含短窗口实机验收。本次仅范围内本地提交，不推送、不发版；无关 Reader WIP 保留。

## 双 App 转场一致性修正（2026-10-16，具名路径已验证）

- 用户范围：两边列表到详情自定义主转场350ms、Reader缩略图主转场300ms；核查平板双栏回退和NextE缩略图重载。保留原曲线、样式、全局400ms及图像淡入时长。
- NextN改动：Index使用局部350ms，ReaderThumbnailTransitionCoordinator使用局部300ms，相关比例交接同步。没有修改共享reader-kit或画廊数据逻辑。
- 原因区分：NextE点击时重复syncDetailFirstPage替换缩略图，造成整页loading和source_snapshot_failed；改用已有幂等seed后已在103验证。NextN无同样批量重载，实机原缩略图转场开关为关闭；临时开启后，修改前的包已经能完成双栏缩放往返，因此不把关闭时的系统动画认定为双栏故障。
- NextN签名候选包已构建安装；103实时Connected、MLR-AL00、横屏2560×1600、系统1x。candidate-split同一gallery687770/page0完整101帧，源缩略图缩放进入和返回、邻图稳定；list350-roundtrip完整91帧，普通列表封面展开及返回，日志snapshots_ready且push/pop均isCustomAnimation:1。按时序审阅全部联系表并复核原帧；这是普通路径行为验证，不声称合成器精确耗时等于配置值。
- 检查：签名构建、生产Reader准入测试、V1扫描和diff检查通过。既有test_gallery_reader_transition_contract.mjs仍有一条直接readerImageOpacity表达式的正则断言失败；当前源码使用openingContentOpacity，未修改HEAD运行同一测试也失败，本次没有改该行为或放宽断言。
- 恢复：restore-preferences读回平板布局“仅横屏”、缩略图转场false（测试前原值）；final-restored回到浏览，保留原横屏和AWAKE/OverrideTimeout86400000ms，移除本轮设备临时JSON/PNG。录像已由runner接收并清理设备副本；租约已释放。未提交、推送、改版本或发布。
- 原始证据：`.hvigor/outputs/split-transition-20261016/`，冻结包nextn-split-fix-signed.hap；阶段证据位于lab-tablet__MLR-AL00/not-applicable/landscape-2560x1600/default-entry。NextE对应证据为其自身`.hvigor/outputs/default-reader-entry-20261015/acceptance.md`。

## 关于页 Telegram 群组入口（2026-10-14，具名路径通过）

用户要求的 NextN / NextE 关于页 `https://t.me/erosTeamG` 入口已实现。指定设备实时解析为 `192.168.50.103:12345`；MLR-AL00，竖屏1600×2560，非折叠设备。

NextN 1.0.7/code9 与 NextE 1.3.6/code41 均签名构建成功并保留数据覆盖安装。普通路径分别为“我的 → 关于”和“设置 → 关于”：新增行显示完整链接，点击后系统浏览器实际显示 erosTeam 群组页面和 VIEW IN TELEGRAM 按钮，随后均返回对应关于页。仅验证群组页面与入口，未执行账号加入动作；安装HAP系统路径拒绝shell读取哈希，保留明确安装回执、版本读回和本地构建哈希，不声称取得安装包哈希。

两仓V1扫描均为0 file(s)，四套语言资源key一致无重复。测试结束已恢复原override10000ms，正常timeout600000ms未改；本轮设备临时文件在接收后移除，原始本地证据保留，租约释放。新增列表行沿用原样式，未改其他UI，本次变更作本地提交，未推送。

完整构建身份和原始证据：`/Users/honjow/git/NextE/.hvigor/outputs/about-telegram-20261014/acceptance-summary.json`。下方其他专项记录保留各自范围和状态，不代表本次任务范围。

## 原渐变模糊滚动缺陷（OPEN，按用户要求暂停）

用户要求保留原渐变效果，修复无状态栏反复滚动时背景消失/范围异常。本轮擅自换成非渐变模糊，已被用户拒绝；任何替换后的测试均不能接受原缺陷。

源码恢复原 SHA：N `58a45f2b33559cfb01bf32ecf9a934a54a121e1b1f6ba4f6885e725641731aff`，E `289bfe3a40a044eaab760a8fb5d916ab79117116122262f1f47d0888ef5f9bf9`；原 Index 保持，本轮产品 diff 已撤回、未提交/推送。

197 已实际保留数据覆盖安装原渐变包：N `e1a393acbf9b37caadcfefb26acd4a0763696a8d9518459438507ebbad210bea`，E `526fa6afaffc744ec33cbe0334fa922a2f1bcbe570b2434a9b6e131a009358f6`。03:15:52恢复竖屏及原 override10000ms，正常 timeout120000ms未变，租约释放。未清数据；本次撤回没有测全数据字节相等，也没有验证原缺陷修复。

恢复回执：`.hvigor/outputs/next-titlebar-recheck-20261013/device197__ALN-AL80/not-applicable/portrait-1260x2720/ne-titlebar-45-restore-original-apps-and-timeout/run-metadata.json`。
复盘和原始证据见 [界面记录](nextn-ui-change-ledger.md)。N/E/K规则精简已完成；当前调查原渐变生命周期，不再测试或保留非渐变替换。

只读调查：具名原渐变区间没有配置重发，已有trace只记录遮罩绘制/跳过测量，没有高度归零的写入函数。197当前系统`OpenHarmony-7.0.0.105`/API26；HDS包版本查询失败，系统库列举返回`Permission denied`，均不能因工具exit0判作成功。未读取系统代码、未改权限/设备设置。该读取分支停止，原缺陷仍OPEN，缺版本对应的高度写入依据；不猜参数、不换效果。细节：`/private/tmp/next-titlebar-recheck-20261013/original-gradient-readonly-review.json`。

本次原包调查（04:09–04:42，197横屏2720×1260）：N窗口400/PID18577、E窗口401/PID22300分别由普通列表上滑复现。实际原生 `MaskBlur`（N91/E102）高度410→0，下滑后回410；`HdsTitleBar` 仍为306高，固定来源栏仍显示。两次有限原生日志/trace未给出高度写入函数，HiLog均已恢复I。不能据此断言SDK根因已经证明，也不能称已修复。

E完整两次来回录像共257帧，已按时间顺序审阅。录屏指示器在第7–121帧带出状态栏，第一组不能作为无状态栏证据；指示器消失后的第二组仍出现渐变背景消失。N本轮只有原生读回及失败/恢复截图，没有新的连续录像。`ogc09` 的PNG取证失败，不接受整个场景；其实际原生/log/trace组件单独保留。早期 `hilog -x` 与 `-z` 组合报错属于命令参数不兼容，后来按公开CLI正常取得日志，不是安全拒绝。

独立原渐变复现工程 `/private/tmp/next-original-gradient-repro-20261013` 已编译未签名，尚未安装；仅用本地色块列表、ADAPTIVE材质和同一固定bottomBuilder/SCROLL_UP组合，不能代替N/E验收。DevEco“信任项目”被自动审批拒绝；安全预览实际不加载配置，运行/调试禁用。该路径已按最新人类禁止停止，不再申请其授权。当前接续仓库、既有取证和公开源码调查；原生高度写入依据仍缺失。

本轮未改、构建、安装、提交或推送N/E产品。E已恢复原订阅来源并用实际画面确认；04:42读回竖屏1260×2720/rotation0、正常timeout120000ms/override10000ms、HiLogI、原N窗口400前台。全部具名证据及录像边界：`.hvigor/outputs/original-gradient-cause-20261013/observed-facts.json`；此前原包覆盖安装回执与本次复现分别保留。

获准 HDC 后的新取证：`ogc26/28` 读取节点62时 N 两次 CppCrash，故障栈为 `DumpTreeById → RosenRenderContext::DumpAdvanceInfo → Gradient::ToString → OffsetT<float>::ToString` 空指针；原库 BuildID `892753bc0d7af42b5cd8d36ff2e699c7`。两次退出均发生于上滑之前，后续输入落在 E，不能计作 N 滚动证据。已停止节点62查询；该诊断崩溃与原模糊缺陷的因果关系未知。`ogc32` 保留具体调用栈；此前 runner 只保留输出末尾8000字符，未保留栈头，不能把那些末尾日志称为调用栈。

`ogc33` 同一 N1.0.7/code9、窗口400/PID53094、无状态栏横屏2720×1260普通上滑/下滑：只读已成功节点23/91/24/66，没有新的退出。标题文字及菜单 Alpha 变为0；MaskBlur 高410→0、位移Y182，而固定来源栏仍显示；下滑后高恢复410。三份原画面及原生结果已核对。这把故障收窄到动态隐藏时模糊覆盖与保留来源栏不一致，尚未定位实际高度写入函数，不是修复验收。官方 FAQ 的共享 Scroller/内容裁剪案例不证明本次高度归零原因，未据此改参数或父树。

本轮结束实际恢复：`ogc33` 读回竖屏1260×2720/rotation0、正常timeout120000ms/override10000ms、HiLogI、N窗口400前台；租约 `20261012-211100-8113bd37` 已释放。系统库目录列举已被设备拒绝，SDK预览实现为mock，独立App与IDE路径被用户禁止，这些限制只关闭对应调查路径，不能成为整个任务停止依据。保留 OPEN，不以回退、诊断崩溃定位或文档核对宣称原问题完成。

本次接口与调用链核对：SDK及官方文档把 `bottomBuilder.builder` 标为必填，N/E和原参考V2Next均只传缓存的 `builderComponent`；来源栏实际已经挂载，未取得遗漏字段会导致MaskBlur高度归零的运行实现依据，因此不补字段试错、不将其认定为根因。官方接口允许标题区域隐藏而底部区域保留；`showType`只在SCROLL_UP_TO生效，当前SCROLL_UP不受它控制。官方固定分类栏示例使用普通NavDestination，不能替代当前HDS父树。源码和文档未提供安装版本的高度写入分支；当前取证能力仍缺该依据。具体来源、源码摘要和未证实项保留于 `.hvigor/outputs/original-gradient-cause-20261013/hds-interface-audit.json`；本次未操作设备或改产品，问题仍OPEN。

本次接续：`ogc34`仅唤醒和读取状态，未滚动、未改设置、未构建/安装，租约已释放。用户指出重复成本后停止拟议的重复复现。重新分析既有`ogc09/17` trace：两者各117个滚动事件；E在同一上滑区间另有MaskBlur102 opacity从0到1的实际记录，最终高度仍为0。该证据不能给出高度赋值函数，但后续修复不能仅处理透明度而忽略几何高度。逐项消息和时间保留于 `.hvigor/outputs/original-gradient-cause-20261013/existing-trace-state-sequence-review.json`。

本次复用既有证据，未重复普通滚动：原 N/E HAP 摘要核对及离线字节码确认仍请求 GRADIENT_BLUR、hideBottomBuilder=false/hideStatusBar=false，排除恢复包丢失这些输入。原 Index 与旧诊断 v3 的精确差异只有日志、非响应式计数和只读查询；旧配置未重发观察仍限其具名区间。两份原包布局中，MaskBlur 的 min/max/percentReference/selfIdeal 高度均为0，外层标题仍306；缺少的是产生该约束的函数和输入。具体材料：`.hvigor/outputs/original-gradient-cause-20261013/current-investigation-review.md`。

新的只读取证能力核对 `ogc39`：measure/layout trace 参数均返回 errNum1002，虽exit0但读取失败。公开 OpenHarmony 参数定义将1002定义为SELINUX_RESULT_FORBIDED；未把它称为参数不存在或读取通过。没有写参数、重启App或启动新trace，租约已释放。公开测量源码虽提供parentConstraint日志，不能替代安装版本HDS实现；该被拒读取路径停止，其余证据原样保留。`ogc35`未获得HDS配置，`ogc37/38`仅返回后台窗口头，均不算配置或视觉验证。Hindsight纠正两次自动审批拒绝，没有写入成功。

新增准确文件调查：用户补充授权后，`ogc40` 通过普通HDC成功读回单份 `libace_compatible.z.so`（74,547,968字节，SHA256 `1166bd929a53a5cfbb5366fddf5a2903776935bb906f712ce097891ea5d14156`），BuildID与既有栈完全一致。展开压缩调试数据取得254,716个符号，但没有HDS命名符号或HdsTitleBar字面量，不能把普通TitleBar实现当作HDS原因。旧目录列举拒绝不等于准确单文件不可读，已由本次实际回执纠正；文件仅本地分析。

`ogc42` 从已有NextN故障事件Maps找到实际HDS模块；用户补充许可后，`ogc43` 已完整读回两份文件，仅本地分析。native库1,281,600字节，SHA256 `aefe7a42c60e29ee4877d9df958c26bfc28f39438702d10382c080550049947c`，BuildID `105436851bece37e34fcc35319e66004`；ABC 58,196字节，SHA256 `b4eab3c059201ad3a955fd8fed3ba9339305ab98421aed07f6720b3c0cf21e7c`。实际传输stdout与文件大小/文件头一致，租约已释放。未新增滚动或改产品/设备状态。此前“尚未取得系统实现”的调查限制已被本次证据解除。

**当前根因依据**：实际HDS库 `HdsTitleBarDynamicPattern::HideTitleDefaultStyle` 在 `0x8e320–0x8e368` 对 `safeAreaTop≈0` 写入动态遮罩目标高度0，未考虑仍保留的bottomBuilder。`HdsNavigationLayoutAlgorithm::Measure`随后将此高度送入Mask和MaskBlur两者的测量约束。已用实际libace函数表确认间接调用为MeasureNode；已有N/E日志分别记录safeAreaTop=0，既有布局记录来源栏保留、MaskBlur410→0，下滑恢复410，与同库ShowTitleDefaultStyle写回初始高度对应。这里是实际版本的静态写入分支与现场证据交叉核对，没有逐指令运行跟踪，也不是修复验收。

完整函数地址、字段来源、证据路径与修复边界：[HDS高度写入调查](../../.hvigor/outputs/original-gradient-cause-20261013/hds-native-height-cause.md)。原问题仍OPEN。需要修正的计算位于系统HDS私有实现，现有公开接口未找到直接覆盖该高度的受支持入口；未修改系统库、写私有运行内存、换样式或用参数试错。后续缺的是保留原样式/行为的可维护修改落点及其实际验收，不再重跑已证故障或沿用“系统代码未取得”的旧阻塞结论。用户现已要求返回Koma；本项保留OPEN，暂停接续。

本次公开修复接口复核已读取官方 HdsNavigation 全文及两份相似故障 FAQ。FAQ 的 Scroller 共用问题与当前 N/E 独立 Scroller、单个当前绑定不符；裁剪问题也不能纠正已确认的零高度测量。公开 `maskExtraHeight` 控制初始遮罩额外高度，实际 Measure 读取后，隐藏分支仍可直接将动态目标写0，不能靠增大参数修好。没有改参数或再跑设备。详见[公开接口核对](/private/tmp/next-original-gradient-exact-library-20261013/official-docs/repair-interface-review.md)。当前阻碍产品修复的是缺少保留原效果/行为的受支持修改落点；直接修改系统私有库不在用户仅本地分析授权内。官方检索未取得针对此分支的修复版本公告，不据此宣称所有版本无解。根因调查结果保留，原缺陷仍OPEN，用户现已要求返回Koma；本项保留OPEN，暂停接续。

## 共同 Reader 的有限证据

| 问题 | 已观察边界 | 未证明部分 |
| --- | --- | --- |
| N 进入阅读器时正文上叠裸指示器 | 2026-10-11修复后的686616普通分页进入、翻页、返回/重入具名录像 | 全无缓存、所有布局、失败/Legacy及所有入口 |
| 超分/变体预处理 | 2026-10-12 N686744、E4212986、K原图消费者具名区间 | 全布局、native在途取消、全 Reader |
| 自动翻译预处理 | N686744获准的两页 Torii 已实际请求并用于下一页 | E新服务、语言质量及其他页；不得重复消耗额度 |

完整包/源码绑定、原片、观察边界及下一动作在共同工作单。N大小信息显示“未知”仍OPEN。共享代码不替代各宿主验收。

## 历史证据与账号

[全部历史验收](nextn-acceptance-history-through-20261013.md)按原字节保留，SHA256：`b3da3c2a1021247e84f2369d6aea8b604e6f4f79598eef16c5df9f7595bd2533`。旧“当前安装”和旧下一步不调度现在的工作，既有接受仅覆盖各自原包/依赖/路径。

账号工作只有当前用户指令或当前原生 Account/Favorites 反例才能接续；按 [S0–S6](../device-protocols/nextn-account-login-acceptance.md) 和 [登录尝试记录](nextn-login-attempt-ledger.md)执行，不用旧账号担忧停止其他产品工作。

## 2026-10-13 用户切回 Koma

用户明确要求先记录本问题前因后果，再返回 Koma。完整[事件记录](nextn-original-gradient-incident-20261013.md)已保存，包含原始反馈、未经授权的样式替换与撤回、实际HDS根因、证据边界和未完成项。原渐变缺陷仍OPEN，本项暂停；不由旧自动唤醒自行恢复。

## 2026-10-14 未提交修改处理

用户检查后明确要求处理。主目录的规则/验收记录、两份原 geometry WIP 与 NextE 反向连线检查已作范围内本地提交；其他历史工作树分别保存为未重新验收的 WIP 检查点，原源码字节与原分支 HEAD 保持。25 个工作树及 Reader 子仓均读回无未提交改动。181 份旧本地输入/日志保持原路径和字节，仅精确本地 Git 排除，没有删除原材料或隐藏产品源码。

完整提交表、原 diff、文件哈希、原分支与读回见[处理记录](../../.hvigor/outputs/uncommitted-review-20261014/review.md)。NextE 现有完整 preflight/V1 零文件扫描通过；未重做 N/E 设备验收、未推送。原 geometry 仍限既有具名证据，Koma App/Kit WIP 未改变。本项完成后接续 Koma 原目标。
