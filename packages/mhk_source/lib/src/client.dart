import 'models.dart';

/// 源接口契约。实现见 ManhuakuClient。
abstract interface class ManhuakuApi {
  Future<List<ComicSummary>> search(String keyword, {int page = 1});

  Future<ComicDetail> comic(String comicId);

  Future<ChapterPages> pages(String comicId, String chapterId);

  Future<List<SourceLine>> sourceLines();
}

class ManhuakuException implements Exception {
  final String message;
  final int? statusCode;

  const ManhuakuException(this.message, {this.statusCode});

  @override
  String toString() =>
      'ManhuakuException($message${statusCode == null ? '' : ', status=$statusCode'})';
}

/// manhuaku.com.cn 客户端。
///
/// 实现要求（与 Python 参考实现一致）：
/// - base: https://www.manhuaku.com.cn
/// - search: GET /search?query=<kw>&page=<n>
/// - comic:  GET /comic/<id>.html
/// - 章节表：从最新章节页 `.drawer-list` 抓全量（详情页只有最近 12 话）
/// - pages:  GET /chapter/<comicId>-<chapterId>.html
///           `var totalPages = parseInt('N');`
///           `var imgBaseUrl = '...' + ('<uuid>' || '标题') + '/';`
/// - lines:  GET /api/source-lines/1
class ManhuakuClient implements ManhuakuApi {
  ManhuakuClient({String baseUrl = 'https://www.manhuaku.com.cn'})
      : _baseUrl = baseUrl;

  // ignore: unused_field
  final String _baseUrl;

  @override
  Future<List<ComicSummary>> search(String keyword, {int page = 1}) =>
      throw UnimplementedError('source-dev: implement');

  @override
  Future<ComicDetail> comic(String comicId) =>
      throw UnimplementedError('source-dev: implement');

  @override
  Future<ChapterPages> pages(String comicId, String chapterId) =>
      throw UnimplementedError('source-dev: implement');

  @override
  Future<List<SourceLine>> sourceLines() =>
      throw UnimplementedError('source-dev: implement');
}
