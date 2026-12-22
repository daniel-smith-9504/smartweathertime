import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/formatters.dart';
import '../models/app_settings.dart';
import '../models/weather.dart';

/// 逐小时预报图表的指标类型。
enum HourlyMetric { temp, rain, wind, feelsLike }

Path _smoothPath(List<Offset> pts) {
  final path = Path();
  if (pts.isEmpty) return path;
  path.moveTo(pts.first.dx, pts.first.dy);
  if (pts.length == 1) return path;
  for (var i = 0; i < pts.length - 1; i++) {
    final p0 = i == 0 ? pts[i] : pts[i - 1];
    final p1 = pts[i];
    final p2 = pts[i + 1];
    final p3 = i + 2 < pts.length ? pts[i + 2] : pts[i + 1];
    final c1 = p1 + (p2 - p0) / 6;
    final c2 = p2 - (p3 - p1) / 6;
    path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
  }
  return path;
}

void _paintLabel(Canvas canvas, String text, Offset center, TextStyle style, {double maxWidth = 80}) {
  final tp = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout(minWidth: 0, maxWidth: maxWidth);
  tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
}

// -----------------------------------------------------------------------------
// 7 天高低温走势图
// -----------------------------------------------------------------------------

class DailyRangeChart extends StatelessWidget {
  const DailyRangeChart({
    super.key,
    required this.days,
    required this.tempUnit,
    required this.highColor,
    required this.lowColor,
    required this.labelColor,
    required this.lowLabelColor,
    this.height = 104,
  });

  final List<DailyPoint> days;
  final TempUnit tempUnit;
  final Color highColor;
  final Color lowColor;
  final Color labelColor;
  final Color lowLabelColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _DailyRangePainter(
          days: days,
          tempUnit: tempUnit,
          highColor: highColor,
          lowColor: lowColor,
          labelColor: labelColor,
          lowLabelColor: lowLabelColor,
        ),
      ),
    );
  }
}

class _DailyRangePainter extends CustomPainter {
  _DailyRangePainter({
    required this.days,
    required this.tempUnit,
    required this.highColor,
    required this.lowColor,
    required this.labelColor,
    required this.lowLabelColor,
  });

  final List<DailyPoint> days;
  final TempUnit tempUnit;
  final Color highColor;
  final Color lowColor;
  final Color labelColor;
  final Color lowLabelColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (days.isEmpty) return;
    final n = days.length;
    final colW = size.width / n;

    final highs = <double>[];
    final lows = <double>[];
    for (final d in days) {
      final hi = Fmt.convertTemp(d.tempMax ?? d.tempMin ?? 0, tempUnit);
      final lo = Fmt.convertTemp(d.tempMin ?? d.tempMax ?? 0, tempUnit);
      highs.add(hi);
      lows.add(lo);
    }
    var maxV = highs.reduce(math.max);
    var minV = lows.reduce(math.min);
    if ((maxV - minV).abs() < 1) {
      maxV += 2;
      minV -= 2;
    }
    final range = maxV - minV;

    const topPad = 24.0;
    const bottomPad = 24.0;
    final plotH = size.height - topPad - bottomPad;
    double yFor(double v) => topPad + (1 - (v - minV) / range) * plotH;

    final hiPts = <Offset>[];
    final loPts = <Offset>[];
    // 高低温接近（温差很小）时，强制低温曲线与高温曲线至少相隔 minGap，
    // 避免两条曲线叠在一起、温度标签互相遮挡。
    const minGap = 18.0;
    final plotBottom = topPad + plotH;
    for (var i = 0; i < n; i++) {
      final x = colW * i + colW / 2;
      final hiY = yFor(highs[i]);
      final loY = math.min(math.max(yFor(lows[i]), hiY + minGap), plotBottom);
      hiPts.add(Offset(x, hiY));
      loPts.add(Offset(x, loY));
    }

    final hiPath = _smoothPath(hiPts);
    final loPath = _smoothPath(loPts);

