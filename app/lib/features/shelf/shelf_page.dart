import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/repository.dart';
import '../../design/design.dart';
import '../../domain/library_models.dart';
import '../../state/app_state.dart';
import '../../widgets/app_section_header.dart';
import '../../widgets/comic_cover.dart';
import '../../widgets/empty_view.dart';
import '../detail/detail_page.dart';

/// 书架：最近阅读（横滑）+ 收藏网格（3:4 封面卡片，长按/角标移出）。
class ShelfPage extends StatelessWidget {
  const ShelfPage({super.key, required this.repository, this.onExplore});

  final ComicRepository repository;

  /// 「去发现」回调：由 AppShell 切到底部导航的发现 tab。
  final VoidCallback? onExplore;

  void _openDetail(
    BuildContext context, {
    required String comicId,
    required String title,
    String cover = '',
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DetailPage(
          comicId: comicId,
          repository: repository,
          title: title,
          cover: cover,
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
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          if (recent.isNotEmpty)
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppSectionHeader(
                    title: '最近阅读',
                    subtitle: '${recent.length} 部，继续上次的进度',
                    action: onExplore == null
                        ? null
                        : TextButton(
                            onPressed: onExplore,
                            child: const Text('找新书'),
                          ),
                  ),
                  SizedBox(
                    height: 186,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: recent.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(width: MankuSpacing.sm),
                      itemBuilder: (context, index) {
                        final history = recent[index];
                        return _RecentCard(
                          history: history,
                          repository: repository,
                          lineId: lineId,
                          onTap: () => _openDetail(
                            context,
                            comicId: history.comicId,
                            title: history.title,
                            cover: history.cover,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          SliverToBoxAdapter(
            child: AppSectionHeader(
              title: '我的收藏',
              subtitle: shelf.isEmpty ? null : '共 ${shelf.length} 部',
            ),
          ),
          if (shelf.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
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
                          fontSize: 12.5,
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
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 28),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 160,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.60,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final item = shelf[index];
                    return _ShelfTile(
                      item: item,
                      repository: repository,
                      lineId: lineId,
                      onOpen: () => _openDetail(
                        context,
                        comicId: item.comicId,
                        title: item.title,
                        cover: item.cover,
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

/// 最近阅读卡片：封面 + 书名 + 进度。
class _RecentCard extends StatelessWidget {
  const _RecentCard({
    required this.history,
    required this.repository,
    required this.lineId,
    required this.onTap,
  });

  final ReadingHistory history;
  final ComicRepository repository;
  final int lineId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 104,
      child: InkWell(
        onTap: onTap,
        borderRadius: MankuRadius.card,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: SizedBox(
                width: 104,
                child: ComicCover(
                  url: history.cover,
                  repository: repository,
                  lineId: lineId,
                  borderRadius: MankuRadius.card,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              history.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: scheme.onSurface,
              ),
            ),
            Text(
              history.chapterName.isEmpty
                  ? '第 ${history.page} 页'
                  : '${history.chapterName} · 第 ${history.page} 页',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 10.5, color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

/// 书架单格：3:4 封面 + 双行标题 + 更新时间，右上角可移出。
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

  String get _meta {
    if (item.latestChapter.isNotEmpty) return item.latestChapter;
    final d = item.updatedAt;
    return '${d.month}月${d.day}日收藏';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return InkWell(
      borderRadius: MankuRadius.card,
      onTap: onOpen,
      onLongPress: onRemove,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: MankuRadius.card,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: theme.brightness == Brightness.dark ? 0.35 : 0.07,
                        ),
                        blurRadius: 14,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: ComicCover(
                    url: item.cover,
                    repository: repository,
                    lineId: lineId,
                    borderRadius: MankuRadius.card,
                    fit: BoxFit.cover,
                  ),
                ),
                Positioned(
                  top: 5,
                  right: 5,
                  child: Material(
                    color: Colors.black.withValues(alpha: 0.42),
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
          const SizedBox(height: 7),
          Text(
            item.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              height: 1.25,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            _meta,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
