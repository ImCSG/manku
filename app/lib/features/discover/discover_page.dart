import 'package:flutter/material.dart';
import 'package:mhk_source/mhk_source.dart';

import '../../data/repository.dart';
import '../../widgets/comic_cover.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/error_view.dart';
import '../categories/categories_page.dart';
import '../detail/detail_page.dart';
import '../news/news_detail_page.dart';
import '../news/news_image.dart';
import '../news/news_list_page.dart';

/// 发现页：每日推荐 + 分类快捷入口 + 最新资讯。
class DiscoverPage extends StatefulWidget {
  const DiscoverPage({super.key, required this.repository});

  final ComicRepository repository;

  @override
  State<DiscoverPage> createState() => _DiscoverPageState();
}

class _DiscoverPageState extends State<DiscoverPage> {
  List<HomeSection> _sections = const [];
  List<ComicSummary> _ranking = const [];
  List<NewsItem> _news = const [];
  bool _loading = true;
  String? _error;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// 数据源未实现 extras 时返回 null，页面展示错误态而不是崩溃。
  ManhuakuExtras? get _extras {
    try {
      return widget.repository.extras;
    } on StateError {
      return null;
    }
  }

  Future<void> _load({bool refresh = false}) async {
    final requestId = ++_requestId;
    if (!refresh) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    final extras = _extras;
    if (extras == null) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _loading = false;
        _error = '当前数据源不支持发现页（缺少 extras 实现）';
      });
      return;
    }
    Object? lastError;

    var sections = const <HomeSection>[];
    try {
      sections = await extras.homeSections();
    } catch (error) {
      lastError = error;
    }
    var ranking = const <ComicSummary>[];
    try {
      ranking = await extras.ranking();
    } catch (error) {
      lastError = error;
    }
    var news = const <NewsItem>[];
    try {
      news = await extras.newsList();
    } catch (error) {
      lastError = error;
    }

    if (!mounted || requestId != _requestId) return;
    setState(() {
      _sections = sections;
      _ranking = ranking;
      _news = news;
      _loading = false;
      _error = sections.isEmpty &&
              ranking.isEmpty &&
              news.isEmpty &&
              lastError != null
          ? describeError(lastError)
          : null;
    });
  }

  /// 当日推荐：按当天是第几天在候选池里轮换，保证全天稳定。
  ComicSummary? get _dailyPick {
    final pool = _sections.isNotEmpty
        ? _sections.first.items
        : _ranking;
    if (pool.isEmpty) return null;
    final now = DateTime.now();
    final dayOfYear = now.difference(DateTime(now.year, 1, 1)).inDays;
    return pool[dayOfYear % pool.length];
  }

  void _openDetail(ComicSummary item) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DetailPage(
          comicId: item.id,
          repository: widget.repository,
          title: item.title,
          cover: item.cover,
        ),
      ),
    );
  }

  void _openNews(NewsItem item) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NewsDetailPage(
          repository: widget.repository,
          slug: item.slug,
          title: item.title,
        ),
      ),
    );
  }

  void _openNewsList() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NewsListPage(repository: widget.repository),
      ),
    );
  }

  void _openCategories(int category) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CategoriesPage(
          repository: widget.repository,
          initialCategory: category,
        ),
      ),
    );
  }

  void _openRanking() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _RankingPage(repository: widget.repository),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('发现'),
        actions: [
          IconButton(
            tooltip: '刷新',
            onPressed: () => _load(refresh: true),
            icon: const Icon(Icons.refresh, size: 20),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _load(refresh: true),
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: const [
          _SkeletonBox(height: 180),
          SizedBox(height: 20),
          _SkeletonBox(height: 84),
          SizedBox(height: 20),
          _SkeletonBox(height: 72),
          SizedBox(height: 10),
          _SkeletonBox(height: 72),
          SizedBox(height: 10),
          _SkeletonBox(height: 72),
        ],
      );
    }
    final error = _error;
    if (error != null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: 420,
            child: ErrorView(
              title: '发现页加载失败',
              message: error,
              onRetry: _load,
            ),
          ),
        ],
      );
    }

    final pick = _dailyPick;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        const _SectionHeader(title: '每日推荐'),
        const SizedBox(height: 10),
        if (pick == null)
          const _SkeletonBox(height: 160)
        else
          _DailyCard(
            item: pick,
            repository: widget.repository,
            onTap: () => _openDetail(pick),
          ),
        const SizedBox(height: 24),
        const _SectionHeader(title: '分类浏览'),
        const SizedBox(height: 10),
        _CategoryShortcuts(
          onOpen: _openCategories,
          onRanking: _openRanking,
        ),
        const SizedBox(height: 24),
        _SectionHeader(
          title: '最新资讯',
          action: TextButton(
            onPressed: _openNewsList,
            child: const Text('更多'),
          ),
        ),
        const SizedBox(height: 4),
        if (_news.isEmpty)
          const _SkeletonBox(height: 80)
        else
          for (final item in _news.take(3)) ...[
            _NewsPreviewCard(
              item: item,
              onTap: () => _openNews(item),
            ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (action != null) action!,
      ],
    );
  }
}

