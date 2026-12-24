import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartweathertime/models/christmas_tree.dart';
import 'package:smartweathertime/state/app_state.dart';
import 'package:smartweathertime/services/storage.dart';

import 'helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('圣诞树款式与树顶标签完整且 id 可反查', () {
    expect(ChristmasTreeStyle.values.length, 8);
    expect(ChristmasTreeTop.values.length, 6);
    for (final s in ChristmasTreeStyle.values) {
      expect(ChristmasTreeStyleInfo.fromId(s.id), s);
      expect(s.label, isNotEmpty);
    }
    for (final t in ChristmasTreeTop.values) {
      expect(ChristmasTreeTopInfo.fromId(t.id), t);
      expect(t.emoji, isNotEmpty);
    }
    expect(ChristmasTreeStyle.forest.label, '森林来信');
    expect(ChristmasTreeStyle.mint.category, '卡通');
    expect(ChristmasTreeTop.wishingStar.label, '许愿星');
  });

  test('圣诞树配置：编号、序列化、祝福计数与添加祝福', () {
    final created = DateTime(2026, 12, 24, 20, 30, 5);
    final tree = ChristmasTreeConfig(
      name: '初雪小屋',
      style: ChristmasTreeStyle.forest,
      top: ChristmasTreeTop.redRibbon,
      treeNo: ChristmasTreeConfig.generateTreeNo(created),
      createdAt: created,
    );
    expect(tree.treeNo, greaterThanOrEqualTo(40000));
    expect(tree.treeNo, lessThan(50000));
    expect(tree.wishCount, 0);
    expect(tree.wishWordCount, 0);

    final w1 = ChristmasTreeWish(id: 'w1', text: '平安喜乐', createdAt: created);
    final w2 = ChristmasTreeWish(id: 'w2', text: '万事顺意呀', createdAt: created);
    final withWishes = tree.addWish(w1).addWish(w2);
    expect(withWishes.wishCount, 2);
    expect(withWishes.wishWordCount, '平安喜乐万事顺意呀'.runes.length);

    final restored = ChristmasTreeConfig.fromJson(withWishes.toJson());
    expect(restored.name, '初雪小屋');
    expect(restored.style, ChristmasTreeStyle.forest);
    expect(restored.top, ChristmasTreeTop.redRibbon);
    expect(restored.treeNo, tree.treeNo);
    expect(restored.wishes.length, 2);
    expect(restored.wishes.first.text, '平安喜乐');

    final renamed = restored.copyWith(
      name: '雪夜小树',
      style: ChristmasTreeStyle.iceBlue,
    );
    expect(renamed.name, '雪夜小树');
    expect(renamed.style, ChristmasTreeStyle.iceBlue);
    expect(renamed.top, ChristmasTreeTop.redRibbon);
    expect(renamed.treeNo, tree.treeNo);
    expect(renamed.wishCount, 2);
  });

  test('AppState 持久化圣诞树与祝福，删除后清空', () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState(
      storage: await Storage.create(),
      weatherService: FakeWeatherService(),
      geoService: FakeGeoService(),
      enableAutoRefresh: false,
    );
    addTearDown(state.dispose);
    await state.init();
    expect(state.christmasTree, isNull);

    final tree = ChristmasTreeConfig(
      name: '第一棵',
      style: ChristmasTreeStyle.firstSnow,
      top: ChristmasTreeTop.wishingStar,
      treeNo: 41234,
      createdAt: DateTime(2026, 12, 24, 12),
    );
    await state.saveChristmasTree(tree);
    await state.addChristmasWish('圣诞快乐');
    expect(state.christmasTree!.wishCount, 1);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(Storage.kChristmasTree), isNotNull);

    final restored = AppState(
      storage: await Storage.create(),
      weatherService: FakeWeatherService(),
      geoService: FakeGeoService(),
      enableAutoRefresh: false,
    );
    addTearDown(restored.dispose);
    await restored.init();
    expect(restored.christmasTree!.name, '第一棵');
    expect(restored.christmasTree!.wishes.single.text, '圣诞快乐');

    await restored.deleteChristmasTree();
    expect(restored.christmasTree, isNull);
    final after = AppState(
      storage: await Storage.create(),
      weatherService: FakeWeatherService(),
      geoService: FakeGeoService(),
      enableAutoRefresh: false,
    );
    addTearDown(after.dispose);
    await after.init();
    expect(after.christmasTree, isNull);
  });
}
