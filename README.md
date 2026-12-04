# 漫库（Manku）

基于 `manhuaku.com.cn` 的 Flutter 漫画阅读器。开发在手机端 proot Ubuntu 里进行，Android 包由 GitHub Actions（x86_64 runner）构建。

## 技术栈

- Flutter 3.x / Dart 3.x
- `packages/mhk_source`：纯 Dart 源客户端（搜索/详情/章节/图片），**不依赖 Flutter**，可本机 `dart test`
- `app`：Flutter UI（搜索、详情、阅读器、书架、历史、设置）
- 构建：GitHub Actions → APK artifact / Release

## 目录

```
comic-app/
├── packages/mhk_source/   # 纯 Dart 源包（owner: source-dev）
│   ├── lib/src/models.dart
│   ├── lib/src/client.dart
│   └── test/
├── app/                   # Flutter 应用
│   ├── lib/main.dart      # 入口（owner: lead）
│   ├── lib/app.dart       # MaterialApp / 主题 / 路由（owner: lead）
│   ├── lib/data/          # Repository（owner: lead）
│   ├── lib/state/         # AppState（owner: lead）
│   ├── lib/storage/       # 书架/历史（owner: lead）
│   ├── lib/features/      # 页面（owner: ui-dev）
│   └── test/              # widget 测试（owner: ui-dev）
├── .github/workflows/     # CI（owner: infra-dev）
└── scripts/               # 构建/抓取脚本（owner: infra-dev）
```

## v0.1 MVP 范围

1. 搜索：关键词 + 分页，结果列表
2. 详情：封面、标题、作者、状态、简介、章节列表（正序/倒序切换）
3. 阅读器：横向翻页、双指缩放、页码、上一话/下一话、阅读进度记忆
4. 书架：收藏/取消、封面网格
5. 历史：最近阅读 + 跳回上次章节
6. 设置：清缓存、关于
7. 网络异常/加载态/空态

不做（v1 之后）：离线下载、登录、评论、推荐流、iOS。

## 核心契约（不要改签名，改之前先找 Lead）

```dart
// packages/mhk_source/lib/src/models.dart
class ComicSummary { final String id, title, cover, latest; }
class Chapter { final String id, name; final int index; }
class ComicDetail { id, title, status, author, type, updated, description, cover, List<Chapter> chapters }
class ChapterPages { final int total; final String baseUrl; final List<String> images; }
class SourceLine { final int id; final String name, url; final bool isDefault; }

// packages/mhk_source/lib/src/client.dart
abstract interface class ManhuakuApi {
  Future<List<ComicSummary>> search(String keyword, {int page = 1});
  Future<ComicDetail> comic(String comicId);
  Future<ChapterPages> pages(String comicId, String chapterId);
  Future<List<SourceLine>> sourceLines();
}
```

源协议细节见 `/root/workspace/mhk/README-漫画库源.md`，Python 参考实现在 `/root/workspace/mhk/manhuaku_source.py`。

## 构建与验证

- 本机没有 Android SDK / Flutter（arm64 无官方 Linux SDK），**不要在本机跑 flutter**
- 纯 Dart 包可在本机验证：`cd packages/mhk_source && dart pub get && dart test`（Dart SDK 需先安装）
- CI：每次 push 自动跑源包测试 + `flutter analyze` + `flutter test` + `flutter build apk --debug`
- 查看：`gh run list -R bilibilicsg/manku --limit 3`；下载：`gh run download -R bilibilicsg/manku <run-id> -D /root/workspace/apk`

## 已交付（2026-12-04）

- APK（release 通道，模板 debug 签名）：`/sdcard/Download/DSH-Go/manku/manku-0.1.0-release.apk`（51,127,549 B）
- 对应 CI：run `47314334580`（main `d1615b2`，run 11 内含同代码 + widget 测试全绿：`47319860911`）
- 本机副本：`/root/workspace/apk/release/manku-release-9.apk`
- 大 artifact 下载（本机无 curl，`gh run download` 会卡）：`python3 /root/workspace/dl.py <artifact_api_url> out.zip "$(gh auth token)"`；该脚本会手动跟随 302 到 blob 存储并去掉 Authorization 头

已知限制：

1. 目前用 Flutter 模板的 debug 签名，**不可上架/不可正式分发**；后续加 `key.properties` + CI secrets，改 `flutter build appbundle`
2. release APK 含 arm64-v8a / armeabi-v7a / x86_64 三套 so，体积约 51MB
3. 源依赖 manhuaku.com.cn 的 HTML 结构，站点改版即失效（改 `packages/mhk_source` 的纯函数与 fixture）
4. 只抓公开章节正文图，不绕过付费/登录；请注意版权与站点条款，自行评估分发风险

## 协作约定

- 共享同一工作区；**只改自己 task 的 write scope**
- **只有 Lead 执行 git add/commit/push**；其他人写完发消息给 Lead
- 提交信息：`feat|fix|chore(<scope>): ...`
- 写代码前先读本 README 与对应 task 描述；有疑问走消息，不要猜
- 不做与 MVP 无关的重构；不引入新依赖（需要时找 Lead）
