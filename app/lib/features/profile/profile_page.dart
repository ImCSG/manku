import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/repository.dart';
import '../../design/design.dart';
import '../../state/app_state.dart';
import '../../state/auth_state.dart';
import '../settings/settings_page.dart';

/// 「我的」页：登录态头部 + 阅读统计 + 常用入口（历史/设置/关于）。
///
/// 登录态来自 [AuthState]（provider 注入）；未注入时按未登录展示，
/// 不会崩溃。登录/注册流程由 auth 模块提供，通过 [onLogin] 回调进入。
class ProfilePage extends StatelessWidget {
  const ProfilePage({
    super.key,
    required this.repository,
    this.auth,
    this.onLogin,
    this.onOpenSettings,
    this.onOpenHistory,
  });

  final ComicRepository repository;

  /// 显式注入的登录态（测试或未接入 Provider 时用）。
  final AuthState? auth;

  /// 点击「登录 / 注册」。
  final VoidCallback? onLogin;

  /// 打开设置页；默认 push [SettingsPage]。
  final VoidCallback? onOpenSettings;

  /// 打开阅读历史；默认提示即将上线。
  final VoidCallback? onOpenHistory;

  AuthState? _authOf(BuildContext context) {
    if (auth != null) return auth;
    try {
      return context.watch<AuthState>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (auth != null) {
      return AnimatedBuilder(
        animation: auth!,
        builder: (context, _) => _buildPage(context),
      );
    }
    return _buildPage(context);
  }

  Widget _buildPage(BuildContext context) {
    final app = context.watch<AppState>();
    final loggedInAuth = auth ?? _authOf(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('我的'),
        actions: [
          IconButton(
            tooltip: '设置',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => _openSettings(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          _ProfileHeader(
            auth: loggedInAuth,
            onLogin: () => _handleLogin(context),
            onLogout: () => _handleLogout(context, loggedInAuth),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: _StatCard(
                    value: '${app.shelf.length}',
                    label: '收藏',
                    icon: Icons.collections_bookmark_outlined,
                  ),
                ),
                const SizedBox(width: MankuSpacing.sm),
                Expanded(
                  child: _StatCard(
                    value: '${app.history.length}',
                    label: '阅读历史',
                    icon: Icons.history,
                  ),
                ),
                const SizedBox(width: MankuSpacing.sm),
                Expanded(
                  child: _StatCard(
                    value: app.settings.lineId == 0 ? '自动' : '自定义',
                    label: '图源线路',
                    icon: Icons.dns_outlined,
                  ),
                ),
              ],
            ),
          ),
          const AppSectionTitle(title: '我的'),
          _MenuTile(
            icon: Icons.history,
            title: '阅读历史',
            subtitle: app.history.isEmpty
                ? '还没有阅读记录'
                : '共 ${app.history.length} 条，最近读 ${app.recentHistory.first.title}',
            onTap: () => _openHistory(context),
          ),
          _MenuTile(
            icon: Icons.tune,
            title: '设置',
            subtitle: '图源线路、阅读模式、清空历史',
            onTap: () => _openSettings(context),
          ),
          const AppSectionTitle(title: '关于'),
          _MenuTile(
            icon: Icons.info_outline,
            title: '版本',
            trailing: Text(
              SettingsPage.appVersion,
              style: TextStyle(
                fontSize: 13,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          _MenuTile(
            icon: Icons.public,
            title: '数据源',
            trailing: Text(
              'manhuaku.com.cn',
              style: TextStyle(
                fontSize: 13,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          _MenuTile(
            icon: Icons.favorite_outline,
            title: '关于漫库',
            onTap: () => showAboutDialog(
              context: context,
              applicationName: '漫库',
              applicationVersion: SettingsPage.appVersion,
              applicationLegalese: '数据源：manhuaku.com.cn\n仅供学习交流，请支持正版。',
            ),
          ),
        ],
      ),
    );
  }

  void _handleLogin(BuildContext context) {
    final handler = onLogin;
    if (handler != null) {
      handler();
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('登录功能即将上线')));
  }

  Future<void> _handleLogout(BuildContext context, AuthState? auth) async {
    if (auth == null) return;
    await auth.logout();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('已退出登录')));
  }

  void _openSettings(BuildContext context) {
    if (onOpenSettings != null) {
      onOpenSettings!();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsPage(repository: repository),
      ),
    );
  }

  void _openHistory(BuildContext context) {
    if (onOpenHistory != null) {
      onOpenHistory!();
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('阅读历史页即将上线')));
  }
}

/// 顶部登录卡片：已登录显示昵称/邮箱与退出；未登录显示引导。
class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.auth,
    required this.onLogin,
    required this.onLogout,
  });

  final AuthState? auth;
  final VoidCallback onLogin;
  final Future<void> Function() onLogout;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final loggedIn = auth?.isLoggedIn ?? false;
    final nickname = auth?.nickname?.trim() ?? '';
    final email = auth?.email?.trim() ?? '';
    final initial =
        nickname.isNotEmpty ? nickname.substring(0, 1) : (email.isNotEmpty ? email.substring(0, 1) : '漫');

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(MankuRadius.lg),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [scheme.primary, scheme.primary.withValues(alpha: 0.72)],
        ),
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 27,
            backgroundColor: Colors.white.withValues(alpha: 0.22),
            child: loggedIn
                ? Text(
                    initial.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.person_outline, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  loggedIn
                      ? (nickname.isNotEmpty ? nickname : '漫库用户')
                      : '未登录',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  loggedIn
                      ? (email.isNotEmpty ? email : '书架与历史已保存在本机')
                      : '登录后同步书架与阅读记录',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Colors.white.withValues(alpha: 0.82),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (loggedIn)
            TextButton(
              onPressed: onLogout,
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: Colors.white.withValues(alpha: 0.18),
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
              child: const Text('退出登录'),
            )
          else
            FilledButton(
              onPressed: onLogin,
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: scheme.primary,
                minimumSize: const Size(0, 38),
                padding: const EdgeInsets.symmetric(horizontal: 18),
              ),
              child: const Text('登录'),
            ),
        ],
      ),
    );
  }
}

/// 统计小卡片。
class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.value,
    required this.label,
    required this.icon,
  });

  final String value;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(MankuRadius.md),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 18, color: scheme.primary),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(fontSize: 10.5, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// 列表入口行。
class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: MankuSpacing.sm,
        vertical: 2,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(MankuRadius.md),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(MankuRadius.md),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(MankuRadius.sm),
                  ),
                  child: Icon(icon, size: 18, color: scheme.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurface,
                        ),
                      ),
                      if (subtitle != null && subtitle!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                trailing ??
                    (onTap == null
                        ? const SizedBox.shrink()
                        : Icon(
                            Icons.chevron_right,
                            size: 20,
                            color: scheme.outline,
                          )),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 小分区标题（「我的」「关于」）。
class AppSectionTitle extends StatelessWidget {
  const AppSectionTitle({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 6),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
