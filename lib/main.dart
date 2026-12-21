import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'app.dart';
import 'services/native_bridge.dart';
import 'services/storage.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 初始化 IANA 时区数据库（世界时钟使用）。
  tzdata.initializeTimeZones();
  final storage = await Storage.create();
  final state = AppState(storage: storage);
  runApp(SmartWeatherTimeApp(state: state));
  // 首帧渲染后再加载本地数据并拉取天气，避免白屏等待。
  unawaited(_bootstrap(state));
}

Future<void> _bootstrap(AppState state) async {
  await state.init();
  if (!NativeBridge.supported) return;
  // 把闹钟、常驻天气通知开关与缓存天气同步给 Android 原生层。
  await state.pushNativeState();
  // Android 13+：首次启动若尚未授予通知权限，主动请求一次（常驻天气通知与闹钟提醒都需要）。
  final status = await NativeBridge.getStatus();
  if (status != null && !status.notificationsEnabled) {
    final granted = await NativeBridge.requestNotificationPermission();
    if (granted) await state.pushNativeState();
  }
}