    // 高低温之间的渐变填充。
    if (n > 1) {
      final band = Path.from(hiPath)..lineTo(loPts.last.dx, loPts.last.dy);
      final rev = loPts.reversed.toList();
      for (var i = 0; i < rev.length - 1; i++) {
        final p0 = i == 0 ? rev[i] : rev[i - 1];
        final p1 = rev[i];
        final p2 = rev[i + 1];
        final p3 = i + 2 < rev.length ? rev[i + 2] : rev[i + 1];
        final c1 = p1 + (p2 - p0) / 6;
        final c2 = p2 - (p3 - p1) / 6;
        band.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
      }
      band.close();
      final fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [highColor.withValues(alpha: 0.16), lowColor.withValues(alpha: 0.10)],
        ).createShader(Rect.fromLTWH(0, topPad - 8, size.width, plotH + 16));
      canvas.drawPath(band, fillPaint);
    }

    if (n > 1) {
      canvas.drawPath(
        hiPath,
        Paint()
          ..color = highColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      canvas.drawPath(
        loPath,
        Paint()
          ..color = lowColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    final hiText = TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: labelColor, height: 1.0);
    final loText = TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: lowLabelColor, height: 1.0);

    for (var i = 0; i < n; i++) {
      canvas.drawCircle(hiPts[i], 3.4, Paint()..color = highColor);
      canvas.drawCircle(hiPts[i], 1.3, Paint()..color = Colors.white.withValues(alpha: 0.9));
      canvas.drawCircle(loPts[i], 3.4, Paint()..color = lowColor);
      canvas.drawCircle(loPts[i], 1.3, Paint()..color = Colors.white.withValues(alpha: 0.9));
      _paintLabel(canvas, '${highs[i].round()}°', Offset(hiPts[i].dx, hiPts[i].dy - 13), hiText, maxWidth: colW);
      _paintLabel(canvas, '${lows[i].round()}°', Offset(loPts[i].dx, loPts[i].dy + 13), loText, maxWidth: colW);
    }
  }

  @override
  bool shouldRepaint(covariant _DailyRangePainter old) =>
      old.days != days ||
      old.tempUnit != tempUnit ||
      old.highColor != highColor ||
      old.lowColor != lowColor ||
      old.labelColor != labelColor;
}

// -----------------------------------------------------------------------------
// 24 小时曲线（温度 / 降水概率 / 风速）
// -----------------------------------------------------------------------------

class HourlyChart extends StatelessWidget {
  const HourlyChart({
    super.key,
    required this.points,
    required this.metric,
    required this.tempUnit,
    required this.windUnit,
    required this.tileWidth,
    required this.lineColor,
    required this.rainColor,
    required this.labelColor,
    required this.subLabelColor,
    required this.nowHighlight,
    this.height = 92,
  });

  final List<HourlyPoint> points;
  final HourlyMetric metric;
  final TempUnit tempUnit;
  final WindUnit windUnit;
  final double tileWidth;
  final Color lineColor;
  final Color rainColor;
  final Color labelColor;
  final Color subLabelColor;
  final Color nowHighlight;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: tileWidth * points.length,
      height: height,
      child: CustomPaint(
        painter: _HourlyPainter(
          points: points,
          metric: metric,
          tempUnit: tempUnit,
          windUnit: windUnit,
          tileWidth: tileWidth,
          lineColor: lineColor,
          rainColor: rainColor,
          labelColor: labelColor,
          subLabelColor: subLabelColor,
          nowHighlight: nowHighlight,
        ),
      ),
    );
  }
}

class _HourlyPainter extends CustomPainter {
  _HourlyPainter({
    required this.points,
    required this.metric,
    required this.tempUnit,
    required this.windUnit,
    required this.tileWidth,
    required this.lineColor,
    required this.rainColor,
    required this.labelColor,
    required this.subLabelColor,
    required this.nowHighlight,
  });

