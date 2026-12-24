import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartweathertime/core/theme.dart';
import 'package:smartweathertime/models/alarm.dart';
import 'package:smartweathertime/models/app_settings.dart';
import 'package:smartweathertime/models/data_sources.dart';
import 'package:smartweathertime/screens/weather/background_guide_page.dart';
import 'package:smartweathertime/screens/weather/settings_page.dart';
import 'package:smartweathertime/services/native_bridge.dart';
import 'package:smartweathertime/services/storage.dart';
import 'package:smartweathertime/state/app_scope.dart';
import 'package:smartweathertime/state/app_state.dart';

import 'helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.smartweathertime/native');
  late List<MethodCall> calls;
  late Map<String, dynamic> status;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    calls = [];
    status = <String, dynamic>{
      'sdkInt': 35,
      'manufacturer': 'Xiaomi',
      'brand': 'Redmi',
      'model': '23127PN0CC',
      'vendorSlug': 'xiaomi',
      'vendorName': '小米 / 红米',
      'notificationsEnabled': true,
      'exactAlarmAllowed': true,
      'canUseFullScreenIntent': true,
      'overlayAllowed': true,
      'ignoringBatteryOptimizations': true,
      'serviceRunning': true,
      'serviceEnabled': true,
      'widgetPinSupported': true,
    };
    NativeBridge.debugOverrideSupported = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          switch (call.method) {
            case 'getStatus':
              return status;
            case 'requestNotificationPermission':
              return true;
            case 'openAutoStartSettings':
              return true;
            case 'requestPinWidget':
              return false;
            default:
              return true;
          }
        });
  });

  tearDown(() {
    NativeBridge.debugOverrideSupported = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  void sizePhone(WidgetTester tester, {double height = 932}) {
    tester.view.physicalSize = Size(430, height);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> pumpPage(
    WidgetTester tester,
    Widget home, {
    double height = 932,
  }) async {
    sizePhone(tester, height: height);
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light(), home: home));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  test('AppSettings.backgroundService 默认开启并随 JSON 往返', () {
    const s = AppSettings();
    expect(s.backgroundService, isTrue);
    expect(s.copyWith(backgroundService: false).backgroundService, isFalse);
    final restored = AppSettings.fromJson(
      jsonDecode(jsonEncode(s.copyWith(backgroundService: false).toJson()))
          as Map<String, dynamic>,
    );
    expect(restored.backgroundService, isFalse);
    // 旧版本设置没有该字段时默认开启
    final legacy = Map<String, dynamic>.from(s.toJson())
      ..remove('backgroundService');
    expect(AppSettings.fromJson(legacy).backgroundService, isTrue);
  });

  test('OEM 后台保护步骤覆盖主流厂商并有通用兜底', () {
    expect(vendorGuideFor('xiaomi', '小米').steps.join(), contains('省电策略'));
    expect(vendorGuideFor('huawei', '华为').steps.join(), contains('应用启动管理'));
    expect(vendorGuideFor('honor', '荣耀').title, contains('荣耀'));
    expect(vendorGuideFor('oppo', 'OPPO').steps.join(), contains('耗电管理'));
    expect(vendorGuideFor('vivo', 'vivo').steps.join(), contains('i管家'));
    expect(vendorGuideFor('samsung', '三星').steps.join(), contains('从不停机的应用'));
    expect(
      vendorGuideFor('google', 'Google Pixel').steps.join(),
      contains('电池优化'),
    );
    final other = vendorGuideFor('', 'Android');
    expect(other.title, contains('通用步骤'));
    expect(other.steps, isNotEmpty);
  });

  test('AppState 把闹钟、常驻服务与天气同步给原生层', () async {
    final weather = FakeWeatherService(
      results: [buildSampleWeather(temp: 12.5, usAqi: 62)],
    );
    final state = AppState(
      storage: await Storage.create(),
      weatherService: weather,
      geoService: FakeGeoService(),
      enableAutoRefresh: false,
    );
    addTearDown(state.dispose);
    await state.init();
    // 等待 init 内部的异步同步完成
    for (var i = 0; i < 8; i++) {
      await Future<void>.delayed(Duration.zero);
    }

    expect(calls.any((c) => c.method == 'syncAlarms'), isTrue);
    expect(calls.any((c) => c.method == 'setBackgroundService'), isTrue);
    expect(calls.any((c) => c.method == 'setWeather'), isTrue);

    final bg = calls.lastWhere((c) => c.method == 'setBackgroundService');
    expect((bg.arguments as Map)['enabled'], isTrue, reason: '默认开启天气常驻通知');

    final weatherCall = calls.lastWhere((c) => c.method == 'setWeather');
    final payload = jsonDecode(
      (weatherCall.arguments as Map)['weather'] as String,
    ) as Map<String, dynamic>;
    expect(payload['cityName'], '北京');
    expect(payload['temp'], 12.5);
    expect(payload['isDay'], isTrue);
    expect(payload['tempUnit'], 'celsius');
    expect(payload['windUnit'], 'kmh');
    expect(payload['aqi'], 62);
    expect(payload['hi'], isA<num>());
    expect(payload['lo'], isA<num>());
    expect(payload['latitude'], closeTo(39.9075, 1e-6));
    expect(payload['longitude'], closeTo(116.39723, 1e-6));
    expect(payload['updatedAt'], greaterThan(0));
    expect(payload['label'], isA<String>());
    expect(payload['summary'], isA<String>());

    // 保存闹钟 → 同步完整字段
    calls.clear();
    final snoozeAt = DateTime(2026, 12, 22, 7, 35);
    await state.saveAlarm(
      Alarm(
        id: 'a1',
        hour: 7,
        minute: 30,
        label: '起床',
        repeatDays: {5, 1, 2, 3, 4},
        snoozeUntil: snoozeAt,
      ),
    );
    await state.saveAlarm(
      const Alarm(id: 'a2', hour: 22, minute: 0, enabled: false),
    );
    final sync = calls.lastWhere((c) => c.method == 'syncAlarms');
    final alarms =
        jsonDecode((sync.arguments as Map)['alarms'] as String) as List;
    expect(alarms, hasLength(2));
    final first = alarms[0] as Map<String, dynamic>;
    expect(first['id'], 'a1');
    expect(first['hour'], 7);
    expect(first['minute'], 30);
    expect(first['label'], '起床');
    expect(first['enabled'], isTrue);
    expect(first['repeatDays'], [1, 2, 3, 4, 5], reason: '星期应升序排列');
    expect(first['snoozeUntil'], snoozeAt.millisecondsSinceEpoch);
    expect(first['isOnce'], isFalse);
    final second = alarms[1] as Map<String, dynamic>;
    expect(second['id'], 'a2');
    expect(second['enabled'], isFalse);
    expect(second['snoozeUntil'], isNull);
    expect(second['isOnce'], isTrue);

    // 删除闹钟也会重新同步
    calls.clear();
    await state.deleteAlarm('a2');
    final sync2 = calls.lastWhere((c) => c.method == 'syncAlarms');
    expect(
      jsonDecode((sync2.arguments as Map)['alarms'] as String) as List,
      hasLength(1),
    );

    // 设置变化：单位切换会重推天气；关闭常驻通知会停止前台服务
    calls.clear();
    await state.updateSettings(
      state.settings.copyWith(
        tempUnit: TempUnit.fahrenheit,
        backgroundService: false,
      ),
    );
    final bg2 = calls.lastWhere((c) => c.method == 'setBackgroundService');
    expect((bg2.arguments as Map)['enabled'], isFalse);
    final weather2 = calls.lastWhere((c) => c.method == 'setWeather');
    final payload2 = jsonDecode(
      (weather2.arguments as Map)['weather'] as String,
    ) as Map<String, dynamic>;
    expect(payload2['tempUnit'], 'fahrenheit');
    expect(payload2['api'], 'openMeteo');
    expect(payload2['sourceLabel'], 'Open-Meteo');
  });

  test('AppState 恢复前台时合并原生响铃界面的停止与稍后提醒', () async {
    final state = AppState(
      storage: await Storage.create(),
      weatherService: FakeWeatherService(),
      geoService: FakeGeoService(),
      enableAutoRefresh: false,
    );
    addTearDown(state.dispose);
    await state.init();
    for (var i = 0; i < 8; i++) {
      await Future<void>.delayed(Duration.zero);
    }
    final until = DateTime(2026, 12, 21, 7, 35);
    await state.saveAlarm(const Alarm(id: 'a1', hour: 6, minute: 30));
    await state.saveAlarm(
      const Alarm(
        id: 'a2',
        hour: 7,
        minute: 0,
        repeatDays: {1, 2, 3, 4, 5},
        snoozeUntil: null,
      ),
    );
    await state.saveAlarm(
      Alarm(
        id: 'other',
        hour: 9,
        minute: 0,
        snoozeUntil: DateTime(2026, 12, 21, 9, 5),
      ),
    );

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          if (call.method == 'consumeAlarmChanges') {
            return jsonEncode([
              {'id': 'a1', 'op': 'stop'},
              {
                'id': 'a2',
                'op': 'snooze',
                'until': until.millisecondsSinceEpoch,
              },
              {'id': 'missing', 'op': 'stop'},
            ]);
          }
          return true;
        });
    calls.clear();
    await state.syncWithNativeOnResume();

    final a1 = state.alarms.firstWhere((a) => a.id == 'a1');
    final a2 = state.alarms.firstWhere((a) => a.id == 'a2');
    final other = state.alarms.firstWhere((a) => a.id == 'other');
    expect(a1.enabled, isFalse, reason: '仅一次的闹钟在原生端停止后应关闭');
    expect(a1.snoozeUntil, isNull);
    expect(a2.enabled, isTrue, reason: '重复闹钟稍后提醒期间保持开启');
    expect(a2.snoozeUntil, until);
    expect(
      other.snoozeUntil,
      DateTime(2026, 12, 21, 9, 5),
      reason: '未涉及的闹钟保持不变',
    );

    // 新的状态已持久化，并重新同步给原生层
    final storage = await Storage.create();
    final saved = (storage.readJson(Storage.kAlarms) as List).cast<Map>();
    expect(saved.firstWhere((e) => e['id'] == 'a1')['enabled'], isFalse);
    expect(
      DateTime.parse(
        saved.firstWhere((e) => e['id'] == 'a2')['snoozeUntil'] as String,
      ),
      until,
    );
    final sync = calls.lastWhere((c) => c.method == 'syncAlarms');
    final pushed = (jsonDecode(
      (sync.arguments as Map)['alarms'] as String,
    ) as List).cast<Map>();
    expect(
      pushed.firstWhere((e) => e['id'] == 'a2')['snoozeUntil'],
      until.millisecondsSinceEpoch,
    );

    // 重复闹钟收到 stop：保持开启、清除稍后提醒
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'consumeAlarmChanges') {
            return jsonEncode([
              {'id': 'a2', 'op': 'stop'},
            ]);
          }
          return true;
        });
    await state.syncWithNativeOnResume();
    final a2b = state.alarms.firstWhere((a) => a.id == 'a2');
    expect(a2b.enabled, isTrue);
    expect(a2b.snoozeUntil, isNull);
  });

  testWidgets('后台运行保护页：展示 OEM 步骤与状态，按钮触发原生调用', (tester) async {
    // 用足够高的视口，让 6 个步骤卡片与机制说明一次性构建出来。
    await pumpPage(tester, const BackgroundGuidePage(), height: 3900);

    expect(find.text('后台运行保护'), findsOneWidget);
    expect(find.text('让闹钟与天气通知不被系统清理'), findsOneWidget);
    expect(find.text('允许通知'), findsWidgets); // 步骤标题 + 按钮
    expect(find.text('忽略电池优化'), findsWidgets); // 步骤标题 + 按钮
    expect(find.text('允许自启动与后台运行'), findsOneWidget);
    expect(find.text('允许全屏闹钟提醒'), findsOneWidget);
    expect(find.text('允许后台弹出界面（显示在其他应用上层）'), findsOneWidget);
    expect(find.text('在最近任务界面加锁'), findsOneWidget);
    expect(find.textContaining('小米 / 红米（MIUI · HyperOS）'), findsOneWidget);
    expect(find.textContaining('省电策略'), findsWidgets);
    // 通知 / 电池优化 / 全屏提醒 / 后台弹出界面四项均已是「已完成」，自启动与加锁为手动确认项
    expect(find.text('已完成'), findsNWidgets(4));
    expect(find.text('已允许，到点会直接弹出全屏界面'), findsOneWidget);
    expect(find.text('已允许通知'), findsOneWidget);
    expect(find.text('已忽略电池优化'), findsOneWidget);
    expect(find.text('系统级闹钟 AlarmManager'), findsOneWidget);
    expect(find.textContaining('天气常驻前台服务'), findsOneWidget);
    expect(find.textContaining('dontkillmyapp.com'), findsWidgets);

    await tester.ensureVisible(find.text('打开自启动设置'));
    await tester.pump();
    await tester.tap(find.text('打开自启动设置'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(calls.any((c) => c.method == 'openAutoStartSettings'), isTrue);

    await tester.ensureVisible(find.text("Don't kill my app 查看说明"));
    await tester.pump();
    await tester.tap(find.text("Don't kill my app 查看说明"));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final dk = calls.lastWhere((c) => c.method == 'openDontKillMyApp');
    expect((dk.arguments as Map)['vendor'], 'xiaomi');
  });

  testWidgets('后台运行保护页：待设置状态与允许通知流程', (tester) async {
    status = <String, dynamic>{
      ...status,
      'sdkInt': 34,
      'notificationsEnabled': false,
      'ignoringBatteryOptimizations': false,
      'canUseFullScreenIntent': false,
      'overlayAllowed': false,
      'vendorSlug': '',
      'vendorName': 'Android',
    };
    await pumpPage(tester, const BackgroundGuidePage(), height: 3600);
    expect(find.text('尚未允许通知'), findsOneWidget);
    expect(find.text('仍受电池优化限制'), findsOneWidget);
    expect(find.text('尚未允许全屏提醒（锁屏时可能只显示通知）'), findsOneWidget);
    expect(find.text('允许后台弹出界面（显示在其他应用上层）'), findsOneWidget);
    expect(find.text('未允许，亮屏时可能只弹出通知'), findsOneWidget);
    expect(find.textContaining('Android 通用步骤'), findsOneWidget);
    expect(find.text('已完成'), findsNothing);
    expect(find.text('待设置'), findsNWidgets(4));

    // 后台弹出界面：跳转系统「显示在其他应用上层」授权页
    await tester.ensureVisible(find.widgetWithText(OutlinedButton, '后台弹出界面设置'));
    await tester.pump();
    await tester.tap(find.widgetWithText(OutlinedButton, '后台弹出界面设置'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(calls.any((c) => c.method == 'openOverlaySettings'), isTrue);

    // 允许通知：原生返回 true → 不跳系统设置页
    await tester.tap(find.widgetWithText(FilledButton, '允许通知'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(
      calls.where((c) => c.method == 'requestNotificationPermission'),
      hasLength(1),
    );
    expect(calls.any((c) => c.method == 'openNotificationSettings'), isFalse);
  });

  testWidgets('设置页：显示后台运行与通知分区，开关与引导页联动', (tester) async {
    final state = AppState(
      storage: await Storage.create(),
      weatherService: FakeWeatherService(),
      geoService: FakeGeoService(),
      enableAutoRefresh: false,
    );
    addTearDown(state.dispose);
    await state.init();
    await pumpPage(tester, AppScope(state: state, child: const SettingsPage()));

    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('后台运行与通知'),
      300,
      scrollable: scrollable,
    );
    await tester.pump();
    expect(find.text('后台运行与通知'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('天气常驻通知'),
      250,
      scrollable: scrollable,
    );
    await tester.pump();
    expect(find.text('天气常驻通知'), findsOneWidget);
    expect(find.text('通知权限'), findsOneWidget);
    expect(find.text('电池优化'), findsOneWidget);
    expect(find.text('系统闹钟与全屏提醒'), findsOneWidget);
    expect(find.text('后台弹出界面'), findsOneWidget);
    expect(find.textContaining('闹钟 / 计时器 / 日程提醒到点直接弹出全屏界面'), findsOneWidget);
    expect(find.text('自启动 / 后台运行'), findsOneWidget);
    expect(find.text('桌面小组件'), findsOneWidget);
    expect(find.text('常驻服务状态'), findsOneWidget);

    // 关闭常驻通知开关 → 原生 setBackgroundService(false)
    calls.clear();
    final tile = find
        .ancestor(of: find.text('天气常驻通知'), matching: find.byType(Row))
        .first;
    final toggle = find.descendant(of: tile, matching: find.byType(Switch));
    expect(toggle, findsOneWidget);
    await tester.tap(toggle);
    await tester.pump();
    final bg = calls.lastWhere((c) => c.method == 'setBackgroundService');
    expect((bg.arguments as Map)['enabled'], isFalse);
    expect(state.settings.backgroundService, isFalse);
    expect(state.settings.toJson()['backgroundService'], isFalse);

    // 桌面小组件「添加」：原生返回 false → 提示手动添加
    calls.clear();
    await tester.ensureVisible(find.text('添加'));
    await tester.pump();
    await tester.tap(find.text('添加'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(calls.any((c) => c.method == 'requestPinWidget'), isTrue);
    expect(find.textContaining('长按桌面空白处'), findsWidgets);

    // 进入后台运行保护指南
    await tester.scrollUntilVisible(
      find.text("后台运行保护指南（Don't kill my app）"),
      300,
      scrollable: scrollable,
    );
    await tester.pump();
    await tester.tap(find.text("后台运行保护指南（Don't kill my app）"));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('后台运行保护'), findsOneWidget);
    expect(find.text('允许自启动与后台运行'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('设置页：可切换免 Key 天气接口与 IP 定位服务', (tester) async {
    final state = AppState(
      storage: await Storage.create(),
      weatherService: FakeWeatherService(),
      geoService: FakeGeoService(),
      enableAutoRefresh: false,
    );
    addTearDown(state.dispose);
    await state.init();
    await pumpPage(
      tester,
      AppScope(state: state, child: const SettingsPage()),
      height: 2400,
    );

    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('天气数据源'),
      300,
      scrollable: scrollable,
    );
    await tester.pump();
    expect(find.text('天气数据源'), findsOneWidget);
    expect(find.text('Open-Meteo'), findsOneWidget);
    expect(find.text('中国天气'), findsOneWidget);
    expect(find.text('wttr.in'), findsNothing);
    expect(find.text('MET Norway'), findsNothing);
    expect(find.text('中国天气网'), findsNothing);
    // 数据源选项不再显示大段说明小字、接口地址与底部提示段落
    expect(find.textContaining('逐小时 48 小时'), findsNothing);
    expect(find.textContaining('接口地址：api.open-meteo.com'), findsNothing);
    expect(
      find.textContaining('接口地址：weatherapi.market.xiaomi.com'),
      findsNothing,
    );
    expect(find.textContaining('切换后立即用新接口'), findsNothing);

    // 默认天气接口为 Open-Meteo
    expect(state.settings.weatherApi, WeatherApi.openMeteo);

    // 切换到中国天气（参考 Breezy Weather 的小米天气接口）：设置持久化并同步给原生层
    await tester.scrollUntilVisible(
      find.text('中国天气'),
      200,
      scrollable: scrollable,
    );
    await tester.pump();
    await tester.tap(find.text('中国天气'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(state.settings.weatherApi, WeatherApi.china);
    expect(state.settings.toJson()['weatherApi'], 'china');
    expect(state.settings.toJson()['weatherApiExplicit'], isTrue);
    final cnWeather = calls.lastWhere((c) => c.method == 'setWeather');
    final cnPayload = jsonDecode(
      (cnWeather.arguments as Map)['weather'] as String,
    ) as Map<String, dynamic>;
    expect(cnPayload['api'], 'china');
    expect(cnPayload['sourceLabel'], '中国天气');

    // 切换回 Open-Meteo：设置持久化，并把新的 api / sourceLabel 同步给原生层
    calls.clear();
    await tester.scrollUntilVisible(
      find.text('Open-Meteo'),
      200,
      scrollable: scrollable,
    );
    await tester.pump();
    await tester.tap(find.text('Open-Meteo'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(state.settings.weatherApi, WeatherApi.openMeteo);
    expect(state.settings.toJson()['weatherApi'], 'openMeteo');
    expect(state.settings.toJson()['weatherApiExplicit'], isTrue);
    final weather = calls.lastWhere((c) => c.method == 'setWeather');
    final payload = jsonDecode(
      (weather.arguments as Map)['weather'] as String,
    ) as Map<String, dynamic>;
    expect(payload['api'], 'openMeteo');
    expect(payload['sourceLabel'], 'Open-Meteo');

    // 定位方式：默认优先系统定位；开关可切回 IP 粗略定位
    await tester.scrollUntilVisible(
      find.text('优先使用系统定位（更准确）'),
      250,
      scrollable: scrollable,
    );
    await tester.pump();
    expect(state.settings.preciseLocation, isTrue);
    final preciseRow = find
        .ancestor(of: find.text('优先使用系统定位（更准确）'), matching: find.byType(Row))
        .first;
    final preciseSwitch = find.descendant(
      of: preciseRow,
      matching: find.byType(Switch),
    );
    expect(preciseSwitch, findsOneWidget);
    await tester.tap(preciseSwitch);
    await tester.pump();
    expect(state.settings.preciseLocation, isFalse);
    expect(state.settings.toJson()['preciseLocation'], isFalse);
    await tester.tap(preciseSwitch);
    await tester.pump();
    expect(state.settings.preciseLocation, isTrue);

    // 定位服务只保留 ipwho.is / ip.sb 两个 IP 选项（外加系统定位）
    await tester.scrollUntilVisible(
      find.text('IP 定位服务'),
      200,
      scrollable: scrollable,
    );
    await tester.pump();
    expect(find.text('ipwho.is'), findsOneWidget);
    expect(find.text('ip.sb'), findsOneWidget);
    expect(find.text('GeoJS'), findsNothing);
    expect(find.text('ipinfo.io'), findsNothing);
    expect(find.text('ipapi.is'), findsNothing);

    // 切换 IP 定位服务为 ip.sb
    await tester.scrollUntilVisible(
      find.text('ip.sb'),
      200,
      scrollable: scrollable,
    );
    await tester.pump();
    await tester.tap(find.text('ip.sb'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(state.settings.geoProvider, IpGeoProvider.ipSb);
    expect(state.settings.toJson()['geoProvider'], 'ipSb');
    // IP 选项同样不显示说明小字、接口地址与底部大段提示
    expect(find.textContaining('默认 · 返回中文城市名'), findsNothing);
    expect(find.textContaining('英文城市名'), findsNothing);
    expect(find.textContaining('https://ipwho.is'), findsNothing);
    expect(find.textContaining('https://api.ip.sb'), findsNothing);
    expect(find.textContaining('IP 定位只能到城市级'), findsNothing);

    // 再次点击已选项不会重复写设置
    await tester.tap(find.text('ip.sb'));
    await tester.pump();
    expect(state.settings.geoProvider, IpGeoProvider.ipSb);

    // 数据与隐私一节动态反映当前数据源
    await tester.scrollUntilVisible(
      find.text('数据与隐私'),
      300,
      scrollable: scrollable,
    );
    await tester.pump();
    expect(find.textContaining('当前使用 Open-Meteo'), findsOneWidget);
    expect(find.textContaining('ip.sb 通过 IP 粗略定位'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('版本 1.13.0'),
      300,
      scrollable: scrollable,
    );
    expect(find.textContaining('版本 1.13.0'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
