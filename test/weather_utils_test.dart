import 'package:flutter_test/flutter_test.dart';
import 'package:smartweathertime/core/weather_utils.dart';
import 'package:smartweathertime/models/weather.dart';

import 'helpers.dart';

List<MinutelyPoint> precipSeries(List<double> values) {
  final base = DateTime(2026, 12, 20, 21, 45);
  return [
    for (var i = 0; i < values.length; i++)
      MinutelyPoint(time: base.add(Duration(minutes: 15 * i)), precip: values[i]),
  ];
}

void main() {
  group('蒲福风级', () {
    test('各风级边界', () {
      expect(WeatherUtils.beaufort(0), (0, '无风'));
      expect(WeatherUtils.beaufort(0.9), (0, '无风'));
      expect(WeatherUtils.beaufort(1), (1, '软风'));
      expect(WeatherUtils.beaufort(5), (1, '软风'));
      expect(WeatherUtils.beaufort(6), (2, '轻风'));
      expect(WeatherUtils.beaufort(11), (2, '轻风'));
      expect(WeatherUtils.beaufort(12), (3, '微风'));
      expect(WeatherUtils.beaufort(19), (3, '微风'));
      expect(WeatherUtils.beaufort(20), (4, '和风'));
      expect(WeatherUtils.beaufort(29), (5, '清风'));
      expect(WeatherUtils.beaufort(39), (6, '强风'));
      expect(WeatherUtils.beaufort(50), (7, '疾风'));
      expect(WeatherUtils.beaufort(62), (8, '大风'));
      expect(WeatherUtils.beaufort(75), (9, '烈风'));
      expect(WeatherUtils.beaufort(89), (10, '狂风'));
      expect(WeatherUtils.beaufort(103), (11, '暴风'));
      expect(WeatherUtils.beaufort(118), (12, '飓风'));
      expect(WeatherUtils.beaufort(300), (12, '飓风'));
      expect(WeatherUtils.beaufort(-7), (2, '轻风'));
    });
  });

  group('风向', () {
    test('八方位与空值', () {
      expect(WeatherUtils.windDirection(null), '—');
      expect(WeatherUtils.windDirection(0), '北风');
      expect(WeatherUtils.windDirection(45), '东北风');
      expect(WeatherUtils.windDirection(90), '东风');
      expect(WeatherUtils.windDirection(135), '东南风');
      expect(WeatherUtils.windDirection(180), '南风');
      expect(WeatherUtils.windDirection(225), '西南风');
      expect(WeatherUtils.windDirection(270), '西风');
      expect(WeatherUtils.windDirection(315), '西北风');
      expect(WeatherUtils.windDirection(350), '北风');
      expect(WeatherUtils.windDirection(359), '北风');
      expect(WeatherUtils.windDirection(360), '北风');
      expect(WeatherUtils.windDirection(-45), '西北风');
    });
  });

  group('紫外线分级', () {
    test('各等级名称与颜色', () {
      expect(WeatherUtils.uvLevel(null).$1, '低');
      expect(WeatherUtils.uvLevel(0).$1, '低');
      expect(WeatherUtils.uvLevel(2.9).$1, '低');
      expect(WeatherUtils.uvLevel(3).$1, '中等');
      expect(WeatherUtils.uvLevel(5.9).$1, '中等');
      expect(WeatherUtils.uvLevel(6).$1, '高');
      expect(WeatherUtils.uvLevel(8).$1, '很高');
      expect(WeatherUtils.uvLevel(11).$1, '极高');
      expect(WeatherUtils.uvLevel(3).$2, WeatherUtils.uvLevel(5).$2);
      expect(WeatherUtils.uvLevel(2).$2, isNot(WeatherUtils.uvLevel(3).$2));
    });
  });

  group('空气质量分级', () {
    test('US AQI 分档', () {
      expect(WeatherUtils.aqiLevel(null).$1, '优');
      expect(WeatherUtils.aqiLevel(0).$1, '优');
      expect(WeatherUtils.aqiLevel(50).$1, '优');
      expect(WeatherUtils.aqiLevel(51).$1, '良');
      expect(WeatherUtils.aqiLevel(100).$1, '良');
      expect(WeatherUtils.aqiLevel(101).$1, '轻度污染');
      expect(WeatherUtils.aqiLevel(150).$1, '轻度污染');
      expect(WeatherUtils.aqiLevel(151).$1, '中度污染');
      expect(WeatherUtils.aqiLevel(200).$1, '中度污染');
      expect(WeatherUtils.aqiLevel(201).$1, '重度污染');
      expect(WeatherUtils.aqiLevel(238).$1, '重度污染');
      expect(WeatherUtils.aqiLevel(300).$1, '重度污染');
      expect(WeatherUtils.aqiLevel(301).$1, '严重污染');
      expect(WeatherUtils.aqiLevel(500).$1, '严重污染');
      for (final v in [40.0, 80.0, 120.0, 180.0, 250.0, 400.0]) {
        expect(WeatherUtils.aqiLevel(v).$3, isNotEmpty);
      }
    });
  });

  group('月相', () {
    test('以 2000-01-06 18:14 UTC 新月为基准', () {
      final newMoon = WeatherUtils.moonPhase(DateTime.utc(2000, 1, 6, 18, 14));
      expect(newMoon.$1, closeTo(0, 1e-6));
      expect(newMoon.$2, 0);
      expect(newMoon.$3, '新月');

      // 半个朔望月后应接近满月。
      final fullMoon = WeatherUtils.moonPhase(DateTime.utc(2000, 1, 6, 18, 14).add(const Duration(hours: 354, minutes: 22)));
      expect(fullMoon.$1, closeTo(0.5, 0.01));
      expect(fullMoon.$2, 4);
      expect(fullMoon.$3, '满月');

      // 2026-12-20：盈凸月。该实现采用平均朔望月推算，与真实月龄有 ±0.5 天左右的偏差。
      final d = WeatherUtils.moonPhase(DateTime(2026, 12, 20, 13, 45));
      expect(d.$3, '盈凸月');
      expect(d.$1 * 29.530588853, closeTo(11.0, 0.8));
    });

    test('阶段名称共 8 个且覆盖所有阶段', () {
      expect(WeatherUtils.moonPhaseNames.length, 8);
      final names = <String>{};
      final base = DateTime.utc(2000, 1, 6, 18, 14);
      for (var i = 0; i < 60; i++) {
        names.add(WeatherUtils.moonPhase(base.add(Duration(hours: i * 12))).$3);
      }
      expect(names, containsAll(WeatherUtils.moonPhaseNames));
    });
  });

  group('分钟级降水摘要', () {
    String sum(List<double> v) => WeatherUtils.nowcastSummary(precipSeries(v));

    test('无数据与无降水', () {
      expect(WeatherUtils.nowcastSummary(const []), '暂无分钟级降水数据');
      expect(sum([0, 0, 0, 0]), '未来一小时无降水');
      expect(sum([0.02, 0.03, 0.0, 0.01]), '未来一小时无降水');
    });

    test('正在下雨并预测停止时间', () {
      expect(sum([0.4, 0.4, 0, 0]), '正在下毛毛雨，预计约 30 分钟后转弱或停止');
      expect(sum([1.0, 1.0, 0.0, 0.0]), '正在下小雨，预计约 30 分钟后转弱或停止');
      expect(sum([5.0, 5.0, 3.0, 0.0]), '正在下中雨，预计约 45 分钟后转弱或停止');
      expect(sum([1.2, 1.2, 1.2, 1.2]), '正在下小雨，未来一小时降水持续');
      expect(sum([9.0, 9.0, 9.0, 9.0]), '正在下大雨，未来一小时降水持续');
    });

    test('未来才开始降水', () {
      // 每个点代表往后 15 分钟：第 15、30 分钟有雨、第 45 分钟转停 → 持续约 30 分钟。
      expect(sum([0, 0.6, 0.6, 0]), '预计约 15 分钟后开始下小雨，持续约 30 分钟');
      // 一直下到序列末尾时不给持续时长（避免低估）。
      expect(sum([0, 0, 3.0, 3.0]), '预计约 30 分钟后开始下中雨');
      expect(sum([0, 0.3, 0.3, 0.3]), '预计约 15 分钟后开始下毛毛雨');
      expect(sum([0, 9.0, 12.0, 0]), '预计约 15 分钟后开始下大雨，持续约 30 分钟');
    });
  });

  group('生活建议', () {
    test('寒冷且空气重度污染时给出 6 条建议', () {
      final data = buildSampleWeather(temp: -5, apparent: -9, weatherCode: 0, isDay: false, usAqi: 238, cloudCover: 0);
      final advice = WeatherUtils.lifeAdvice(data);
      expect(advice.map((e) => e.title).toList(), ['穿衣', '雨伞', '运动', '晾晒', '防晒', '空气']);
      expect(advice.first.detail, contains('羽绒服'));
      expect(advice[1].detail, '降水概率低，无需带伞。');
      expect(advice[2].detail, contains('室内运动'));
      expect(advice[4].detail, '紫外线中等，长时间户外活动建议适当防晒。');
      expect(advice[5].detail, contains('尽量留在室内'));
    });

    test('温暖、有雨、空气优良时的建议', () {
      final data = buildSampleWeather(temp: 29, apparent: 33, weatherCode: 63, usAqi: 35, cloudCover: 90);
      final advice = WeatherUtils.lifeAdvice(data);
      expect(advice.map((e) => e.title).toList(), ['穿衣', '雨伞', '运动', '晾晒', '防晒']);
      expect(advice.first.detail, contains('短袖'));
      expect(advice[1].detail, '有降水，出门记得带伞。');
      expect(advice[2].detail, contains('室内运动'));
      expect(advice[3].detail, contains('不适合把衣物晾在室外'));
    });

    test('舒适天气适合户外运动', () {
      final data = buildSampleWeather(temp: 20, apparent: 20, weatherCode: 1, usAqi: 40, cloudCover: 30);
      final advice = WeatherUtils.lifeAdvice(data);
      expect(advice[2].detail, contains('适合户外跑步'));
      expect(advice[3].detail, contains('适宜晾晒'));
    });
  });

  group('云量与能见度等级（Breezy 阈值）', () {
    test('云量分档', () {
      expect(WeatherUtils.cloudCoverDescription(0), '晴空');
      expect(WeatherUtils.cloudCoverDescription(12.4), '晴空');
      expect(WeatherUtils.cloudCoverDescription(12.5), '大部晴朗');
      expect(WeatherUtils.cloudCoverDescription(37.5), '局部多云');
      expect(WeatherUtils.cloudCoverDescription(62.5), '大部多云');
      expect(WeatherUtils.cloudCoverDescription(87.5), '阴天');
      expect(WeatherUtils.cloudCoverDescription(100), '阴天');
      expect(WeatherUtils.cloudCoverDescription(null), '无可用数据');
    });

    test('能见度分档', () {
      expect(WeatherUtils.visibilityDescription(null), '无可用数据');
      expect(WeatherUtils.visibilityDescription(500), '极差');
      expect(WeatherUtils.visibilityDescription(999), '极差');
      expect(WeatherUtils.visibilityDescription(1000), '差');
      expect(WeatherUtils.visibilityDescription(4000), '一般');
      expect(WeatherUtils.visibilityDescription(10000), '好');
      expect(WeatherUtils.visibilityDescription(20000), '清晰');
      expect(WeatherUtils.visibilityDescription(40000), '极佳');
    });
  });
}