  final List<HourlyPoint> points;
  final HourlyMetric metric;
  final TempUnit tempUnit;
  final WindUnit windUnit;
  final double tileWidth;
  final Color lineColor;
  final Color rainColor;
  final Color labelColor;
  final Color subLabelColor;
  final Color nowHighlight;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    // “现在”所在列的柔和高亮。
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, tileWidth, size.height), const Radius.circular(16)),
      Paint()..color = nowHighlight,
    );

    if (metric == HourlyMetric.rain) {
      _paintRain(canvas, size);
    } else {
      _paintLine(canvas, size);
    }
  }

  void _paintLine(Canvas canvas, Size size) {
    final values = <double>[];
    for (final p in points) {
      if (metric == HourlyMetric.temp) {
        values.add(Fmt.convertTemp(p.temp ?? 0, tempUnit));
      } else if (metric == HourlyMetric.feelsLike) {
        values.add(Fmt.convertTemp(p.apparentTemp ?? p.temp ?? 0, tempUnit));
      } else {
        values.add(Fmt.convertWind(p.windSpeed ?? 0, windUnit));
      }
    }
    var maxV = values.reduce(math.max);
    var minV = values.reduce(math.min);
    if ((maxV - minV).abs() < 0.5) {
      maxV += 1;
      minV -= 1;
    }
    const top = 24.0;
    const bottom = 14.0;
    final plotH = size.height - top - bottom;
    double yFor(double v) => top + (1 - (v - minV) / (maxV - minV)) * plotH;

    final pts = <Offset>[];
    for (var i = 0; i < points.length; i++) {
      pts.add(Offset(tileWidth * i + tileWidth / 2, yFor(values[i])));
    }
    final line = _smoothPath(pts);

    // 曲线下方的渐变填充。
    final fill = Path.from(line)
      ..lineTo(pts.last.dx, size.height)
      ..lineTo(pts.first.dx, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [lineColor.withValues(alpha: 0.22), lineColor.withValues(alpha: 0.02)],
        ).createShader(Rect.fromLTWH(0, top - 8, size.width, plotH + 8)),
    );

    if (points.length > 1) {
      canvas.drawPath(
        line,
        Paint()
          ..color = lineColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    final labelStyle = TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: labelColor, height: 1.0);
    for (var i = 0; i < pts.length; i++) {
      final isNow = i == 0;
      canvas.drawCircle(pts[i], isNow ? 4.6 : 3.2, Paint()..color = lineColor);
      canvas.drawCircle(pts[i], isNow ? 2.2 : 1.2, Paint()..color = Colors.white);
      final label = (metric == HourlyMetric.temp || metric == HourlyMetric.feelsLike) ? '${values[i].round()}°' : values[i].toStringAsFixed(values[i] < 10 ? 1 : 0);
      _paintLabel(canvas, label, Offset(pts[i].dx, pts[i].dy - 14), labelStyle, maxWidth: tileWidth);
    }
  }

  void _paintRain(Canvas canvas, Size size) {
    const bottom = 8.0;
    const top = 26.0;
    final plotH = size.height - top - bottom;
    final barW = tileWidth * 0.34;
    final labelStyle = TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: labelColor, height: 1.0);

    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      final prob = (p.precipProb ?? 0).clamp(0, 100).toDouble();
      final mm = p.precip ?? 0;
      final intensity = (prob / 100).clamp(0.0, 1.0);
      final h = math.max(3.0, plotH * (0.08 + 0.92 * intensity));
      final cx = tileWidth * i + tileWidth / 2;
      final rect = Rect.fromLTWH(cx - barW / 2, size.height - bottom - h, barW, h);
      final active = prob >= 10 || mm >= 0.1;
      final color = Color.lerp(
        rainColor.withValues(alpha: 0.28),
        rainColor,
        mm > 0 ? 0.55 + 0.45 * (mm / 5).clamp(0.0, 1.0) : intensity,
      )!;
      final rrect = RRect.fromRectAndCorners(rect, topLeft: const Radius.circular(6), topRight: const Radius.circular(6));
      if (mm > 0.05) {
        // 有实际降水时加一层柔光。
        canvas.drawRRect(
          rrect.inflate(1.5),
          Paint()
            ..color = rainColor.withValues(alpha: 0.25)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
        );
      }
      canvas.drawRRect(
        rrect,
        Paint()..color = active ? color : rainColor.withValues(alpha: 0.16),
      );
      if (prob >= 5) {
        _paintLabel(canvas, '${prob.round()}%', Offset(cx, rect.top - 10), labelStyle, maxWidth: tileWidth);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _HourlyPainter old) =>
      old.points != points ||
      old.metric != metric ||
      old.tempUnit != tempUnit ||
      old.windUnit != windUnit ||
      old.lineColor != lineColor;
}

