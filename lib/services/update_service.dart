import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/app_version.dart';

/// 版本清单 `version.json` 解析后的更新信息。
class AppUpdateInfo {
  const AppUpdateInfo({
    required this.versionName,
    required this.versionCode,
    required this.apkUrl,
    required this.notes,
  });

  final String versionName;
  final int versionCode;

  /// GitHub Releases 的 APK 原始下载地址。
  final String apkUrl;
  final String notes;

  /// APK 文件名（从 URL 路径取，保证是安全的 ASCII 文件名）。
  String get fileName {
    final seg = Uri.parse(apkUrl).pathSegments.isNotEmpty ? Uri.parse(apkUrl).pathSegments.last : '';
    if (seg.isNotEmpty && RegExp(r'^[A-Za-z0-9._-]+$').hasMatch(seg)) return seg;
    return 'qingshi-v$versionName.apk';
  }

  /// 通过 GH-Proxy 镜像加速的下载地址。
  String get mirrorUrl => UpdateService.viaProxy(apkUrl);
}

/// 检查 GitHub 仓库根目录的 `version.json`，通过 GH-Proxy 镜像下载新版本 APK。
class UpdateService {
  UpdateService({
    http.Client? client,
    this.timeout = const Duration(seconds: 12),
    this.currentVersionCode = kAppVersionCode,
    this.repo = 'daniel-smith-9504/smartweathertime',
    this.branch = 'main',
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final Duration timeout;
  final int currentVersionCode;
  final String repo;
  final String branch;

  /// 用户指定的 GitHub 加速镜像。
  static const String proxyPrefix = 'https://gh-proxy.com/';

  static String viaProxy(String url) => url.startsWith(proxyPrefix) ? url : '$proxyPrefix$url';

  /// 版本清单地址：优先走 GH-Proxy，失败时回退到 GitHub 原始地址。
  List<String> get manifestUrls {
    final raw = 'https://raw.githubusercontent.com/$repo/$branch/version.json';
    return [viaProxy(raw), raw];
  }

  /// 检查更新。有更高 versionCode 时返回更新信息，否则返回 null。
  /// 网络异常时尝试下一个地址，全部失败返回 null（自动检查静默失败）。
  Future<AppUpdateInfo?> checkForUpdate() async {
    for (final url in manifestUrls) {
      try {
        final resp = await _client.get(Uri.parse(url)).timeout(timeout);
        if (resp.statusCode != 200) continue;
        // 显式按 UTF-8 解码，避免缺少 charset 响应头时中文更新说明乱码/解析失败。
        final body = utf8.decode(resp.bodyBytes, allowMalformed: true);
        final info = parseManifest(body, currentVersionCode: currentVersionCode);
        if (info != null) return info;
        // 200 但版本不大于当前版本：说明已是最新，无需再试备用地址。
        return null;
      } catch (_) {
        // 镜像失败或超时：继续尝试下一个地址。
      }
    }
    return null;
  }

  /// 解析并校验 `version.json`。只会接受来自本仓库 GitHub Releases 的 HTTPS APK 地址。
  static AppUpdateInfo? parseManifest(String body, {required int currentVersionCode}) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is! Map) return null;
      final m = Map<String, dynamic>.from(decoded);
      final codeRaw = m['versionCode'];
      final code = codeRaw is num ? codeRaw.toInt() : int.tryParse('$codeRaw');
      final name = (m['versionName'] ?? '').toString().trim();
      final apkUrl = (m['apkUrl'] ?? '').toString().trim();
      if (code == null || code <= currentVersionCode || name.isEmpty || apkUrl.isEmpty) return null;
      final uri = Uri.tryParse(apkUrl);
      if (uri == null || uri.scheme != 'https' || uri.host != 'github.com') return null;
      if (!uri.path.contains('/releases/download/')) return null;
      return AppUpdateInfo(
        versionName: name,
        versionCode: code,
        apkUrl: apkUrl,
        notes: (m['notes'] ?? '').toString().trim(),
      );
    } catch (_) {
      return null;
    }
  }
}
