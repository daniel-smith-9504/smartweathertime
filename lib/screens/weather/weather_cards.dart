import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../core/breezy_levels.dart';
import '../../core/pollen.dart';
import '../../core/theme.dart';
import '../../core/weather_utils.dart';
import '../../models/app_settings.dart';
import '../../models/weather.dart';
import '../../widgets/charts.dart';
import '../../widgets/common.dart';
import '../../widgets/weather_icon.dart';
import 'weather_detail_page.dart';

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
// 天气预警（对应 Breezy 主屏 ALERT 卡片 + 预警详情）
// =============================================================================

String _alertTime(DateTime? t) => t == null ? '' : '${t.month}月${t.day}日 ${Fmt.two(t.hour)}：${Fmt.two(t.minute)}';

String _alertSeverityName(String severity) => switch (severity) {
      'extreme' => '红色预警',
      'severe' => '橙色预警',
      'moderate' => '黄色预警',
      'minor' => '蓝色预警',
      _ => '天气预警',
    };

class AlertsCard extends StatelessWidget {
  const AlertsCard({super.key, required this.alerts, required this.sky});
  final List<WeatherAlert> alerts;
  final SkyStyle sky;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final first = alerts.first;
    final color = Color(first.color);
    return BreezyCard(
      color: sky.card,
      borderColor: color.withValues(alpha: 0.55),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => showWeatherAlertsSheet(context, alerts, initialIndex: 0),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(Icons.warning_amber_rounded, color: color, size: 28),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        alerts.length > 1 ? '天气预警 · ${alerts.length} 条' : _alertSeverityName(first.severity),
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: color),
                      ),
                      const Spacer(),
                      Text(
                        _alertTime(first.startDate),
                        style: TextStyle(fontSize: 11.5, color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    first.headline,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: scheme.onSurface, height: 1.3),
                  ),
                  if (first.description != null && first.description!.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      first.description!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5, height: 1.4, color: scheme.onSurfaceVariant),
                    ),
                  ],
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}

Future<void> showWeatherAlertsSheet(BuildContext context, List<WeatherAlert> alerts, {int initialIndex = 0}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: const Color(0xFF141A1F),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (context) {
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        minChildSize: 0.42,
        maxChildSize: 0.94,
        builder: (context, controller) {
          return Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(4)),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 14, 20, 8),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, color: Color(0xFFFFC266), size: 24),
                    SizedBox(width: 8),
                    Text('天气预警', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: _kMetricFg)),
                  ],
                ),
              ),
              Expanded(
                child: ListView.separated(
                  controller: controller,
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
                  itemCount: alerts.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, i) {
                    final alert = alerts[i];
                    final color = Color(alert.color);
                    return Container(
                      padding: const EdgeInsets.fromLTRB(16, 15, 16, 16),
                      decoration: BoxDecoration(
                        color: _kMetricBg,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: color.withValues(alpha: 0.42)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                decoration: BoxDecoration(color: color.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(10)),
                                child: Text(
                                  _alertSeverityName(alert.severity),
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: color),
                                ),
                              ),
                              const Spacer(),
                              Text(_alertTime(alert.startDate), style: const TextStyle(fontSize: 12.5, color: _kMetricSub)),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(alert.headline, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: _kMetricFg, height: 1.35)),
                          if (alert.description != null && alert.description!.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Text(alert.description!, style: const TextStyle(fontSize: 14.5, height: 1.6, color: Color(0xFFD3DEE6))),
                          ],
                          if (alert.instruction != null && alert.instruction!.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Text(alert.instruction!, style: const TextStyle(fontSize: 14, height: 1.55, color: _kMetricSub)),
                          ],
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      );
    },
  );
}

// =============================================================================
// 逐小时预报（Breezy Weather：天气情况 / 风况 / 体感温度）
// =============================================================================

enum HourlyView { conditions, wind, feelsLike }

class HourlyCard extends StatefulWidget {
  const HourlyCard({super.key, required this.data, required this.sky});

  final WeatherData data;
  final SkyStyle sky;

  @override
  State<HourlyCard> createState() => _HourlyCardState();
}

class _HourlyCardState extends State<HourlyCard> {
  HourlyView _view = HourlyView.conditions;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final settings = _SettingsScope.of(context);
    final points = widget.data.upcomingHours(24);
    if (points.isEmpty) return const SizedBox.shrink();
    const tileW = 62.0;
    final metric = switch (_view) {
      HourlyView.conditions => HourlyMetric.temp,
      HourlyView.wind => HourlyMetric.wind,
      HourlyView.feelsLike => HourlyMetric.feelsLike,
    };

    return BreezyCard(
      color: widget.sky.card,
      borderColor: widget.sky.cardBorder,
      padding: const EdgeInsets.fromLTRB(16, 18, 12, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(icon: Icons.schedule_rounded, title: '逐小时预报'),
          const SizedBox(height: 14),
          ExpressivePillGroup<HourlyView>(
            values: const [HourlyView.conditions, HourlyView.wind, HourlyView.feelsLike],
            labels: const ['天气情况', '风况', '体感温度'],
            selected: _view,
            onChanged: (v) => setState(() => _view = v),
            unselectedBackground: isDark ? Colors.white.withValues(alpha: 0.09) : scheme.surfaceContainerHighest,
            unselectedForeground: isDark ? Colors.white.withValues(alpha: 0.9) : scheme.onSurfaceVariant,
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
            fontSize: 13,
          ),
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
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
                                fontWeight: i == 0 ? FontWeight.w700 : FontWeight.w500,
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
                const SizedBox(height: 4),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 360),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position: Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero).animate(anim),
                      child: child,
                    ),
                  ),
                  child: HourlyChart(
                    key: ValueKey(metric),
                    points: points,
                    metric: metric,
                    tempUnit: settings.tempUnit,
                    windUnit: settings.windUnit,
                    tileWidth: tileW,
                    lineColor: metric == HourlyMetric.wind ? const Color(0xFF57C7A0) : const Color(0xFFF2A65A),
                    rainColor: const Color(0xFF3B8FE8),
                    labelColor: scheme.onSurface,
                    subLabelColor: scheme.onSurfaceVariant,
                    nowHighlight: scheme.primary.withValues(alpha: isDark ? 0.10 : 0.06),
                  ),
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
// 多日预报（Breezy Weather 横向日期条：默认 5 列可见，可横滑查看全部 15 天）
// =============================================================================

