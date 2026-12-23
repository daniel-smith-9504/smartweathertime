import 'package:flutter_test/flutter_test.dart';
import 'package:smartweathertime/models/alarm.dart';
import 'package:smartweathertime/models/countdown.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartweathertime/services/storage.dart';
import 'package:smartweathertime/state/app_state.dart';

import 'helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('CountdownEvent', () {
    test('生日按年度滚动：今天、还有 N 天、已过之后滚到下一年', () {
      final birthday = CountdownEvent(
        id: 'b',
        title: '我的生日',
        date: DateTime(2000, 5, 20),
        emoji: '🎂',
      );
      expect(birthday.daysUntil(DateTime(2026, 5, 19)), 1);
      expect(birthday.daysUntil(DateTime(2026, 5, 20)), 0);
      expect(birthday.isToday(DateTime(2026, 5, 20)), isTrue);
      expect(
        birthday.nextOccurrence(DateTime(2026, 5, 21)),
        DateTime(2027, 5, 20),
      );
      expect(birthday.daysUntil(DateTime(2026, 5, 21)), 364);
      expect(birthday.milestone(DateTime(2026, 5, 19)), 26);
      expect(birthday.isBirthday, isTrue);
    });

    test('2 月 29 日生日在平年回退到 2 月 28 日', () {
      final leap = CountdownEvent(
        id: 'l',
        title: '闰日生日',
        date: DateTime(2004, 2, 29),
      );
      expect(leap.nextOccurrence(DateTime(2026, 1, 1)), DateTime(2026, 2, 28));
      expect(leap.nextOccurrence(DateTime(2027, 1, 1)), DateTime(2027, 2, 28));
      expect(leap.nextOccurrence(DateTime(2028, 1, 1)), DateTime(2028, 2, 29));
    });

    test('不重复的纪念日显示已过天数，不滚到下一年', () {
      final once = CountdownEvent(
        id: 'o',
        title: '毕业旅行',
        date: DateTime(2026, 12, 20),
        repeatYearly: false,
      );
      expect(once.daysUntil(DateTime(2026, 12, 23)), -3);
      expect(once.daysSince(DateTime(2026, 12, 23)), 3);
      expect(once.milestone(DateTime(2026, 12, 23)), isNull);
      expect(
        once.nextOccurrence(DateTime(2026, 12, 23)),
        DateTime(2026, 12, 20),
      );
    });

    test('圣诞节 / 跨年识别与默认预置两项', () {
      final defs = defaultCountdowns();
      expect(defs.map((e) => e.title).toList(), ['圣诞节', '跨年']);
      expect(defs.first.isChristmas, isTrue);
      expect(defs.last.isNewYear, isTrue);
      expect(defs.first.emoji, '🎄');
      expect(defs.last.emoji, '🎡');
      final today = DateTime(2026, 12, 23);
      expect(defs.first.daysUntil(today), 2);
      expect(defs.last.daysUntil(today), 9);
    });

    test('排序：临近的在前，已过的排最后', () {
      final today = DateTime(2026, 12, 23);
      final events = [
        CountdownEvent(
          id: 'past',
          title: '已过',
          date: DateTime(2026, 10, 1),
          repeatYearly: false,
        ),
        CountdownEvent(id: 'newyear', title: '跨年', date: DateTime(2027, 1, 1)),
        CountdownEvent(
          id: 'birthday',
          title: '生日',
          date: DateTime(2026, 12, 24),
        ),
      ]..sort((a, b) => compareCountdowns(a, b, today));
      expect(events.map((e) => e.id).toList(), ['birthday', 'newyear', 'past']);
    });

    test('JSON 往返保留字段', () {
      final e = CountdownEvent(
        id: 'x',
        title: '恋爱纪念日',
        date: DateTime(2024, 8, 12),
        repeatYearly: true,
        emoji: '❤️',
        note: '一起看海',
      );
      final r = CountdownEvent.fromJson(e.toJson());
      expect(r.id, e.id);
      expect(r.title, e.title);
      expect(r.date, DateTime(2024, 8, 12));
      expect(r.repeatYearly, isTrue);
      expect(r.emoji, '❤️');
      expect(r.note, '一起看海');
    });
  });

  group('AppState 倒计时与闹钟自定义铃音', () {
    test('首次启动预置圣诞与跨年，新增 / 修改 / 删除并持久化', () async {
      final state = AppState(
        storage: await Storage.create(),
        weatherService: FakeWeatherService(),
        geoService: FakeGeoService(),
        enableAutoRefresh: false,
      );
      addTearDown(state.dispose);
      await state.init();
      expect(state.countdowns.map((e) => e.id).toSet(), {
        'festival-christmas',
        'festival-new-year',
      });
      final today = DateTime(2026, 12, 23);
      expect(state.sortedCountdowns(today).first.title, '圣诞节');

      final birthday = CountdownEvent(
        id: 'my-birthday',
        title: '我的生日',
        date: DateTime(2000, 12, 24),
        emoji: '🎂',
      );
      await state.saveCountdown(birthday);
      expect(state.sortedCountdowns(today).first.title, '我的生日');

      await state.saveCountdown(birthday.copyWith(title: '生日'));
      expect(
        state.countdowns.firstWhere((e) => e.id == 'my-birthday').title,
        '生日',
      );

      final reloaded = AppState(
        storage: await Storage.create(),
        weatherService: FakeWeatherService(),
        geoService: FakeGeoService(),
        enableAutoRefresh: false,
      );
      addTearDown(reloaded.dispose);
      await reloaded.init();
      expect(
        reloaded.countdowns.any(
          (e) => e.id == 'my-birthday' && e.title == '生日',
        ),
        isTrue,
      );

      await reloaded.deleteCountdown('my-birthday');
      expect(reloaded.countdowns.any((e) => e.id == 'my-birthday'), isFalse);
      final stored =
          (await Storage.create()).readJson(Storage.kCountdowns) as List;
      expect(stored.length, 2);
    });

    test('Alarm 自定义铃音字段可序列化、复制与恢复默认', () {
      const a = Alarm(
        id: 'a1',
        hour: 7,
        minute: 30,
        soundPath: '/data/user/0/app/files/alarm_sounds/rec_1.m4a',
        soundName: '我的录音',
      );
      expect(a.hasCustomSound, isTrue);
      expect(a.soundLabel, '我的录音');
      final r = Alarm.fromJson(a.toJson());
      expect(r.soundPath, a.soundPath);
      expect(r.soundName, '我的录音');
      final reset = r.copyWith(clearSound: true);
      expect(reset.hasCustomSound, isFalse);
      expect(reset.soundLabel, '系统默认铃声');
      final legacy = Alarm.fromJson(const {
        'id': 'old',
        'hour': 6,
        'minute': 5,
      });
      expect(legacy.hasCustomSound, isFalse);
      expect(legacy.soundLabel, '系统默认铃声');
    });
  });
}
