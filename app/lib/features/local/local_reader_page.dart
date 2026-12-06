/// 本地漫画阅读器：把所有章节的页拼成一个连续 PageView，
/// 支持左右翻页、点按切换沉浸模式、双指缩放。
library;

import 'dart:io';

import 'package:flutter/material.dart';

import '../../domain/local_models.dart';
import '../../storage/local_store.dart';

class LocalReaderPage extends StatefulWidget {
  const LocalReaderPage({
    super.key,
    required this.store,
    required this.comic,
    this.initialChapterIndex = 0,
  });

  final LocalStore store;
  final LocalComic comic;
  final int initialChapterIndex;

  @override
  State<LocalReaderPage> createState() => _LocalReaderPageState();
}

/// 一页的定位信息。
class _PageRef {
  const _PageRef({
    required this.chapterIndex,
    required this.pageInChapter,
    required this.totalInChapter,
    required this.chapterName,
    required this.path,
  });

  final int chapterIndex;
  final int pageInChapter;
  final int totalInChapter;
  final String chapterName;
  final String path;
}

class _LocalReaderPageState extends State<LocalReaderPage> {
  late final List<_PageRef> _pages;
  late final PageController _controller;
  int _pageIndex = 0;
  bool _immersive = false;

  @override
  void initState() {
    super.initState();
    _pages = _buildPages();
    _pageIndex = _startIndex();
    _controller = PageController(initialPage: _pageIndex);
  }

  @override
  void dispose() {
    // 退出时把进度写回索引（fire-and-forget）。
    widget.store.updateProgress(widget.comic.id, _pageIndex);
    _controller.dispose();
    super.dispose();
  }

  List<_PageRef> _buildPages() {
    final list = <_PageRef>[];
    for (var ci = 0; ci < widget.comic.chapters.length; ci++) {
      final ch = widget.comic.chapters[ci];
      for (var pi = 0; pi < ch.pages.length; pi++) {
        list.add(_PageRef(
          chapterIndex: ci,
          pageInChapter: pi + 1,
          totalInChapter: ch.pages.length,
          chapterName: ch.name,
          path: widget.store.abs(ch.pages[pi]),
        ));
      }
    }
    return list;
  }

  int _startIndex() {
    if (widget.comic.chapters.isEmpty) return 0;
    final target =
        widget.initialChapterIndex.clamp(0, widget.comic.chapters.length - 1);
    var acc = 0;
    for (var i = 0; i < target; i++) {
      acc += widget.comic.chapters[i].pages.length;
    }
    return acc;
  }

  void _toggleImmersive() {
    setState(() => _immersive = !_immersive);
  }

  @override
  Widget build(BuildContext context) {
    if (_pages.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.comic.title)),
        body: const Center(child: Text('没有可阅读的页面')),
      );
    }
    final ref = _pages[_pageIndex];
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _toggleImmersive,
        child: Stack(
          children: [
            PageView.builder(
              controller: _controller,
              itemCount: _pages.length,
              onPageChanged: (i) => setState(() => _pageIndex = i),
              itemBuilder: (context, i) {
                final p = _pages[i];
                return InteractiveViewer(
                  key: ValueKey(p.path),
                  maxScale: 5,
                  child: Center(
                    child: Image.file(
                      File(p.path),
                      fit: BoxFit.contain,
                      gaplessPlayback: true,
                      errorBuilder: (_, __, ___) => const Center(
                        child: Icon(Icons.broken_image_outlined,
                            color: Colors.white38, size: 48),
                      ),
                    ),
                  ),
                );
              },
            ),
            if (!_immersive)
              _TopBar(comicTitle: widget.comic.title, chapterName: ref.chapterName),
            if (!_immersive)
              _BottomBar(
                chapterName: ref.chapterName,
                pageInChapter: ref.pageInChapter,
                totalInChapter: ref.totalInChapter,
                globalIndex: _pageIndex + 1,
                globalTotal: _pages.length,
              ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.comicTitle, required this.chapterName});

  final String comicTitle;
  final String chapterName;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xB3000000), Color(0x00000000)],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Row(
            children: [
              IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back, color: Colors.white),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      comicTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      chapterName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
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

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.chapterName,
    required this.pageInChapter,
    required this.totalInChapter,
    required this.globalIndex,
    required this.globalTotal,
  });

  final String chapterName;
  final int pageInChapter;
  final int totalInChapter;
  final int globalIndex;
  final int globalTotal;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [Color(0xB3000000), Color(0x00000000)],
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '$chapterName · $pageInChapter / $totalInChapter 页',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              const SizedBox(width: 10),
              Text(
                '$globalIndex / $globalTotal',
                style: const TextStyle(color: Colors.white54, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
