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

/// 检查更新时所有清单地址都不可用（网络失败、被拦截或返回内容异常）。
/// 与「已是最新版本」区分开，避免离线时误报「已是最新版本」。
class UpdateCheckException implements Exception {
  const UpdateCheckException([this.message = '检查更新失败，请检查网络后重试']);

  final String message;

  @override
  String toString() => message;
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

  /// 检查更新。有更高 versionCode 时返回更新信息；已是最新时返回 null。
  /// 镜像失败、超时或返回内容异常时自动尝试下一个地址；
  /// 全部地址都不可用时抛出 [UpdateCheckException]，不再把网络失败误报成「已是最新」。
  Future<AppUpdateInfo?> checkForUpdate() async {
    for (final url in manifestUrls) {
      try {
        final resp = await _client.get(Uri.parse(url)).timeout(timeout);
        if (resp.statusCode != 200) continue;
        // 显式按 UTF-8 解码，避免缺少 charset 响应头时中文更新说明乱码/解析失败。
        final body = utf8.decode(resp.bodyBytes, allowMalformed: true);
        final info = _parseManifestOrThrow(body, currentVersionCode: currentVersionCode);
        // 清单有效且版本不大于当前版本：说明已是最新，无需再试备用地址。
        if (info == null) return null;
        return info;
      } on FormatException {
        // 代理返回 200 的错误页或残缺清单：继续尝试下一个地址。
      } catch (_) {
        // 镜像失败或超时：继续尝试下一个地址。
      }
    }
    throw const UpdateCheckException();
  }

  /// 解析并校验 `version.json`。只会接受来自本仓库 GitHub Releases 的 HTTPS APK 地址。
  /// 内容不合法或地址不受信任时返回 null。
  static AppUpdateInfo? parseManifest(String body, {required int currentVersionCode}) {
    try {
      return _parseManifestOrThrow(body, currentVersionCode: currentVersionCode);
    } catch (_) {
      return null;
    }
  }

  /// 与 [parseManifest] 相同的校验规则，但清单格式不合法时抛出 [FormatException]，
  /// 以便调用方区分「清单损坏」与「已是最新」。
  static AppUpdateInfo? _parseManifestOrThrow(String body, {required int currentVersionCode}) {
    final decoded = jsonDecode(body);
    if (decoded is! Map) throw const FormatException('版本清单不是 JSON 对象');
    final m = Map<String, dynamic>.from(decoded);
    final codeRaw = m['versionCode'];
    final code = codeRaw is num ? codeRaw.toInt() : int.tryParse('$codeRaw');
    if (code == null) throw const FormatException('版本清单缺少有效的 versionCode');
    if (code <= currentVersionCode) return null;
    final name = (m['versionName'] ?? '').toString().trim();
    final apkUrl = (m['apkUrl'] ?? '').toString().trim();
    if (name.isEmpty || apkUrl.isEmpty) {
      throw const FormatException('版本清单缺少版本名或下载地址');
    }
    final uri = Uri.tryParse(apkUrl);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host != 'github.com' ||
        !uri.path.contains('/releases/download/')) {
      throw const FormatException('版本清单中的下载地址不受信任');
    }
    return AppUpdateInfo(
      versionName: name,
      versionCode: code,
      apkUrl: apkUrl,
      notes: (m['notes'] ?? '').toString().trim(),
    );
  }
}
