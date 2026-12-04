import 'package:flutter/material.dart';

/// App 根组件：主题 / 路由 / 全局状态装配。
/// owner: lead。
class MankuApp extends StatelessWidget {
  const MankuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '漫库',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFB4462B)),
        useMaterial3: true,
      ),
      home: const _Boot(),
    );
  }
}

class _Boot extends StatelessWidget {
  const _Boot();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