// -----------------------------------------------------------------------------
// 未来一小时 15 分钟降水柱状图
// -----------------------------------------------------------------------------

class MinutelyBars extends StatelessWidget {
  const MinutelyBars({
    super.key,
    required this.points,
    required this.barColor,
    required this.labelColor,
    this.height = 64,
  });

  final List<MinutelyPoint> points;
  final Color barColor;
  final Color labelColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _MinutelyPainter(points: points, barColor: barColor, labelColor: labelColor),
      ),
    );
  }
}

class _MinutelyPainter extends CustomPainter {
  _MinutelyPainter({required this.points, required this.barColor, required this.labelColor});

  final List<MinutelyPoint> points;
  final Color barColor;
  final Color labelColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    const labelH = 20.0;
    final plotH = size.height - labelH;
    var maxP = points.map((e) => e.precip).fold<double>(0, math.max);
    if (maxP < 0.4) maxP = 0.4;
    final n = points.length;
    final slot = size.width / n;
    final barW = math.min(slot * 0.52, 28.0);

    // 基线
    canvas.drawLine(
      Offset(0, plotH),
      Offset(size.width, plotH),
      Paint()
        ..color = labelColor.withValues(alpha: 0.18)
        ..strokeWidth = 1,
    );

    final labelStyle = TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: labelColor.withValues(alpha: 0.75));

    for (var i = 0; i < n; i++) {
      final p = points[i];
      final cx = slot * i + slot / 2;
      final frac = (p.precip / maxP).clamp(0.0, 1.0);
      final h = p.precip > 0.01 ? math.max(4.0, frac * (plotH - 8)) : 2.0;
      final rect = Rect.fromLTWH(cx - barW / 2, plotH - h, barW, h);
      final paint = Paint()
        ..color = p.precip > 0.01 ? barColor : barColor.withValues(alpha: 0.18);
      canvas.drawRRect(
        RRect.fromRectAndCorners(rect, topLeft: Radius.circular(barW / 2), topRight: Radius.circular(barW / 2)),
        paint,
      );
      // 每 2 根标注一次时间（15 分钟粒度：0、30 分钟…），首尾必标。
      if (i == 0 || i == n - 1 || (i % 2 == 0 && n <= 6)) {
        final label = i == 0 ? '现在' : '+${i * 15}分';
        _paintLabel(canvas, label, Offset(cx, plotH + labelH / 2 + 2), labelStyle, maxWidth: slot * 2.4);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MinutelyPainter old) => old.points != points || old.barColor != barColor;
}

// -----------------------------------------------------------------------------
// 日出日落轨迹
// -----------------------------------------------------------------------------

class SunArc extends StatelessWidget {
  const SunArc({
    super.key,
    required this.progress,
    required this.lineColor,
    required this.sunColor,
    required this.horizonColor,
    this.height = 92,
  });

  /// 0 = 日出，1 = 日落；null 表示当前处于夜间。
  final double? progress;
  final Color lineColor;
  final Color sunColor;
  final Color horizonColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _SunArcPainter(progress: progress, lineColor: lineColor, sunColor: sunColor, horizonColor: horizonColor),
      ),
    );
  }
}

