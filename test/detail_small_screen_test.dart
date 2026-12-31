import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smartweathertime/core/theme.dart';
import 'package:smartweathertime/models/app_settings.dart';
import 'package:smartweathertime/models/weather.dart';
import 'package:smartweathertime/screens/weather/weather_detail_page.dart';

import 'helpers.dart';

/// 天气详情 11 个分类在 320×568 超窄屏上的布局冒烟：逐类打开并滚到底部，避免长文案 / 指标行溢出。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('详情页 11 个分类在 320×568 无布局溢出', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final base = buildSampleWeather();
    final data = base.copyWith(
      air: const AirQuality(
        usAqi: 128,
        europeanAqi: 62,
        pm10: 78,
        pm25: 46,
        co: 520,
        no2: 32,
        so2: 8,
        o3: 90,
        pollen: {
          'alder': 12,
          'birch': 36,
          'grass': 24,
          'mugwort': 4,
          'olive': 0,
          'ragweed': 2,
        },
      ),
    );

    for (final chart in DetailChart.values) {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: WeatherDetailPage(
            data: data,
            settings: const AppSettings(),
            initialChart: chart,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(tester.takeException(), isNull, reason: '${chart.title} 首屏溢出');
      for (var i = 0; i < 8; i++) {
        final list = find.byType(ListView).last;
        await tester.drag(list, const Offset(0, -360), warnIfMissed: false);
        await tester.pump(const Duration(milliseconds: 120));
        expect(
          tester.takeException(),
          isNull,
          reason: '${chart.title} 第 ${i + 1} 屏溢出',
        );
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    }
  });
}