class DailyCard extends StatefulWidget {
  const DailyCard({super.key, required this.data, required this.sky});

  final WeatherData data;
  final SkyStyle sky;

  /// 最多展示 15 天（中国天气与 Open-Meteo 均请求 15 天）。
  static const int maxDays = 15;

  @override
  State<DailyCard> createState() => _DailyCardState();
}

class _DailyCardState extends State<DailyCard> {
  bool _feelsLike = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final settings = _SettingsScope.of(context);
    final days = widget.data.daily.take(DailyCard.maxDays).toList();
    if (days.isEmpty) return const SizedBox.shrink();
    final today = widget.data.cityNow();
    final title = days.length >= DailyCard.maxDays ? '${DailyCard.maxDays} 天预报' : '${days.length} 天预报';

    return BreezyCard(
      color: widget.sky.card,
      borderColor: widget.sky.cardBorder,
      padding: const EdgeInsets.fromLTRB(14, 18, 14, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(
            icon: Icons.calendar_today_outlined,
            title: '每日预报',
            trailing: InkWell(
              onTap: () => showDailyDetailSheet(context, day: days.first, data: widget.data, sky: widget.sky),
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$title · ',
                      style: TextStyle(fontSize: 12, color: scheme.primary, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      '查看更多',
                      style: TextStyle(fontSize: 12, color: scheme.primary, fontWeight: FontWeight.w700),
                    ),
                    Icon(Icons.chevron_right_rounded, size: 17, color: scheme.primary),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          ExpressivePillGroup<bool>(
            values: const [false, true],
            labels: const ['天气情况', '体感温度'],
            selected: _feelsLike,
            onChanged: (v) => setState(() => _feelsLike = v),
            unselectedBackground: isDark ? Colors.white.withValues(alpha: 0.09) : scheme.surfaceContainerHighest,
            unselectedForeground: isDark ? Colors.white.withValues(alpha: 0.9) : scheme.onSurfaceVariant,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            fontSize: 13,
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              // 固定 5 列可见；15 天时总宽为 3 屏，可惯性横滑。
              final colW = constraints.maxWidth / 5;
              final totalW = colW * days.length;
              return Stack(
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                    clipBehavior: Clip.hardEdge,
                    child: SizedBox(
                      width: totalW,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(end: _feelsLike ? 1 : 0),
                        duration: const Duration(milliseconds: 420),
                        curve: Curves.easeOutCubic,
                        builder: (context, t, _) {
                          final geo = _DailyChartGeometry.from(days: days, tempUnit: settings.tempUnit, feels: t, colW: colW);
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  for (var i = 0; i < days.length; i++)
                                    SizedBox(
                                      width: colW,
                                      child: _dayHeader(context, days[i], today, i, colW),
                                    ),
                                ],
                              ),
                              Row(
                                children: [
                                  for (var i = 0; i < days.length; i++)
                                    SizedBox(
                                      width: colW,
                                      child: Center(
                                        child: WeatherIllustration(kind: days[i].kind, isDay: true, size: 34, animate: false),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              CustomPaint(
                                size: Size(totalW, 132),
                                painter: _DailyRangePainter(
                                  days: days,
                                  geo: geo,
                                  labelColor: scheme.onSurface,
                                  subLabelColor: scheme.onSurfaceVariant,
                                  lineHigh: isDark ? const Color(0xFFEDE3D6) : const Color(0xFFC56A2B),
                                  lineLow: isDark ? const Color(0xFF9FB0C2) : const Color(0xFF3B8FE8),
                                  gridColor: scheme.onSurface.withValues(alpha: isDark ? 0.12 : 0.10),
                                ),
                              ),
                              Row(
                                children: [
                                  for (var i = 0; i < days.length; i++)
                                    SizedBox(
                                      width: colW,
                                      child: Center(
                                        child: WeatherIllustration(
                                          kind: days[i].nightKind,
                                          isDay: false,
                                          size: 26,
                                          animate: false,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                  // 固定在卡片右侧的“标准值”标签（不随日期条滚动）。
                  Positioned.fill(
                    child: IgnorePointer(
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(end: _feelsLike ? 1 : 0),
                        duration: const Duration(milliseconds: 420),
                        curve: Curves.easeOutCubic,
                        builder: (context, t, _) {
                          final geo = _DailyChartGeometry.from(days: days, tempUnit: settings.tempUnit, feels: t, colW: colW);
                          return LayoutBuilder(
                            builder: (context, c) {
                              const iconsHeight = 34.0 + 2.0;
                              final h = 132.0;
                              return Stack(
                                children: [
                                  Positioned(
                                    right: 2,
                                    top: iconsHeight + geo.yFor(geo.normalHigh).clamp(10.0, h - 18),
                                    child: Text(
                                      '标准值',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        color: scheme.onSurfaceVariant.withValues(alpha: 0.8),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    right: 2,
                                    top: iconsHeight + geo.yFor(geo.normalLow).clamp(10.0, h - 18),
                                    child: Text(
                                      '标准值',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        color: scheme.onSurfaceVariant.withValues(alpha: 0.8),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          );
                        },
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

  Widget _dayHeader(BuildContext context, DailyPoint day, DateTime today, int i, double colW) {
    final scheme = Theme.of(context).colorScheme;
    final isToday = Fmt.isSameDay(day.date, today);
    final label = isToday ? '今天' : Fmt.dayLabel(day.date, today);
    return InkWell(
      onTap: () => showDailyDetailSheet(context, day: day, data: widget.data, sky: widget.sky),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Column(
          children: [
            Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: isToday ? scheme.primary : scheme.onSurface,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${day.date.month}/${day.date.day.toString().padLeft(2, '0')}',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _DailyChartGeometry {
  const _DailyChartGeometry({
    required this.highs,
    required this.lows,
    required this.normalHigh,
    required this.normalLow,
    required this.minV,
    required this.maxV,
    required this.colW,
    required this.height,
  });

  final List<double> highs;
  final List<double> lows;
  final double normalHigh;
  final double normalLow;
  final double minV;
  final double maxV;
  final double colW;
  final double height;

  static const double topPad = 24;
  static const double bottomPad = 22;

  factory _DailyChartGeometry.from({
    required List<DailyPoint> days,
    required TempUnit tempUnit,
    required double feels,
    required double colW,
    double height = 132,
  }) {
    double lerp(double? a, double? b, double fallback) {
      final av = Fmt.convertTemp(a ?? fallback, tempUnit);
      final bv = Fmt.convertTemp(b ?? a ?? fallback, tempUnit);
      return av + (bv - av) * feels;
    }

    final highs = <double>[];
    final lows = <double>[];
    final normHighs = <double>[];
    final normLows = <double>[];
    for (final d in days) {
      final base = d.tempMax ?? d.tempMin ?? 0;
      normHighs.add(Fmt.convertTemp(base, tempUnit));
      normLows.add(Fmt.convertTemp(d.tempMin ?? d.tempMax ?? base, tempUnit));
      highs.add(lerp(d.tempMax, d.apparentMax, base));
      lows.add(lerp(d.tempMin, d.apparentMin, d.tempMin ?? base));
    }
    var maxV = [...highs, ...normHighs].reduce(math.max);
    var minV = [...lows, ...normLows].reduce(math.min);
    if ((maxV - minV).abs() < 2) {
      maxV += 1.5;
      minV -= 1.5;
    }
    final pad = (maxV - minV) * 0.12;
    maxV += pad;
    minV -= pad;
    final normalHigh = normHighs.reduce((a, b) => a + b) / normHighs.length;
    final normalLow = normLows.reduce((a, b) => a + b) / normLows.length;
    return _DailyChartGeometry(
      highs: highs,
      lows: lows,
      normalHigh: normalHigh,
      normalLow: normalLow,
      minV: minV,
      maxV: maxV,
      colW: colW,
      height: height,
    );
  }

  double yFor(double v) {
    final plotH = height - topPad - bottomPad;
    return topPad + (1 - (v - minV) / (maxV - minV)) * plotH;
  }

  double xFor(int i) => colW * i + colW / 2;
}

class _DailyRangePainter extends CustomPainter {
  _DailyRangePainter({
    required this.days,
    required this.geo,
    required this.labelColor,
    required this.subLabelColor,
    required this.lineHigh,
    required this.lineLow,
    required this.gridColor,
  });

  final List<DailyPoint> days;
  final _DailyChartGeometry geo;
  final Color labelColor;
  final Color subLabelColor;
  final Color lineHigh;
  final Color lineLow;
  final Color gridColor;

  Path _smooth(List<Offset> pts) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    if (pts.length == 1) return path;
    for (var i = 0; i < pts.length - 1; i++) {
      final p0 = pts[i];
      final p1 = pts[i + 1];
      final midX = (p0.dx + p1.dx) / 2;
      path.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
    }
    return path;
  }

  void _dashedLine(Canvas canvas, Offset a, Offset b, Paint paint) {
    const dash = 4.0;
    const gap = 4.0;
    final total = (b - a).distance;
    final dir = (b - a) / total;
    var d = 0.0;
    while (d < total) {
      final end = math.min(d + dash, total);
      canvas.drawLine(a + dir * d, a + dir * end, paint);
      d += dash + gap;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (days.isEmpty) return;
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    // 两条常年基准虚线。
    final yH = geo.yFor(geo.normalHigh);
    final yL = geo.yFor(geo.normalLow);
    _dashedLine(canvas, Offset(4, yH), Offset(size.width - 46, yH), gridPaint);
    _dashedLine(canvas, Offset(4, yL), Offset(size.width - 46, yL), gridPaint);

    final highPts = <Offset>[];
    final lowPts = <Offset>[];
    for (var i = 0; i < days.length; i++) {
      highPts.add(Offset(geo.xFor(i), geo.yFor(geo.highs[i])));
      lowPts.add(Offset(geo.xFor(i), geo.yFor(geo.lows[i])));
    }
    final hp = _smooth(highPts);
    final lp = _smooth(lowPts);
    canvas.drawPath(
      hp,
      Paint()
        ..color = lineHigh
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      lp,
      Paint()
        ..color = lineLow
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    final dotPaint = Paint()..color = lineHigh;
    for (final p in highPts) {
      canvas.drawCircle(p, 2.2, dotPaint);
    }
    final highStyle = TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: labelColor, height: 1.0);
    final lowStyle = TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: subLabelColor, height: 1.0);
    for (var i = 0; i < days.length; i++) {
      _label(canvas, '${geo.highs[i].round()}°', Offset(highPts[i].dx, highPts[i].dy - 15), highStyle);
      _label(canvas, '${geo.lows[i].round()}°', Offset(lowPts[i].dx, lowPts[i].dy + 14), lowStyle);
    }
  }

  void _label(Canvas canvas, String text, Offset center, TextStyle style) {
    final tp = TextPainter(text: TextSpan(text: text, style: style), textDirection: TextDirection.ltr)..layout();
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _DailyRangePainter oldDelegate) => true;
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
// 单日详情：进入 Breezy 风格的「天气情况」整页（日期条、昼/夜温度、逐小时曲线、降水概率、供热度日等）
// =============================================================================

// =============================================================================
// Breezy Weather Material 3 Expressive 指标卡片网格（2 列）
// =============================================================================

const Color _kMetricBg = Color(0xFF181B1F);
const Color _kMetricFg = Color(0xFFF4F7F9);
const Color _kMetricSub = Color(0xFFAAB6C0);

class MetricGrid extends StatelessWidget {
  const MetricGrid({
    super.key,
    required this.data,
    required this.sky,
    required this.settings,
    required this.onOpen,
  });

  final WeatherData data;
  final SkyStyle sky;
  final AppSettings settings;
  final ValueChanged<DetailChart> onOpen;

  @override
  Widget build(BuildContext context) {
    final curDay = data.daily.isNotEmpty ? data.daily.first : null;
    final astro = astroInfoFor(data, curDay);
    final items = <Widget>[];
    final detailsOn = settings.isSectionVisible(WeatherSection.details);
    final today = data.today;
    final pollen = today == null ? null : data.pollenForDate(today.date);
    // 顺序对齐 Breezy 默认卡片列表：降水 → 风况 → 空气质量 → 花粉 → 湿度 → 紫外线 → 能见度 → 气压 → 太阳 → 月亮。
    if (detailsOn) {
      items.add(_PrecipitationMetricCard(data: data, onTap: () => onOpen(DetailChart.precipitation)));
      items.add(_WindMetricCard(data: data, settings: settings, onTap: () => onOpen(DetailChart.wind)));
    }
    if (settings.isSectionVisible(WeatherSection.air)) {
      items.add(_AirMetricCard(data: data, onTap: () => onOpen(DetailChart.airQuality)));
      if (pollen != null && pollen.isValid) {
        items.add(_PollenMetricCard(pollen: pollen, onTap: () => onOpen(DetailChart.pollen)));
      }
    }
    if (detailsOn) {
      items.add(_HumidityMetricCard(data: data, settings: settings, onTap: () => onOpen(DetailChart.humidity)));
      items.add(_UvMetricCard(data: data, onTap: () => onOpen(DetailChart.uv)));
      if (data.current.visibility != null) {
        items.add(_VisibilityMetricCard(data: data, onTap: () => onOpen(DetailChart.visibility)));
      }
      items.add(_PressureMetricCard(data: data, settings: settings, onTap: () => onOpen(DetailChart.pressure)));
    }
    if (settings.isSectionVisible(WeatherSection.sunMoon)) {
      items.add(_SunMetricCard(data: data, astro: astro, settings: settings, onTap: () => onOpen(DetailChart.sunMoon)));
      items.add(_MoonMetricCard(data: data, astro: astro, settings: settings, onTap: () => onOpen(DetailChart.sunMoon)));
    }
    if (items.isEmpty) return const SizedBox.shrink();

    // 保持视频中“左圆右圆、左方右圆、左花右方…”的错落节奏，
    // 每个卡片使用近似正方形尺寸，圆角卡片通过内部形状呈现圆形/花瓣形。
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 12.0;
        final w = (constraints.maxWidth - gap) / 2;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [for (final item in items) SizedBox(width: w, height: w, child: item)],
        );
      },
    );
  }
}

class _PrecipitationMetricCard extends StatelessWidget {
  const _PrecipitationMetricCard({required this.data, required this.onTap});
  final WeatherData data;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final day = data.today;
    final precip = day?.precipSum;
    final prob = day?.precipProbMax;
    final isSnow = precip != null && (day?.snowfallSum ?? 0) > 0 && (day?.rainSum ?? 0) == 0;
    final title = isSnow ? '降雪量' : '降水量';
    return _MetricCardFrame(
      onTap: onTap,
      radius: 30,
      background: _kMetricBg,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(isSnow ? Icons.ac_unit_rounded : Icons.water_drop_rounded, size: 19, color: _kMetricFg),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: _kMetricFg)),
                ),
              ],
            ),
            const Spacer(),
            if (precip == null)
              const FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('无可用数据', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: _kMetricSub)),
              )
            else
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(precip.toStringAsFixed(precip >= 10 ? 0 : 1), style: const TextStyle(fontSize: 42, height: 1.05, fontWeight: FontWeight.w800, color: _kMetricFg)),
                    const SizedBox(width: 4),
                    const Padding(padding: EdgeInsets.only(bottom: 5), child: Text('mm', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: _kMetricFg))),
                  ],
                ),
              ),
            const SizedBox(height: 6),
            Text(
              prob == null ? '今日降水概率无数据' : '今日降水概率 ${prob.round()}%',
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500, color: _kMetricSub),
            ),
          ],
        ),
      ),
    );
  }
}

class _PollenMetricCard extends StatelessWidget {
  const _PollenMetricCard({required this.pollen, required this.onTap});
  final DailyPollen pollen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primary = primaryPollen(pollen.values);
    if (primary == null) return const SizedBox.shrink();
    final color = Color(kPollenLevelColors[pollenLevelNumber(primary.index)]);
    return _MetricCardFrame(
      onTap: onTap,
      circle: true,
      background: _kMetricBg,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: (primary.index / 100).clamp(0.0, 1.0)),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, t, _) => Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(painter: _RingGaugePainter(progress: t, color: color, stroke: 8, startDeg: -215, sweepDeg: 250)),
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.local_florist_rounded, size: 18, color: _kMetricFg),
                        SizedBox(width: 5),
                        Text('花粉', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: _kMetricFg)),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      primary.kind.shortName,
                      style: const TextStyle(fontSize: 26, height: 1.08, fontWeight: FontWeight.w800, color: _kMetricFg),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      pollenLevelNameFor(primary.kind, primary.concentration),
                      style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: color),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VisibilityMetricCard extends StatelessWidget {
  const _VisibilityMetricCard({required this.data, required this.onTap});
  final WeatherData data;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final v = data.current.visibility;
    if (v == null) return const SizedBox.shrink();
    final desc = WeatherUtils.visibilityDescription(v);
    final fraction = (v / 40000).clamp(0.0, 1.0);
    final text = Fmt.visibility(v);
    final parts = text.split(' ');
    return _MetricCardFrame(
      onTap: onTap,
      radius: 30,
      background: _kMetricBg,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.visibility_rounded, size: 19, color: _kMetricFg),
                SizedBox(width: 5),
                Flexible(
                  child: Text('能见度', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: _kMetricFg)),
                ),
              ],
            ),
            const Spacer(),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(parts.first, style: const TextStyle(fontSize: 40, height: 1.05, fontWeight: FontWeight.w800, color: _kMetricFg)),
                  const SizedBox(width: 4),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Text(parts.length > 1 ? parts.sublist(1).join(' ') : '', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: _kMetricFg)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: fraction,
                      minHeight: 5,
                      backgroundColor: Colors.white.withValues(alpha: 0.08),
                      valueColor: const AlwaysStoppedAnimation(Color(0xFF6FBFD8)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(desc, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: _kMetricSub)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricCardFrame extends StatelessWidget {
  const _MetricCardFrame({required this.child, required this.onTap, this.radius = 30, this.circle = false, this.background});

  final Widget child;
  final VoidCallback onTap;
  final double radius;
  final bool circle;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      scale: 0.95,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: background ?? _kMetricBg,
          shape: circle ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: circle ? null : BorderRadius.circular(radius),
        ),
        child: ClipRRect(
          borderRadius: circle ? BorderRadius.circular(999) : BorderRadius.circular(radius),
          clipBehavior: Clip.antiAlias,
          child: child,
        ),
      ),
    );
  }
}

