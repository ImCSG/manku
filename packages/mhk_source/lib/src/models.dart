/// 数据模型：与 manhuaku.com.cn 源协议一一对应。
library;

/// 搜索结果条目。
class ComicSummary {
  final String id;
  final String title;
  final String cover;
  final String latest;

  const ComicSummary({
    required this.id,
    required this.title,
    this.cover = '',
    this.latest = '',
  });

  Map<String, dynamic> toJson() =>
      {'id': id, 'title': title, 'cover': cover, 'latest': latest};

  factory ComicSummary.fromJson(Map<String, dynamic> j) => ComicSummary(
        id: j['id'] as String,
        title: j['title'] as String? ?? '',
        cover: j['cover'] as String? ?? '',
        latest: j['latest'] as String? ?? '',
      );
}

/// 章节。index 从 1 开始，按目录正序。
class Chapter {
  final String id;
  final String name;
  final int index;

  const Chapter({required this.id, required this.name, required this.index});

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'index': index};

  factory Chapter.fromJson(Map<String, dynamic> j) => Chapter(
        id: j['id'] as String,
        name: j['name'] as String? ?? '',
        index: (j['index'] as num?)?.toInt() ?? 0,
      );
}

/// 作品详情。
class ComicDetail {
  final String id;
  final String title;
  final String status;
  final String author;
  final String type;
  final String updated;
  final String description;
  final String cover;
  final List<Chapter> chapters;

  const ComicDetail({
    required this.id,
    required this.title,
    this.status = '',
    this.author = '',
    this.type = '',
    this.updated = '',
    this.description = '',
    this.cover = '',
    this.chapters = const [],
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'status': status,
        'author': author,
        'type': type,
        'updated': updated,
        'description': description,
        'cover': cover,
        'chapters': chapters.map((c) => c.toJson()).toList(),
      };

  factory ComicDetail.fromJson(Map<String, dynamic> j) => ComicDetail(
        id: j['id'] as String,
        title: j['title'] as String? ?? '',
        status: j['status'] as String? ?? '',
        author: j['author'] as String? ?? '',
        type: j['type'] as String? ?? '',
        updated: j['updated'] as String? ?? '',
        description: j['description'] as String? ?? '',
        cover: j['cover'] as String? ?? '',
        chapters: ((j['chapters'] as List?) ?? const [])
            .map((e) => Chapter.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

/// 一章的图片列表（1..total）。
class ChapterPages {
  final int total;
  final String baseUrl;
  final List<String> images;

  const ChapterPages({
    required this.total,
    required this.baseUrl,
    required this.images,
  });
}

/// 图床线路。
class SourceLine {
  final int id;
  final String name;
  final String url;
  final bool isDefault;

  const SourceLine({
    required this.id,
    required this.name,
    required this.url,
    this.isDefault = false,
  });
}
