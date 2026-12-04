import 'package:flutter/material.dart';

import '../../data/repository.dart';
import '../search/search_page.dart';
import '../settings/settings_page.dart';
import '../shelf/shelf_page.dart';

/// 主框架：底部导航（书架 / 发现 / 我的），页面状态用 IndexedStack 保留。
class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.repository,
    this.initialIndex = 0,
  });

  final ComicRepository repository;

  /// 启动时停在第几个 tab（0 书架 / 1 发现 / 2 我的）。
  final int initialIndex;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late int _index = widget.initialIndex.clamp(0, 2).toInt();

  void _goTo(int index) {
    if (index == _index) return;
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          ShelfPage(repository: widget.repository, onExplore: () => _goTo(1)),
          SearchPage(repository: widget.repository),
          SettingsPage(repository: widget.repository),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _goTo,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.collections_bookmark_outlined),
            selectedIcon: Icon(Icons.collections_bookmark),
            label: '书架',
          ),
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: '发现',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: '我的',
          ),
        ],
      ),
    );
  }
}
