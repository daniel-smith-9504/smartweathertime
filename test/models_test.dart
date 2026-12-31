import 'package:flutter_test/flutter_test.dart';
import 'package:smartweathertime/models/alarm.dart';
import 'package:smartweathertime/models/app_settings.dart';
import 'package:smartweathertime/models/calendar_event.dart';
import 'package:smartweathertime/models/city.dart';
import 'package:smartweathertime/models/weather.dart';
import 'package:smartweathertime/models/world_clock_city.dart';

import 'helpers.dart';

void main() {
  group('天气现象映射', () {
    test('WMO 天气代码文案', () {
      expect(weatherCodeLabel(0), '晴');
      expect(weatherCodeLabel(3), '阴');
      expect(weatherCodeLabel(45), '雾');
      expect(weatherCodeLabel(51), '小毛毛雨');
      expect(weatherCodeLabel(63), '中雨');
      expect(weatherCodeLabel(75), '大雪');
      expect(weatherCodeLabel(95), '雷阵雨');
      expect(weatherCodeLabel(99), '强雷阵雨伴冰雹');
      expect(weatherCodeLabel(12345), '多云', reason: '未知代码回退为多云');
    });

    test('天气类型归一化', () {
      expect(weatherKindFor(0), WeatherKind.clear);
      expect(weatherKindFor(1), WeatherKind.partlyCloudy);
      expect(weatherKindFor(2), WeatherKind.partlyCloudy);
      expect(weatherKindFor(3), WeatherKind.overcast);
      expect(weatherKindFor(45), WeatherKind.fog);
      expect(weatherKindFor(48), WeatherKind.fog);
      expect(weatherKindFor(51), WeatherKind.drizzle);
      expect(weatherKindFor(55), WeatherKind.drizzle);
      expect(weatherKindFor(56), WeatherKind.sleet);
      expect(weatherKindFor(66), WeatherKind.sleet);
      expect(weatherKindFor(61), WeatherKind.rain);
      expect(weatherKindFor(80), WeatherKind.rain);
      expect(weatherKindFor(65), WeatherKind.heavyRain);
      expect(weatherKindFor(82), WeatherKind.heavyRain);
      expect(weatherKindFor(73), WeatherKind.snow);
      expect(weatherKindFor(85), WeatherKind.snow);
      expect(weatherKindFor(95), WeatherKind.thunder);
      expect(weatherKindFor(96), WeatherKind.hail);
      expect(weatherKindFor(99), WeatherKind.hail);
      expect(weatherKindFor(777), WeatherKind.cloudy, reason: '未知代码回退为多云');
    });
  });

  group('WeatherData', () {
    test('JSON 往返序列化保持一致', () {
      final data = buildSampleWeather(minutelyPrecip: [0.0, 0.4, 0.2, 0.0]);
      final restored = WeatherData.fromJson(data.toJson());
      expect(restored.timezone, data.timezone);
      expect(restored.utcOffsetSeconds, data.utcOffsetSeconds);
      expect(restored.current.temp, data.current.temp);
      expect(restored.current.apparentTemp, data.current.apparentTemp);
      expect(restored.current.weatherCode, data.current.weatherCode);
      expect(restored.current.isDay, data.current.isDay);
      expect(restored.current.windDir, data.current.windDir);
      expect(restored.current.visibility, data.current.visibility);
      expect(restored.hourly.length, data.hourly.length);
      expect(restored.hourly.first.time, data.hourly.first.time);
      expect(restored.hourly.first.isDay, data.hourly.first.isDay);
      expect(restored.daily.length, 7);
      expect(restored.daily[2].precipSum, 3.2);
      expect(restored.daily.first.sunrise, data.daily.first.sunrise);
      expect(restored.minutely.length, 12);
      expect(restored.minutely[1].precip, 0.4);
      expect(restored.air?.usAqi, 62);
      expect(restored.air?.pm25, 28);
      // 序列化后再次序列化应完全一致
      expect(restored.toJson(), data.toJson());
    });

    test('空气质量缺失时 air 为空且 isEmpty 为真', () {
      final data = buildSampleWeather(usAqi: null);
      final restored = WeatherData.fromJson(data.toJson());
      expect(data.air, isNull);
      expect(restored.air, isNull);
      expect(const AirQuality().isEmpty, isTrue);
      expect(const AirQuality(pm25: 10).isEmpty, isFalse);
      expect(const AirQuality(usAqi: 80).isEmpty, isFalse);
    });

    test('cityNow 按 UTC 偏移换算城市当地时间', () {
      final data = buildSampleWeather(utcNow: DateTime.utc(2026, 12, 20, 13, 43));
      // cityNow 返回带 UTC 标记的“城市当地墙上时间”，读取 year/month/day/hour 即为当地时间。
      final local = data.cityNow(DateTime.utc(2026, 12, 20, 13, 43));
      expect(local, DateTime.utc(2026, 12, 20, 21, 43));
      expect([local.year, local.month, local.day, local.hour, local.minute], [2026, 12, 20, 21, 43]);
      // 跨日：UTC 16:30 → 次日 00:30
      final nextDay = data.cityNow(DateTime.utc(2026, 12, 20, 16, 30));
      expect(nextDay, DateTime.utc(2026, 12, 21, 0, 30));
      expect([nextDay.year, nextDay.month, nextDay.day, nextDay.hour, nextDay.minute], [2026, 12, 21, 0, 30]);
    });

    test('upcomingHours 从当前小时开始取 24 条', () {
      final data = buildSampleWeather();
      final now = data.cityNow();
      final hourStart = DateTime(now.year, now.month, now.day, now.hour);
      final hours = data.upcomingHours(24);
      expect(hours.length, 24);
      expect(hours.first.time, hourStart);
      expect(hours.last.time, hourStart.add(const Duration(hours: 23)));
      // 逐小时连续
      for (var i = 1; i < hours.length; i++) {
        expect(hours[i].time.difference(hours[i - 1].time), const Duration(hours: 1));
      }
    });

    test('upcomingMinutely 从当前 15 分钟区间开始，最多 4 个点', () {
      final data = buildSampleWeather();
      final now = data.cityNow();
      final quarter = DateTime(now.year, now.month, now.day, now.hour, (now.minute ~/ 15) * 15);
      final points = data.upcomingMinutely();
      expect(points.length, 4);
      expect(points.first.time, quarter);
      for (var i = 1; i < points.length; i++) {
        expect(points[i].time.difference(points[i - 1].time), const Duration(minutes: 15));
      }
    });

    test('today 返回城市当地今天的逐日数据', () {
      final data = buildSampleWeather();
      final now = data.cityNow();
      final today = data.today;
      expect(today, isNotNull);
      expect(today!.date, DateTime(now.year, now.month, now.day));
      expect(today.tempMax, closeTo(data.daily.first.tempMax!, 1e-9));
    });

    test('空数据时各派生方法不抛异常', () {
      final empty = WeatherData(
        fetchedAt: DateTime(2026, 12, 20),
        timezone: 'UTC',
        utcOffsetSeconds: 0,
        current: CurrentWeather(
          time: DateTime(2026, 12, 20, 12),
          temp: 0,
          apparentTemp: 0,
          humidity: 0,
          weatherCode: 0,
          isDay: true,
        ),
        hourly: const [],
        daily: const [],
        minutely: const [],
      );
      expect(empty.upcomingHours(), isEmpty);
      expect(empty.upcomingMinutely(), isEmpty);
      expect(empty.today, isNull);
      expect(empty.current.kind, WeatherKind.clear);
      expect(empty.current.label, '晴');
    });

    test('copyWith 仅替换空气质量', () {
      final data = buildSampleWeather(usAqi: 40);
      final next = data.copyWith(air: const AirQuality(usAqi: 188));
      expect(next.air?.usAqi, 188);
      expect(next.current.temp, data.current.temp);
      expect(data.copyWith().air?.usAqi, 40);
    });
  });

  group('City', () {
    const beijing = City(id: 1, name: '北京', admin1: '北京市', country: '中国', latitude: 39.9075, longitude: 116.39723, timezone: 'Asia/Shanghai');
    const london = City(id: 2, name: 'London', admin1: 'England', country: 'United Kingdom', latitude: 51.50853, longitude: -0.12574, timezone: 'Europe/London');

    test('缓存键按坐标保留三位小数', () {
      expect(beijing.key, '39.907,116.397');
      expect(london.key, '51.509,-0.126');
      // 与北京坐标相差不到 0.001° 的城市共享同一个缓存键
      const same = City(name: '北京', latitude: 39.9074, longitude: 116.39724);
      expect(same.key, beijing.key);
    });

    test('副标题拼接与去重', () {
      expect(beijing.subtitle, '北京市 · 中国');
      expect(london.subtitle, 'England · United Kingdom');
      const shanghai = City(name: '上海', admin1: '上海市', country: '中国', latitude: 31.22, longitude: 121.46);
      expect(shanghai.subtitle, '上海市 · 中国');
      // admin1 与城市名完全相同（如直辖市）时不重复展示
      const municipality = City(name: '北京市', admin1: '北京市', country: '中国', latitude: 39.9, longitude: 116.4);
      expect(municipality.subtitle, '中国');
      expect(const City(name: 'X', latitude: 1, longitude: 2).subtitle, '');
    });

    test('JSON 往返与 copyWith', () {
      final restored = City.fromJson(beijing.toJson());
      expect(restored.id, 1);
      expect(restored.name, '北京');
      expect(restored.admin1, '北京市');
      expect(restored.timezone, 'Asia/Shanghai');
      expect(restored.isCurrentLocation, isFalse);
      expect(restored, beijing);
      final mine = beijing.copyWith(isCurrentLocation: true, name: '我的位置');
      expect(mine.isCurrentLocation, isTrue);
      expect(mine.name, '我的位置');
      expect(mine.key, beijing.key);
      // 缺省字段容错
      final partial = City.fromJson({'name': '某地', 'latitude': 1, 'longitude': 2});
      expect(partial.id, 0);
      expect(partial.timezone, 'auto');
      expect(partial.isCurrentLocation, isFalse);
    });
  });

  group('AppSettings', () {
    test('默认值与可见性', () {
      const s = AppSettings();
      expect(s.tempUnit, TempUnit.celsius);
      expect(s.windUnit, WindUnit.kmh);
      expect(s.pressureUnit, PressureUnit.hpa);
      expect(s.timeFormat24, isTrue);
      expect(s.themeMode, AppThemeMode.system);
      expect(s.hiddenSections, isEmpty);
      expect(WeatherSection.all.length, 7);
      for (final id in WeatherSection.all) {
        expect(s.isSectionVisible(id), isTrue);
        expect(WeatherSection.titles.containsKey(id), isTrue);
        expect(WeatherSection.descriptions.containsKey(id), isTrue);
      }
    });

    test('copyWith 与 JSON 往返', () {
      const s = AppSettings(
        tempUnit: TempUnit.fahrenheit,
        windUnit: WindUnit.mph,
        pressureUnit: PressureUnit.mmhg,
        timeFormat24: false,
        themeMode: AppThemeMode.dark,
        hiddenSections: {WeatherSection.daily, WeatherSection.air},
      );
      final json = s.toJson();
      final r = AppSettings.fromJson(json);
      expect(r.tempUnit, TempUnit.fahrenheit);
      expect(r.windUnit, WindUnit.mph);
      expect(r.pressureUnit, PressureUnit.mmhg);
      expect(r.timeFormat24, isFalse);
      expect(r.themeMode, AppThemeMode.dark);
      expect(r.hiddenSections, {WeatherSection.daily, WeatherSection.air});
      expect(r.isSectionVisible(WeatherSection.daily), isFalse);
      expect(r.isSectionVisible(WeatherSection.hourly), isTrue);
      expect(r.copyWith(tempUnit: TempUnit.celsius).windUnit, WindUnit.mph);
      expect(s.copyWith(timeFormat24: true).timeFormat24, isTrue);
    });

    test('未知枚举值回退到默认值', () {
      final r = AppSettings.fromJson({
        'tempUnit': 'kelvin',
        'windUnit': 'knots',
        'pressureUnit': 'atm',
        'themeMode': 'neon',
      });
      expect(r.tempUnit, TempUnit.celsius);
      expect(r.windUnit, WindUnit.kmh);
      expect(r.pressureUnit, PressureUnit.hpa);
      expect(r.themeMode, AppThemeMode.system);
      expect(r.timeFormat24, isTrue);
      expect(r.hiddenSections, isEmpty);
    });
  });

  group('CalendarEvent', () {
    test('日期键与解析', () {
      expect(dateKey(DateTime(2026, 12, 20, 23, 59)), '2026-12-20');
      expect(dateKey(DateTime(2027, 1, 5)), '2027-01-05');
      expect(parseDateKey('2026-12-20'), DateTime(2026, 12, 20));
      expect(parseDateKey('2027-01-05'), DateTime(2027, 1, 5));
    });

    test('时间文案：定时与全天', () {
      const timed = CalendarEvent(id: 'a', title: '周会', date: '2026-12-20', minutes: 9 * 60 + 5);
      expect(timed.isAllDay, isFalse);
      expect(timed.timeLabel, '09:05');
      expect(timed.dateTime, DateTime(2026, 12, 20, 9, 5));
      const allDay = CalendarEvent(id: 'b', title: '生日', date: '2026-12-20');
      expect(allDay.isAllDay, isTrue);
      expect(allDay.timeLabel, '全天');
      expect(allDay.dateTime, DateTime(2026, 12, 20));
      expect(const CalendarEvent(id: 'c', title: '午夜', date: '2026-12-20', minutes: 0).timeLabel, '00:00');
      expect(const CalendarEvent(id: 'd', title: '深夜', date: '2026-12-20', minutes: 1439).timeLabel, '23:59');
    });

    test('JSON 往返与 copyWith', () {
      final created = DateTime(2026, 12, 20, 21, 30);
      final e = CalendarEvent(id: 'evt-1', title: '项目周会', date: '2026-12-20', minutes: 1350, note: '带上周报', colorIndex: 2, createdAt: created);
      final r = CalendarEvent.fromJson(e.toJson());
      expect(r.id, e.id);
      expect(r.title, '项目周会');
      expect(r.date, '2026-12-20');
      expect(r.minutes, 1350);
      expect(r.note, '带上周报');
      expect(r.colorIndex, 2);
      expect(r.createdAt, created);

      final cleared = e.copyWith(clearTime: true, title: '改成全天');
      expect(cleared.isAllDay, isTrue);
      expect(cleared.title, '改成全天');
      expect(cleared.minutes, isNull);
      expect(cleared.id, 'evt-1');
      expect(e.copyWith(minutes: 600).minutes, 600);
      expect(e.copyWith().minutes, 1350);

      // 全天事件的 null 字段可正常往返
      const allDay = CalendarEvent(id: 'evt-2', title: '妈妈生日', date: '2026-12-20');
      final ra = CalendarEvent.fromJson(allDay.toJson());
      expect(ra.isAllDay, isTrue);
      expect(ra.note, '');
      expect(ra.colorIndex, 0);
    });
  });

  group('Alarm', () {
    test('时间与重复标签', () {
      const once = Alarm(id: '1', hour: 7, minute: 5);
      expect(once.timeText, '07:05');
      expect(once.isOnce, isTrue);
      expect(once.repeatLabel, '仅一次');
      expect(once.copyWith(repeatDays: {1, 2, 3, 4, 5}).repeatLabel, '工作日');
      expect(once.copyWith(repeatDays: {1, 2, 3, 4, 5, 6, 7}).repeatLabel, '每天');
      expect(once.copyWith(repeatDays: {6, 7}).repeatLabel, '周末');
      expect(once.copyWith(repeatDays: {3, 1, 5}).repeatLabel, '周一 周三 周五');
      expect(once.copyWith(repeatDays: {7}).repeatLabel, '周日');
      expect(const Alarm(id: '2', hour: 0, minute: 0).timeText, '00:00');
    });

    test('shouldRing：时间匹配、开关、重复日', () {
      // 2026-12-21 是周一
      final monday = DateTime(2026, 12, 21, 7, 30, 2);
      const once = Alarm(id: '1', hour: 7, minute: 30);
      expect(once.shouldRing(monday), isTrue);
      expect(once.shouldRing(DateTime(2026, 12, 21, 7, 31, 0)), isFalse);
      expect(once.shouldRing(DateTime(2026, 12, 21, 6, 30, 0)), isFalse);
      expect(once.copyWith(enabled: false).shouldRing(monday), isFalse);

      final workday = once.copyWith(repeatDays: {1, 2, 3, 4, 5});
      expect(workday.shouldRing(monday), isTrue);
      expect(workday.shouldRing(DateTime(2026, 12, 27, 7, 30)), isFalse, reason: '周日不响');
      final weekend = once.copyWith(repeatDays: {6, 7});
      expect(weekend.shouldRing(monday), isFalse);
      expect(weekend.shouldRing(DateTime(2026, 12, 26, 7, 30)), isTrue, reason: '周六响铃');
    });

    test('shouldRing：同一分钟内只响一次', () {
      const alarm = Alarm(id: '1', hour: 7, minute: 30);
      final now = DateTime(2026, 12, 21, 7, 30, 45);
      expect(alarm.shouldRing(now, lastRung: DateTime(2026, 12, 21, 7, 30, 0)), isFalse);
      expect(alarm.shouldRing(now, lastRung: DateTime(2026, 12, 21, 7, 30, 20)), isFalse);
      expect(alarm.shouldRing(now, lastRung: DateTime(2026, 12, 20, 7, 30, 0)), isTrue);
    });

    test('shouldRing：稍后提醒', () {
      final snoozed = Alarm(id: '1', hour: 7, minute: 30, enabled: false, snoozeUntil: DateTime(2026, 12, 21, 7, 35));
      // 到点即响（即使主开关关闭），但同一分钟只响一次
      expect(snoozed.shouldRing(DateTime(2026, 12, 21, 7, 35, 3)), isTrue);
      expect(snoozed.shouldRing(DateTime(2026, 12, 21, 7, 35, 30), lastRung: DateTime(2026, 12, 21, 7, 35)), isFalse);
      // 无关时刻不响，也不应回落到原时间
      expect(snoozed.shouldRing(DateTime(2026, 12, 21, 7, 36)), isFalse);
      expect(snoozed.shouldRing(DateTime(2026, 12, 21, 7, 30)), isFalse);
      // 关闭稍后提醒检查后，按主开关判断
      expect(snoozed.shouldRing(DateTime(2026, 12, 21, 7, 35), checkSnooze: false), isFalse);
      // 稍后提醒的时间在其他日期不触发
      expect(snoozed.shouldRing(DateTime(2026, 12, 22, 7, 35)), isFalse);
    });

    test('fromJson 校验时间范围并过滤非法重复日', () {
      final ok = Alarm.fromJson({
        'id': 'a1',
        'hour': 6,
        'minute': 30,
        'repeatDays': [0, 1, 5, 8, 'x'],
      });
      expect(ok.hour, 6);
      expect(ok.minute, 30);
      expect(ok.repeatDays, {1, 5});
      expect(() => Alarm.fromJson({'id': 'a2', 'hour': 24, 'minute': 0}), throwsFormatException);
      expect(() => Alarm.fromJson({'id': 'a3', 'hour': 7, 'minute': 60}), throwsFormatException);
      expect(() => Alarm.fromJson({'id': '', 'hour': 7, 'minute': 0}), throwsFormatException);
    });

    test('JSON 往返与 copyWith', () {
      final a = Alarm(
        id: 'alarm-1',
        hour: 6,
        minute: 45,
        label: '起床',
        enabled: true,
        repeatDays: {1, 3, 5},
        snoozeUntil: DateTime(2026, 12, 21, 6, 50),
      );
      final r = Alarm.fromJson(a.toJson());
      expect(r.id, 'alarm-1');
      expect(r.hour, 6);
      expect(r.minute, 45);
      expect(r.label, '起床');
      expect(r.enabled, isTrue);
      expect(r.repeatDays, {1, 3, 5});
      expect(r.snoozeUntil, DateTime(2026, 12, 21, 6, 50));
      expect(a.toJson()['repeatDays'], [1, 3, 5], reason: '重复日序列化时排序');

      final cleared = a.copyWith(clearSnooze: true, label: '午休');
      expect(cleared.snoozeUntil, isNull);
      expect(cleared.label, '午休');
      expect(cleared.repeatDays, {1, 3, 5});
      expect(a.copyWith().snoozeUntil, DateTime(2026, 12, 21, 6, 50));
    });
  });

  group('世界时钟城市', () {
    test('预置城市表', () {
      expect(kWorldCities.length, greaterThanOrEqualTo(60));
      final ids = kWorldCities.map((e) => e.id).toSet();
      expect(ids.length, kWorldCities.length, reason: 'id 不重复');
      expect(ids, containsAll(['london', 'nyc', 'tokyo']));
      for (final c in kWorldCities) {
        expect(c.timezone, contains('/'), reason: '${c.name} 应使用 IANA 时区名');
        expect(c.name, isNotEmpty);
      }
      final tokyo = kWorldCities.firstWhere((c) => c.id == 'tokyo');
      expect(tokyo.name, '东京');
      expect(tokyo.timezone, 'Asia/Tokyo');
    });

    test('JSON 往返', () {
      const c = WorldClockCity(id: 'paris', name: '巴黎', timezone: 'Europe/Paris', country: '法国');
      final r = WorldClockCity.fromJson(c.toJson());
      expect(r.id, 'paris');
      expect(r.name, '巴黎');
      expect(r.timezone, 'Europe/Paris');
      expect(r.country, '法国');
      expect(WorldClockCity.fromJson({'name': 'X', 'timezone': 'UTC'}).id, 'UTC');
    });
  });
}