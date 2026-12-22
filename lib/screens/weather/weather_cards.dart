import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../core/weather_utils.dart';
import '../../models/app_settings.dart';
import '../../models/weather.dart';
import '../../widgets/charts.dart';
import '../../widgets/common.dart';
import '../../widgets/weather_icon.dart';

// =============================================================================
// 分钟级降水
// =============================================================================

class NowcastCard extends StatelessWidget {
  const NowcastCard({super.key, required this.data, required this.sky});

  final WeatherData data;
  final SkyStyle sky;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final points = data.upcomingMinutely();
    if (points.isEmpty) return const SizedBox.shrink();
    final summary = WeatherUtils.nowcastSummary(points);
    final upcoming = points.skip(1).toList();
    final next15 = upcoming.isEmpty ? 0.0 : upcoming.first.precip;
    return BreezyCard(
      color: sky.card,
      borderColor: sky.cardBorder,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(icon: Icons.water_drop_outlined, title: '分钟级降水'),
          const SizedBox(height: 10),
          Text(
            summary,
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: scheme.onSurface),
          ),
          const SizedBox(height: 4),
          Text(
            '以 15 分钟为步长，展示未来一小时的降水强度（mm）',
            style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          MinutelyBars(points: points, barColor: const Color(0xFF3B8FE8), labelColor: scheme.onSurfaceVariant),
          if (next15 >= 0.1) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF3B8FE8).withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(Icons.umbrella_outlined, size: 16, color: Color(0xFF2F7AD6)),
                  const SizedBox(width: 6),
                  Text(
                    '15 分钟后降水约 ${next15.toStringAsFixed(1)} mm，出门记得带伞',
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF2F6FB8)),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// =============================================================================
// 24 小时预报
// =============================================================================

class HourlyCard extends StatefulWidget {
  const HourlyCard({super.key, required this.data, required this.sky});

  final WeatherData data;
  final SkyStyle sky;

  @override
  State<HourlyCard> createState() => _HourlyCardState();
}

class _HourlyCardState extends State<HourlyCard> {
  HourlyMetric _metric = HourlyMetric.temp;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final settings = _SettingsScope.of(context);
    final points = widget.data.upcomingHours(24);
    if (points.isEmpty) return const SizedBox.shrink();
    const tileW = 58.0;

