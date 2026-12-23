import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Android 原生能力桥接：系统闹钟、天气常驻通知、桌面小组件、系统权限与 OEM 后台设置。
///
/// 仅在 Android 上生效；在 Web、桌面或未注册原生端的测试环境里调用会安全地返回
/// `null` / `false`，不会抛异常。
class NativeBridge {
  NativeBridge._();

  static const MethodChannel _channel = MethodChannel(
    'com.smartweathertime/native',
  );

  /// 仅用于测试：强制开关桥接能力。
  static bool? debugOverrideSupported;

  /// 当前平台是否具备原生桥接。
  static bool get supported {
    if (debugOverrideSupported != null) return debugOverrideSupported!;
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android;
  }

  static Future<T?> _call<T>(
    String method, [
    Map<String, dynamic>? args,
  ]) async {
    if (!supported) return null;
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    } catch (_) {
      // 原生返回类型与预期不符（如测试替身）时同样安全回退。
      return null;
    }
  }

  /// 查询通知、电池优化、全屏提醒、自启动、常驻服务与小组件等系统状态。
  static Future<NativeStatus?> getStatus() async {
    final raw = await _call<Map>('getStatus');
    if (raw == null) return null;
    return NativeStatus.fromMap(Map<String, dynamic>.from(raw));
  }

  /// Android 13+ 弹出通知权限请求；返回是否已获得通知权限。
  static Future<bool> requestNotificationPermission() async {
    return (await _call<bool>('requestNotificationPermission')) ?? false;
  }

  static Future<void> openNotificationSettings() =>
      _call('openNotificationSettings');

  static Future<void> openBatteryOptimizationSettings() =>
      _call('openBatteryOptimizationSettings');

  static Future<void> requestIgnoreBatteryOptimizations() =>
      _call('requestIgnoreBatteryOptimizations');

  static Future<void> openExactAlarmSettings() =>
      _call('openExactAlarmSettings');

  static Future<void> openFullScreenIntentSettings() =>
      _call('openFullScreenIntentSettings');

  /// 打开「显示在其他应用上层 / 后台弹出界面」授权页：允许后闹钟、计时器、日程提醒在后台也能直接弹出全屏界面。
  static Future<void> openOverlaySettings() => _call('openOverlaySettings');

  /// 打开厂商「自启动 / 后台运行」管理页；返回 `false` 表示系统没有对应入口、已退回应用详情页。
  static Future<bool> openAutoStartSettings() async {
    return (await _call<bool>('openAutoStartSettings')) ?? false;
  }

  static Future<void> openAppDetailsSettings() =>
      _call('openAppDetailsSettings');

  /// 在浏览器中打开 Don't kill my app 对应厂商的说明页（传空字符串打开首页）。
  static Future<void> openDontKillMyApp(String vendorSlug) =>
      _call('openDontKillMyApp', {'vendor': vendorSlug});

  /// 请求把天气小组件固定到桌面；返回 `false` 表示当前桌面不支持一键添加。
  static Future<bool> requestPinWidget() async {
    return (await _call<bool>('requestPinWidget')) ?? false;
  }

  /// 把全部闹钟（JSON 数组）同步给原生系统闹钟调度。
  static Future<void> syncAlarms(String alarmsJson) =>
      _call('syncAlarms', {'alarms': alarmsJson});

  /// 把带提醒的日程（JSON 数组，含 triggerAt 毫秒时间戳）同步给原生调度：到点直接弹出全屏提醒。
  static Future<void> syncEventReminders(String eventsJson) =>
      _call('syncEventReminders', {'events': eventsJson});

  /// 登记 / 更新计时器结束提醒（endAtMs 为结束时刻的毫秒时间戳）。
  static Future<void> scheduleTimer({
    required String id,
    required int endAtMs,
    required int totalSeconds,
    String label = '',
  }) => _call('scheduleTimer', {
    'id': id,
    'endAt': endAtMs,
    'totalSeconds': totalSeconds,
    'label': label,
  });

  /// 取消计时器结束提醒（暂停 / 取消 / 归零后调用）。
  static Future<void> cancelTimer() => _call('cancelTimer');

  /// 读取原生侧仍在计时的计时器快照（JSON 字符串）；没有则返回 null。
  static Future<String?> getTimer() async {
    if (!supported) return null;
    try {
      final raw = await _channel.invokeMethod<Object?>('getTimer');
      return raw is String ? raw : null;
    } catch (_) {
      // 原生未注册或测试环境返回非字符串时安全回退为「无计时器快照」。
      return null;
    }
  }

  /// 把当前城市天气载荷（JSON）同步给原生常驻通知与桌面小组件。
  static Future<void> setWeather(String weatherJson) =>
      _call('setWeather', {'weather': weatherJson});

  /// 开启 / 关闭天气常驻前台服务。
  static Future<void> setBackgroundService(bool enabled) =>
      _call('setBackgroundService', {'enabled': enabled});

  /// 请求立即在原生层刷新天气（通知与小组件随之更新）。
  static Future<void> refreshWeather() => _call('refreshWeather');

  /// 开始用系统 DownloadManager 在后台下载新版本 APK（可继续在通知栏看进度）。
  static Future<NativeUpdateState> startUpdateDownload({
    required String url,
    required String fallbackUrl,
    required String fileName,
    required String versionName,
  }) async {
    final raw = await _call<Map>('startUpdateDownload', {
      'url': url,
      'fallbackUrl': fallbackUrl,
      'fileName': fileName,
      'versionName': versionName,
    });
    return NativeUpdateState.fromMap(
      raw == null ? null : Map<String, dynamic>.from(raw),
    );
  }

  /// 查询后台下载进度 / 是否已下载完成。
  static Future<NativeUpdateState> getUpdateDownloadStatus() async {
    final raw = await _call<Map>('getUpdateDownloadStatus');
    return NativeUpdateState.fromMap(
      raw == null ? null : Map<String, dynamic>.from(raw),
    );
  }

  /// 调起系统安装包安装界面；返回 installing / needPermission / missing / error。
  static Future<String> installUpdate() async {
    final raw = await _call<Map>('installUpdate');
    if (raw == null) return 'unsupported';
    return raw['status']?.toString() ?? 'error';
  }

  // ---------------- 闹钟自定义铃音 ----------------

  /// 打开系统文件选择器，选择一段音频作为闹钟铃声；返回复制后的应用内路径与文件名。
  static Future<AlarmAudio?> pickAlarmAudio() async {
    final raw = await _call<Map>('pickAlarmAudio');
    if (raw == null) return null;
    return AlarmAudio.fromMap(Map<String, dynamic>.from(raw));
  }

  /// 开始录音（首次会申请麦克风权限）；返回是否成功开始。
  static Future<bool> startAlarmRecording() async {
    return (await _call<bool>('startAlarmRecording')) ?? false;
  }

  /// 停止录音并保存为闹钟铃声；返回音频信息。
  static Future<AlarmAudio?> stopAlarmRecording() async {
    final raw = await _call<Map>('stopAlarmRecording');
    if (raw == null) return null;
    return AlarmAudio.fromMap(Map<String, dynamic>.from(raw));
  }

  /// 试听一段本地铃音。
  static Future<bool> previewAlarmSound(String path) async {
    return (await _call<bool>('previewAlarmSound', {'path': path})) ?? false;
  }

  /// 停止试听。
  static Future<void> stopAlarmSoundPreview() => _call('stopAlarmSoundPreview');

  /// 取出并清除原生侧对闹钟的变更记录（停止 / 稍后提醒），供 Flutter 恢复时合并。
  static Future<List<Map<String, dynamic>>> consumeAlarmChanges() async {
    final raw = await _call<String>('consumeAlarmChanges');
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    } catch (_) {
      // 忽略损坏的变更记录
    }
    return const [];
  }
}