class _WindMetricCard extends StatelessWidget {
  const _WindMetricCard({required this.data, required this.settings, required this.onTap});

  final WeatherData data;
  final AppSettings settings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cur = data.current;
    final speed = cur.windSpeed ?? 0;
    final parts = Fmt.wind(speed, settings.windUnit).split(' ');
    final dir = WeatherUtils.windDirection(cur.windDir);
    final dirDeg = (cur.windDir ?? 0) - 90;
    return _MetricCardFrame(
      onTap: onTap,
      circle: true,
      background: _kMetricBg,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(painter: _WindCompassPainter(deg: dirDeg, bg: _kMetricBg)),
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.05), width: 1.5),
            ),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.air_rounded, size: 19, color: _kMetricFg),
                      const SizedBox(width: 5),
                      const Text('风况', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: _kMetricFg)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          parts.first,
                          style: const TextStyle(fontSize: 40, height: 1.05, fontWeight: FontWeight.w800, color: _kMetricFg),
                        ),
                        const SizedBox(width: 4),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 5),
                          child: Text(
                            parts.length > 1 ? parts.sublist(1).join(' ') : '',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: _kMetricFg),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '来自$dir',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: _kMetricSub),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WindCompassPainter extends CustomPainter {
  _WindCompassPainter({required this.deg, required this.bg});
  final double deg;
  final Color bg;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide / 2;
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: r)));
    canvas.drawCircle(c, r, Paint()..color = bg);

    // 扇形渐变（指示来风方向）
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(deg * math.pi / 180);
    final wedge = Path()
      ..moveTo(0, 0)
      ..lineTo(-r * 0.62, -r * 0.76)
      ..quadraticBezierTo(0, -r * 1.04, r * 0.62, -r * 0.76)
      ..close();
    canvas.drawPath(
      wedge,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [Color(0x1A9FB8D8), Color(0x88899CB8), Color(0x447C8FA8)],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: r)),
    );
    // 扇形里的细密颗粒纹理
    final speck = Paint()..color = Colors.white.withValues(alpha: 0.16);
    for (var i = 0; i < 90; i++) {
      final a = (i * 37.0) % 360 * math.pi / 180;
      final rr = r * (0.25 + ((i * 53) % 100) / 160);
      final x = math.cos(a) * rr * 0.55;
      final y = -r * (0.45 + 0.42 * ((i * 29) % 100) / 100);
      if (y < 0 && x.abs() < r * 0.62 * (-y / (r * 0.8)).clamp(0.2, 1.0)) {
        canvas.drawCircle(Offset(x, y), 0.8, speck);
      }
    }
    canvas.restore();

    // 同心刻度环
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: 0.06);
    canvas.drawCircle(c, r * 0.86, ring);
    canvas.drawCircle(c, r * 0.64, ring);
    canvas.drawCircle(c, r * 0.42, Paint()..style = PaintingStyle.stroke..strokeWidth = 1..color = Colors.white.withValues(alpha: 0.04));
    // 中心柔光
    canvas.drawCircle(
      c,
      r * 0.62,
      Paint()
        ..shader = RadialGradient(colors: [Colors.white.withValues(alpha: 0.07), Colors.transparent]).createShader(
          Rect.fromCircle(center: c, radius: r * 0.62),
        ),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _WindCompassPainter oldDelegate) => oldDelegate.deg != deg || oldDelegate.bg != bg;
}

