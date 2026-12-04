import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/repository.dart';
import '../../domain/library_models.dart';
import '../../state/app_state.dart';
import '../../widgets/comic_cover.dart';
import '../../widgets/empty_view.dart';
import '../detail/detail_page.dart';

/// 书架页：最近阅读（横滑）+ 收藏网格（长按/卡片角标可移出）。
class ShelfPage extends StatelessWidget {
  const ShelfPage({super.key, required this.repository, this.onExplore});

  final ComicRepository repository;

  /// 「去发现」回调：由 HomeShell 切换到底部导航的发现页。
  final VoidCallback? onExplore;

  void _openDetail(BuildContext context, ReadingHistory history) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DetailPage(
          comicId: history.comicId,
          repository: repository,
          title: history.title,
          cover: history.cover,
        ),
      ),
    );
  }

  Future<void> _confirmRemove(BuildContext context, ShelfItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('移出书架'),
        content: Text('确定把《${item.title}》移出书架吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('移出'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    context.read<AppState>().toggleShelf(
          comicId: item.comicId,
          title: item.title,
          cover: item.cover,
        );
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('已移出书架')));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final shelf = app.shelf;
    final recent = app.recentHistory.take(8).toList();
    final lineId = app.settings.lineId;

    final Widget body;
    if (shelf.isEmpty && recent.isEmpty) {
      body = EmptyView(
        icon: Icons.collections_bookmark_outlined,
        title: '书架空空如也',
        message: '去发现页找几部喜欢的漫画，点「加入书架」就会出现在这里',
        action: onExplore == null
            ? null
            : FilledButton.icon(
                onPressed: onExplore,
                icon: const Icon(Icons.explore, size: 18),
                label: const Text('去发现'),
              ),
      );
    } else {
      body = CustomScrollView(
        slivers: [
          if (recent.isNotEmpty)
            SliverToBoxAdapter(
              child: _RecentSection(
                items: recent,
                lineId: lineId,
                onTap: (history) => _openDetail(context, history),
              ),
            ),
          SliverToBoxAdapter(
            child: _SectionHeader(
              title: '我的收藏',
              count: shelf.length,
            ),
          ),
          if (shelf.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: Row(
                  children: [
                    Icon(
                      Icons.collections_bookmark_outlined,
                      size: 20,
                      color: Theme.of(context).colorScheme.outline,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '还没有收藏，去详情页点「加入书架」',
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 150,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.58,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final item = shelf[index];
                    return _ShelfTile(
                      item: item,
                      repository: repository,
                      lineId: lineId,
                      onOpen: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => DetailPage(
                            comicId: item.comicId,
                            repository: repository,
                            title: item.title,
                            cover: item.cover,
                          ),
                        ),
                      ),
                      onRemove: () => _confirmRemove(context, item),
                    );
                  },
                  childCount: shelf.length,
                ),
              ),
            ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('书架'),
        actions: [
          IconButton(
            tooltip: '找书',
            icon: const Icon(Icons.search),
            onPressed: onExplore,
          ),
        ],
      ),
      body: body,
    );
  }
}

/// 「最近阅读」横向滚动区。
class _RecentSection extends StatelessWidget {
  const _RecentSection({
    required this.items,
    required this.lineId,
    required this.onTap,
  });

  final List<ReadingHistory> items;
  final int lineId;
  final ValueChanged<ReadingHistory> onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Text(
                '最近阅读',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface,
                ),
              ),
              const Spacer(),
              Text(
                '${items.length} 部',
                style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 168,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final history = items[index];
              return SizedBox(
                width: 96,
                child: InkWell(
                  borderRadius: const BorderRadius.all(Radius.circular(8)),
                  onTap: () => onTap(history),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 96,
                        height: 122,
                        child: ComicCover(
                          url: history.cover,
                          lineId: lineId,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        history.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        history.chapterName.isEmpty
                            ? '第 ${history.page} 页'
                            : '${history.chapterName} · 第 ${history.page} 页',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

/// 分区标题：左标题 + 右侧计数。
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Row(
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '$count',
            style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// 书架单格：封面 + 标题 + 最新章节，封面右上角可移出。
class _ShelfTile extends StatelessWidget {
  const _ShelfTile({
    required this.item,
    required this.repository,
    required this.lineId,
    required this.onOpen,
    required this.onRemove,
  });

  final ShelfItem item;
  final ComicRepository repository;
  final int lineId;
  final VoidCallback onOpen;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: const BorderRadius.all(Radius.circular(8)),
      onTap: onOpen,
      onLongPress: onRemove,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                ComicCover(
                  url: item.cover,
                  repository: repository,
                  lineId: lineId,
                  fit: BoxFit.cover,
                ),
                Positioned(
                  top: 4,
                  right: 4,
                  child: Material(
                    color: Colors.black45,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: onRemove,
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(Icons.close, size: 14, color: Colors.white),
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
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
          ),
          if (item.latestChapter.isNotEmpty)
            Text(
              item.latestChapter,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
            ),
        ],
      ),
    );
  }
}
