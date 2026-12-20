import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'app.dart';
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
  unawaited(state.init());
}