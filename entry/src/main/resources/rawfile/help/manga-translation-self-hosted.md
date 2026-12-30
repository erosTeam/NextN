# 在 NextN 使用 Manga Translator UI

使用 [Manga Translator UI 官方版](https://github.com/hgmzhn/manga-translator-ui/releases/latest) 的 Web 服务。Manga Translator UI 负责识别、翻译和排版，NextN 显示译图。

1. 按 [上游 Web 部署说明](https://github.com/hgmzhn/manga-translator-ui/blob/main/doc/CLI_USAGE.md) 启动服务，在管理后台设置默认翻译器、模型和密钥，先用网页试译一页。
2. 在 NextN 的漫画翻译设置中，选择「翻译方式 → Manga Translator UI」。填写手机能访问的服务地址和 Web 账号。
3. 检查连接，选择目标语言。打开漫画后，可从阅读器菜单翻译当前页。

连接检查只验证登录和接口。试译时原图会发送给填写的服务，后续发给谁取决于服务端配置。如需从互联网访问，请使用 HTTPS。

原「自部署」保留旧地址和令牌。使用官方 Web 服务时，请在「Manga Translator UI」单独填写地址和 Web 账号。旧令牌不会用作 Web 密码。

## English

Start the [official Manga Translator UI Web server](https://github.com/hgmzhn/manga-translator-ui/blob/main/doc/en/CLI_USAGE.md). Set its default translator and model in the server settings, then try a page in the Web interface.

In NextN, choose **Manga Translator UI** in Manga translation settings. Enter the server URL and Web account, check the connection, and select a target language. The server translates and renders the page.

The original self-hosted service keeps its URL and token. Enter the official Web server URL and account separately under Manga Translator UI. NextN never uses the old token as a Web password. Use HTTPS for internet access.