class _AirMetricCard extends StatelessWidget {
  const _AirMetricCard({required this.data, required this.onTap});
  final WeatherData data;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final double? aqi = data.air?.usAqi ?? data.air?.cnAqi;
    if (aqi == null) {
      return _MetricCardFrame(
        onTap: onTap,
        circle: true,
        background: _kMetricBg,
        child: const _CircleNoData(title: '空气质量', icon: Icons.apps_rounded),
      );
    }
    final info = aqiInfo(aqi);
    final frac = (aqi / 300).clamp(0.0, 1.0);
    return _MetricCardFrame(
      onTap: onTap,
      circle: true,
      background: _kMetricBg,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: frac),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, t, _) {
          return Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(painter: _RingGaugePainter(progress: t, color: Color(info.color), stroke: 8, startDeg: -215, sweepDeg: 250)),
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.apps_rounded, size: 18, color: _kMetricFg),
                          const SizedBox(width: 5),
                          const Text('空气质量', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: _kMetricFg)),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        aqi.round().toString(),
                        style: const TextStyle(fontSize: 46, height: 1.05, fontWeight: FontWeight.w800, color: _kMetricFg),
                      ),
                      Text(
                        info.name,
                        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500, color: _kMetricSub),
                      ),
                    ],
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

/// 圆形指标卡片的「无可用数据」占位（不编造 0 / 默认值）。
class _CircleNoData extends StatelessWidget {
  const _CircleNoData({required this.title, required this.icon});
  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        CustomPaint(painter: _RingGaugePainter(progress: 0, color: _kMetricSub, stroke: 8, startDeg: -215, sweepDeg: 250)),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 18, color: _kMetricFg),
                    const SizedBox(width: 5),
                    Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: _kMetricFg)),
                  ],
                ),
                const SizedBox(height: 12),
                const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('无可用数据', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: _kMetricSub)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _RingGaugePainter extends CustomPainter {
  _RingGaugePainter({
    required this.progress,
    required this.color,
    this.stroke = 9,
    this.startDeg = -215,
    this.sweepDeg = 250,
    this.trackColor = const Color(0xFF2A3036),
  });

  final double progress;
  final Color color;
  final double stroke;
  final double startDeg;
  final double sweepDeg;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2 - stroke / 2 - 4;
    final rect = Rect.fromCircle(center: c, radius: radius);
    final start = startDeg * math.pi / 180;
    final sweep = sweepDeg * math.pi / 180;
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = trackColor;
    canvas.drawArc(rect, start, sweep, false, track);
    if (progress > 0.001) {
      final active = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          startAngle: start,
          endAngle: start + sweep,
          colors: [Color.lerp(color, Colors.white, 0.08) ?? color, color, Color.lerp(color, Colors.black, 0.16) ?? color],
          transform: const GradientRotation(0),
        ).createShader(rect);
      canvas.drawArc(rect, start, sweep * progress.clamp(0.0, 1.0), false, active);
    }
  }

  @override
  bool shouldRepaint(covariant _RingGaugePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color || oldDelegate.trackColor != trackColor;
}

