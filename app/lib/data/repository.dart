import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:mhk_source/mhk_source.dart';

/// 把纯 Dart 源包包装成 App 层仓库：线路选择、图片下载（线路轮换）。
class ComicRepository {
  ComicRepository({ManhuakuApi? api, http.Client? client})
      : api = api ?? ManhuakuClient(),
        _client = client ?? http.Client();

  final ManhuakuApi api;
  final http.Client _client;

  List<SourceLine>? _lines;

  static const _fallbackLines = [
    SourceLine(id: 3, name: '备用1', url: 'https://us2.manhuaku.com.cn', isDefault: true),
    SourceLine(id: 1, name: '主线路', url: 'https://image1.manhuaku.com.cn'),
    SourceLine(id: 2, name: '备用2', url: 'https://us1.manhuaku.com.cn'),
    SourceLine(id: 4, name: '备用3', url: 'https://image3.manhuaku.com.cn'),
  ];

  Future<List<SourceLine>> lines({bool refresh = false}) async {
    if (_lines != null && !refresh) return _lines!;
    try {
      final list = await api.sourceLines();
      _lines = list.isEmpty ? _fallbackLines : list;
    } catch (_) {
      _lines = _fallbackLines;
    }
    return _lines!;
  }

  Future<List<ComicSummary>> search(String keyword, {int page = 1}) =>
      api.search(keyword, page: page);

  Future<ComicDetail> comic(String comicId) => api.comic(comicId);

  Future<ChapterPages> pages(String comicId, String chapterId) =>
      api.pages(comicId, chapterId);

  /// 选一条线路拼图片 URL；lineId=0 表示自动（默认线路）。
  Future<String> resolveImageUrl(String url, {int lineId = 0}) async {
    final ls = await lines();
    SourceLine? pick;
    if (lineId != 0) {
      for (final l in ls) {
        if (l.id == lineId) pick = l;
      }
    }
    pick ??= ls.firstWhere((l) => l.isDefault, orElse: () => ls.first);
    return _swapHost(url, pick.url);
  }

  /// 下载图片：先按 lineId，失败后依次尝试其它线路。
  Future<Uint8List> fetchImage(String url, {int lineId = 0}) async {
    final ls = await lines();
    final ordered = <SourceLine>[];
    for (final l in ls) {
      if (l.id == lineId) ordered.add(l);
    }
    ordered.addAll(ls.where((l) => l.id != lineId));
    final path = Uri.parse(url).path;
    Object? last;
    for (final l in ordered) {
      try {
        final r = await _client
            .get(Uri.parse(l.url.replaceAll(RegExp(r'/$'), '') + path), headers: {
          'User-Agent':
              'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 Chrome/131 Mobile Safari/537.36',
          'Referer': 'https://www.manhuaku.com.cn/',
        }).timeout(const Duration(seconds: 20));
        if (r.statusCode == 200 && r.bodyBytes.length > 200) {
          return r.bodyBytes;
        }
        last = 'HTTP ${r.statusCode}';
      } catch (e) {
        last = e;
      }
    }
    throw ManhuakuException('图片下载失败: $last');
  }

  static String _swapHost(String url, String lineBase) {
    final u = Uri.parse(url);
    return lineBase.replaceAll(RegExp(r'/$'), '') + u.path +
        (u.hasQuery ? '?${u.query}' : '');
  }
}
