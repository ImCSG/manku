import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/repository.dart';
import 'features/features.dart';
import 'remote/remote_gate.dart';
import 'state/app_state.dart';
import 'state/auth_state.dart';
import 'storage/library_store.dart';

/// App 根组件：主题 / 路由 / 全局状态装配。owner: lead。
class MankuApp extends StatelessWidget {
  const MankuApp({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = ComicRepository();
    final store = LibraryStore();
    return MultiProvider(
      providers: [
        Provider<ComicRepository>.value(value: repository),
        ChangeNotifierProvider<AppState>(
          create: (_) => AppState(repository: repository, store: store)..init(),
        ),
        ChangeNotifierProvider<AuthState>(
          create: (_) => AuthState(api: repository.extras, store: store)..init(),
        ),
      ],
      child: MaterialApp(
        title: '漫库',
        debugShowCheckedModeBanner: false,
        theme: appTheme,
        darkTheme: darkAppTheme,
        themeMode: ThemeMode.system,
        home: const RemoteGate(child: _Bootstrap()),
      ),
    );
  }
}

/// 等 AppState/AuthState 读本地数据完成后进主框架；
/// 每次启动都在后台测一次线路，首章阅读直接命中最快线路。
class _Bootstrap extends StatefulWidget {
  const _Bootstrap();

  @override
  State<_Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<_Bootstrap> {
  bool _probed = false;

  @override
  Widget build(BuildContext context) {
    final ready = context.select<AppState, bool>((s) => s.ready);
    final authReady = context.select<AuthState, bool>((s) => s.ready);
    if (!ready || !authReady) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    final repository = context.read<ComicRepository>();
    if (!_probed) {
      _probed = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        repository.maybeSpeedTest(force: true);
      });
    }
    return AppShell(
      home: HomePage(repository: repository),
      discover: DiscoverPage(repository: repository),
      shelf: ShelfPage(repository: repository),
      profile: ProfilePage(
        repository: repository,
        onLogin: () async {
          final ok = await Navigator.of(context).push<bool>(
            MaterialPageRoute(builder: (_) => const AuthPage()),
          );
          if (ok == true && context.mounted) {
            ScaffoldMessenger.of(context)
                .showSnackBar(const SnackBar(content: Text('登录成功')));
          }
        },
      ),
    );
  }
}