class _HumidityMetricCard extends StatefulWidget {
  const _HumidityMetricCard({required this.data, required this.settings, required this.onTap});
  final WeatherData data;
  final AppSettings settings;
  final VoidCallback onTap;

  @override
  State<_HumidityMetricCard> createState() => _HumidityMetricCardState();
}

class _HumidityMetricCardState extends State<_HumidityMetricCard> with SingleTickerProviderStateMixin {
  late final AnimationController _wave = AnimationController(vsync: this, duration: const Duration(seconds: 7))..repeat();

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cur = widget.data.current;
    final hum = cur.humidity.clamp(0, 100).toDouble();
    final dew = cur.dewPoint ?? dewPointApprox(cur.temp, cur.humidity);
    return _MetricCardFrame(
      onTap: widget.onTap,
      radius: 30,
      background: _kMetricBg,
      child: AnimatedBuilder(
        animation: _wave,
        builder: (context, _) {
          return Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(
                painter: _HumidityWavePainter(
                  level: (0.18 + hum / 100 * 0.72).clamp(0.2, 0.92),
                  phase: _wave.value * math.pi * 2,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.water_drop_outlined, size: 19, color: _kMetricFg),
                        const SizedBox(width: 5),
                        const Flexible(
                          child: Text(
                            '相对湿度',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: _kMetricFg),
                          ),
                        ),
                      ],
                    ),
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomLeft,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.bottomLeft,
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(end: hum),
                            duration: const Duration(milliseconds: 900),
                            curve: Curves.easeOutCubic,
                            builder: (context, v, _) => Text(
                              '${v.round()}%',
                              style: const TextStyle(fontSize: 42, height: 1.05, fontWeight: FontWeight.w800, color: Colors.white),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDDD7F5).withValues(alpha: 0.92),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                dew == null ? '—' : Fmt.temp(dew, widget.settings.tempUnit),
                                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Color(0xFF3A3560)),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Flexible(
                          child: Text(
                            '露点',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _HumidityWavePainter extends CustomPainter {
  _HumidityWavePainter({required this.level, required this.phase});
  final double level;
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final topY = h * (1 - level);
    final rect = Rect.fromLTWH(0, 0, w, h);
    // 背层波浪
    final back = Path()..moveTo(0, topY);
    for (double x = 0; x <= w; x += 4) {
      final y = topY + math.sin((x / w) * math.pi * 2.4 + phase * 0.8) * (h * 0.025);
      back.lineTo(x, y);
    }
    back
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      back,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [const Color(0xFF8474CC).withValues(alpha: 0.55), const Color(0xFF5C5AA8).withValues(alpha: 0.55)],
        ).createShader(rect),
    );
    // 前层波浪
    final front = Path()..moveTo(0, topY + 4);
    for (double x = 0; x <= w; x += 4) {
      final y = topY + 4 + math.sin((x / w) * math.pi * 2.0 - phase) * (h * 0.03);
      front.lineTo(x, y);
    }
    front
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      front,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF8576D2), Color(0xFF6C63B8), Color(0xFF5D59A6)],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _HumidityWavePainter oldDelegate) =>
      oldDelegate.level != level || oldDelegate.phase != phase;
}

