import 'package:flutter_test/flutter_test.dart';
import 'package:smartweathertime/core/formatters.dart';
import 'package:smartweathertime/models/app_settings.dart';

void main() {
  group('温度', () {
    test('摄氏度与华氏度换算', () {
      expect(Fmt.convertTemp(0, TempUnit.celsius), 0);
      expect(Fmt.convertTemp(0, TempUnit.fahrenheit), 32);
      expect(Fmt.convertTemp(100, TempUnit.fahrenheit), 212);
      expect(Fmt.convertTemp(-40, TempUnit.fahrenheit), -40);
    });

    test('格式化温度', () {
      expect(Fmt.temp(-5, TempUnit.celsius), '-5°');
      expect(Fmt.temp(0, TempUnit.fahrenheit, withUnit: true), '32°F');
      expect(Fmt.temp(-5, TempUnit.celsius, withUnit: true), '-5°C');
      expect(Fmt.temp(26.6, TempUnit.celsius), '27°');
      expect(Fmt.tempNumber(20, TempUnit.fahrenheit), '68');
    });
  });

  group('风速', () {
    test('单位换算', () {
      expect(Fmt.convertWind(36, WindUnit.kmh), 36);
      expect(Fmt.convertWind(36, WindUnit.ms), closeTo(10, 1e-9));
      expect(Fmt.convertWind(36, WindUnit.mph), closeTo(22.369, 1e-3));
    });

    test('格式化风速', () {
      expect(Fmt.wind(9, WindUnit.kmh), '9 km/h');
      expect(Fmt.wind(9.36, WindUnit.ms), '2.6 m/s');
      expect(Fmt.wind(36, WindUnit.ms), '10.0 m/s');
      expect(Fmt.wind(16, WindUnit.mph), '9.9 mph');
      expect(Fmt.windUnitLabel(WindUnit.kmh), 'km/h');
      expect(Fmt.windUnitLabel(WindUnit.ms), 'm/s');
      expect(Fmt.windUnitLabel(WindUnit.mph), 'mph');
    });
  });

  group('气压', () {
    test('单位换算与格式化', () {
      expect(Fmt.pressure(1013.25, PressureUnit.hpa), '1013 hPa');
      expect(Fmt.pressure(1013.25, PressureUnit.mmhg), '760 mmHg');
      expect(Fmt.pressure(1013.25, PressureUnit.inhg), '29.92 inHg');
      expect(Fmt.pressureUnitLabel(PressureUnit.mmhg), 'mmHg');
    });
  });

  group('能见度', () {
    test('米与千米', () {
      expect(Fmt.visibility(800), '800 m');
      expect(Fmt.visibility(2500), '2.5 km');
      expect(Fmt.visibility(19000), '19 km');
      expect(Fmt.visibility(1000), '1.0 km');
    });
  });

  group('时间格式', () {
    test('24 小时制与 12 小时制', () {
      expect(Fmt.clock(DateTime(2026, 12, 20, 0, 5), true), '00:05');
      expect(Fmt.clock(DateTime(2026, 12, 20, 0, 5), false), '12:05 AM');
      expect(Fmt.clock(DateTime(2026, 12, 20, 13, 7), false), '1:07 PM');
      expect(Fmt.clock(DateTime(2026, 12, 20, 12, 0), false), '12:00 PM');
      expect(Fmt.clockWithSeconds(DateTime(2026, 12, 20, 0, 5, 9), true), '00:05:09');
      expect(Fmt.clockWithSeconds(DateTime(2026, 12, 20, 13, 7, 3), false), '1:07:03 PM');
      expect(Fmt.hourLabel(DateTime(2026, 12, 20, 14), true), '14:00');
      expect(Fmt.hourLabel(DateTime(2026, 12, 20, 14), false), '2 PM');
      expect(Fmt.hourLabel(DateTime(2026, 12, 20, 0), false), '12 AM');
      expect(Fmt.hourLabel(DateTime(2026, 12, 20, 12), false), '12 PM');
    });

    test('星期与日期标签', () {
      final sunday = DateTime(2026, 12, 20);
      final monday = DateTime(2026, 12, 21);
      expect(Fmt.weekdayShort(sunday), '周日');
      expect(Fmt.weekdayLong(sunday), '星期日');
      expect(Fmt.weekdayShort(monday), '周一');
      expect(Fmt.weekdayLong(monday), '星期一');
      expect(Fmt.isSameDay(DateTime(2026, 12, 20, 1), DateTime(2026, 12, 20, 23)), isTrue);
      expect(Fmt.isSameDay(DateTime(2026, 12, 20), DateTime(2026, 12, 21)), isFalse);
      expect(Fmt.daysBetween(DateTime(2026, 12, 20, 23), DateTime(2026, 12, 22, 1)), 2);
      expect(Fmt.daysBetween(DateTime(2026, 12, 31), DateTime(2027, 1, 1)), 1);
      expect(Fmt.dayLabel(DateTime(2026, 12, 20), sunday), '今天');
      expect(Fmt.dayLabel(DateTime(2026, 12, 21), sunday), '明天');
      expect(Fmt.dayLabel(DateTime(2026, 12, 19), sunday), '昨天');
      expect(Fmt.dayLabel(DateTime(2026, 12, 22), sunday), '后天');
      expect(Fmt.dayLabel(DateTime(2026, 12, 23), sunday), '周三');
      expect(Fmt.monthDayWeek(sunday), '12月20日 周日');
      expect(Fmt.fullDate(sunday), '2026年12月20日 星期日');
    });

    test('相对更新时间的描述', () {
      final now = DateTime(2026, 12, 20, 21, 43);
      expect(Fmt.updatedAgo(now.subtract(const Duration(seconds: 10)), now), '刚刚更新');
      expect(Fmt.updatedAgo(now.subtract(const Duration(seconds: 59)), now), '刚刚更新');
      expect(Fmt.updatedAgo(now.subtract(const Duration(minutes: 1)), now), '1 分钟前更新');
      expect(Fmt.updatedAgo(now.subtract(const Duration(minutes: 5)), now), '5 分钟前更新');
      expect(Fmt.updatedAgo(now.subtract(const Duration(hours: 2)), now), '2 小时前更新');
      expect(Fmt.updatedAgo(now.subtract(const Duration(hours: 25)), now), '1 天前更新');
    });

    test('一天中的时段', () {
      String at(int h) => Fmt.dayPart(DateTime(2026, 12, 20, h));
      expect(at(0), '凌晨');
      expect(at(4), '凌晨');
      expect(at(5), '清晨');
      expect(at(7), '清晨');
      expect(at(8), '上午');
      expect(at(10), '上午');
      expect(at(11), '中午');
      expect(at(12), '中午');
      expect(at(13), '下午');
      expect(at(16), '下午');
      expect(at(17), '傍晚');
      expect(at(18), '傍晚');
      expect(at(19), '晚上');
      expect(at(23), '晚上');
    });

    test('时长文案', () {
      expect(Fmt.durationCn(0), '0 秒');
      expect(Fmt.durationCn(45), '45 秒');
      expect(Fmt.durationCn(60), '1 分钟');
      expect(Fmt.durationCn(90), '1 分钟');
      expect(Fmt.durationCn(3600), '1 小时');
      expect(Fmt.durationCn(3660), '1 小时 1 分钟');
      expect(Fmt.durationCn(-90), '1 分钟');
      expect(Fmt.daylight(9 * 3600 + 20 * 60), '9 小时 20 分');
      expect(Fmt.daylight(3720), '1 小时 2 分');
    });
  });
}