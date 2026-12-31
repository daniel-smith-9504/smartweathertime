import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smartweathertime/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartweathertime/core/app_version.dart';
import 'package:smartweathertime/services/native_bridge.dart';
import 'package:smartweathertime/services/storage.dart';
import 'package:smartweathertime/services/update_service.dart';
import 'package:smartweathertime/state/app_state.dart';

import 'helpers.dart';

const _manifest = {
  'versionName': '1.9.9',
  'versionCode': 99,
  'apkUrl': 'https://github.com/daniel-smith-9504/smartweathertime/releases/download/v1.9.9/qingshi-v1.9.9.apk',
  'notes': '测试版本',
};

class _FakeUpdateService extends UpdateService {
  _FakeUpdateService(this.info);
  final AppUpdateInfo? info;
  int calls = 0;
  @override
  Future<AppUpdateInfo?> checkForUpdate() async {
    calls++;
    return info;
  }
}

class _FailingUpdateService extends UpdateService {
  @override
  Future<AppUpdateInfo?> checkForUpdate() async {
    throw const UpdateCheckException();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('pubspec.yaml 中的版本与 app_version.dart 保持一致', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec.contains('version: $kAppVersionName+$kAppVersionCode'), isTrue,
        reason: '请同步 pubspec.yaml 与 lib/core/app_version.dart');
  });

  test('仓库根 version.json 是合法 JSON 且与当前版本一致', () {
    final raw = File('version.json').readAsStringSync();
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    expect(decoded['versionName'], kAppVersionName);
    expect(decoded['versionCode'], kAppVersionCode);
    expect(UpdateService.parseManifest(raw, currentVersionCode: kAppVersionCode - 1), isNotNull);
  });

  test('version.json 解析：校验版本号与 HTTPS GitHub Releases 地址', () {
    final info = UpdateService.parseManifest(jsonEncode(_manifest), currentVersionCode: kAppVersionCode);
    expect(info, isNotNull);
    expect(info!.versionName, '1.9.9');
    expect(info.versionCode, 99);
    expect(info.fileName, 'qingshi-v1.9.9.apk');
    expect(info.mirrorUrl,
        'https://gh-proxy.com/https://github.com/daniel-smith-9504/smartweathertime/releases/download/v1.9.9/qingshi-v1.9.9.apk');

    // 不高于当前版本不算更新
    expect(UpdateService.parseManifest(jsonEncode(_manifest), currentVersionCode: 99), isNull);
    // 非 GitHub Releases / 非 HTTPS 地址拒绝
    expect(
      UpdateService.parseManifest(
        jsonEncode({..._manifest, 'apkUrl': 'http://github.com/daniel-smith-9504/smartweathertime/releases/download/v1.9.9/a.apk'}),
        currentVersionCode: kAppVersionCode,
      ),
      isNull,
    );
    expect(
      UpdateService.parseManifest(
        jsonEncode({..._manifest, 'apkUrl': 'https://evil.example.com/releases/download/v1.9.9/a.apk'}),
        currentVersionCode: kAppVersionCode,
      ),
      isNull,
    );
    expect(UpdateService.parseManifest('not json', currentVersionCode: kAppVersionCode), isNull);
  });

  test('检查更新优先走 GH-Proxy 镜像，失败时回退 GitHub 原始地址', () async {
    final requested = <String>[];
    final svc = UpdateService(
      currentVersionCode: kAppVersionCode,
      client: MockClient((req) async {
        requested.add(req.url.toString());
        if (req.url.host == 'gh-proxy.com') return http.Response('', 502);
        return http.Response.bytes(utf8.encode(jsonEncode(_manifest)), 200);
      }),
    );
    final info = await svc.checkForUpdate();
    expect(info?.versionName, '1.9.9');
    expect(requested, hasLength(2));
    expect(requested[0], startsWith('https://gh-proxy.com/https://raw.githubusercontent.com/'));
    expect(requested[1], startsWith('https://raw.githubusercontent.com/'));

    // 镜像可用时只请求镜像，不再请求直连
    final ok = <String>[];
    final svc2 = UpdateService(
      currentVersionCode: kAppVersionCode,
      client: MockClient((req) async {
        ok.add(req.url.toString());
        return http.Response.bytes(utf8.encode(jsonEncode(_manifest)), 200);
      }),
    );
    expect((await svc2.checkForUpdate())?.versionName, '1.9.9');
    expect(ok, hasLength(1));
    expect(ok.single, startsWith('https://gh-proxy.com/'));
  });

  test('所有清单地址都失败时抛出异常，不会把网络失败当成已是最新', () async {
    final svc = UpdateService(
      currentVersionCode: kAppVersionCode,
      client: MockClient((req) async => http.Response('', 502)),
    );
    await expectLater(svc.checkForUpdate(), throwsA(isA<UpdateCheckException>()));
  });

  test('代理返回 200 错误页或残缺清单时继续回退原始地址', () async {
    final requested = <String>[];
    final svc = UpdateService(
      currentVersionCode: kAppVersionCode,
      client: MockClient((req) async {
        requested.add(req.url.toString());
        if (req.url.host == 'gh-proxy.com') {
          return http.Response.bytes(utf8.encode('<html>upstream error</html>'), 200);
        }
        return http.Response.bytes(utf8.encode(jsonEncode(_manifest)), 200);
      }),
    );
    final info = await svc.checkForUpdate();
    expect(info?.versionName, '1.9.9');
    expect(requested, hasLength(2));

    // 原始地址也返回残缺清单：应视为失败而不是已是最新
    final broken = UpdateService(
      currentVersionCode: kAppVersionCode,
      client: MockClient((req) async => http.Response.bytes(utf8.encode(jsonEncode({..._manifest, 'apkUrl': ''})), 200)),
    );
    await expectLater(broken.checkForUpdate(), throwsA(isA<UpdateCheckException>()));
  });

  test('AppState：手动检查更新遇到网络失败时提示失败，不显示已是最新版本', () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState(
      storage: await Storage.create(),
      weatherService: FakeWeatherService(),
      geoService: FakeGeoService(),
      updateService: _FailingUpdateService(),
      enableAutoRefresh: false,
    );
    addTearDown(state.dispose);
    await state.init();
    await state.checkForUpdate();
    expect(state.availableUpdate, isNull);
    expect(state.updateState, 'idle');
    expect(state.updateMessage, '检查更新失败，请检查网络后重试');
    expect(state.updateMessage, isNot('已是最新版本'));
  });

  test('AppState：进入检查只提示更新，用户点击更新后才请求镜像下载并安装', () async {
    SharedPreferences.setMockInitialValues({});
    NativeBridge.debugOverrideSupported = true;
    addTearDown(() => NativeBridge.debugOverrideSupported = null);
    const channel = MethodChannel('com.smartweathertime/native');
    final calls = <MethodCall>[];
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      switch (call.method) {
        case 'getUpdateDownloadStatus':
          return <String, dynamic>{'status': 'idle', 'progress': 0};
        case 'startUpdateDownload':
          return <String, dynamic>{'status': 'downloading', 'progress': 40, 'versionName': '1.9.9'};
        case 'installUpdate':
          return <String, dynamic>{'status': 'installing'};
        case 'consumeAlarmChanges':
          return '[]';
        case 'getStatus':
          return <String, dynamic>{'sdkInt': 35};
        default:
          return true;
      }
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final info = UpdateService.parseManifest(jsonEncode(_manifest), currentVersionCode: kAppVersionCode)!;
    final update = _FakeUpdateService(info);
    final state = AppState(
      storage: await Storage.create(),
      weatherService: FakeWeatherService(),
      geoService: FakeGeoService(),
      updateService: update,
      enableAutoRefresh: false,
    );
    addTearDown(state.dispose);
    await state.init();

    // 手动检查（进入应用时的自动检查只调用同一方法）：只提示，不下载
    await state.checkForUpdate();
    expect(state.availableUpdate?.versionName, '1.9.9');
    expect(state.updateAvailable, isTrue);
    expect(state.updateDownloading, isFalse);
    expect(state.showUpdateBanner, isTrue);
    expect(calls.where((c) => c.method == 'startUpdateDownload'), isEmpty);

    // 用户点击「更新」后才开始用 GH-Proxy 地址后台下载
    await state.startUpdate();
    final start = calls.lastWhere((c) => c.method == 'startUpdateDownload');
    final args = Map<String, dynamic>.from(start.arguments as Map);
    expect(args['url'], startsWith('https://gh-proxy.com/https://github.com/daniel-smith-9504/smartweathertime/releases/download/'));
    expect(args['fallbackUrl'], startsWith('https://github.com/'));
    expect(args['fileName'], 'qingshi-v1.9.9.apk');
    expect(args['versionName'], '1.9.9');
    expect(state.updateDownloading, isTrue);
    expect(state.updateProgress, 40);

    // 下载完成后再点击安装
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == 'getUpdateDownloadStatus') {
        return <String, dynamic>{'status': 'downloaded', 'progress': 100, 'path': '/tmp/qingshi-v1.9.9.apk', 'versionName': '1.9.9'};
      }
      if (call.method == 'installUpdate') return <String, dynamic>{'status': 'installing'};
      return true;
    });
    await state.refreshUpdateStatus();
    expect(state.updateDownloaded, isTrue);
    expect(state.updatePath, '/tmp/qingshi-v1.9.9.apk');
    expect(await state.installUpdate(), 'installing');

    // 用户关闭提示后本次启动不再显示
    state.dismissUpdateBanner();
    expect(state.showUpdateBanner, isFalse);
  });


  testWidgets('顶部提示条：进入只提示新版本，点关闭后本次启动不再显示', (tester) async {
    SharedPreferences.setMockInitialValues({});
    NativeBridge.debugOverrideSupported = true;
    addTearDown(() => NativeBridge.debugOverrideSupported = null);
    const channel = MethodChannel('com.smartweathertime/native');
    final calls = <MethodCall>[];
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      switch (call.method) {
        case 'getUpdateDownloadStatus':
          return <String, dynamic>{'status': 'idle', 'progress': 0};
        case 'consumeAlarmChanges':
          return '[]';
        case 'getStatus':
          return <String, dynamic>{'sdkInt': 35};
        default:
          return true;
      }
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final info = UpdateService.parseManifest(jsonEncode(_manifest), currentVersionCode: kAppVersionCode)!;
    final state = AppState(
      storage: await Storage.create(),
      weatherService: FakeWeatherService(),
      geoService: FakeGeoService(),
      updateService: _FakeUpdateService(info),
      enableAutoRefresh: false,
    );
    await state.init();
    await tester.pumpWidget(SmartWeatherTimeApp(state: state));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('发现新版本 v1.9.9'), findsNothing);

    await state.checkForUpdate();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('发现新版本 v1.9.9'), findsOneWidget);
    expect(find.text('更新'), findsOneWidget);
    expect(calls.where((c) => c.method == 'startUpdateDownload'), isEmpty);

    await tester.tap(find.byTooltip('暂不更新'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('发现新版本 v1.9.9'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    state.dispose();
  });
}
