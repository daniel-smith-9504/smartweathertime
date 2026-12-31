import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartweathertime/app.dart';
import 'package:smartweathertime/models/alarm.dart';
import 'package:smartweathertime/services/storage.dart';
import 'package:smartweathertime/state/app_state.dart';
import 'package:timezone/data/latest.dart' as tzdata;

import 'helpers.dart';

/// 小屏手机（320×568 / 360×640）全页面冒烟：确保主页各卡片、详情页、设置、城市、
/// 日历 / 闹钟编辑弹层在窄屏与矮屏上都不会出现布局溢出。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    tzdata.initializeTimeZones();
  });

  const nativeChannel = MethodChannel('com.smartweathertime/native');

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(nativeChannel, (call) async {
          switch (call.method) {
            case 'getStatus':
              return <String, dynamic>{
                'sdkInt': 35,
                'manufacturer': 'Xiaomi',
                'brand': 'Redmi',
                'model': 'Test',
                'vendorSlug': 'xiaomi',
                'vendorName': '小米 / 红米',
                'notificationsEnabled': true,
                'exactAlarmAllowed': true,
                'canUseFullScreenIntent': true,
                'ignoringBatteryOptimizations': true,
                'serviceRunning': true,
                'serviceEnabled': true,
                'widgetPinSupported': true,
              };
            case 'consumeAlarmChanges':
              return '[]';
            default:
              return true;
          }
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(nativeChannel, null);
  });

  Future<AppState> pumpSmallApp(
    WidgetTester tester, {
    Size size = const Size(360, 640),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = AppState(
      storage: await Storage.create(),
      weatherService: FakeWeatherService(),
      geoService: FakeGeoService(),
      enableAutoRefresh: false,
    );
    addTearDown(state.dispose);
    await state.init();
    await tester.pumpWidget(SmartWeatherTimeApp(state: state));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.takeException(), isNull);
    return state;
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  }

  Future<void> tapTab(WidgetTester tester, String label) async {
    await tester.tap(find.text(label).last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
  }

  for (final size in const [Size(320, 568), Size(360, 640)]) {
    final label = '${size.width.toInt()}×${size.height.toInt()}';
    testWidgets('小屏 $label：天气主页、详情页、设置与城市管理无布局溢出', (tester) async {
      await pumpSmallApp(tester, size: size);

      // 主页滚动到底部，让每日 / 逐小时 / 指标 / 生活建议卡片都完成布局。
      final scroll = find.byType(CustomScrollView).first;
      for (var i = 0; i < 6; i++) {
        await tester.drag(scroll, const Offset(0, -420));
        await tester.pump(const Duration(milliseconds: 200));
        expect(tester.takeException(), isNull);
      }

      // 详情页 + 展开右下角目录。
      await tester.ensureVisible(find.text('查看更多'));
      await tester.pump();
      await tester.tap(find.text('查看更多'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(tester.takeException(), isNull);
      await tester.tap(find.byIcon(Icons.thermostat_rounded).last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 520));
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('风况').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 520));
      expect(tester.takeException(), isNull);
      // 返回主页
      await tester.tap(find.byIcon(Icons.arrow_back_rounded).first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);

      // 回到主页顶部（之前滚动到了底部，顶部按钮尚未挂载）
      await tester.scrollUntilVisible(
        find.byTooltip('编辑城市'),
        -300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byTooltip('编辑城市'), findsOneWidget);

      // 城市管理
      await tester.tap(find.byTooltip('编辑城市'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('城市管理'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byIcon(Icons.arrow_back_rounded).first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // 设置
      await tester.tap(find.byTooltip('设置'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
      for (var i = 0; i < 6; i++) {
        await tester.drag(find.byType(ListView).first, const Offset(0, -380));
        await tester.pump(const Duration(milliseconds: 200));
        expect(tester.takeException(), isNull);
      }
      await unmount(tester);
    });

    testWidgets('小屏 $label：日历与时钟各页、编辑弹层无布局溢出', (tester) async {
      await pumpSmallApp(tester, size: size);
      await tapTab(tester, '日历');

      // 小屏上“添加日程”在首屏下方，先滚动到可见位置。
      final addEvent = find.text('添加日程');
      for (var i = 0; i < 8 && addEvent.evaluate().isEmpty; i++) {
        await tester.drag(
          find.byType(CustomScrollView).first,
          const Offset(0, -260),
        );
        await tester.pump(const Duration(milliseconds: 200));
      }
      await tester.ensureVisible(addEvent.first);
      await tester.pump();
      await tester.tap(addEvent.first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('保存日程'), findsOneWidget);
      expect(tester.takeException(), isNull);
      // 模拟系统返回键关闭弹层（弹层可能占满小屏，没有可点击的遮罩区域）。
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('保存日程'), findsNothing);

      await tapTab(tester, '时钟');
      for (final label in ['秒表', '计时器', '闹钟']) {
        await tester.tap(find.text(label).first);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull);
      }
      final addAlarm = find.text('添加闹钟').first;
      await tester.ensureVisible(addAlarm);
      await tester.pump();
      await tester.tap(addAlarm);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('保存闹钟'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await unmount(tester);
    });

    testWidgets('小屏 $label：闹钟列表长标签与长铃声名不溢出', (tester) async {
      final state = await pumpSmallApp(tester, size: size);
      await state.saveAlarm(
        const Alarm(
          id: 'small-screen-alarm',
          hour: 7,
          minute: 30,
          label: '起床后先喝一杯温水再出门跑步',
          soundPath: '/tmp/very-long-custom-sound-file-name.mp3',
          soundName: '很长很长的自定义铃声文件名_录制于二〇二六年十二月三十一日凌晨.mp3',
        ),
      );
      await tester.pump();
      await tapTab(tester, '时钟');
      await tester.tap(find.text('闹钟').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('07:30'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await unmount(tester);
    });
  }
}
