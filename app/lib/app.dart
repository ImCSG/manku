import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/repository.dart';
import 'features/features.dart';
import 'state/app_state.dart';
import 'storage/library_store.dart';

/// App 根组件：主题 / 路由 / 全局状态装配。
/// owner: lead。
class MankuApp extends StatelessWidget {
  const MankuApp({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = ComicRepository();
    return MultiProvider(
      providers: [
        Provider<ComicRepository>.value(value: repository),
        ChangeNotifierProvider<AppState>(
          create: (_) => AppState(
            repository: repository,
            store: LibraryStore(),
          )..init(),
        ),
      ],
      child: MaterialApp(
        title: '漫库',
        debugShowCheckedModeBanner: false,
        theme: appTheme,
        home: const _Bootstrap(),
      ),
    );
  }
}

/// 等 AppState.init()（读本地书架/历史/设置）完成后再进主框架。
class _Bootstrap extends StatelessWidget {
  const _Bootstrap();

  @override
  Widget build(BuildContext context) {
    final ready = context.watch<AppState>().ready;
    if (!ready) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return HomeShell(repository: context.read<ComicRepository>());
  }
}