class _PressureMetricCard extends StatelessWidget {
  const _PressureMetricCard({required this.data, required this.settings, required this.onTap});
  final WeatherData data;
  final AppSettings settings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = data.current.pressure;
    if (p == null) {
      return _MetricCardFrame(
        onTap: onTap,
        circle: true,
        background: _kMetricBg,
        child: const _CircleNoData(title: '气压', icon: Icons.speed_rounded),
      );
    }
    final frac = ((p - 950) / 100).clamp(0.0, 1.0);
    final converted = Fmt.pressure(p, settings.pressureUnit);
    final parts = converted.split(' ');
    return _MetricCardFrame(
      onTap: onTap,
      circle: true,
      background: _kMetricBg,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: frac),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, t, _) {
          return Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(
                painter: _RingGaugePainter(
                  progress: t,
                  color: const Color(0xFF3B7C86),
                  stroke: 11,
                  startDeg: 130,
                  sweepDeg: 280,
                  trackColor: const Color(0xFF1D3036),
                ),
              ),
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.speed_rounded, size: 19, color: _kMetricFg),
                          SizedBox(width: 5),
                          Text('气压', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: _kMetricFg)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        parts.first,
                        style: const TextStyle(fontSize: 38, height: 1.05, fontWeight: FontWeight.w800, color: _kMetricFg),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        parts.length > 1 ? parts.sublist(1).join(' ') : Fmt.pressureUnitLabel(settings.pressureUnit),
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _kMetricFg),
                      ),
                    ],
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

