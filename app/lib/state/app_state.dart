import 'package:flutter/foundation.dart';

import '../data/repository.dart';
import '../domain/library_models.dart';
import '../storage/library_store.dart';

/// 全局状态：书架 / 历史 / 设置。UI 通过 Provider 读取。
class AppState extends ChangeNotifier {
  AppState({required this.repository, required this.store});

  final ComicRepository repository;
  final LibraryStore store;

  bool ready = false;
  List<ShelfItem> shelf = [];
  List<ReadingHistory> history = [];
  AppSettings settings = const AppSettings();

  Future<void> init() async {
    shelf = await store.loadShelf();
    history = await store.loadHistory();
    settings = await store.loadSettings();
    ready = true;
    notifyListeners();
  }

  bool isOnShelf(String comicId) => shelf.any((e) => e.comicId == comicId);

  void toggleShelf({
    required String comicId,
    required String title,
    String cover = '',
    String latestChapter = '',
  }) {
    if (isOnShelf(comicId)) {
      shelf = shelf.where((e) => e.comicId != comicId).toList();
    } else {
      shelf = [
        ShelfItem(
          comicId: comicId,
          title: title,
          cover: cover,
          latestChapter: latestChapter,
          updatedAt: DateTime.now(),
        ),
        ...shelf,
      ];
    }
    notifyListeners();
    store.saveShelf(shelf);
  }

  List<ReadingHistory> get recentHistory {
    final sorted = [...history]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return sorted;
  }

  ReadingHistory? historyFor(String comicId) {
    for (final h in history) {
      if (h.comicId == comicId) return h;
    }
    return null;
  }

  void recordHistory({
    required String comicId,
    required String title,
    required String cover,
    required String chapterId,
    required String chapterName,
    int page = 1,
    int total = 0,
  }) {
    history = [
      ReadingHistory(
        comicId: comicId,
        title: title,
        cover: cover,
        chapterId: chapterId,
        chapterName: chapterName,
        page: page,
        total: total,
        updatedAt: DateTime.now(),
      ),
      ...history.where((e) => e.comicId != comicId),
    ];
    if (history.length > 100) history = history.sublist(0, 100);
    notifyListeners();
    store.saveHistory(history);
  }

  void clearHistory() {
    history = [];
    notifyListeners();
    store.saveHistory(history);
  }

  void updateSettings(AppSettings s) {
    settings = s;
    notifyListeners();
    store.saveSettings(s);
  }
}
