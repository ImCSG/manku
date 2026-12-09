# 漫库（Manku）

一款开箱即用的 Android 漫画阅读器：内置漫画源，装好就能搜书、看书；也可以把自己收藏的漫画放进来看离线。

- 内置漫画库（manhuaku.com.cn），4 条图片线路自动测速择优
- 横向翻页、纵向条漫两种阅读模式，随时切换
- 书架、阅读历史、本地漫画都保存在本机，不需要账号也能用

## 功能

- **内置漫画源**：搜索、详情、章节、图片一整套；切换线路时自动测速，也可手动指定。
- **双阅读模式**：横向翻页适合单页漫画，纵向条漫适合长条作品；支持双指缩放、阅读进度记忆、上一话 / 下一话。
- **发现与排行**：今日推荐、按地区与状态筛选分类、排行榜，另有漫画资讯列表与详情。
- **本地漫画**：导入 zip / cbz 压缩包或直接选一组图片，离线阅读；子目录会识别为章节。
- **书架与历史**：收藏管理，自动记录最近阅读；历史保留最近 50 部、90 天内的记录。
- **账号登录**：支持站内邮箱 + 密码 + 验证码登录，登录态本地保存。
- **图片加载**：请求带浏览器 UA 与 Referer，失败自动重试，图片磁盘缓存。
- **自定义数据源（阅读器版）**：`reader` 构建不带内置源，可以按 JSON 规则导入其他源，格式见 [docs/source-format.md](docs/source-format.md)，示例见 [docs/examples/manhuaku.json](docs/examples/manhuaku.json)。

## 截图

<p>
  <img src="docs/screenshots/shot-1.webp" width="220" alt="首页">
  <img src="docs/screenshots/shot-2.webp" width="220" alt="发现">
  <img src="docs/screenshots/shot-3.webp" width="220" alt="书架">
  <img src="docs/screenshots/shot-4.webp" width="220" alt="阅读器">
</p>

## 目录结构

```
.
├── app/                       # Flutter 应用
│   ├── lib/
│   │   ├── features/          # 首页、发现、搜索、详情、阅读器、书架、我的
│   │   ├── data/              # 仓库层、图片缓存
│   │   ├── state/             # 应用状态与登录状态
│   │   ├── storage/           # 书架、历史、本地漫画、源配置
│   │   └── domain/            # 领域对象
│   └── android/               # Android 工程与签名配置
├── packages/mhk_source/       # 纯 Dart 数据源包（HTML 解析、网络、源抽象，可独立测试）
├── docs/                      # 数据源格式文档、示例源、截图
│   ├── source-format.md
│   ├── examples/manhuaku.json
│   └── screenshots/
├── scripts/                   # Android 构建辅助脚本
└── .github/workflows/         # CI：测试、双版本 APK 构建与 Release
```

`packages/mhk_source` 不依赖 Flutter，解析函数均为静态纯函数，可在本机用 fixture 做离线单测。

## 从源码构建

环境要求：

- Flutter 3.27.4（Dart 3.6.2）
- JDK 17
- Android SDK（minSdk 23）

构建内置源版本（漫库）：

```bash
cd app
flutter pub get
flutter build apk --release --flavor full
```

构建不内置源的版本（漫库阅读器）：

```bash
cd app
flutter pub get
flutter build apk --release --flavor reader --dart-define=PURE_READER=true
```

产物在 `app/build/app/outputs/flutter-apk/`：

- `app-full-release.apk` — 漫库（`com.bilibilicsg.manku`）
- `app-reader-release.apk` — 漫库阅读器（`com.bilibilicsg.manku.reader`）

Release 签名读取 `app/android/key.properties` 与对应 keystore；文件不存在时回退到 debug 签名，仅适合本地调试，不要用于对外分发。

数据源包单独测试：

```bash
cd packages/mhk_source
dart pub get
dart test
```

CI 会在 push 时运行源包测试、`flutter analyze`、`flutter test`，并构建 full / reader 两个 APK；打 `v*` 标签时自动创建 Release。

## 下载

- 官网（介绍与版本更新）：<https://bilibilicsg.github.io/manku-site/>
- 漫库（内置源）APK：见本仓库 [Releases](../../releases)
- 漫库阅读器（不内置源，自行导入数据源）：<https://github.com/bilibilicsg/manku-reader>

## 说明

漫画内容来自第三方站点，本项目只做阅读工具，不存储、不转载内容。请遵守站点条款与相关版权法规，合理使用。

## 许可证

[MIT License](LICENSE)
