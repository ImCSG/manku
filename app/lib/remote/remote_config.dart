import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// 远程配置：停服开关、版本更新、公告。
///
/// 托管在公开仓库 `bilibilicsg/manku-config` 的 `config.json`，
/// 用户改文件即可控制所有已安装的 App（启动 / 回前台时拉取）。
class RemoteAnnouncement {
  const RemoteAnnouncement({
    required this.id,
    required this.title,
    required this.body,
  });

  final String id;
  final String title;
  final String body;

  static RemoteAnnouncement? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = (json['id'] ?? '').toString().trim();
    final title = (json['title'] ?? '').toString().trim();
    final body = (json['body'] ?? '').toString().trim();
    if (id.isEmpty || (title.isEmpty && body.isEmpty)) return null;
    return RemoteAnnouncement(id: id, title: title, body: body);
  }
}

class RemoteConfig {
  const RemoteConfig({
    this.enabled = true,
    this.message = '',
    this.latestVersion = '',
    this.minVersion = '',
    this.forceUpdate = false,
    this.apkUrl = '',
    this.changelog = '',
    this.announcement,
    this.revision = 0,
  });

  final bool enabled;
  final String message;
  final String latestVersion;
  final String minVersion;
  final bool forceUpdate;
  final String apkUrl;
  final String changelog;
  final RemoteAnnouncement? announcement;

  /// 每次改配置自增；多源结果按它取最新，避免 CDN 旧缓存生效。
  final int revision;

  static RemoteConfig fromJson(Map<String, dynamic> json) {
    return RemoteConfig(
      enabled: json['enabled'] != false,
      message: (json['message'] ?? '').toString(),
      latestVersion: (json['latestVersion'] ?? '').toString().trim(),
      minVersion: (json['minVersion'] ?? '').toString().trim(),
      forceUpdate: json['forceUpdate'] == true,
      apkUrl: (json['apkUrl'] ?? '').toString().trim(),
      changelog: (json['changelog'] ?? '').toString().trim(),
      announcement: RemoteAnnouncement.fromJson(json['announcement']),
      revision: (json['revision'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'enabled': enabled,
        'message': message,
        'latestVersion': latestVersion,
        'minVersion': minVersion,
        'forceUpdate': forceUpdate,
        'apkUrl': apkUrl,
        'changelog': changelog,
        'revision': revision,
        if (announcement != null)
          'announcement': {
            'id': announcement!.id,
            'title': announcement!.title,
            'body': announcement!.body,
          },
      };

  /// 是否需要提示更新（版本号按 x.y.z 数字比较）。
  bool updateAvailable(String currentVersion) {
    if (latestVersion.isEmpty) return false;
    return compareVersion(latestVersion, currentVersion) > 0;
  }

  /// 是否强制更新（显式 forceUpdate，或当前版本低于 minVersion）。
  bool forceUpdateFor(String currentVersion) {
    if (!updateAvailable(currentVersion)) return false;
    if (forceUpdate) return true;
    if (minVersion.isEmpty) return false;
    return compareVersion(currentVersion, minVersion) < 0;
  }
}

int compareVersion(String a, String b) {
  final pa = a.split('.').map((e) => int.tryParse(e) ?? 0).toList();
  final pb = b.split('.').map((e) => int.tryParse(e) ?? 0).toList();
  final len = pa.length > pb.length ? pa.length : pb.length;
  for (var i = 0; i < len; i++) {
    final x = i < pa.length ? pa[i] : 0;
    final y = i < pb.length ? pb[i] : 0;
    if (x != y) return x > y ? 1 : -1;
  }
  return 0;
}

/// 拉取并缓存远程配置；全部源失败时退回上次成功的缓存。
class RemoteConfigService {
  RemoteConfigService({http.Client? client, this.timeout = const Duration(seconds: 6)})
      : _client = client ?? http.Client();

  final http.Client _client;
  final Duration timeout;

  static const List<String> endpoints = [
    'https://raw.githubusercontent.com/bilibilicsg/manku-config/main/config.json',
    'https://fastly.jsdelivr.net/gh/bilibilicsg/manku-config@main/config.json',
    'https://gh-proxy.com/https://raw.githubusercontent.com/bilibilicsg/manku-config/main/config.json',
  ];

  static const _cacheKey = 'remote.config.v1';

  /// 最近一次拉取结果，设置页会显示，方便排查。
  static String lastStatus = '尚未拉取';

  Future<RemoteConfig?> load({bool useCacheOnFailure = true}) async {
    final prefs = await SharedPreferences.getInstance();
    final found = <RemoteConfig>[];
    for (final base in endpoints) {
      // 每个源最多试 2 次：GitHub raw 在国内偶尔握手超时。
      for (var attempt = 0; attempt < 2; attempt++) {
        try {
          // 加时间参数绕开 CDN 缓存（GitHub raw 与 jsDelivr 都按 URL 缓存）。
          final url = '$base?t=${DateTime.now().millisecondsSinceEpoch ~/ 60}';
          final resp = await _client.get(
            Uri.parse(url),
            headers: {
              'User-Agent': 'Manku/1.0',
              'Cache-Control': 'no-cache',
            },
          ).timeout(timeout);
          if (resp.statusCode != 200) continue;
          final decoded = jsonDecode(utf8.decode(resp.bodyBytes));
          if (decoded is! Map<String, dynamic>) continue;
          final config = RemoteConfig.fromJson(decoded);
          if (decoded['schema'] != null && decoded['schema'] != 1) {
            debugPrint('remote config: 未知 schema ${decoded['schema']}');
          }
          found.add(config);
          break;
        } catch (e) {
          debugPrint('remote config $base 失败($attempt): $e');
        }
      }
    }
    if (found.isNotEmpty) {
      // 停服开关最优先：任一源说 disabled，就按停服处理（避免旧 CDN 缓存放行）。
      found.sort((a, b) {
        final byRev = b.revision.compareTo(a.revision);
        if (byRev != 0) return byRev;
        return a.enabled ? 1 : -1; // 同版本时停服优先
      });
      final chosen = found.first;
      lastStatus = chosen.enabled ? '正常' : '已停服';
      await prefs.setString(_cacheKey, jsonEncode(chosen.toJson()));
      return chosen;
    }
    lastStatus = '拉取失败（使用缓存）';
    if (!useCacheOnFailure) return null;
    final cached = prefs.getString(_cacheKey);
    if (cached == null) return null;
    try {
      return RemoteConfig.fromJson(jsonDecode(cached) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<String?> dismissedAnnouncementId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('remote.announcement.dismissed');
  }

  Future<void> dismissAnnouncement(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('remote.announcement.dismissed', id);
  }
}
