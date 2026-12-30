import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartweathertime/models/alarm.dart';
import 'package:smartweathertime/models/app_settings.dart';
import 'package:smartweathertime/models/calendar_event.dart';
import 'package:smartweathertime/models/city.dart';
import 'package:smartweathertime/models/weather.dart';
import 'package:smartweathertime/models/world_clock_city.dart';
import 'package:smartweathertime/services/storage.dart';
import 'package:smartweathertime/state/app_state.dart';

import 'helpers.dart';

const shanghai = City(id: 1796236, name: '上海', admin1: '上海市', country: '中国', latitude: 31.22222, longitude: 121.45806, timezone: 'Asia/Shanghai');
const guangzhou = City(id: 1809858, name: '广州', admin1: '广东', country: '中国', latitude: 23.11667, longitude: 113.25, timezone: 'Asia/Shanghai');
const linfen = City(name: '临汾', admin1: '山西', country: '中国', latitude: 36.088, longitude: 111.519, timezone: 'Asia/Shanghai', isCurrentLocation: true);
const taiyuan = City(name: '太原', admin1: '山西', country: '中国', latitude: 37.869, longitude: 112.56, timezone: 'Asia/Shanghai', isCurrentLocation: true);

Future<void> flush() async {
  for (var i = 0; i < 6; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

Future<AppState> makeState({FakeWeatherService? weather, FakeGeoService? geo, Storage? storage}) async {
  final s = storage ?? await Storage.create();
  return AppState(storage: s, weatherService: weather ?? FakeWeatherService(), geoService: geo ?? FakeGeoService(), enableAutoRefresh: false);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('init', () {
    test('首次启动：默认北京、预置三座世界时钟并拉取天气', () async {
      final weather = FakeWeatherService(results: [buildSampleWeather(temp: -5, usAqi: 238)]);
      final state = await makeState(weather: weather);
      await state.init();
      await flush();

      expect(state.initialized, isTrue);
      expect(state.cities.map((c) => c.name).toList(), ['北京']);
      expect(state.selectedCityIndex, 0);
      expect(state.selectedCity?.key, kDefaultCity.key);
      expect(weather.calls, 1);
      expect(state.selectedWeather?.current.temp, -5);
      expect(state.selectedWeather?.air?.usAqi, 238);
      expect(state.errorFor(kDefaultCity), isNull);
      expect(state.isLoading(kDefaultCity), isFalse);

      // 预置世界时钟
      expect(state.worldClocks.map((c) => c.id).toSet(), {'london', 'nyc', 'tokyo'});

      // 持久化
      final storage = await Storage.create();
      expect(storage.initialized, isTrue);
      expect((storage.readJson(Storage.kCities) as List).length, 1);
      expect(storage.readJson(Storage.kSelectedCity), 0);
      final cache = storage.readJson(Storage.kWeatherCache) as Map;
      expect(cache.containsKey(kDefaultCity.key), isTrue);
      expect((cache[kDefaultCity.key] as Map)['weather'], isA<Map>());
    });

    test('IP 定位成功时用“我的位置”作为初始城市', () async {
      final geo = FakeGeoService(location: linfen);
      final state = await makeState(geo: geo);
      await state.init();
      await flush();
      expect(state.cities.length, 1);
      expect(state.selectedCity?.name, '临汾');
      expect(state.selectedCity?.isCurrentLocation, isTrue);
      expect(state.selectedWeather, isNotNull);
    });

    test('IP 定位抛异常时回退到默认城市', () async {
      final geo = FakeGeoService();
      // 让 ipLocation 抛错：用一个恶意子类模拟异常。
      final throwing = _ThrowingGeoService();
      final state = await makeState(geo: throwing);
      await state.init();
      await flush();
      expect(geo.location, isNull);
      expect(state.selectedCity?.name, '北京');
    });

    test('从本地存储恢复设置、城市、选中项、日程、闹钟与世界时钟', () async {
      final settings = const AppSettings(tempUnit: TempUnit.fahrenheit, windUnit: WindUnit.mph, themeMode: AppThemeMode.dark, hiddenSections: {WeatherSection.air});
      final events = [
        const CalendarEvent(id: 'e1', title: '周会', date: '2026-12-20', minutes: 1350),
        const CalendarEvent(id: 'e2', title: '生日', date: '2026-12-20'),
      ];
      final alarms = [
        const Alarm(id: 'a1', hour: 7, minute: 30, repeatDays: {1, 2, 3, 4, 5}),
        const Alarm(id: 'a2', hour: 6, minute: 45, label: '起床'),
      ];
      final clocks = [
        const WorldClockCity(id: 'paris', name: '巴黎', timezone: 'Europe/Paris', country: '法国').toJson(),
      ];
      SharedPreferences.setMockInitialValues({
        Storage.kSettings: jsonEncode(settings.toJson()),
        Storage.kCities: jsonEncode([shanghai.toJson(), guangzhou.toJson()]),
        Storage.kSelectedCity: jsonEncode(1),
        Storage.kEvents: jsonEncode(events.map((e) => e.toJson()).toList()),
        Storage.kAlarms: jsonEncode(alarms.map((e) => e.toJson()).toList()),
        Storage.kWorldClocks: jsonEncode(clocks),
      });
      final state = await makeState();
      await state.init();
      await flush();

      expect(state.settings.tempUnit, TempUnit.fahrenheit);
      expect(state.settings.windUnit, WindUnit.mph);
      expect(state.settings.themeMode, AppThemeMode.dark);
      expect(state.settings.isSectionVisible(WeatherSection.air), isFalse);
      expect(state.cities.map((c) => c.name).toList(), ['上海', '广州']);
      expect(state.selectedCityIndex, 1);
      expect(state.selectedCity?.name, '广州');
      // 恢复的日程/闹钟应有序
      expect(state.events.map((e) => e.id).toList(), ['e2', 'e1']);
      expect(state.alarms.map((a) => a.id).toList(), ['a2', 'a1']);
      expect(state.worldClocks.map((c) => c.id).toList(), ['paris']);
      expect(state.selectedWeather, isNotNull);
    });

    test('损坏的天气缓存条目被忽略，损坏的选中索引回退为 0', () async {
      SharedPreferences.setMockInitialValues({
        Storage.kCities: jsonEncode([shanghai.toJson()]),
        Storage.kSelectedCity: jsonEncode(5),
        Storage.kWeatherCache: jsonEncode({
          'bad': {'weather': {'not': 'a weather object'}},
          shanghai.key: {'weather': {'also': 'bad'}},
        }),
      });
      final state = await makeState();
      await state.init();
      await flush();
      expect(state.selectedCityIndex, 0);
      expect(state.initialized, isTrue);
      // 损坏缓存被跳过，随后由网络刷新填充
      expect(state.selectedWeather?.current.temp, isNotNull);
    });

    test('本地日程 / 闹钟 / 世界时钟中的损坏条目被跳过，其余正常加载', () async {
      SharedPreferences.setMockInitialValues({
        Storage.kCities: jsonEncode([shanghai.toJson()]),
        Storage.kEvents: jsonEncode([
          {'id': 'bad-date', 'title': '坏日期', 'date': '2026-13-40'},
          {'id': 'no-date', 'title': '无日期'},
          const CalendarEvent(id: 'ok', title: '正常日程', date: '2026-12-20', minutes: 600).toJson(),
          'not-a-map',
        ]),
        Storage.kAlarms: jsonEncode([
          {'id': 'broken'},
          const Alarm(id: 'ok', hour: 7, minute: 30).toJson(),
        ]),
        Storage.kWorldClocks: jsonEncode([
          {'bad': true},
          const WorldClockCity(id: 'paris', name: '巴黎', timezone: 'Europe/Paris', country: '法国').toJson(),
        ]),
      });
      final state = await makeState();
      await state.init();
      await flush();
      expect(state.initialized, isTrue);
      expect(state.events.map((e) => e.id).toList(), ['ok']);
      expect(state.events.single.minutes, 600);
      expect(state.alarms.map((a) => a.id).toList(), ['ok']);
      expect(state.worldClocks.map((c) => c.id).toList(), ['paris']);
    });

    test('有过期缓存且刷新失败时：仍展示缓存并记录错误', () async {
      final cached = buildSampleWeather(temp: -3);
      final stale = WeatherDataForCache(cached, fetchedAt: DateTime.now().subtract(const Duration(minutes: 30)));
      SharedPreferences.setMockInitialValues({
        Storage.kCities: jsonEncode([kDefaultCity.toJson()]),
        Storage.kSelectedCity: jsonEncode(0),
        Storage.kWeatherCache: jsonEncode({
          kDefaultCity.key: {'weather': stale.toJson(), 'fetchedAt': stale.fetchedAt.toIso8601String()},
        }),
      });
      final weather = FakeWeatherService()..failWith('网络连接失败，请检查网络后重试');
      final state = await makeState(weather: weather);
      await state.init();
      await flush();
      expect(state.selectedWeather, isNotNull);
      expect(state.selectedWeather!.current.temp, -3);
      expect(state.errorFor(kDefaultCity), '网络连接失败，请检查网络后重试');
      expect(state.isLoading(kDefaultCity), isFalse);
      expect(state.needsRefresh(state.cities[0]), isTrue);
      expect(state.needsRefresh(state.cities[0], force: true), isTrue);
    });
  });

  group('城市管理', () {
    test('addCity 添加并选中，重复添加只切换选中', () async {
      final weather = FakeWeatherService();
      final state = await makeState(weather: weather);
      await state.init();
      await flush();
      final callsAfterInit = weather.calls;

      await state.addCity(shanghai);
      expect(state.cities.map((c) => c.name).toList(), ['北京', '上海']);
      expect(state.selectedCityIndex, 1);
      await flush();
      expect(weather.calls, callsAfterInit + 1);
      expect(state.weatherFor(shanghai), isNotNull);

      // 重复添加：不新增，仅选中
      await state.addCity(shanghai);
      expect(state.cities.length, 2);
      expect(state.selectedCityIndex, 1);

      // 添加已存在城市并取消选中：不改变选中项
      await state.addCity(kDefaultCity, select: false);
      expect(state.cities.length, 2);
      expect(state.selectedCityIndex, 1);

      // 新城市后台刷新失败不影响添加
      weather.failWith('boom');
      await state.addCity(guangzhou);
      await flush();
      expect(state.cities.length, 3);
      expect(state.selectedCityIndex, 2);
      expect(state.errorFor(guangzhou), 'boom');

      // 持久化
      final storage = await Storage.create();
      expect((storage.readJson(Storage.kCities) as List).map((e) => e['name']).toList(), ['北京', '上海', '广州']);
      expect(storage.readJson(Storage.kSelectedCity), 2);
    });

    test('selectCity 越界忽略，合法索引持久化并触发刷新', () async {
      final weather = FakeWeatherService();
      final state = await makeState(weather: weather);
      await state.init();
      await flush();
      await state.addCity(shanghai);
      await flush();
      final before = weather.calls;
      await state.selectCity(-1);
      await state.selectCity(99);
      expect(state.selectedCityIndex, 1);
      expect(weather.calls, before);

      await state.selectCity(0);
      await flush();
      expect(state.selectedCity?.name, '北京');
      final storage = await Storage.create();
      expect(storage.readJson(Storage.kSelectedCity), 0);
      expect(weather.calls, before, reason: '两座城市天气都还新鲜，切换时不重复请求');
    });

    test('removeCityAt 调整选中索引；删空时回退为北京', () async {
      final state = await makeState();
      await state.init();
      await flush();
      await state.addCity(shanghai);
      await state.addCity(guangzhou);
      await flush();
      expect(state.selectedCity?.name, '广州');

      // 删除选中项（最后一个）→ 选中新的最后一项
      await state.removeCityAt(2);
      await flush();
      expect(state.cities.map((c) => c.name).toList(), ['北京', '上海']);
      expect(state.selectedCityIndex, 1);
      expect(state.selectedCity?.name, '上海');

      // 删除选中项之前的一项 → 选中索引减一，仍指向同一城市
      await state.removeCityAt(0);
      await flush();
      expect(state.cities.map((c) => c.name).toList(), ['上海']);
      expect(state.selectedCityIndex, 0);
      expect(state.selectedCity?.name, '上海');

      // 删除最后一座城市 → 回退北京
      await state.removeCityAt(0);
      await flush();
      expect(state.cities.map((c) => c.name).toList(), ['北京']);
      expect(state.selectedCity?.name, '北京');

      // 越界删除不生效
      await state.removeCityAt(5);
      await state.removeCityAt(-1);
      expect(state.cities.length, 1);
    });

    test('reorderCities 移动城市并保持选中同一座城市', () async {
      final state = await makeState();
      await state.init();
      await flush();
      await state.addCity(shanghai);
      await state.addCity(guangzhou);
      await flush();
      expect(state.selectedCity?.name, '广州');

      await state.reorderCities(2, 0);
      expect(state.cities.map((c) => c.name).toList(), ['广州', '北京', '上海']);
      expect(state.selectedCityIndex, 0);
      expect(state.selectedCity?.name, '广州');

      // 向下移动选中项
      await state.reorderCities(0, 2);
      expect(state.cities.map((c) => c.name).toList(), ['北京', '上海', '广州']);
      expect(state.selectedCityIndex, 2);
      expect(state.selectedCity?.name, '广州');

      // 移动到同一位置或越界输入不改变列表
      await state.reorderCities(1, 1);
      await state.reorderCities(9, 0);
      await state.reorderCities(-1, 2);
      expect(state.cities.map((c) => c.name).toList(), ['北京', '上海', '广州']);
      expect(state.selectedCityIndex, 2);

      final storage = await Storage.create();
      expect((storage.readJson(Storage.kCities) as List).map((e) => e['name']).toList(), ['北京', '上海', '广州']);
      expect(storage.readJson(Storage.kSelectedCity), 2);
    });

    test('addCurrentLocation：新增、坐标变化时原地替换、失败返回 null', () async {
      final geo = FakeGeoService(location: null);
      final state = await makeState(geo: geo);
      await state.init();
      await flush();
      expect(state.cities.length, 1);

      // 定位失败
      expect(await state.addCurrentLocation(), isNull);
      expect(state.cities.length, 1);

      // 首次成功：追加入口并选中
      geo.location = linfen;
      final first = await state.addCurrentLocation();
      await flush();
      expect(first?.name, '临汾');
      expect(state.cities.map((c) => c.name).toList(), ['北京', '临汾']);
      expect(state.selectedCity?.isCurrentLocation, isTrue);
      expect(state.selectedCityIndex, 1);

      // 位置变化：替换旧的“我的位置”，不新增条目
      geo.location = taiyuan;
      final second = await state.addCurrentLocation();
      await flush();
      expect(second?.name, '太原');
      expect(state.cities.map((c) => c.name).toList(), ['北京', '太原']);
      expect(state.cities.where((c) => c.isCurrentLocation).length, 1);
      expect(state.selectedCity?.name, '太原');
      expect(state.selectedCityIndex, 1);

      // 未选中“我的位置”时位置变化：同样原地替换，但选中项不变
      await state.selectCity(0);
      await flush();
      geo.location = const City(name: '长治', admin1: '山西', country: '中国', latitude: 36.2, longitude: 113.1, timezone: 'Asia/Shanghai', isCurrentLocation: true);
      await state.addCurrentLocation();
      await flush();
      expect(state.cities.map((c) => c.name).toList(), ['北京', '长治']);
      expect(state.selectedCityIndex, 0);
      expect(state.selectedCity?.name, '北京');
    });
  });

  group('天气刷新', () {
    test('refreshCity 失败记录错误，再次成功后清除错误并更新缓存', () async {
      final weather = FakeWeatherService(results: [buildSampleWeather(temp: 10), buildSampleWeather(temp: 18)]);
      final state = await makeState(weather: weather);
      await state.init();
      await flush();
      final city = state.cities[0];
      expect(state.selectedWeather?.current.temp, 10);

      weather.failWith('请求超时，请检查网络后重试');
      await state.refreshCity(city, force: true);
      expect(state.errorFor(city), '请求超时，请检查网络后重试');
      expect(state.isLoading(city), isFalse);
      expect(state.selectedWeather?.current.temp, 10, reason: '失败时保留上一次数据');

      weather.failWith(null);
      await state.refreshCity(city, force: true);
      expect(state.errorFor(city), isNull);
      expect(state.selectedWeather?.current.temp, 18);
      expect(state.needsRefresh(city), isFalse);

      // 数据新鲜时非强制刷新不会发起请求
      final callsBefore = weather.calls;
      await state.refreshCity(city);
      expect(weather.calls, callsBefore);
    });

    test('init 时网络失败：无缓存则天气为空并带错误信息', () async {
      final weather = FakeWeatherService()..failWith('天气服务暂时不可用（503）');
      final state = await makeState(weather: weather);
      await state.init();
      await flush();
      expect(state.selectedWeather, isNull);
      expect(state.errorFor(kDefaultCity), '天气服务暂时不可用（503）');
      expect(state.isLoading(kDefaultCity), isFalse);
    });
  });

  group('设置', () {
    test('updateSettings 与 toggleSection 持久化', () async {
      final state = await makeState();
      await state.init();
      await flush();

      await state.updateSettings(state.settings.copyWith(tempUnit: TempUnit.fahrenheit, themeMode: AppThemeMode.dark));
      expect(state.settings.tempUnit, TempUnit.fahrenheit);
      await state.toggleSection(WeatherSection.daily);
      expect(state.settings.isSectionVisible(WeatherSection.daily), isFalse);
      expect(state.settings.isSectionVisible(WeatherSection.hourly), isTrue);
      await state.toggleSection(WeatherSection.air);
      expect(state.settings.hiddenSections, {WeatherSection.daily, WeatherSection.air});
      await state.toggleSection(WeatherSection.daily);
      expect(state.settings.isSectionVisible(WeatherSection.daily), isTrue);
      expect(state.settings.hiddenSections, {WeatherSection.air});

      // 重新创建一份状态，验证从存储恢复
      final restored = await makeState();
      await restored.init();
      await flush();
      expect(restored.settings.tempUnit, TempUnit.fahrenheit);
      expect(restored.settings.themeMode, AppThemeMode.dark);
      expect(restored.settings.isSectionVisible(WeatherSection.air), isFalse);
      expect(restored.settings.isSectionVisible(WeatherSection.daily), isTrue);
    });
  });

  group('日程', () {
    CalendarEvent ev(String id, String title, String date, int? minutes) => CalendarEvent(id: id, title: title, date: date, minutes: minutes);

    test('添加、排序、按日筛选、更新与删除', () async {
      final state = await makeState();
      await state.init();
      await flush();

      await state.addEvent(ev('c', '晨跑', '2026-12-21', 540));
      await state.addEvent(ev('a', '项目周会', '2026-12-20', 1350));
      await state.addEvent(ev('b', '妈妈生日', '2026-12-20', null));
      // 全局按 日期 → 时间（全天在前）排序
      expect(state.events.map((e) => e.id).toList(), ['b', 'a', 'c']);

      expect(state.eventsOn(DateTime(2026, 12, 20, 23, 50)).map((e) => e.id).toList(), ['b', 'a']);
      expect(state.eventsOn(DateTime(2026, 12, 21)).map((e) => e.id).toList(), ['c']);
      expect(state.eventsOn(DateTime(2026, 12, 22)), isEmpty);

      // 未来 N 天（从当天 0 点起）
      expect(state.upcomingEvents(DateTime(2026, 12, 20, 18), days: 1).map((e) => e.id).toList(), ['b', 'a']);
      expect(state.upcomingEvents(DateTime(2026, 12, 20, 18), days: 2).map((e) => e.id).toList(), ['b', 'a', 'c']);
      expect(state.upcomingEvents(DateTime(2026, 12, 21), days: 1).map((e) => e.id).toList(), ['c']);

      // 更新：改时间后重新排序
      await state.updateEvent(state.events.firstWhere((e) => e.id == 'a').copyWith(title: '项目周会（改）', minutes: 500));
      expect(state.events.firstWhere((e) => e.id == 'a').title, '项目周会（改）');
      expect(state.eventsOn(DateTime(2026, 12, 20)).map((e) => e.id).toList(), ['b', 'a']);
      // 更新不存在的 id 不生效
      await state.updateEvent(ev('zzz', '不存在', '2026-12-20', 60));
      expect(state.events.length, 3);

      // 删除并持久化
      await state.deleteEvent('b');
      expect(state.events.map((e) => e.id).toList(), ['a', 'c']);
      final storage = await Storage.create();
      final saved = storage.readJson(Storage.kEvents) as List;
      expect(saved.map((e) => e['id']).toList(), ['a', 'c']);
      expect(saved.first['title'], '项目周会（改）');
      expect(saved.first['minutes'], 500);

      // 重新加载后顺序和数据一致
      final reloaded = await makeState();
      await reloaded.init();
      await flush();
      expect(reloaded.events.map((e) => e.id).toList(), ['a', 'c']);
    });
  });

  group('闹钟', () {
    test('保存、按时间排序、更新与删除', () async {
      final state = await makeState();
      await state.init();
      await flush();

      await state.saveAlarm(const Alarm(id: 'a1', hour: 7, minute: 30, label: '起床', repeatDays: {1, 2, 3, 4, 5}));
      await state.saveAlarm(const Alarm(id: 'a2', hour: 6, minute: 45));
      await state.saveAlarm(const Alarm(id: 'a3', hour: 13, minute: 0, label: '午休'));
      expect(state.alarms.map((a) => a.id).toList(), ['a2', 'a1', 'a3']);

      // 同 id 更新（改到 08:10 后仍在 a3 之前）
      await state.saveAlarm(state.alarms.firstWhere((a) => a.id == 'a1').copyWith(hour: 8, minute: 10, enabled: false));
      expect(state.alarms.map((a) => a.id).toList(), ['a2', 'a1', 'a3']);
      expect(state.alarms[1].enabled, isFalse);
      expect(state.alarms[1].hour, 8);

      await state.deleteAlarm('a2');
      expect(state.alarms.map((a) => a.id).toList(), ['a1', 'a3']);

      final storage = await Storage.create();
      final saved = storage.readJson(Storage.kAlarms) as List;
      expect(saved.map((a) => a['id']).toList(), ['a1', 'a3']);
      expect(saved.first['repeatDays'], [1, 2, 3, 4, 5]);
      expect(saved.first['enabled'], isFalse);
    });
  });

  group('世界时钟', () {
    const paris = WorldClockCity(id: 'paris', name: '巴黎', timezone: 'Europe/Paris', country: '法国');

    test('添加去重、删除并持久化', () async {
      final state = await makeState();
      await state.init();
      await flush();
      expect(state.worldClocks.length, 3);
      expect(state.hasWorldClock(paris), isFalse);

      await state.addWorldClock(paris);
      expect(state.worldClocks.length, 4);
      expect(state.hasWorldClock(paris), isTrue);

      await state.addWorldClock(paris);
      expect(state.worldClocks.length, 4, reason: '重复添加应被忽略');

      await state.removeWorldClock('london');
      expect(state.worldClocks.length, 3);
      expect(state.worldClocks.any((c) => c.id == 'london'), isFalse);

      // 删除后再次添加可以恢复
      await state.addWorldClock(kWorldCities.firstWhere((c) => c.id == 'london'));
      expect(state.worldClocks.length, 4);

      final storage = await Storage.create();
      final saved = storage.readJson(Storage.kWorldClocks) as List;
      expect(saved.map((c) => c['id']).toList(), ['tokyo', 'nyc', 'paris', 'london']);
      expect(saved.last['name'], '伦敦');

      final reloaded = await makeState();
      await reloaded.init();
      await flush();
      expect(reloaded.worldClocks.map((c) => c.id).toList(), ['tokyo', 'nyc', 'paris', 'london']);
    });
  });
}

/// 把天气数据的 fetchedAt 替换为指定时间，用于构造过期缓存。
class WeatherDataForCache {
  WeatherDataForCache(this.source, {required this.fetchedAt});

  final WeatherData source;
  final DateTime fetchedAt;

  Map<String, dynamic> toJson() {
    final json = Map<String, dynamic>.from(source.toJson());
    json['fetchedAt'] = fetchedAt.toIso8601String();
    return json;
  }
}

class _ThrowingGeoService extends FakeGeoService {
  @override
  Future<City?> ipLocation() async => throw Exception('geo unavailable');
}