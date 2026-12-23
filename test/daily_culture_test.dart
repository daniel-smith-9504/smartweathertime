import 'package:flutter_test/flutter_test.dart';
import 'package:smartweathertime/core/daily_culture.dart';
import 'package:smartweathertime/core/lunar_utils.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('立春自动匹配节气诗句与今日宜', () {
    final info = LunarCalendar.infoFor(DateTime(2026, 2, 4));
    expect(info.jieQi, '立春');
    final c = cultureFor(DateTime(2026, 2, 4));
    expect(c.title, '立春');
    expect(c.badge, '节气');
    expect(c.lines, contains('春到人间草木知'));
    expect(c.author, '张栻');
    expect(c.suitable, isNotEmpty);
  });

  test('冬至自动匹配节气诗句', () {
    final info = LunarCalendar.infoFor(DateTime(2026, 12, 22));
    expect(info.jieQi, '冬至');
    final c = cultureFor(DateTime(2026, 12, 22));
    expect(c.title, '冬至');
    expect(c.lines, contains('冬至阳生春又来'));
    expect(c.suitable, contains('吃饺子'));
  });

  test('普通日期回退到当季时令诗句，仍然有诗与宜做事项', () {
    final date = DateTime(2026, 12, 23);
    final info = LunarCalendar.infoFor(date);
    expect(info.jieQi, isEmpty);
    final c = cultureFor(date);
    expect(c.badge, '时令');
    expect(c.lines, isNotEmpty);
    expect(c.author, isNotEmpty);
    expect(c.suitable, isNotEmpty);
    expect(c.suitable.length, greaterThanOrEqualTo(3));
  });

  test('春节等传统节日优先于时令给出节日诗句', () {
    // 2026 年春节为 2 月 17 日。
    final info = LunarCalendar.infoFor(DateTime(2026, 2, 17));
    expect(info.festivals, contains('春节'));
    final c = cultureFor(DateTime(2026, 2, 17));
    expect(c.title, '春节');
    expect(c.badge, '节日');
    expect(c.lines, contains('爆竹声中一岁除'));
  });
}
