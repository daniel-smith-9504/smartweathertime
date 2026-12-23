import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smartweathertime/models/app_settings.dart';
import 'package:smartweathertime/models/weather.dart';
import 'package:smartweathertime/screens/weather/weather_detail_page.dart';

import 'helpers.dart';

WeatherData _enriched() {
  final base = buildSampleWeather();
  final hourly = base.hourly.map((h) {
    return HourlyPoint(
      time: h.time,
      temp: h.temp,
      apparentTemp: h.apparentTemp,
      humidity: h.humidity,
      dewPoint: h.dewPoint,
      precipProb: h.precipProb,
      precip: h.precip,
      weatherCode: h.weatherCode,
      windSpeed: h.windSpeed,
      windDir: h.windDir,
      windGusts: (h.windSpeed ?? 10) + 8,
      uvIndex: h.uvIndex,
      pressure: 1015 + (h.time.hour % 6) * 0.3,
      rain: h.precip,
      showers: 0,
      snowfall: 0,
      cloudCover: 30 + (h.time.hour % 5) * 10,
      visibility: 18000 - (h.time.hour % 4) * 1000,
      isDay: h.isDay,
    );
  }).toList();
  final day = base.today!.date;
  final airHours = List.generate(24, (i) {
    return AirHourlyPoint(
      time: DateTime(day.year, day.month, day.day, i),
      air: AirQuality(
        usAqi: 50.0 + i,
        pm25: 20.0 + i,
        pm10: 30.0 + i,
        pollen: {'alder': i == 9 ? 80 : 10, 'grass': i == 15 ? 20 : 5},
      ),
    );
  });
  return WeatherData(
    fetchedAt: base.fetchedAt,
    timezone: base.timezone,
    utcOffsetSeconds: base.utcOffsetSeconds,
    current: base.current,
    hourly: hourly,
    daily: base.daily.map((d) {
      final j = Map<String, dynamic>.from(d.toJson())
        ..['sunshineSeconds'] = 32000.0
        ..['cloudCoverAvg'] = 42.0
        ..['cloudCoverMax'] = 70.0
        ..['cloudCoverMin'] = 12.0
        ..['visibilityAvg'] = 18000.0
        ..['visibilityMax'] = 22000.0
        ..['visibilityMin'] = 12000.0;
      return DailyPoint.fromJson(j);
    }).toList(),
    minutely: base.minutely,
    air: base.air,
    airHourly: airHours,
  );
}

void main() {
  const size = Size(430, 932);

  Future<void> pumpDetail(WidgetTester tester, DetailChart chart) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: WeatherDetailPage(data: _enriched(), settings: const AppSettings(), initialChart: chart),
    ));
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('云量详情：逐小时曲线、日照时长与等级', (tester) async {
    await pumpDetail(tester, DetailChart.cloudCover);
    expect(find.text('云量'), findsWidgets);
    expect(find.text('逐小时云量'), findsOneWidget);
    expect(find.text('日照时长'), findsOneWidget);
    await tester.drag(find.text('逐小时云量'), const Offset(0, -700));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('云量等级'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('能见度详情：逐小时曲线与等级', (tester) async {
    await pumpDetail(tester, DetailChart.visibility);
    expect(find.text('能见度'), findsWidgets);
    expect(find.text('逐小时能见度'), findsOneWidget);
    expect(find.text('能见度等级'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('花粉详情：主要花粉、各花粉浓度与等级', (tester) async {
    await pumpDetail(tester, DetailChart.pollen);
    expect(find.text('主要花粉'), findsOneWidget);
    expect(find.text('花粉详情'), findsOneWidget);
    expect(find.text('桤木花粉'), findsWidgets);
    expect(find.text('禾本科花粉'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('空气质量详情：包含逐小时趋势图', (tester) async {
    await pumpDetail(tester, DetailChart.airQuality);
    expect(find.text('逐小时空气质量'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('气压详情：使用新增的逐小时气压曲线', (tester) async {
    await pumpDetail(tester, DetailChart.pressure);
    expect(find.text('气压'), findsWidgets);
    expect(find.text('逐小时气压'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
