import 'package:flutter_test/flutter_test.dart';
import 'package:smartweathertime/core/pollen.dart';
import 'package:smartweathertime/models/weather.dart';

import 'helpers.dart';

void main() {
  group('花粉指数（Breezy PollenIndex 同款阈值）', () {
    final alder = kPollenKinds.firstWhere((k) => k.key == 'alder');
    final grass = kPollenKinds.firstWhere((k) => k.key == 'grass');

    test('分段线性插值与末端外推', () {
      expect(pollenIndexFor(alder, 0), 0);
      expect(pollenIndexFor(alder, 5), 13);
      expect(pollenIndexFor(alder, 10), 25);
      expect(pollenIndexFor(alder, 60), 50);
      expect(pollenIndexFor(alder, 100), 75);
      expect(pollenIndexFor(alder, 500), 100);
      expect(pollenIndexFor(alder, 1000), 200, reason: 'Breezy 末端按最后一档线性外推，不封顶');
      expect(pollenIndexFor(alder, 250), 84);
      expect(pollenIndexFor(grass, 3), 25);
      expect(pollenIndexFor(grass, 250), 100);
      expect(pollenIndexFor(grass, null), 0);
    });

    test('等级与颜色', () {
      expect(pollenLevelNameFor(alder, null), '无可用数据');
      expect(pollenLevelNameFor(alder, 0), '无');
      expect(pollenLevelNameFor(alder, 5), '很低');
      expect(pollenLevelNameFor(alder, 20), '低');
      expect(pollenLevelNameFor(alder, 60), '中等');
      expect(pollenLevelNameFor(alder, 100), '高');
      expect(pollenLevelNameFor(alder, 500), '很高');
      expect(pollenColorFor(alder, 500), kPollenLevelColors[5]);
    });

    test('主要花粉取指数最高者', () {
      final p = primaryPollen({'alder': 60, 'grass': 30, 'birch': null});
      expect(p, isNotNull);
      expect(p!.kind.key, 'alder');
      expect(p.index, 50);
      expect(primaryPollen({'alder': null, 'grass': null}), isNull);
    });
  });

  group('逐日花粉聚合', () {
    AirHourlyPoint point(DateTime time, {double? alder, double? grass}) => AirHourlyPoint(
          time: time,
          air: AirQuality(pollen: {'alder': alder, 'grass': grass}),
        );

    test('满 18 小时取当天最大值', () {
      final base = buildSampleWeather(utcNow: DateTime.utc(2026, 12, 20, 4));
      final day = base.daily.first.date;
      final points = <AirHourlyPoint>[];
      for (var h = 0; h < 24; h++) {
        final t = DateTime(day.year, day.month, day.day, h);
        points.add(point(t, alder: h == 7 ? 80.0 : 10.0, grass: h == 15 ? 20.0 : 1.0));
      }
      final data = base.copyWith(airHourly: points);
      final pollen = data.pollenForDate(day);
      expect(pollen, isNotNull);
      expect(pollen!.isValid, isTrue);
      expect(pollen['alder'], 80.0);
      expect(pollen['grass'], 20.0);
      expect(data.pollenForDate(day.add(const Duration(days: 1))), isNull);
    });

    test('不足 18 小时不估算；今天可用实况花粉兜底', () {
      final base = buildSampleWeather();
      final day = base.today!.date;
      final points = [
        point(DateTime(day.year, day.month, day.day, 10), alder: 80),
        point(DateTime(day.year, day.month, day.day, 11), alder: 90),
      ];
      final futureData = base.copyWith(airHourly: points, air: const AirQuality());
      final futureDay = day.add(const Duration(days: 1));
      final onlyFuture = <AirHourlyPoint>[
        point(DateTime(futureDay.year, futureDay.month, futureDay.day, 10), alder: 80),
        point(DateTime(futureDay.year, futureDay.month, futureDay.day, 11), alder: 90),
      ];
      final data = base.copyWith(airHourly: onlyFuture, air: const AirQuality(pollen: {'alder': 12}));
      expect(data.pollenForDate(day)?['alder'], 12);
      expect(futureData.pollenForDate(futureDay), isNull);
    });
  });

  group('预警与序列化', () {
    test('activeAlerts 过滤过期预警', () {
      final base = buildSampleWeather();
      final data = base.copyWith(alerts: [
        WeatherAlert(alertId: '1', headline: '生效中', color: 0xFFF4CF00, endDate: DateTime.now().add(const Duration(hours: 1))),
        WeatherAlert(alertId: '2', headline: '已过期', color: 0xFF82A8DF, endDate: DateTime.now().subtract(const Duration(hours: 1))),
      ]);
      expect(data.activeAlerts.map((a) => a.alertId), ['1']);
    });

    test('WeatherData JSON 往返保留 airHourly 与 alerts', () {
      final base = buildSampleWeather();
      final point = AirHourlyPoint(
        time: DateTime(2026, 12, 20, 10),
        air: const AirQuality(pm25: 12, pollen: {'alder': 5}),
      );
      final data = base.copyWith(
        airHourly: [point],
        alerts: const [WeatherAlert(alertId: 'a', headline: '大风预警', color: 0xFF399CC7, severity: 'minor')],
      );
      final round = WeatherData.fromJson(data.toJson());
      expect(round.airHourly.length, 1);
      expect(round.airHourly.first.air.pm25, 12);
      expect(round.airHourly.first.air.pollen!['alder'], 5);
      expect(round.alerts.length, 1);
      expect(round.alerts.first.headline, '大风预警');
      expect(round.alerts.first.severity, 'minor');
    });
  });
}
