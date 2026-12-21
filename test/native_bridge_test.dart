import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartweathertime/services/native_bridge.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.smartweathertime/native');
  final calls = <MethodCall>[];

  setUp(() {
    calls.clear();
    NativeBridge.debugOverrideSupported = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      switch (call.method) {
        case 'getStatus':
          return <String, dynamic>{
            'sdkInt': 35,
            'manufacturer': 'Xiaomi',
            'brand': 'Redmi',
            'model': '23127PN0CC',
            'vendorSlug': 'xiaomi',
            'vendorName': '小米 / 红米',
            'notificationsEnabled': true,
            'exactAlarmAllowed': false,
            'canUseFullScreenIntent': false,
            'ignoringBatteryOptimizations': true,
            'serviceRunning': true,
            'serviceEnabled': true,
            'widgetPinSupported': true,
          };
        case 'requestNotificationPermission':
          return true;
        case 'openAutoStartSettings':
          return false;
        case 'requestPinWidget':
          return true;
        case 'consumeAlarmChanges':
          return '[{"id":"a1","op":"snooze","until":1790000000000},{"id":"a2","op":"stop"}]';
        default:
          return true;
      }
    });
  });

  tearDown(() {
    NativeBridge.debugOverrideSupported = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
  });

  test('非 Android 平台：supported 为 false 且所有调用安全返回', () async {
    NativeBridge.debugOverrideSupported = false;
    expect(NativeBridge.supported, isFalse);
    expect(await NativeBridge.getStatus(), isNull);
    expect(await NativeBridge.requestNotificationPermission(), isFalse);
    expect(await NativeBridge.openAutoStartSettings(), isFalse);
    expect(await NativeBridge.requestPinWidget(), isFalse);
    expect(await NativeBridge.consumeAlarmChanges(), isEmpty);
    await NativeBridge.openNotificationSettings();
    await NativeBridge.openBatteryOptimizationSettings();
    await NativeBridge.requestIgnoreBatteryOptimizations();
    await NativeBridge.openExactAlarmSettings();
    await NativeBridge.openFullScreenIntentSettings();
    await NativeBridge.openAppDetailsSettings();
    await NativeBridge.openDontKillMyApp('xiaomi');
    await NativeBridge.syncAlarms('[]');
    await NativeBridge.setWeather('{}');
    await NativeBridge.setBackgroundService(true);
    await NativeBridge.refreshWeather();
    expect(calls, isEmpty, reason: '不受支持的平台不应触碰原生通道');
  });

  test('getStatus 解析原生状态快照', () async {
    final s = await NativeBridge.getStatus();
    expect(s, isNotNull);
    expect(s!.sdkInt, 35);
    expect(s.manufacturer, 'Xiaomi');
    expect(s.brand, 'Redmi');
    expect(s.model, '23127PN0CC');
    expect(s.vendorSlug, 'xiaomi');
    expect(s.vendorName, '小米 / 红米');
    expect(s.notificationsEnabled, isTrue);
    expect(s.exactAlarmAllowed, isFalse);
    expect(s.canUseFullScreenIntent, isFalse);
    expect(s.ignoringBatteryOptimizations, isTrue);
    expect(s.serviceRunning, isTrue);
    expect(s.serviceEnabled, isTrue);
    expect(s.widgetPinSupported, isTrue);
    expect(calls.single.method, 'getStatus');
  });

  test('NativeStatus 缺省值安全', () {
    const s = NativeStatus();
    expect(s.notificationsEnabled, isFalse);
    expect(s.exactAlarmAllowed, isTrue);
    expect(s.canUseFullScreenIntent, isTrue);
    expect(s.ignoringBatteryOptimizations, isFalse);
    expect(s.serviceRunning, isFalse);
    expect(s.widgetPinSupported, isFalse);
    final parsed = NativeStatus.fromMap(const {});
    expect(parsed.vendorName, 'Android');
    expect(parsed.notificationsEnabled, isFalse);
    expect(parsed.exactAlarmAllowed, isTrue);
  });

  test('各操作方法名与参数正确透传', () async {
    expect(await NativeBridge.requestNotificationPermission(), isTrue);
    expect(await NativeBridge.openAutoStartSettings(), isFalse);
    expect(await NativeBridge.requestPinWidget(), isTrue);

    await NativeBridge.openNotificationSettings();
    await NativeBridge.openBatteryOptimizationSettings();
    await NativeBridge.requestIgnoreBatteryOptimizations();
    await NativeBridge.openExactAlarmSettings();
    await NativeBridge.openFullScreenIntentSettings();
    await NativeBridge.openAppDetailsSettings();
    await NativeBridge.openDontKillMyApp('huawei');
    await NativeBridge.syncAlarms('[{"id":"a1","hour":7,"minute":30}]');
    await NativeBridge.setWeather('{"cityName":"北京","temp":12.5}');
    await NativeBridge.setBackgroundService(false);
    await NativeBridge.setBackgroundService(true);
    await NativeBridge.refreshWeather();

    Map<String, dynamic>? argsOf(String m) {
      final c = calls.lastWhere((e) => e.method == m);
      return c.arguments == null ? null : Map<String, dynamic>.from(c.arguments as Map);
    }

    final methods = calls.map((c) => c.method).toList();
    expect(methods, [
      'requestNotificationPermission',
      'openAutoStartSettings',
      'requestPinWidget',
      'openNotificationSettings',
      'openBatteryOptimizationSettings',
      'requestIgnoreBatteryOptimizations',
      'openExactAlarmSettings',
      'openFullScreenIntentSettings',
      'openAppDetailsSettings',
      'openDontKillMyApp',
      'syncAlarms',
      'setWeather',
      'setBackgroundService',
      'setBackgroundService',
      'refreshWeather',
    ]);
    expect(argsOf('openDontKillMyApp')!['vendor'], 'huawei');
    expect(argsOf('syncAlarms')!['alarms'], '[{"id":"a1","hour":7,"minute":30}]');
    expect(argsOf('setWeather')!['weather'], '{"cityName":"北京","temp":12.5}');
    expect(calls.where((c) => c.method == 'setBackgroundService').map((c) => (c.arguments as Map)['enabled']).toList(), [false, true]);
    expect(argsOf('refreshWeather'), isNull);
  });

  test('consumeAlarmChanges 解析变更列表', () async {
    final ops = await NativeBridge.consumeAlarmChanges();
    expect(ops, hasLength(2));
    expect(ops[0]['id'], 'a1');
    expect(ops[0]['op'], 'snooze');
    expect(ops[0]['until'], 1790000000000);
    expect(ops[1]['id'], 'a2');
    expect(ops[1]['op'], 'stop');
  });

  test('consumeAlarmChanges 遇到损坏数据返回空列表', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async => 'not-json');
    expect(await NativeBridge.consumeAlarmChanges(), isEmpty);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async => '{"id":"x"}');
    expect(await NativeBridge.consumeAlarmChanges(), isEmpty);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async => null);
    expect(await NativeBridge.consumeAlarmChanges(), isEmpty);
  });

  test('原生端抛出 PlatformException 或未实现时不会向外抛出异常', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      throw PlatformException(code: 'native_error', message: 'boom');
    });
    expect(await NativeBridge.getStatus(), isNull);
    expect(await NativeBridge.requestNotificationPermission(), isFalse);
    expect(await NativeBridge.requestPinWidget(), isFalse);
    expect(await NativeBridge.openAutoStartSettings(), isFalse);
    expect(await NativeBridge.consumeAlarmChanges(), isEmpty);
    await NativeBridge.syncAlarms('[]');
    await NativeBridge.setWeather('{}');
    await NativeBridge.setBackgroundService(true);

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async => null);
    expect(await NativeBridge.getStatus(), isNull);
    expect(await NativeBridge.requestNotificationPermission(), isFalse);
  });
}