/// 每日推荐大卡：封面铺底 + 底部渐变 + 标题/简介/立即阅读。
class _DailyCard extends StatelessWidget {
  const _DailyCard({
    required this.item,
    required this.repository,
    required this.onTap,
  });

  final ComicSummary item;
  final ComicRepository repository;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    // 压在图上的文字需要在深浅主题下都保持可读：浅色主题用 onPrimary（近白），
    // 深色主题用 onSurface（近白），两者都来自主题而不是写死颜色。
    final onImage = theme.brightness == Brightness.dark
        ? scheme.onSurface
        : scheme.onPrimary;
    return AspectRatio(
      aspectRatio: 16 / 10,
      child: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(16)),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ComicCover(
              url: item.cover,
              repository: repository,
              fit: BoxFit.cover,
              borderRadius: BorderRadius.zero,
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    scheme.scrim.withValues(alpha: 0.0),
                    scheme.scrim.withValues(alpha: 0.88),
                  ],
                  stops: const [0.35, 1],
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: onImage,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (item.latest.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      item.latest,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: onImage.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: onTap,
                    style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.menu_book_outlined, size: 17),
                    label: const Text('立即阅读'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryShortcuts extends StatelessWidget {
  const _CategoryShortcuts({
    required this.onOpen,
    required this.onRanking,
  });

  final ValueChanged<int> onOpen;
  final VoidCallback onRanking;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < 4; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: _ShortcutTile(
              label: const ['日本', '韩国', '大陆', '榜单'][i],
              icon: const [
                Icons.flag_outlined,
                Icons.flag_outlined,
                Icons.flag_outlined,
                Icons.leaderboard_outlined,
              ][i],
              onTap: i < 3 ? () => onOpen(i + 1) : onRanking,
            ),
          ),
        ],
      ],
    );
  }
}

class _ShortcutTile extends StatelessWidget {
  const _ShortcutTile({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerHighest,
      borderRadius: const BorderRadius.all(Radius.circular(12)),
      child: InkWell(
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            children: [
              Icon(icon, size: 22, color: scheme.primary),
              const SizedBox(height: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NewsPreviewCard extends StatelessWidget {
  const _NewsPreviewCard({required this.item, required this.onTap});

  final NewsItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    return Material(
      color: scheme.surfaceContainerLow,
      borderRadius: const BorderRadius.all(Radius.circular(12)),
      child: InkWell(
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NewsImage(
                url: item.cover,
                width: 88,
                height: 60,
                borderRadius: const BorderRadius.all(Radius.circular(8)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (item.summary.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        item.summary,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    if (item.date.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        item.date,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.outline,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SkeletonBox extends StatelessWidget {
  const _SkeletonBox({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: const BorderRadius.all(Radius.circular(12)),
      ),
    );
  }
}

/// 榜单页：完整排行榜封面网格（发现页「榜单」入口）。
class _RankingPage extends StatefulWidget {
  const _RankingPage({required this.repository});

  final ComicRepository repository;

  @override
  State<_RankingPage> createState() => _RankingPageState();
}

class _RankingPageState extends State<_RankingPage> {
  List<ComicSummary> _items = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await widget.repository.extras.ranking();
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = describeError(error);
      });
    }
  }

  void _openDetail(ComicSummary item) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DetailPage(
          comicId: item.id,
          repository: widget.repository,
          title: item.title,
          cover: item.cover,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('榜单')),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    final error = _error;
    if (error != null) {
      return ErrorView(title: '榜单加载失败', message: error, onRetry: _load);
    }
    if (_items.isEmpty) {
      return const EmptyView(
        icon: Icons.leaderboard_outlined,
        title: '榜单暂无内容',
        message: '稍后再来看看',
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 150,
        mainAxisSpacing: 14,
        crossAxisSpacing: 12,
        childAspectRatio: 0.58,
      ),
      itemCount: _items.length,
      itemBuilder: (context, index) {
        final item = _items[index];
        return InkWell(
          borderRadius: const BorderRadius.all(Radius.circular(8)),
          onTap: () => _openDetail(item),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ComicCover(
                      url: item.cover,
                      repository: widget.repository,
                      borderRadius:
                          const BorderRadius.all(Radius.circular(8)),
                    ),
                    Positioned(
                      left: 6,
                      top: 6,
                      child: Container(
                        width: 22,
                        height: 22,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .colorScheme
                              .primary
                              .withValues(alpha: 0.9),
                          borderRadius:
                              const BorderRadius.all(Radius.circular(6)),
                        ),
                        child: Text(
                          '${index + 1}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Theme.of(context).colorScheme.onPrimary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                item.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
