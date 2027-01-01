# eh-flutter-test

综合类漫画客户端，主要面向安卓。Kazumi 式界面与操作逻辑，一个软件同时浏览 EH（E-Hentai / ExHentai）、禁漫天堂、picACG 三个站，左上角一键切换内容源。

- 三源合一：热门 / 排名 / 最新 / 推荐，搜索、详情、阅读、收藏同一套操作
- EH 标签中文翻译（EhSyringe 同源标签库），中文搜标签
- 账号登录（禁漫 / picACG），登录后本地收藏与账号收藏自动合并，一条不丢
- 手机端深色界面、3 列海报网格、底部导航，与 Kazumi 手机版一致；Windows 版宽屏适配、键盘翻页可绑定

## 功能

- 首页画廊网格、加载下一页、刷新
- 搜索（关键词 / tag 语法）+ 分类筛选（Doujinshi / Manga / Artist CG 等）
- 画廊详情：封面、分类、页数、语言、文件大小、标签分组、缩略图墙
- 阅读器：逐页加载原图、缩放、进度条、点缩略图从该页开始
- 本地收藏（详情页爱心，保存在本机）
- 设置：E-Hentai / ExHentai 切换、登录 Cookie、阅读器按键绑定

## 宽屏适配（像 Kazumi 那样宽广）

- 窗口 ≥1200px 时侧边导航展开为带文字的宽栏，窄窗口自动收起
- 画廊网格按窗口宽度自适应列数（`SliverGridDelegateWithMaxCrossAxisExtent`），
  窗口越宽列越多、卡片不被拉变形
- 详情页宽屏为左信息栏 + 右缩略图墙，窄屏自动上下排布

## 安卓适配

- 窄屏（<600px）自动切换为底部导航栏（首页 / 搜索 / 收藏 / 设置），
  宽屏保持 Kazumi 式侧边导航
- 画廊网格手机上 2 列、详情缩略图墙约 3 列，边距收紧
- 阅读器触摸操作：左右滑动翻页、点按左/右三分之一翻页、
  点按中间显示/隐藏顶栏和进度条、双指缩放
- 系统返回键/侧滑返回：阅读器、详情页正常返回上一页；
  在非首页标签页按返回先回首页，再按才退出

## 阅读器键盘翻页（Windows，可绑定）

默认绑定，设置页可逐项改键：

| 按键 | 动作 |
|---|---|
| → / ↓ / 空格 | 下一页 |
| ← / ↑ | 上一页 |
| Home | 第一页 |
| End | 最后一页 |
| Esc | 返回 |

## 运行（Windows）

需要 Flutter SDK 与 Visual Studio 的「使用 C++ 的桌面开发」工作负载：

```powershell
flutter config --enable-windows-desktop
flutter create --platforms=windows .   # 首次生成 windows/ 工程目录
flutter pub get
flutter run -d windows
```

打包：

```powershell
flutter build windows --release
```

产物在 `build\windows\x64\runner\Release\`。

## 运行（Android）

需要 Flutter SDK 与 Android Studio（或 Android SDK + JDK 17），
手机开启 USB 调试并连接电脑（或开模拟器）：

```bash
flutter create --platforms=android .   # 首次生成 android/ 工程目录
flutter pub get
flutter devices                        # 确认手机/模拟器在列表里
flutter run                            # 调试运行到手机
```

注意：`android/app/src/main/AndroidManifest.xml` 里已声明
`INTERNET` 权限（联网拉取画廊和图片，release 版必需；
这是本应用唯一需要的权限）。如果 `flutter create` 把这个文件
重新生成覆盖了，把 INTERNET 权限那一行加回去。

打包 APK（自己装机用）：

```bash
flutter build apk --release
```

产物在 `build/app/outputs/flutter-apk/app-release.apk`，
传到手机上安装即可（需允许安装未知来源应用）。

打包 AAB（上架 Google Play 用）：

```bash
flutter build appbundle --release
```

产物在 `build/app/outputs/bundle/release/app-release.aab`。
正式签名需在 `android/key.properties` 配置自己的 keystore，
未配置时 release 包使用调试签名，只能自己装、不能上架。

## 说明

- ExHentai 需要在设置里填登录 Cookie（`ipb_member_id` / `ipb_pass_hash` / `igneous`）。
- iOS 版之后再做；当前代码结构（models / services / pages / widgets）
  可直接复用，只需补对应平台工程。
- 本项目仅为个人学习用途的客户端界面，内容来自用户自行访问的站点。

## 扩展源（安卓先行，Kazumi 式界面不变）

界面与操作保持 Kazumi 式：宽屏侧边导航、手机底部导航、卡片网格、点卡片阅读、长按收藏、阅读器滑动/点按/键盘翻页。只新增内容源，不改现有功能布局；Windows 暂不显示扩展源页，后续再适配。

- 源：E-Hentai（内置，首页/搜索）、禁漫天堂 JMComic、picACG。一个源对应一个漫画站，统一 `MangaSource` 接口（搜索/详情/页图/登录/账号收藏），新增站点只需加一个实现并注册。
- 源管理页（安卓底部「扩展源」）：启用开关、API 域名可改（站点域名常变）、登录状态、合并账号收藏、退出登录。
- 登录：禁漫/picACG 用站点账号登录，令牌只存本机。picACG 官方 API 还需要签名头（api-key/HMAC，值随官方 App 轮换，未硬编码，见 `picacg_source.dart` TODO）；禁漫接口域名/响应会变，解析做了容错，失效时先在源管理改域名。
- 收藏合并：本地收藏与账号隔离保存，登录后按 `sourceId:漫画ID` 取并集合并到本地，本地记录永不删除/覆盖，重复只留一份，可重复同步。退出登录只删令牌，不动收藏。

## 界面（Kazumi 同款）
左侧窄导航栏：顶部搜索、底部推荐/排名/收藏/设置，选中浅蓝胶囊；手机与桌面同一布局。顶部大标题下拉切换热门漫画/排名/最新/推荐，右侧历史/关闭；海报圆角封面网格+下方标题。内容源 EH/禁漫天堂/picACG 不变。

## 内容源切换与标签翻译

- 首页左上角大标题下拉切换内容源：EH / 禁漫天堂 / picACG，首页内容随源变化；热门/排名/最新/推荐为标题下方次级切换。
- EH 标签中文翻译数据来自 EhTagTranslation 数据库（EhSyringe 同源）：首次打开详情/搜索时下载 `db.text.json` 并缓存本地（只存标签名映射），7 天刷新；详情页标签与分组名显示中文，搜索输入中文标签（如「巨乳」）自动映射回 EH 英文标签语法。
