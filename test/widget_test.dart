import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartweathertime/app.dart';
import 'package:smartweathertime/models/app_settings.dart';
import 'package:smartweathertime/models/christmas_tree.dart';
import 'package:smartweathertime/models/weather.dart';
import 'package:smartweathertime/services/storage.dart';
import 'package:smartweathertime/state/app_state.dart';
import 'package:timezone/data/latest.dart' as tzdata;

import 'helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    tzdata.initializeTimeZones();
  });

  const nativeChannel = MethodChannel('com.smartweathertime/native');

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    // 测试环境默认平台是 Android，AppState 会通过原生通道同步闹钟/天气/常驻服务；
    // 这里模拟一个“原生端已收到并应答”的宿主，避免真实的平台消息在 fake async 里永远等待。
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
            case 'requestNotificationPermission':
              return true;
            case 'requestPinWidget':
            case 'openAutoStartSettings':
              return false;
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

  /// 以手机尺寸（430×932 逻辑像素）启动完整应用，并等待首帧与后台刷新完成。
  Future<AppState> pumpApp(
    WidgetTester tester, {
    FakeWeatherService? weather,
    AppState? reuse,
  }) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final AppState state;
    if (reuse != null) {
      state = reuse;
    } else {
      state = AppState(
        storage: await Storage.create(),
        weatherService: weather ?? FakeWeatherService(),
        geoService: FakeGeoService(),
        enableAutoRefresh: false,
      );
      addTearDown(state.dispose);
      await state.init();
    }
    await tester.pumpWidget(SmartWeatherTimeApp(state: state));
    // 让微任务（后台刷新、持久化写入）与入场动画走完；页面含循环动画，不能使用 pumpAndSettle。
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 600));
    return state;
  }

  Future<void> unmount(WidgetTester tester) async {
    // 先卸载整棵树以触发所有页面的 dispose（取消计时器），避免测试结束时报 pending timer。
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  }

  Future<void> tapTab(WidgetTester tester, String label) async {
    await tester.tap(find.text(label).last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('首页渲染 Breezy 风格天气卡片与底部导航', (tester) async {
    await pumpApp(tester);

    // 主视觉与各分区
    expect(find.text('北京'), findsWidgets);
    expect(find.textContaining('体感温度'), findsWidgets);
    expect(find.textContaining('逐小时预报'), findsWidgets);
    expect(find.textContaining('每日预报'), findsWidgets);
    expect(find.textContaining('7 天预报'), findsWidgets);
    expect(find.textContaining('空气质量'), findsWidgets);
    expect(find.textContaining('生活建议'), findsWidgets);
    // 当前城市为示例数据中的“晴”
    expect(find.textContaining('晴'), findsWidgets);
    // 底部导航三个入口
    expect(find.text('天气'), findsWidgets);
    expect(find.text('日历'), findsWidgets);
    expect(find.text('时钟'), findsWidgets);

    await unmount(tester);
  });

  testWidgets('切换华氏度后，主页大温度单位同步显示 °F', (tester) async {
    final state = await pumpApp(tester);
    expect(find.text('°C'), findsOneWidget);
    expect(find.text('°F'), findsNothing);

    await state.updateSettings(
      state.settings.copyWith(tempUnit: TempUnit.fahrenheit),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('°F'), findsOneWidget);
    expect(find.text('°C'), findsNothing);
    expect(find.text('华氏度 °F'), findsNothing);

    await unmount(tester);
  });

  testWidgets('点击「查看更多」进入 Breezy 风格天气情况详情页，支持切换体感与浮动目录', (tester) async {
    await pumpApp(tester);

    await tester.ensureVisible(find.text('查看更多'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('查看更多'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // 详情页关键分区（默认显示“天气情况”单图表，其余图表收在右下角目录中）
    expect(find.text('天气情况'), findsWidgets);
    expect(find.text('白天'), findsWidgets);
    expect(find.text('夜间'), findsWidgets);
    expect(find.text('实际温度'), findsOneWidget);
    expect(find.text('体感温度'), findsOneWidget);
    expect(find.text('供热度日'), findsOneWidget);
    expect(find.text('降水概率'), findsOneWidget);

    // 实际温度 → 体感温度
    await tester.tap(find.text('体感温度'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('体感温度。'), findsOneWidget);

    // 右下角浮动目录展开（交错弹性动画）并切换图表
    await tester.tap(find.byIcon(Icons.thermostat_rounded).last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 520));
    expect(find.byIcon(Icons.close_rounded), findsOneWidget);
    expect(find.text('风况'), findsOneWidget);
    expect(find.text('空气质量'), findsOneWidget);
    expect(find.text('降水量'), findsOneWidget);
    expect(find.text('日月升落'), findsOneWidget);
    await tester.tap(find.text('风况').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 520));
    expect(find.byIcon(Icons.close_rounded), findsNothing);
    expect(find.text('最大风速'), findsWidgets);
    expect(find.text('蒲福风级'), findsOneWidget);

    await unmount(tester);
  });

  testWidgets('接口返回 15 天时完整展示 15 天预报（不再截断为 7 天）', (tester) async {
    final weather = FakeWeatherService(
      results: [buildSampleWeather(dailyCount: 15)],
    );
    await pumpApp(tester, weather: weather);

    expect(find.textContaining('15 天预报'), findsWidgets);
    expect(find.textContaining('7 天预报'), findsNothing);

    await unmount(tester);
  });

  testWidgets('天气加载失败时展示错误态，点击「重新加载」后恢复', (tester) async {
    final weather = FakeWeatherService()..failWith('网络连接失败，请检查网络后重试');
    await pumpApp(tester, weather: weather);

    expect(find.text('天气加载失败'), findsOneWidget);
    expect(find.text('重新加载'), findsOneWidget);

    weather.failWith(null);
    await tester.tap(find.text('重新加载'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('天气加载失败'), findsNothing);
    expect(find.textContaining('逐小时预报'), findsWidgets);

    await unmount(tester);
  });

  testWidgets('切换深色主题后整棵树变为暗色', (tester) async {
    final state = await pumpApp(tester);
    Brightness brightness() {
      final ctx = tester.element(find.byType(Scaffold).first);
      return Theme.of(ctx).brightness;
    }

    // 默认跟随系统（测试环境为浅色）
    expect(brightness(), Brightness.light);
    await state.updateSettings(
      state.settings.copyWith(themeMode: AppThemeMode.dark),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(brightness(), Brightness.dark);

    await state.updateSettings(
      state.settings.copyWith(themeMode: AppThemeMode.light),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(brightness(), Brightness.light);

    await unmount(tester);
  });

  testWidgets('日历：显示当前月份、通过弹层添加日程并出现在当日列表中', (tester) async {
    final state = await pumpApp(tester);
    await tapTab(tester, '日历');

    final now = DateTime.now();
    expect(find.textContaining('${now.year}年${now.month}月'), findsWidgets);
    expect(find.text('添加日程'), findsWidgets);
    expect(find.textContaining('宜'), findsWidgets);

    // 打开添加日程弹层
    await tester.ensureVisible(find.text('添加日程').first);
    await tester.pump();
    await tester.tap(find.text('添加日程').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('保存日程'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '项目周会');
    await tester.pump();
    final save = find.text('保存日程');
    await tester.ensureVisible(save);
    await tester.pump();
    await tester.tap(save);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    // 弹层关闭、日程写入状态并展示在当日日程与“本月日程”中
    expect(find.text('保存日程'), findsNothing);
    expect(state.events.length, 1);
    expect(state.events.single.title, '项目周会');
    expect(
      state.events.single.date,
      '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}',
    );
    expect(find.text('项目周会'), findsWidgets);

    await unmount(tester);
  });

  testWidgets('时钟：四个胶囊标签切换，秒表可开始/暂停/重置', (tester) async {
    await pumpApp(tester);
    await tapTab(tester, '时钟');

    // PillTabs 四个标签
    for (final label in ['世界时钟', '秒表', '计时器', '闹钟']) {
      expect(find.text(label), findsWidgets);
    }
    // 世界时钟默认预置东京 / 伦敦 / 纽约
    expect(find.text('东京'), findsOneWidget);
    expect(find.text('伦敦'), findsOneWidget);
    expect(find.text('纽约'), findsOneWidget);
    expect(find.text('添加城市'), findsWidgets);

    // 秒表
    await tester.tap(find.text('秒表').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('开始'), findsOneWidget);
    expect(find.textContaining('点击下方按钮开始计时'), findsOneWidget);

    await tester.tap(find.text('开始'));
    await tester.pump();
    // 让秒表计时器空转约 1.2 秒；这里只验证状态切换与按钮文案。
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('暂停'), findsOneWidget);
    expect(find.text('计时中'), findsOneWidget);

    await tester.tap(find.text('暂停'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('继续'), findsOneWidget);
    expect(find.text('已暂停'), findsOneWidget);

    // 「重置」是圆形图标按钮 + 下方文字标签，文字不在点击区内，点图标。
    await tester.tap(find.byIcon(Icons.restart_alt_rounded));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('开始'), findsOneWidget);

    // 计时器
    await tester.tap(find.text('计时器').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('开始计时'), findsOneWidget);
    expect(find.textContaining('选择时长后开始计时'), findsWidgets);

    // 闹钟
    await tester.tap(find.text('闹钟').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('还没有闹钟'), findsOneWidget);
    expect(find.text('添加闹钟'), findsWidgets);

    await unmount(tester);
  });

  testWidgets('闹钟：在弹层中新建工作日闹钟并保存到列表', (tester) async {
    final state = await pumpApp(tester);
    await tapTab(tester, '时钟');
    await tester.tap(find.text('闹钟').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.text('添加闹钟').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('保存闹钟'), findsOneWidget);

    // 选择“工作日”重复
    await tester.tap(find.text('工作日'));
    await tester.pump();
    final save = find.text('保存闹钟');
    await tester.ensureVisible(save);
    await tester.pump();
    await tester.tap(save);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(state.alarms.length, 1);
    expect(state.alarms.single.repeatDays, {1, 2, 3, 4, 5});
    expect(find.text('还没有闹钟'), findsNothing);

    await unmount(tester);
  });

  testWidgets('计时器：自定义时长支持按秒设置', (tester) async {
    await pumpApp(tester);
    await tapTab(tester, '时钟');
    await tester.tap(find.text('计时器').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // 预设里提供 30 秒，自定义时长可分别增减分与秒。
    await tester.tap(find.text('30 秒').first);
    await tester.pump();
    expect(find.text('00:30'), findsOneWidget);

    await tester.tap(find.byTooltip('增加 1 秒'));
    await tester.pump();
    expect(find.text('00:31'), findsOneWidget);

    await tester.tap(find.byTooltip('减少 1 秒'));
    await tester.pump();
    expect(find.text('00:30'), findsOneWidget);

    await tester.tap(find.byTooltip('增加 1 分钟'));
    await tester.pump();
    expect(find.text('01:30'), findsOneWidget);

    expect(find.textContaining('选择时长后开始计时'), findsWidgets);
    await unmount(tester);
  });

  testWidgets('天气预警：主页显示预警卡片，点击可查看完整预警内容', (tester) async {
    final weather = FakeWeatherService(
      results: [
        buildSampleWeather().copyWith(
          alerts: const [
            WeatherAlert(
              alertId: 'a1',
              headline: '霍州市气象台发布大风黄色预警信号',
              description: '预计未来 12 小时内霍州市部分乡镇将出现 7 级以上大风，请注意防范。',
              severity: 'moderate',
              color: 0xFFF4CF00,
            ),
          ],
        ),
      ],
    );
    await pumpApp(tester, weather: weather);
    expect(find.text('霍州市气象台发布大风黄色预警信号'), findsOneWidget);
    await tester.ensureVisible(find.text('霍州市气象台发布大风黄色预警信号'));
    await tester.tap(find.text('霍州市气象台发布大风黄色预警信号'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('天气预警'), findsWidgets);
    expect(find.textContaining('7 级以上大风'), findsWidgets);
    expect(find.text('黄色预警'), findsWidgets);
    await unmount(tester);
  });

  testWidgets('日历：展示今日诗句与今日宜，并提供纪念日入口', (tester) async {
    await pumpApp(tester);
    await tapTab(tester, '日历');

    expect(find.textContaining('今日 · '), findsOneWidget);
    expect(find.text('今日宜'), findsOneWidget);
    expect(find.text('纪念日倒计时'), findsOneWidget);
    expect(find.textContaining('今日'), findsWidgets);
    expect(tester.takeException(), isNull);
    await unmount(tester);
  });

  testWidgets('倒计时：进入纪念日页，含圣诞树/跨年摩天轮与预置项，可添加生日', (tester) async {
    final state = await pumpApp(tester);
    await tapTab(tester, '日历');

    await tester.tap(find.text('纪念日倒计时'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('我的纪念日'), findsOneWidget);
    expect(find.text('圣诞节'), findsOneWidget);
    expect(find.text('跨年'), findsOneWidget);
    expect(find.textContaining('圣诞树'), findsWidgets);
    expect(find.textContaining('跨年摩天轮'), findsWidgets);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('添加纪念日'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('快捷选择'), findsOneWidget);

    await tester.tap(find.text('🎂 生日'));
    await tester.pump();
    final add = find.text('添加');
    await tester.ensureVisible(add);
    await tester.pump();
    await tester.tap(add);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(state.countdowns.any((e) => e.title == '生日'), isTrue);

    await unmount(tester);
  });

  testWidgets('闹钟：编辑弹层支持选择音频与自行录音', (tester) async {
    const nativeChannel = MethodChannel('com.smartweathertime/native');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(nativeChannel, (call) async {
          if (call.method == 'pickAlarmAudio') {
            return <String, dynamic>{
              'path': '/data/files/alarm_sounds/rain.mp3',
              'name': '雨声.mp3',
            };
          }
          if (call.method == 'startAlarmRecording') return true;
          if (call.method == 'stopAlarmRecording') {
            return <String, dynamic>{
              'path': '/data/files/alarm_sounds/rec_1.m4a',
              'name': '我的录音',
            };
          }
          if (call.method == 'previewAlarmSound') return true;
          return true;
        });

    await pumpApp(tester);
    await tapTab(tester, '时钟');
    await tester.tap(find.text('闹钟').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final addBtn = find.text('添加闹钟');
    await tester.ensureVisible(addBtn);
    await tester.pump();
    await tester.tap(addBtn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final soundTitle = find.text('闹钟铃声');
    await tester.ensureVisible(soundTitle);
    await tester.pump();
    expect(find.text('选择音频'), findsOneWidget);
    expect(find.text('自己录音'), findsOneWidget);

    await tester.tap(find.text('选择音频'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('雨声.mp3'), findsWidgets);

    await tester.tap(find.text('自己录音'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('停止录音'), findsOneWidget);
    expect(find.textContaining('正在录音'), findsWidgets);

    await tester.tap(find.text('停止录音'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('我的录音'), findsWidgets);
    expect(tester.takeException(), isNull);

    await unmount(tester);
  });

  testWidgets('圣诞树：从倒计时进入，起名选树身与树顶种树并写祝福', (tester) async {
    final state = await pumpApp(tester);
    await tapTab(tester, '日历');
    await tester.tap(find.text('纪念日倒计时'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    final entry = find.text('我的圣诞树');
    await tester.ensureVisible(entry);
    await tester.pump();
    await tester.tap(entry);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('种下一棵属于你的树'), findsOneWidget);
    await tester.tap(find.text('种下我的圣诞树'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('装扮我的圣诞树'), findsOneWidget);
    expect(find.text('树身'), findsOneWidget);
    expect(find.text('树顶'), findsOneWidget);

    // 树名为空时提示
    final save = find.text('种下这棵树');
    await tester.ensureVisible(save);
    await tester.pump();
    await tester.tap(save);
    await tester.pump();
    expect(find.text('先给圣诞树起个名字'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '初雪小屋');
    await tester.pump();

    final forest = find.text('森林来信');
    await tester.ensureVisible(forest);
    await tester.pump();
    await tester.tap(forest);
    await tester.pump();

    final ribbon = find.text('红丝带');
    await tester.ensureVisible(ribbon);
    await tester.pump();
    await tester.tap(ribbon);
    await tester.pump();

    await tester.ensureVisible(save);
    await tester.pump();
    await tester.tap(save);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(state.christmasTree, isNotNull);
    expect(state.christmasTree!.name, '初雪小屋');
    expect(state.christmasTree!.style.label, '森林来信');
    expect(state.christmasTree!.top.label, '红丝带');
    expect(find.text('初雪小屋'), findsWidgets);
    expect(find.textContaining('No. '), findsWidgets);

    final wishBtn = find.text('写一条祝福');
    await tester.ensureVisible(wishBtn);
    await tester.pump();
    await tester.tap(wishBtn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.enterText(find.byType(TextField).last, '平安喜乐，万事顺意');
    await tester.pump();
    await tester.tap(find.text('挂上圣诞树'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(state.christmasTree!.wishCount, 1);
    expect(state.christmasTree!.wishes.single.text, '平安喜乐，万事顺意');

    // 等提示条依次消失后，底部 Tab 切到“我的”查看祝福
    for (
      var i = 0;
      i < 40 && find.byType(SnackBar).evaluate().isNotEmpty;
      i++
    ) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(find.byType(SnackBar), findsNothing);
    await tester.tap(find.text('我的'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('平安喜乐，万事顺意'), findsOneWidget);
    expect(find.text('复制分享文案'), findsOneWidget);
    expect(find.text('发现'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await unmount(tester);
  });
}