/// 自定义闹钟铃音信息（应用私有目录下的本地文件）。
class AlarmAudio {
  const AlarmAudio({required this.path, required this.name});

  final String path;
  final String name;

  factory AlarmAudio.fromMap(Map<String, dynamic> m) => AlarmAudio(
    path: m['path']?.toString() ?? '',
    name: m['name']?.toString() ?? '',
  );
}

/// 原生侧返回的系统状态快照。
class NativeStatus {
  const NativeStatus({
    this.sdkInt = 0,
    this.manufacturer = '',
    this.brand = '',
    this.model = '',
    this.vendorSlug = '',
    this.vendorName = 'Android',
    this.notificationsEnabled = false,
    this.exactAlarmAllowed = true,
    this.canUseFullScreenIntent = true,
    this.overlayAllowed = false,
    this.ignoringBatteryOptimizations = false,
    this.serviceRunning = false,
    this.serviceEnabled = false,
    this.widgetPinSupported = false,
  });

  final int sdkInt;
  final String manufacturer;
  final String brand;
  final String model;
  final String vendorSlug;
  final String vendorName;
  final bool notificationsEnabled;
  final bool exactAlarmAllowed;
  final bool canUseFullScreenIntent;

  /// 是否已允许「显示在其他应用上层 / 后台弹出界面」（悬浮窗权限）。
  final bool overlayAllowed;
  final bool ignoringBatteryOptimizations;
  final bool serviceRunning;
  final bool serviceEnabled;
  final bool widgetPinSupported;

  factory NativeStatus.fromMap(Map<String, dynamic> m) {
    bool b(String k, {bool def = false}) => m[k] is bool ? m[k] as bool : def;
    return NativeStatus(
      sdkInt: (m['sdkInt'] as num?)?.toInt() ?? 0,
      manufacturer: m['manufacturer']?.toString() ?? '',
      brand: m['brand']?.toString() ?? '',
      model: m['model']?.toString() ?? '',
      vendorSlug: m['vendorSlug']?.toString() ?? '',
      vendorName: m['vendorName']?.toString() ?? 'Android',
      notificationsEnabled: b('notificationsEnabled'),
      exactAlarmAllowed: b('exactAlarmAllowed', def: true),
      canUseFullScreenIntent: b('canUseFullScreenIntent', def: true),
      overlayAllowed: b('overlayAllowed'),
      ignoringBatteryOptimizations: b('ignoringBatteryOptimizations'),
      serviceRunning: b('serviceRunning'),
      serviceEnabled: b('serviceEnabled'),
      widgetPinSupported: b('widgetPinSupported'),
    );
  }
}

/// 原生侧更新下载状态快照。
class NativeUpdateState {
  const NativeUpdateState({
    this.status = 'idle',
    this.progress = 0,
    this.path,
    this.versionName,
    this.fileName,
  });

  /// idle / downloading / downloaded / failed
  final String status;
  final int progress;
  final String? path;
  final String? versionName;
  final String? fileName;

  bool get downloading => status == 'downloading';
  bool get downloaded => status == 'downloaded';
  bool get failed => status == 'failed';

  factory NativeUpdateState.fromMap(Map<String, dynamic>? m) {
    if (m == null) return const NativeUpdateState();
    return NativeUpdateState(
      status: m['status']?.toString() ?? 'idle',
      progress: (m['progress'] as num?)?.toInt() ?? 0,
      path: m['path']?.toString(),
      versionName: m['versionName']?.toString(),
      fileName: m['fileName']?.toString(),
    );
  }
}