    return BreezyCard(
      color: widget.sky.card,
      borderColor: widget.sky.cardBorder,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(icon: Icons.schedule_rounded, title: '24 小时预报'),
          const SizedBox(height: 12),
          PillTabs<HourlyMetric>(
            values: const [HourlyMetric.temp, HourlyMetric.rain, HourlyMetric.wind],
            labels: const ['温度', '降水概率', '风速'],
            selected: _metric,
            dense: true,
            onChanged: (v) => setState(() => _metric = v),
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            clipBehavior: Clip.none,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    for (var i = 0; i < points.length; i++)
                      SizedBox(
                        width: tileW,
                        child: Column(
                          children: [
                            Text(
                              i == 0 ? '现在' : Fmt.hourLabel(points[i].time, true),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: i == 0 ? FontWeight.w700 : FontWeight.w600,
                                color: i == 0 ? scheme.primary : scheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 4),
                            WeatherIllustration(
                              kind: points[i].kind,
                              isDay: points[i].isDay,
                              size: 36,
                              animate: false,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                HourlyChart(
                  points: points,
                  metric: _metric,
                  tempUnit: settings.tempUnit,
                  windUnit: settings.windUnit,
                  tileWidth: tileW,
                  lineColor: _metric == HourlyMetric.wind ? const Color(0xFF22A06B) : const Color(0xFFF08A4B),
                  rainColor: const Color(0xFF3B8FE8),
                  labelColor: scheme.onSurface,
                  subLabelColor: scheme.onSurfaceVariant,
                  nowHighlight: scheme.primary.withValues(alpha: isDark ? 0.10 : 0.06),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// 多日预报（最多 15 天：中国天气 15 天，Open-Meteo 15 天）
// =============================================================================

class DailyCard extends StatelessWidget {
  const DailyCard({super.key, required this.data, required this.sky});

  final WeatherData data;
  final SkyStyle sky;

  /// 最多展示 15 天（中国天气与 Open-Meteo 均请求 15 天）。
  static const int maxDays = 15;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final settings = _SettingsScope.of(context);
    final days = data.daily.take(maxDays).toList();
    if (days.isEmpty) return const SizedBox.shrink();
    final today = data.cityNow();
    final compact = days.length <= 7;
    final title = days.length >= maxDays ? '$maxDays 天预报' : '${days.length} 天预报';

    return BreezyCard(
      color: sky.card,
      borderColor: sky.cardBorder,
      padding: EdgeInsets.fromLTRB(compact ? 12 : 8, 18, compact ? 12 : 8, compact ? 14 : 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 10),
            child: SectionTitle(
              icon: Icons.calendar_month_rounded,
              title: title,
              trailing: Text(
                '点击日期看详情',
                style: TextStyle(fontSize: 11.5, color: scheme.onSurfaceVariant, fontWeight: FontWeight.w500),
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (compact)
            LayoutBuilder(
              builder: (context, constraints) {
                final colW = constraints.maxWidth / days.length;
                return Column(
                  children: [
                    Row(
                      children: [
                        for (var i = 0; i < days.length; i++)
                          SizedBox(
                            width: colW,
                            child: _DayColumn(
                              day: days[i],
                              isToday: Fmt.isSameDay(days[i].date, today),
                              label: Fmt.dayLabel(days[i].date, today),
                              onTap: () => showDailyDetailSheet(context, day: days[i], data: data, sky: sky),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    DailyRangeChart(
                      days: days,
                      tempUnit: settings.tempUnit,
                      highColor: const Color(0xFFF08A4B),
                      lowColor: const Color(0xFF3B8FE8),
                      labelColor: scheme.onSurface,
                      lowLabelColor: scheme.onSurfaceVariant,
                      height: 104,
                    ),
                  ],
                );
              },
            )
          else
            _LongRangeDailyList(
              days: days,
              data: data,
              today: today,
              tempUnit: settings.tempUnit,
              sky: sky,
            ),
        ],
      ),
    );
  }
}

/// 超过 7 天时改为纵向列表：每天一行（日期、天气、降水概率、高低温区间条），
/// 避免 15 列挤在一行放不下，同时 15 天都能直接滚动看到。
class _LongRangeDailyList extends StatelessWidget {
  const _LongRangeDailyList({
    required this.days,
    required this.data,
    required this.today,
    required this.tempUnit,
    required this.sky,
  });

  final List<DailyPoint> days;
  final WeatherData data;
  final DateTime today;
  final TempUnit tempUnit;
  final SkyStyle sky;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final highs = <double>[];
    final lows = <double>[];
    for (final d in days) {
      highs.add(Fmt.convertTemp(d.tempMax ?? d.tempMin ?? 0, tempUnit));
      lows.add(Fmt.convertTemp(d.tempMin ?? d.tempMax ?? 0, tempUnit));
    }
    var minV = lows.reduce(math.min);
    var maxV = highs.reduce(math.max);
    if ((maxV - minV).abs() < 1) {
      maxV += 1;
      minV -= 1;
    }
    final span = maxV - minV;

    return Column(
      children: [
        for (var i = 0; i < days.length; i++) ...[
          if (i > 0)
            Divider(height: 1, indent: 10, endIndent: 10, color: scheme.outlineVariant.withValues(alpha: 0.35)),
          _buildRow(context, i, highs[i], lows[i], minV, span),
        ],
      ],
    );
  }

  Widget _buildRow(BuildContext context, int i, double high, double low, double minV, double span) {
    final scheme = Theme.of(context).colorScheme;
    final day = days[i];
    final isToday = Fmt.isSameDay(day.date, today);
    final prob = day.precipProbMax ?? 0;
    final rainColor = const Color(0xFF3B8FE8);

    return InkWell(
      onTap: () => showDailyDetailSheet(context, day: day, data: data, sky: sky),
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(
          children: [
            SizedBox(
              width: 46,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    Fmt.dayLabel(day.date, today),
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: isToday ? FontWeight.w800 : FontWeight.w700,
                      color: isToday ? scheme.primary : scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    '${day.date.month}/${day.date.day}',
                    style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 36,
              child: Center(child: WeatherIllustration(kind: day.kind, size: 32, animate: false)),
            ),
            const SizedBox(width: 2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    day.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: scheme.onSurface),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Icon(
                        Icons.water_drop,
                        size: 10.5,
                        color: prob >= 10 ? rainColor : scheme.onSurfaceVariant.withValues(alpha: 0.35),
                      ),
                      const SizedBox(width: 2),
                      Text(
                        '${prob.round()}%',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: prob >= 10 ? const Color(0xFF2F7AD6) : scheme.onSurfaceVariant.withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            SizedBox(
              width: 98,
              child: Row(
                children: [
                  SizedBox(
                    width: 28,
                    child: Text(
                      Fmt.temp(day.tempMin ?? day.tempMax ?? 0, tempUnit),
                      textAlign: TextAlign.right,
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: const Color(0xFF3B8FE8)),
                    ),
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: _TempRangeBar(
                      lowFraction: ((low - minV) / span).clamp(0.0, 1.0),
                      highFraction: ((high - minV) / span).clamp(0.0, 1.0),
                    ),
                  ),
                  const SizedBox(width: 5),
                  SizedBox(
                    width: 30,
                    child: Text(
                      Fmt.temp(day.tempMax ?? day.tempMin ?? 0, tempUnit),
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: const Color(0xFFF08A4B)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 2),
            Icon(Icons.chevron_right_rounded, size: 18, color: scheme.onSurfaceVariant.withValues(alpha: 0.5)),
          ],
        ),
      ),
    );
  }
}

class _TempRangeBar extends StatelessWidget {
  const _TempRangeBar({required this.lowFraction, required this.highFraction});

  final double lowFraction;
  final double highFraction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 6,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxW = constraints.maxWidth;
          final left = maxW * lowFraction;
          final width = math.max(6.0, maxW * (highFraction - lowFraction));
          return Stack(
            fit: StackFit.expand,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: scheme.onSurface.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Positioned(
                left: left.clamp(0.0, math.max(0.0, maxW - width)),
                top: 0,
                bottom: 0,
                width: math.min(width, maxW),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF3B8FE8), Color(0xFFF08A4B)]),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DayColumn extends StatelessWidget {
  const _DayColumn({
    required this.day,
    required this.isToday,
    required this.label,
    required this.onTap,
  });

  final DailyPoint day;
  final bool isToday;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final prob = day.precipProbMax ?? 0;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isToday ? FontWeight.w800 : FontWeight.w600,
                color: isToday ? scheme.primary : scheme.onSurface,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              '${day.date.month}/${day.date.day}',
              style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 5),
            WeatherIllustration(kind: day.kind, size: 34, animate: false),
            const SizedBox(height: 3),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.water_drop,
                  size: 10.5,
                  color: prob >= 10 ? const Color(0xFF3B8FE8) : scheme.onSurfaceVariant.withValues(alpha: 0.35),
                ),
                const SizedBox(width: 2),
                Text(
                  '${prob.round()}%',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: prob >= 10 ? const Color(0xFF2F7AD6) : scheme.onSurfaceVariant.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// 空气质量
// =============================================================================

class AirQualityCard extends StatelessWidget {
  const AirQualityCard({super.key, required this.data, required this.sky});

  final WeatherData data;
  final SkyStyle sky;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final air = data.air;
    if (air == null || air.isEmpty) {
      return BreezyCard(
        color: sky.card,
        borderColor: sky.cardBorder,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionTitle(icon: Icons.air_rounded, title: '空气质量'),
            const SizedBox(height: 12),
            Text('当前地区暂无空气质量数据', style: TextStyle(fontSize: 13.5, color: scheme.onSurfaceVariant)),
          ],
        ),
      );
    }

    final isCnAqi = air.usAqi == null && air.cnAqi != null;
    final aqi = air.usAqi ?? air.cnAqi ?? air.europeanAqi ?? 0;
    final level = WeatherUtils.aqiLevel(aqi);
    final levelColor = Color(level.$2);

    Widget pollutant(String name, double? value, String unit) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: scheme.onSurface.withValues(alpha: Theme.of(context).brightness == Brightness.dark ? 0.06 : 0.04),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: scheme.onSurfaceVariant)),
            const SizedBox(height: 2),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  value == null ? '—' : (value >= 100 ? value.round().toString() : value.toStringAsFixed(value < 10 ? 1 : 0)),
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: scheme.onSurface),
                ),
                const SizedBox(width: 3),
                Flexible(
                  child: Text(
                    unit,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return BreezyCard(
      color: sky.card,
      borderColor: sky.cardBorder,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle(icon: Icons.air_rounded, title: '空气质量'),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                aqi.round().toString(),
                style: TextStyle(fontSize: 42, fontWeight: FontWeight.w800, height: 0.95, color: scheme.onSurface),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(
                        color: levelColor.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        level.$1,
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: levelColor),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(isCnAqi ? 'AQI · 中国标准' : 'AQI · 美国标准', style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(level.$3, style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant, height: 1.45)),
          const SizedBox(height: 10),
          AqiScaleBar(aqi: aqi),
          const SizedBox(height: 14),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1.55,
            children: [
              pollutant('PM2.5', air.pm25, 'μg/m³'),
              pollutant('PM10', air.pm10, 'μg/m³'),
              pollutant('O₃', air.o3, 'μg/m³'),
              pollutant('NO₂', air.no2, 'μg/m³'),
              pollutant('SO₂', air.so2, 'μg/m³'),
              pollutant('CO', air.co, 'μg/m³'),
            ],
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// 日出日落与月相
// =============================================================================

class SunMoonCard extends StatelessWidget {
  const SunMoonCard({super.key, required this.data, required this.sky});

  final WeatherData data;
  final SkyStyle sky;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final today = data.today;
    final now = data.cityNow();
    double? progress;
    if (today?.sunrise != null && today?.sunset != null) {
      final total = today!.sunset!.difference(today.sunrise!).inSeconds;
      final elapsed = now.difference(today.sunrise!).inSeconds;
      if (total > 0 && elapsed >= 0 && elapsed <= total) {
        progress = elapsed / total;
      }
    }
    final moon = WeatherUtils.moonPhase(now);
    final moonFraction = moon.$1;
    final illumination = ((1 - math.cos(moonFraction * 2 * math.pi)) / 2 * 100).round();
    final moonAge = (moonFraction * 29.53);

    Widget sunStat(IconData icon, String label, String value, Color color) {
      return Expanded(
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 5),
                Text(label, style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant, fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 4),
            Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: scheme.onSurface)),
          ],
        ),
      );
    }

    return BreezyCard(
      color: sky.card,
      borderColor: sky.cardBorder,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle(icon: Icons.wb_twilight_rounded, title: '日出日落与月相'),
          const SizedBox(height: 10),
          SunArc(
            progress: progress,
            lineColor: const Color(0xFFFFB74D),
            sunColor: const Color(0xFFFF9A3D),
            horizonColor: scheme.onSurfaceVariant.withValues(alpha: 0.45),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              sunStat(Icons.wb_twilight_rounded, '日出', today?.sunrise == null ? '—' : Fmt.clock(today!.sunrise!, true),
                  const Color(0xFFFFA726)),
              sunStat(Icons.nights_stay_rounded, '日落', today?.sunset == null ? '—' : Fmt.clock(today!.sunset!, true),
                  const Color(0xFF7C6BD6)),
              sunStat(Icons.timelapse_rounded, '白昼',
                  today?.daylightSeconds == null ? '—' : Fmt.daylight(today!.daylightSeconds!), scheme.primary),
            ],
          ),
          const SizedBox(height: 14),
          Divider(color: scheme.outlineVariant.withValues(alpha: 0.5)),
          const SizedBox(height: 14),
          Row(
            children: [
              MoonPhaseIcon(fraction: moonFraction, size: 46),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${moon.$3} · 月龄 ${moonAge.toStringAsFixed(1)} 天',
                      style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: scheme.onSurface),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '月面照亮比例 $illumination%，今夜${_moonTip(moon.$2)}',
                      style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _moonTip(int phaseIndex) {
    switch (phaseIndex) {
      case 0:
        return '几乎不可见，适合观星';
      case 1:
      case 7:
        return '月光柔和，适合傍晚散步';
      case 2:
      case 6:
        return '半月当空，辨识度很高';
      case 3:
      case 5:
        return '月光明亮，适合赏月';
      default:
        return '满月当空，月色最美';
    }
  }
}

// =============================================================================
// 详细指标
// =============================================================================

class DetailsCard extends StatelessWidget {
  const DetailsCard({super.key, required this.data, required this.sky});

  final WeatherData data;
  final SkyStyle sky;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final settings = _SettingsScope.of(context);
    final cur = data.current;
    final today = data.today;

    final tempDiff = cur.apparentTemp - cur.temp;
    final diffText = tempDiff.abs() < 0.8
        ? '与实测温度相近'
        : (tempDiff < 0 ? '体感比实测低 ${tempDiff.abs().round()}°' : '体感比实测高 ${tempDiff.round()}°');
    final beaufort = WeatherUtils.beaufort(cur.windSpeed ?? 0);
    final gustBeaufort = WeatherUtils.beaufort(cur.windGusts ?? 0);
    final uv = cur.uvIndex ?? 0;
    final uvLevel = WeatherUtils.uvLevel(today?.uvMax ?? uv);

    final items = <_MetricData>[
      _MetricData(Icons.thermostat_rounded, '体感温度', Fmt.temp(cur.apparentTemp, settings.tempUnit), diffText, const Color(0xFFF08A4B)),
      _MetricData(Icons.water_drop_outlined, '相对湿度', '${cur.humidity.round()}%',
          cur.dewPoint == null ? '露点 —' : '露点 ${Fmt.temp(cur.dewPoint!, settings.tempUnit)}', const Color(0xFF3B8FE8)),
      _MetricData(Icons.air_rounded, '风速', Fmt.wind(cur.windSpeed ?? 0, settings.windUnit),
          '${WeatherUtils.windDirection(cur.windDir)} · ${beaufort.$1} 级${beaufort.$2}', const Color(0xFF22A06B)),
      _MetricData(Icons.storm_rounded, '阵风', Fmt.wind(cur.windGusts ?? 0, settings.windUnit),
          '最大 ${gustBeaufort.$1} 级${gustBeaufort.$2}', const Color(0xFF0E9AA7)),
      _MetricData(Icons.speed_rounded, '气压', cur.pressure == null ? '—' : Fmt.pressure(cur.pressure!, settings.pressureUnit),
          '海平面气压', const Color(0xFF7C6BD6)),
      _MetricData(Icons.visibility_outlined, '能见度', cur.visibility == null ? '—' : Fmt.visibility(cur.visibility!),
          '水平能见度', const Color(0xFF4C7BD9)),
      _MetricData(Icons.wb_sunny_outlined, '紫外线指数', uv.round().toString(),
          '今日最高 ${(today?.uvMax ?? uv).round()} · ${uvLevel.$1}', const Color(0xFFE0A100)),
      _MetricData(Icons.cloud_outlined, '云量', '${(cur.cloudCover ?? 0).round()}%',
          '云层覆盖率', const Color(0xFF7286A0)),
    ];

    return BreezyCard(
      color: sky.card,
      borderColor: sky.cardBorder,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle(icon: Icons.grid_view_rounded, title: '详细指标'),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              const gap = 10.0;
              final tileW = (constraints.maxWidth - gap) / 2;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final item in items)
                    SizedBox(
                      width: tileW,
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
                        decoration: BoxDecoration(
                          color: scheme.onSurface.withValues(alpha: isDark ? 0.055 : 0.035),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(item.icon, size: 15, color: item.color),
                                const SizedBox(width: 5),
                                Text(
                                  item.title,
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: scheme.onSurfaceVariant),
                                ),
                              ],
                            ),
                            const SizedBox(height: 7),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                item.value,
                                maxLines: 1,
                                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: scheme.onSurface, height: 1.1),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              item.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 11.5, color: scheme.onSurfaceVariant, height: 1.25),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MetricData {
  const _MetricData(this.icon, this.title, this.value, this.subtitle, this.color);

  final IconData icon;
  final String title;
  final String value;
  final String subtitle;
  final Color color;
}

// =============================================================================
// 生活建议
// =============================================================================

class LifeAdviceCard extends StatelessWidget {
  const LifeAdviceCard({super.key, required this.data, required this.sky});

  final WeatherData data;
  final SkyStyle sky;

  static const List<Color> _toneColors = [
    Color(0xFF3B82F6),
    Color(0xFF0EA5E9),
    Color(0xFF22A06B),
    Color(0xFFF08A24),
    Color(0xFFE0A100),
    Color(0xFF9B4DCA),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final advice = WeatherUtils.lifeAdvice(data);
    return BreezyCard(
      color: sky.card,
      borderColor: sky.cardBorder,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle(icon: Icons.lightbulb_outline_rounded, title: '生活建议'),
          const SizedBox(height: 14),
          for (var i = 0; i < advice.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SoftIcon(
                  icon: lifeAdviceIcon(advice[i].icon),
                  color: _toneColors[advice[i].tone % _toneColors.length],
                  size: 36,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        advice[i].title,
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: scheme.onSurface),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        advice[i].detail,
                        style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant, height: 1.45),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// =============================================================================
// 单日详情弹层
// =============================================================================

Future<void> showDailyDetailSheet(
  BuildContext context, {
  required DailyPoint day,
  required WeatherData data,
  required SkyStyle sky,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF141D29)
        : const Color(0xFFF7F9FC),
    builder: (context) => _DailyDetailSheet(day: day, data: data),
  );
}

class _DailyDetailSheet extends StatelessWidget {
  const _DailyDetailSheet({required this.day, required this.data});

  final DailyPoint day;
  final WeatherData data;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final settings = _SettingsScope.of(context);
    final today = data.cityNow();

    final rows = <(IconData, String, String)>[
      (Icons.thermostat_rounded, '体感温度', day.apparentMax == null
          ? '—'
          : '${Fmt.temp(day.apparentMin ?? day.apparentMax!, settings.tempUnit)} ~ ${Fmt.temp(day.apparentMax!, settings.tempUnit)}'),
      (Icons.water_drop_outlined, '降水概率', '${(day.precipProbMax ?? 0).round()}%'),
      (Icons.umbrella_outlined, '降水量', '${(day.precipSum ?? 0).toStringAsFixed(1)} mm'),
      (Icons.timelapse_rounded, '降水时长', '${(day.precipHours ?? 0).round()} 小时'),
      (Icons.air_rounded, '风速', day.windMax == null ? '—' : '${Fmt.wind(day.windMax!, settings.windUnit)} · ${WeatherUtils.windDirection(day.windDirDominant)}'),
      (Icons.storm_rounded, '阵风', day.gustMax == null ? '—' : Fmt.wind(day.gustMax!, settings.windUnit)),
      (Icons.wb_sunny_outlined, '紫外线最高', '${(day.uvMax ?? 0).round()} · ${WeatherUtils.uvLevel(day.uvMax).$1}'),
      (Icons.wb_twilight_rounded, '日出 / 日落', '${day.sunrise == null ? '—' : Fmt.clock(day.sunrise!, true)} / ${day.sunset == null ? '—' : Fmt.clock(day.sunset!, true)}'),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              WeatherIllustration(kind: day.kind, size: 72, animate: false),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${Fmt.dayLabel(day.date, today)} · ${Fmt.monthDayWeek(day.date)}',
                      style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: scheme.onSurface),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      day.label,
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: scheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          Fmt.temp(day.tempMax ?? 0, settings.tempUnit),
                          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: Color(0xFFF08A4B)),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '/ ${Fmt.temp(day.tempMin ?? 0, settings.tempUnit)}',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1B2635) : Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Column(
              children: [
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: scheme.outlineVariant.withValues(alpha: 0.45)),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      children: [
                        Icon(rows[i].$1, size: 18, color: scheme.primary),
                        const SizedBox(width: 10),
                        Text(rows[i].$2, style: TextStyle(fontSize: 13.5, color: scheme.onSurfaceVariant, fontWeight: FontWeight.w500)),
                        const Spacer(),
                        Text(rows[i].$3, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: scheme.onSurface)),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 通过 InheritedWidget 向深层卡片传递“单位设置”，避免大量参数透传。
class _SettingsScope extends InheritedWidget {
  const _SettingsScope({required this.settings, required super.child});

  final AppSettings settings;

  static AppSettings of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_SettingsScope>();
    return scope?.settings ?? const AppSettings();
  }

  @override
  bool updateShouldNotify(covariant _SettingsScope oldWidget) => oldWidget.settings != settings;
}

/// 供天气页包裹子树，注入单位设置。
class SettingsScope extends StatelessWidget {
  const SettingsScope({super.key, required this.settings, required this.child});

  final AppSettings settings;
  final Widget child;

  static AppSettings of(BuildContext context) => _SettingsScope.of(context);

  @override
  Widget build(BuildContext context) => _SettingsScope(settings: settings, child: child);
}