class _UvMetricCard extends StatelessWidget {
  const _UvMetricCard({required this.data, required this.onTap});
  final WeatherData data;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final uv = data.current.uvIndex;
    if (uv == null) {
      return PressableScale(
        onTap: onTap,
        scale: 0.95,
        child: CustomPaint(
          painter: _FlowerPainter(),
          child: const Padding(
            padding: EdgeInsets.fromLTRB(26, 34, 26, 34),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _UvTitle(),
                  SizedBox(height: 14),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('无可用数据', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: _kMetricSub)),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    final lvl = WeatherUtils.uvLevel(uv);
    return PressableScale(
      onTap: onTap,
      scale: 0.95,
      child: CustomPaint(
        painter: _FlowerPainter(),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 18),
          child: Center(
            // 小屏或系统字体放大时整体等比缩小，避免卡片内部纵向溢出。
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const _UvTitle(),
                  const SizedBox(height: 2),
                  TweenAnimationBuilder<double>(
                    tween: Tween(end: uv),
                    duration: const Duration(milliseconds: 800),
                    curve: Curves.easeOutCubic,
                    builder: (context, v, _) => Text(
                      v.round().toString(),
                      style: const TextStyle(fontSize: 38, height: 1.04, fontWeight: FontWeight.w800, color: _kMetricFg),
                    ),
                  ),
                  Text(
                    lvl.$1,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _kMetricFg),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: 112,
                    height: 20,
                    child: CustomPaint(painter: _UvDotsPainter(uv: uv)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _UvTitle extends StatelessWidget {
  const _UvTitle();
  @override
  Widget build(BuildContext context) {
    return const FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.wb_sunny_outlined, size: 16, color: _kMetricFg),
          SizedBox(width: 4),
          Text('紫外线指数', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: _kMetricFg)),
        ],
      ),
    );
  }
}

class _FlowerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide / 2 * 0.99;
    final path = Path();
    const lobes = 12;
    const steps = 180;
    for (var i = 0; i <= steps; i++) {
      final a = i / steps * math.pi * 2;
      // 圆润的花瓣轮廓：在 0.86r ~ 0.94r 之间平滑起伏，保证文字和圆点都落在形状内。
      final rr = r * (0.90 + 0.04 * math.cos(a * lobes));
      final p = Offset(c.dx + math.cos(a) * rr, c.dy + math.sin(a) * rr);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = _kMetricBg);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Colors.white.withValues(alpha: 0.05),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _UvDotsPainter extends CustomPainter {
  _UvDotsPainter({required this.uv});
  final double uv;

  @override
  void paint(Canvas canvas, Size size) {
    const colors = [
      Color(0xFF43D67B),
      Color(0xFFF2D21B),
      Color(0xFFF2A31B),
      Color(0xFFEF5B38),
      Color(0xFFEF2F69),
      Color(0xFFB52BC4),
      Color(0xFF7A4CD6),
    ];
    final activeIdx = uv < 3 ? 0 : (uv < 6 ? 1 : (uv < 8 ? 2 : (uv < 11 ? 3 : 4)));
    const n = 7;
    final step = size.width / (n + 1);
    for (var i = 0; i < n; i++) {
      final t = (i + 1) / (n + 1);
      final x = step * (i + 1);
      // 轻微向下弯的弧线，所有点都在卡片内部。
      final y = 5 + math.sin(math.pi * t) * 10;
      final p = Offset(x, y);
      final active = i == activeIdx;
      if (active) canvas.drawCircle(p, 8, Paint()..color = colors[i].withValues(alpha: 0.28));
      canvas.drawCircle(p, active ? 5.4 : 4.0, Paint()..color = colors[i].withValues(alpha: active ? 1 : 0.34));
    }
  }

  @override
  bool shouldRepaint(covariant _UvDotsPainter oldDelegate) => oldDelegate.uv != uv;
}

class _SunMetricCard extends StatelessWidget {
  const _SunMetricCard({required this.data, required this.astro, required this.settings, required this.onTap});
  final WeatherData data;
  final AstroInfo astro;
  final AppSettings settings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final sr = astro.sunrise;
    final ss = astro.sunset;
    if (sr == null || ss == null) {
      return _MetricCardFrame(
        onTap: onTap,
        radius: 30,
        background: _kMetricBg,
        child: const _RectNoData(title: '太阳', icon: Icons.wb_sunny_outlined),
      );
    }
    final now = DateTime.now();
    double progress;
    if (now.isBefore(sr)) {
      progress = 0.04;
    } else if (now.isAfter(ss)) {
      progress = 0.96;
    } else {
      progress = now.difference(sr).inSeconds / ss.difference(sr).inSeconds;
    }
    return _MetricCardFrame(
      onTap: onTap,
      radius: 30,
      background: _kMetricBg,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.wb_sunny_outlined, size: 19, color: _kMetricFg),
                SizedBox(width: 6),
                Text('太阳', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: _kMetricFg)),
              ],
            ),
            Expanded(
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: progress.clamp(0.02, 0.98)),
                duration: const Duration(milliseconds: 1100),
                curve: Curves.easeOutCubic,
                builder: (context, p, _) => CustomPaint(
                  size: const Size(double.infinity, double.infinity),
                  painter: _SunMoonCardPainter(progress: p, isSun: true),
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(Fmt.clock(sr, true), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: _kMetricFg)),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(Fmt.clock(ss, true), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: _kMetricFg)),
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

