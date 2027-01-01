# EH Kazumi Desktop（Windows 第一版）

Kazumi 式宽广桌面界面 + EhViewer 式内容浏览的 Flutter Windows 应用。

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

## 阅读器键盘翻页（可绑定）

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

## 说明

- ExHentai 需要在设置里填登录 Cookie（`ipb_member_id` / `ipb_pass_hash` / `igneous`）。
- 安卓 / iOS 版之后再做；当前代码结构（models / services / pages / widgets）
  可直接复用，只需补对应平台工程。
- 本项目仅为个人学习用途的客户端界面，内容来自用户自行访问的站点。
