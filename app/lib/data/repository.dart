import 'dart:typed_data';

import 'image_disk_cache.dart';

import 'package:http/http.dart' as http;
import 'package:mhk_source/mhk_source.dart';

/// 把纯 Dart 源包包装成 App 层仓库：线路选择、图片下载（线路轮换）。
class ComicRepository {
  ComicRepository({ManhuakuApi? api, http.Client? client, ImageDiskCache? disk})
      : api = api ?? ManhuakuClient(),
        _client = client ?? http.Client(),
        _disk = disk ?? ImageDiskCache();

  final ManhuakuApi api;
  final http.Client _client;
  final ImageDiskCache _disk;

  /// 站点扩展能力（分类/资讯/登录）。实现不完整时抛 StateError。
  ManhuakuExtras get extras {
    final a = api;
    if (a is ManhuakuExtras) return a as ManhuakuExtras;
    throw StateError('当前 ManhuakuApi 实现不支持 extras');
  }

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

  final Map<String, Uint8List> _imageCache = <String, Uint8List>{};
  final List<String> _cacheOrder = <String>[];
  final Map<String, Future<Uint8List>> _inflight = {};
  static const int _cacheLimit = 80;

  /// 同一页在不同线路下路径相同，按路径缓存，切线路也能命中。
  String _cacheKey(String url) {
    final i = url.indexOf('/mh/');
    return i >= 0 ? url.substring(i) : url;
  }

  /// 带内存 LRU + 请求合并的图片下载（同一页重复进入/并发预取都不重复下载）。
  Future<Uint8List> fetchImageCached(String url, {int lineId = 0}) {
    final key = _cacheKey(url);
    final hit = _imageCache[key];
    if (hit != null) return Future.value(hit);
    final running = _inflight[key];
    if (running != null) return running;
    final future = _disk.read(url).then((cached) {
      if (cached != null) return cached;
      return fetchImage(url, lineId: lineId).then((bytes) {
        _disk.write(url, bytes);
        return bytes;
      });
    }).then((bytes) {
      _imageCache[key] = bytes;
      _cacheOrder.add(key);
      while (_cacheOrder.length > _cacheLimit) {
        _imageCache.remove(_cacheOrder.removeAt(0));
      }
      return bytes;
    });
    _inflight[key] = future;
    return future.whenComplete(() => _inflight.remove(key));
  }

  /// 预取相邻页（翻页模式用）。
  Future<void> prefetch(List<String> urls,
      {int lineId = 0, int around = 0, int ahead = 2}) async {
    final from = around + 1;
    final to = (around + 1 + ahead).clamp(0, urls.length);
    for (var i = from; i < to; i++) {
      try {
        await fetchImageCached(urls[i], lineId: lineId);
      } catch (_) {
        // 预取失败不影响阅读，翻到该页时会重试。
      }
    }
  }

  /// 后台按并发 3 预取整话：翻到后面基本是秒开，回滑也不会重新下载。
  Future<void> prefetchChapter(List<String> urls,
      {int lineId = 0, int concurrency = 3}) async {
    var next = 0;
    Future<void> worker() async {
      while (next < urls.length) {
        final i = next++;
        try {
          await fetchImageCached(urls[i], lineId: lineId);
        } catch (_) {
          // 单页失败忽略，真正翻到时会重试。
        }
      }
    }

    final workers = concurrency.clamp(1, 6);
    await Future.wait(List.generate(workers, (_) => worker()));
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