class _SunArcPainter extends CustomPainter {
  _SunArcPainter({required this.progress, required this.lineColor, required this.sunColor, required this.horizonColor});

  final double? progress;
  final Color lineColor;
  final Color sunColor;
  final Color horizonColor;

  @override
  void paint(Canvas canvas, Size size) {
    final horizonY = size.height - 8;
    final cx = size.width / 2;
    // 弧线占满宽度，控制高度不过界。
    final rx = size.width / 2 - 4;
    final ry = math.min(horizonY - 22, rx * 0.62);

    final rect = Rect.fromCenter(center: Offset(cx, horizonY), width: rx * 2, height: ry * 2);
    final arcPath = Path()..addArc(rect, math.pi, math.pi);

    // 地平线
    final dash = Paint()
      ..color = horizonColor
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    for (var x = 0.0; x < size.width; x += 10) {
      canvas.drawLine(Offset(x, horizonY), Offset(math.min(x + 5, size.width), horizonY), dash);
    }

    // 整条弧线（虚线感渐变）
    canvas.drawPath(
      arcPath,
      Paint()
        ..color = lineColor.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );

    // 已走过的弧线高亮
    if (progress != null) {
      final p = progress!.clamp(0.0, 1.0);
      final sweep = math.pi * p;
      final done = Path()..addArc(rect, math.pi, sweep);
      canvas.drawPath(
        done,
        Paint()
          ..shader = const LinearGradient(colors: [Color(0xFFFFB74D), Color(0xFFFF7A59)]).createShader(rect)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.4
          ..strokeCap = StrokeCap.round,
      );
      final angle = math.pi + sweep;
      final sun = Offset(cx + rx * math.cos(angle), horizonY + ry * math.sin(angle));
      canvas.drawCircle(
        sun,
        16,
        Paint()
          ..shader = RadialGradient(colors: [
            sunColor.withValues(alpha: 0.55),
            sunColor.withValues(alpha: 0.0),
          ]).createShader(Rect.fromCircle(center: sun, radius: 16)),
      );
      canvas.drawCircle(sun, 6.5, Paint()..color = sunColor);
      canvas.drawCircle(sun, 3.2, Paint()..color = Colors.white.withValues(alpha: 0.75));
    }
  }

  @override
  bool shouldRepaint(covariant _SunArcPainter old) =>
      old.progress != progress || old.lineColor != lineColor || old.sunColor != sunColor;
}

// -----------------------------------------------------------------------------
// 月相图标
// -----------------------------------------------------------------------------

class MoonPhaseIcon extends StatelessWidget {
  const MoonPhaseIcon({super.key, required this.fraction, this.size = 40, this.litColor = const Color(0xFFFFE39A)});

  /// 0=新月，0.5=满月，1=新月。
  final double fraction;
  final double size;
  final Color litColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _MoonPainter(
          fraction: fraction,
          litColor: litColor,
          darkColor: scheme.onSurface.withValues(alpha: 0.16),
          ringColor: scheme.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
    );
  }
}

class _MoonPainter extends CustomPainter {
  _MoonPainter({required this.fraction, required this.litColor, required this.darkColor, required this.ringColor});

  final double fraction;
  final Color litColor;
  final Color darkColor;
  final Color ringColor;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide / 2 - 1;
    final disk = Rect.fromCircle(center: c, radius: r);
    final litPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [const Color(0xFFFFF3C9), litColor],
      ).createShader(disk);
    final darkPaint = Paint()..color = darkColor;

    canvas.drawCircle(c, r, darkPaint);

    final f = ((fraction % 1) + 1) % 1;
    final waxing = f <= 0.5;
    final g = waxing ? f : 1 - f; // 0..0.5

    Rect halfRect({required bool right}) => Rect.fromLTRB(
          right ? c.dx : c.dx - r - 2,
          c.dy - r - 2,
          right ? c.dx + r + 2 : c.dx,
          c.dy + r + 2,
        );

    canvas.save();
    canvas.clipRect(halfRect(right: waxing));
    if (g <= 0.25) {
      canvas.drawCircle(c, r, litPaint);
      final rx = r * (1 - 4 * g).clamp(0.0, 1.0);
      if (rx > 0.2) {
        canvas.drawOval(Rect.fromCenter(center: c, width: rx * 2, height: r * 2), darkPaint);
      }
    } else {
      canvas.drawCircle(c, r, litPaint);
      final rx = r * (4 * g - 1).clamp(0.0, 1.0);
      canvas.save();
      canvas.clipRect(halfRect(right: !waxing));
      canvas.drawOval(Rect.fromCenter(center: c, width: rx * 2, height: r * 2), litPaint);
      canvas.restore();
    }
    canvas.restore();

    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = ringColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant _MoonPainter old) =>
      old.fraction != fraction || old.litColor != litColor || old.darkColor != darkColor;
}