/// 矩形指标卡片的「无可用数据」占位。
class _RectNoData extends StatelessWidget {
  const _RectNoData({required this.title, required this.icon});
  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 19, color: _kMetricFg),
              const SizedBox(width: 6),
              Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: _kMetricFg)),
            ],
          ),
          const Expanded(
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('无可用数据', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: _kMetricSub)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MoonMetricCard extends StatelessWidget {
  const _MoonMetricCard({required this.data, required this.astro, required this.settings, required this.onTap});
  final WeatherData data;
  final AstroInfo astro;
  final AppSettings settings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final rise = astro.moonrise;
    final set = astro.moonset;
    if (rise == null || set == null) {
      return _MetricCardFrame(
        onTap: onTap,
        radius: 30,
        background: _kMetricBg,
        child: const _RectNoData(title: '月亮', icon: Icons.nightlight_outlined),
      );
    }
    final now = DateTime.now();
    double progress;
    if (now.isBefore(rise)) {
      progress = 0.08;
    } else if (now.isAfter(set)) {
      progress = 0.94;
    } else {
      progress = now.difference(rise).inSeconds / math.max(1, set.difference(rise).inSeconds);
    }
    return _MetricCardFrame(
      onTap: onTap,
      radius: 30,
      background: _kMetricBg,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.nightlight_outlined, size: 18, color: _kMetricFg),
                SizedBox(width: 6),
                Text('月亮', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: _kMetricFg)),
              ],
            ),
            Expanded(
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: progress.clamp(0.04, 0.96)),
                duration: const Duration(milliseconds: 1100),
                curve: Curves.easeOutCubic,
                builder: (context, p, _) => CustomPaint(
                  size: const Size(double.infinity, double.infinity),
                  painter: _SunMoonCardPainter(progress: p, isSun: false, fraction: astro.phaseFraction),
                ),
              ),
            ),
            LayoutBuilder(
              builder: (context, constraints) {
                final riseText = FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(Fmt.clock(rise, true), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: _kMetricFg)),
                );
                final setText = FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(Fmt.clock(set, true), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: _kMetricFg)),
                );
                final phase = Text(
                  astro.phaseName,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: _kMetricSub),
                );
                // 320dp 等超窄屏：月升月落与月相拆成两行，避免横向挤压溢出。
                if (constraints.maxWidth < 128) {
                  return Column(
                    children: [
                      Row(
                        children: [
                          Expanded(child: riseText),
                          const SizedBox(width: 6),
                          Expanded(child: setText),
                        ],
                      ),
                      const SizedBox(height: 1),
                      SizedBox(height: 14, child: FittedBox(fit: BoxFit.scaleDown, child: phase)),
                    ],
                  );
                }
                return Row(
                  children: [
                    Flexible(child: riseText),
                    Expanded(child: phase),
                    Flexible(child: setText),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SunMoonCardPainter extends CustomPainter {
  _SunMoonCardPainter({required this.progress, required this.isSun, this.fraction = 0.5});
  final double progress;
  final bool isSun;
  final double fraction;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final baseY = h - 4;
    final r = math.min(w * 0.46, h * 0.92);
    final c = Offset(w / 2, baseY);
    final rect = Rect.fromCircle(center: c, radius: r);
    // 地平虚线
    final dash = Paint()
      ..color = Colors.white.withValues(alpha: 0.18)
      ..strokeWidth = 1;
    for (double x = 4; x < w; x += 8) {
      canvas.drawLine(Offset(x, baseY), Offset(x + 4, baseY), dash);
    }
    // 弧线（从左到右的上半圆；Flutter 角度顺时针为正，π→2π 才是地平线以上的拱形）
    canvas.drawArc(
      rect,
      math.pi,
      math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isSun ? 3.2 : 2.2
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: isSun
              ? [const Color(0xFF8A5D18), const Color(0xFFF6C453), const Color(0xFFE7A93B)]
              : [const Color(0xFF3F4E60), const Color(0xFF9FB4CB), const Color(0xFF5E7085)],
        ).createShader(rect),
    );
    // 弧下淡淡填充
    final fill = Path()..arcTo(rect, math.pi, math.pi, false)..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = RadialGradient(
          colors: [
            (isSun ? const Color(0xFFFFC94D) : const Color(0xFF8FA5BD)).withValues(alpha: 0.11),
            Colors.transparent,
          ],
        ).createShader(rect),
    );
    final angle = math.pi - progress.clamp(0.0, 1.0) * math.pi;
    final pos = Offset(c.dx + math.cos(angle) * r, c.dy - math.sin(angle) * r);
    if (isSun) {
      canvas.drawCircle(pos, 14, Paint()..color = const Color(0xFFF6B93B).withValues(alpha: 0.22));
      canvas.drawCircle(pos, 9, Paint()..color = const Color(0xFFF7BC3F));
      canvas.drawCircle(pos, 5.5, Paint()..color = const Color(0xFFFFE082));
    } else {
      canvas.drawCircle(pos, 12, Paint()..color = const Color(0xFFB8C9DC).withValues(alpha: 0.16));
      canvas.drawCircle(pos, 7, Paint()..color = const Color(0xFFD9E5F2));
      canvas.drawCircle(pos + const Offset(2.6, -1.4), 5.6, Paint()..color = _kMetricBg);
    }
  }

  @override
  bool shouldRepaint(covariant _SunMoonCardPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.isSun != isSun;
}

Future<void> showDailyDetailSheet(
  BuildContext context, {
  required DailyPoint day,
  required WeatherData data,
  required SkyStyle sky,
  DetailChart chart = DetailChart.conditions,
}) {
  final settings = _SettingsScope.of(context);
  var index = data.daily.indexWhere((d) => Fmt.isSameDay(d.date, day.date));
  if (index < 0) index = 0;
  return openWeatherDetail(
    context,
    data: data,
    settings: settings,
    initialDayIndex: index,
    initialChart: chart,
  );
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