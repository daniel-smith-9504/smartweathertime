import 'package:flutter_test/flutter_test.dart';
import 'package:smartweathertime/core/lunar_utils.dart';

void main() {
  group('LunarCalendar.infoFor', () {
    test('2026-12-20：冬月十二，距冬至 2 天', () {
      final info = LunarCalendar.infoFor(DateTime(2026, 12, 20));
      expect(info.lunarMonth, '冬月');
      expect(info.lunarDay, '十二');
      expect(info.cellLabel, '十二');
      expect(info.fullLunar, '农历冬月十二');
      expect(info.yearGanZhi, '丙午');
      expect(info.shengXiao, '马');
      expect(info.dayGanZhi, '戊辰');
      expect(info.xingZuo, '射手座');
      expect(info.jieQi, isEmpty);
      expect(info.isJieQi, isFalse);
      expect(info.nextJieQiName, '冬至');
      expect(info.nextJieQiDate, DateTime(2026, 12, 22));
      expect(info.daysToNextJieQi, 2);
      expect(info.yi, isNotEmpty);
      expect(info.ji, isNotEmpty);
      expect(info.yi.length, lessThanOrEqualTo(8));
      expect(info.ji.length, lessThanOrEqualTo(8));
      expect(info.yi, contains('出行'));
      expect(info.ji, contains('开市'));
    });

    test('2026-12-22：冬至当天，格子标签优先显示节气', () {
      final info = LunarCalendar.infoFor(DateTime(2026, 12, 22));
      expect(info.jieQi, '冬至');
      expect(info.isJieQi, isTrue);
      expect(info.cellLabel, '冬至');
      expect(info.daysToNextJieQi, isNull);
      expect(info.nextJieQiName, isNot('冬至'));
    });

    test('2026-12-25：圣诞节（西方节日），格子显示节日名', () {
      final info = LunarCalendar.infoFor(DateTime(2026, 12, 25));
      expect(info.festivals, contains('圣诞节'));
      expect(info.isFestival, isTrue);
      expect(info.cellLabel, '圣诞节');
    });

    test('2026-12-09：农历冬月初一，格子显示月名', () {
      final info = LunarCalendar.infoFor(DateTime(2026, 12, 9));
      expect(info.lunarMonth, '冬月');
      expect(info.lunarDay, '初一');
      expect(info.cellLabel, '冬月');
    });

    test('2026-12-08：冬月前一天为三十', () {
      final info = LunarCalendar.infoFor(DateTime(2026, 12, 8));
      expect(info.lunarDay, '三十');
      expect(info.cellLabel, '三十');
    });

    test('2027-01-01：元旦（节日优先于农历日）', () {
      final info = LunarCalendar.infoFor(DateTime(2027, 1, 1));
      expect(info.festivals, contains('元旦'));
      expect(info.cellLabel, '元旦');
    });

    test('同一天多次查询结果一致（缓存）', () {
      final a = LunarCalendar.infoFor(DateTime(2026, 12, 20, 8));
      final b = LunarCalendar.infoFor(DateTime(2026, 12, 20, 22));
      expect(identical(a, b), isTrue);
      expect(a.date, DateTime(2026, 12, 20));
    });

    test('2026-12-21：距离冬至 1 天', () {
      final info = LunarCalendar.infoFor(DateTime(2026, 12, 21));
      expect(info.nextJieQiName, '冬至');
      expect(info.daysToNextJieQi, 1);
      expect(info.lunarDay, '十三');
    });
  });
}