// -----------------------------------------------------------------------------
// 空气质量刻度条
// -----------------------------------------------------------------------------

class AqiScaleBar extends StatelessWidget {
  const AqiScaleBar({super.key, required this.aqi, this.height = 26});

  final double? aqi;
  final double height;

  static const List<double> _thresholds = [0, 50, 100, 150, 200, 300, 500];
  static const List<double> _positions = [0, 0.10, 0.22, 0.36, 0.52, 0.72, 1.0];
  static const List<Color> _colors = [
    Color(0xFF2BA36B),
    Color(0xFFC9B400),
    Color(0xFFF08A24),
    Color(0xFFE5484D),
    Color(0xFF9B4DCA),
    Color(0xFF7E1E2E),
  ];

  static double _positionFor(double v) {
    if (v <= _thresholds.first) return 0;
    for (var i = 0; i < _thresholds.length - 1; i++) {
      if (v <= _thresholds[i + 1]) {
        final t = (v - _thresholds[i]) / (_thresholds[i + 1] - _thresholds[i]);
        return _positions[i] + t * (_positions[i + 1] - _positions[i]);
      }
    }
    return 1.0;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: _AqiPainter(aqi: aqi)),
    );
  }
}

class _AqiPainter extends CustomPainter {
  _AqiPainter({required this.aqi});

  final double? aqi;

  @override
  void paint(Canvas canvas, Size size) {
    final barH = 8.0;
    final barRect = Rect.fromLTWH(0, size.height - barH, size.width, barH);
    final rrect = RRect.fromRectAndRadius(barRect, const Radius.circular(4));
    final colors = <Color>[];
    final stops = <double>[];
    for (var i = 0; i < AqiScaleBar._colors.length; i++) {
      colors.add(AqiScaleBar._colors[i]);
      stops.add(AqiScaleBar._positions[i]);
    }
    colors.add(AqiScaleBar._colors.last);
    stops.add(1.0);
    canvas.drawRRect(
      rrect,
      Paint()..shader = LinearGradient(colors: colors, stops: stops).createShader(barRect),
    );

    if (aqi != null) {
      final pos = AqiScaleBar._positionFor(aqi!);
      final x = pos.clamp(0.0, 1.0) * (size.width - 16) + 8;
      final c = Offset(x, size.height - barH / 2);
      canvas.drawCircle(c, 9, Paint()..color = Colors.white);
      canvas.drawCircle(
        c,
        9,
        Paint()
          ..color = Colors.black.withValues(alpha: 0.10)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
      final level = _levelColor(aqi!);
      canvas.drawCircle(c, 5.5, Paint()..color = level);
    }
  }

  Color _levelColor(double v) {
    if (v <= 50) return AqiScaleBar._colors[0];
    if (v <= 100) return AqiScaleBar._colors[1];
    if (v <= 150) return AqiScaleBar._colors[2];
    if (v <= 200) return AqiScaleBar._colors[3];
    if (v <= 300) return AqiScaleBar._colors[4];
    return AqiScaleBar._colors[5];
  }

  @override
  bool shouldRepaint(covariant _AqiPainter old) => old.aqi != aqi;
}