import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartweathertime/services/native_bridge.dart';
import 'package:smartweathertime/services/storage.dart';
import 'package:smartweathertime/state/app_state.dart';
import 'package:timezone/data/latest.dart' as tzdata;

import 'helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    tzdata.initializeTimeZones();
  });

  test('桌面小组件载荷：时区、农历、未来 5 天（今天 + 周几、夜间图标、高低温）', () async {
    SharedPreferences.setMockInitialValues({});
    NativeBridge.debugOverrideSupported = true;
    addTearDown(() => NativeBridge.debugOverrideSupported = null);
    const channel = MethodChannel('com.smartweathertime/native');
    final setWeatherPayloads = <String>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'setWeather') {
        final args = Map<String, dynamic>.from(call.arguments as Map);
        setWeatherPayloads.add(args['weather'] as String);
        return true;
      }
      switch (call.method) {
        case 'consumeAlarmChanges':
          return '[]';
        case 'getStatus':
          return <String, dynamic>{'sdkInt': 35};
        case 'getUpdateDownloadStatus':
          return <String, dynamic>{'status': 'idle', 'progress': 0};
        default:
          return true;
      }
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final state = AppState(
      storage: await Storage.create(),
      weatherService: FakeWeatherService(),
      geoService: FakeGeoService(),
      enableAutoRefresh: false,
    );
    addTearDown(state.dispose);
    await state.init();
    await state.refreshSelected(force: true);
    await state.pushNativeState();

    expect(setWeatherPayloads, isNotEmpty);
    final payload = jsonDecode(setWeatherPayloads.last) as Map<String, dynamic>;
    expect(payload['timeZone'], 'Asia/Shanghai');
    expect((payload['lunarText'] as String), isNotEmpty);
    expect(payload['lunarText'], isNot(contains('冬月')));
    expect(payload['lunarText'], isNot(contains('腊月')));

    final daily = payload['daily'] as List;
    expect(daily, hasLength(5));
    final first = daily.first as Map<String, dynamic>;
    expect(first['label'], '今天');
    expect(first['isDay'], isFalse);
    expect(first['weatherCode'], isA<int>());
    expect(first['hi'], isNotNull);
    expect(first['lo'], isNotNull);
    for (var i = 1; i < daily.length; i++) {
      final d = daily[i] as Map<String, dynamic>;
      expect(d['label'], anyOf('周一', '周二', '周三', '周四', '周五', '周六', '周日'));
      expect(d['isDay'], isFalse);
    }

    // 未来 5 小时：供 Breezy 风格天气通知展示小时条。
    final hourly = payload['hourly'] as List;
    expect(hourly, hasLength(5));
    final h0 = hourly.first as Map<String, dynamic>;
    expect(h0['label'], matches(RegExp(r'^\d{2}:00$')));
    expect(h0['temp'], isNotNull);
    expect(h0['weatherCode'], isA<int>());
    expect(h0['isDay'], isA<bool>());
  });
}
