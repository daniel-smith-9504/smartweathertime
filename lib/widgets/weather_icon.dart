import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/weather.dart';

/// 程序化绘制的天气插画（太阳、云、雨、雪、雷暴、月相……），无需任何图片资源。
/// 开启 [animate] 后会有缓慢旋转的日光、飘落的雨雪与闪烁的闪电。
class WeatherIllustration extends StatefulWidget {
  const WeatherIllustration({
    super.key,
    required this.kind,
    this.isDay = true,
    this.size = 96,
    this.animate = true,
  });

  final WeatherKind kind;
  final bool isDay;
  final double size;
  final bool animate;

  @override
  State<WeatherIllustration> createState() => _WeatherIllustrationState();
}

class _WeatherIllustrationState extends State<WeatherIllustration> with SingleTickerProviderStateMixin {
  AnimationController? _controller;

  @override
  void initState() {
    super.initState();
    if (widget.animate) {
      _controller = AnimationController(vsync: this, duration: const Duration(seconds: 8))..repeat();
    }
  }

  @override
  void didUpdateWidget(covariant WeatherIllustration oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate && _controller == null) {
      _controller = AnimationController(vsync: this, duration: const Duration(seconds: 8))..repeat();
    } else if (!widget.animate && _controller != null) {
      _controller!.dispose();
      _controller = null;
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final painter = _WeatherPainter(kind: widget.kind, isDay: widget.isDay);
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: _controller == null
          ? CustomPaint(painter: painter..progress = 0.12)
          : AnimatedBuilder(
              animation: _controller!,
              builder: (context, _) => CustomPaint(painter: painter..progress = _controller!.value),
            ),
    );
  }
}

class _WeatherPainter extends CustomPainter {
  _WeatherPainter({required this.kind, required this.isDay});

  final WeatherKind kind;
  final bool isDay;
  double progress = 0;

  /// 时间（秒，0~8 循环）。
  double get _t => progress * 8.0;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    final scale = size.shortestSide / 100.0;
    canvas.scale(scale, scale);
    canvas.translate((size.width / scale - 100) / 2, (size.height / scale - 100) / 2);

    switch (kind) {
      case WeatherKind.clear:
        if (isDay) {
          _drawSun(canvas, const Offset(50, 50), 19, rays: true);
        } else {
          _drawMoon(canvas, const Offset(50, 48), 24, crescent: true);
          _drawStars(canvas, const [Offset(20, 26), Offset(82, 30), Offset(76, 76), Offset(24, 74)]);
        }
      case WeatherKind.partlyCloudy:
        if (isDay) {
          _drawSun(canvas, const Offset(35, 34), 15, rays: true);
        } else {
          _drawMoon(canvas, const Offset(35, 33), 17, crescent: true);
          _drawStars(canvas, const [Offset(14, 20), Offset(66, 18), Offset(86, 46)]);
        }
        _drawCloud(canvas, const Offset(54, 58), 58, brightness: 1.0);
      case WeatherKind.cloudy:
        _drawCloud(canvas, const Offset(60, 42), 46, brightness: 0.82, opacity: 0.85);
        _drawCloud(canvas, const Offset(46, 56), 60, brightness: 1.0);
      case WeatherKind.overcast:
        _drawCloud(canvas, const Offset(64, 40), 50, brightness: 0.78, opacity: 0.9);
        _drawCloud(canvas, const Offset(42, 56), 60, brightness: 0.93);
        _drawCloud(canvas, const Offset(70, 68), 34, brightness: 0.86, opacity: 0.92);
      case WeatherKind.fog:
        _drawCloud(canvas, const Offset(50, 38), 56, brightness: 0.95);
        _drawFogLines(canvas);
      case WeatherKind.drizzle:
        _drawCloud(canvas, const Offset(50, 40), 60, brightness: 0.96);
        _drawRain(canvas, count: 5, seedY: 52, length: 4.2, spread: 30);
      case WeatherKind.rain:
        _drawCloud(canvas, const Offset(50, 38), 62, brightness: 0.9);
        _drawRain(canvas, count: 7, seedY: 52, length: 7.5, spread: 36);
      case WeatherKind.heavyRain:
        _drawCloud(canvas, const Offset(50, 36), 64, brightness: 0.74);
        _drawRain(canvas, count: 10, seedY: 50, length: 10, spread: 42, speed: 1.5);
      case WeatherKind.snow:
        _drawCloud(canvas, const Offset(50, 38), 60, brightness: 0.98);
        _drawSnow(canvas, count: 6, seedY: 54, spread: 32);
      case WeatherKind.sleet:
        _drawCloud(canvas, const Offset(50, 38), 60, brightness: 0.92);
        _drawRain(canvas, count: 4, seedY: 52, length: 6, spread: 30);
        _drawSnow(canvas, count: 3, seedY: 56, spread: 36, offset: 0.4);
      case WeatherKind.thunder:
        _drawCloud(canvas, const Offset(50, 36), 64, brightness: 0.7);
        _drawRain(canvas, count: 5, seedY: 54, length: 6.5, spread: 44);
        _drawLightning(canvas);
      case WeatherKind.hail:
        _drawCloud(canvas, const Offset(50, 36), 62, brightness: 0.78);
        _drawHail(canvas);
    }
    canvas.restore();
  }

  // ---------------------------------------------------------------------------
  // 太阳
  // ---------------------------------------------------------------------------

  void _drawSun(Canvas canvas, Offset c, double r, {bool rays = true}) {
    // 光晕
    final glow = Paint()
      ..shader = RadialGradient(colors: [
        const Color(0xFFFFE08A).withValues(alpha: 0.55),
        const Color(0xFFFFD25A).withValues(alpha: 0.0),
      ]).createShader(Rect.fromCircle(center: c, radius: r * 2.1));
    canvas.drawCircle(c, r * 2.1, glow);

    if (rays) {
      final rayPaint = Paint()
        ..color = const Color(0xFFFFC83D)
        ..strokeWidth = r * 0.26
        ..strokeCap = StrokeCap.round;
      final rotation = _t * (math.pi / 16);
      for (var i = 0; i < 8; i++) {
        final a = rotation + i * math.pi / 4;
        // 长短射线交替，更有呼吸感。
        final pulse = 0.5 + 0.5 * math.sin(_t * 1.6 + i * 0.9);
        final inner = r * 1.42;
        final outer = r * (1.78 + 0.16 * pulse);
        canvas.drawLine(
          c + Offset(math.cos(a), math.sin(a)) * inner,
          c + Offset(math.cos(a), math.sin(a)) * outer,
          rayPaint,
        );
      }
    }

    final core = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.3, -0.35),
        colors: [Color(0xFFFFE680), Color(0xFFFFBE2E)],
      ).createShader(Rect.fromCircle(center: c, radius: r));
    canvas.drawCircle(c, r, core);
  }

  // ---------------------------------------------------------------------------
  // 月亮与星星
  // ---------------------------------------------------------------------------

  void _drawMoon(Canvas canvas, Offset c, double r, {bool crescent = true}) {
    final glow = Paint()
      ..shader = RadialGradient(colors: [
        const Color(0xFFFFF0B8).withValues(alpha: 0.45),
        const Color(0xFFFFF0B8).withValues(alpha: 0.0),
      ]).createShader(Rect.fromCircle(center: c, radius: r * 1.9));
    canvas.drawCircle(c, r * 1.9, glow);

    final full = Path()..addOval(Rect.fromCircle(center: c, radius: r));
    Path path = full;
    if (crescent) {
      final cut = Path()
        ..addOval(Rect.fromCircle(center: c + Offset(r * 0.52, -r * 0.30), radius: r * 0.86));
      path = Path.combine(PathOperation.difference, full, cut);
    }
    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFF6D5), Color(0xFFFFD976)],
      ).createShader(Rect.fromCircle(center: c, radius: r));
    canvas.drawPath(path, paint);
  }

  void _drawStars(Canvas canvas, List<Offset> stars) {
    for (var i = 0; i < stars.length; i++) {
      final twinkle = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(_t * 2.2 + i * 1.7));
      final p = Paint()..color = Colors.white.withValues(alpha: twinkle);
      final o = stars[i];
      final s = 2.4 + (i % 2) * 1.2;
      final path = Path()
        ..moveTo(o.dx, o.dy - s * 1.8)
        ..quadraticBezierTo(o.dx, o.dy, o.dx + s * 1.8, o.dy)
        ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy + s * 1.8)
        ..quadraticBezierTo(o.dx, o.dy, o.dx - s * 1.8, o.dy)
        ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy - s * 1.8)
        ..close();
      canvas.drawPath(path, p);
    }
  }

  // ---------------------------------------------------------------------------
  // 云
  // ---------------------------------------------------------------------------

  /// 以 [c] 为云朵中心绘制一朵云，[width] 约为云宽度（100 坐标系内），[brightness] 越低越灰暗。
  void _drawCloud(Canvas canvas, Offset c, double width, {double brightness = 1.0, double opacity = 1.0}) {
    final k = width / 76.0; // 基准尺寸：x ∈ [-38, 38]
    final top = Color.lerp(const Color(0xFFC9D8E8), Colors.white, (brightness - 0.6).clamp(0.0, 1.0) / 0.4)!;
    final bottomColor = Color.lerp(const Color(0xFF9BB4CF), const Color(0xFFD5E3F2), (brightness - 0.6).clamp(0.0, 1.0) / 0.4)!;

    Offset p(double x, double y) => Offset(c.dx + x * k, c.dy + y * k);

    final bounds = Rect.fromPoints(p(-40, -32), p(40, 26));
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [top.withValues(alpha: opacity), bottomColor.withValues(alpha: opacity)],
      ).createShader(bounds);

    canvas.drawCircle(p(-8, -2), 19 * k, paint);
    canvas.drawCircle(p(12, -9), 15.5 * k, paint);
    canvas.drawCircle(p(-25, 7), 13.5 * k, paint);
    canvas.drawCircle(p(25, 7), 12.5 * k, paint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromPoints(p(-37, 0), p(37, 21)),
        Radius.circular(10.5 * k),
      ),
      paint,
    );
    // 底部柔和阴影，增加体积感。
    final shade = Paint()
      ..color = const Color(0xFF8FA9C6).withValues(alpha: 0.22 * opacity)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 2.2 * k);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromPoints(p(-30, 14), p(30, 21)),
        Radius.circular(6 * k),
      ),
      shade,
    );
  }

  // ---------------------------------------------------------------------------
  // 雨 / 雪 / 冰雹 / 闪电 / 雾
  // ---------------------------------------------------------------------------

  void _drawRain(Canvas canvas, {required int count, required double seedY, required double length, required double spread, double speed = 1.0}) {
    final paint = Paint()
      ..strokeWidth = 3.1
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < count; i++) {
      final phase = (i * 0.37 + _t * 0.42 * speed) % 1.0;
      final x = 50 + (i / (count - 1).clamp(1, 99) - 0.5) * spread + ((i % 2) * 3 - 1.5);
      final y = seedY + phase * 26;
      final fade = math.sin(math.pi * phase).clamp(0.0, 1.0);
      final color = Color.lerp(const Color(0xFF8FD0FF), const Color(0xFF2F7FE0), phase)!;
      paint.color = color.withValues(alpha: 0.35 + 0.65 * fade);
      canvas.drawLine(Offset(x, y), Offset(x - length * 0.28, y + length), paint);
    }
  }

  void _drawSnow(Canvas canvas, {required int count, required double seedY, required double spread, double offset = 0}) {
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < count; i++) {
      final phase = (i * 0.41 + offset + _t * 0.2) % 1.0;
      final x = 50 + (i / (count - 1).clamp(1, 99) - 0.5) * spread + math.sin((phase + i) * math.pi * 2) * 2.5;
      final y = seedY + phase * 28;
      final fade = math.sin(math.pi * phase).clamp(0.0, 1.0);
      paint.color = Colors.white.withValues(alpha: 0.35 + 0.65 * fade);
      final o = Offset(x, y);
      final r = 2.6;
      final rot = _t * 0.8 + i;
      for (var a = 0; a < 3; a++) {
        final ang = rot + a * math.pi / 3;
        canvas.drawLine(o - Offset(math.cos(ang), math.sin(ang)) * r, o + Offset(math.cos(ang), math.sin(ang)) * r, paint);
      }
    }
  }

  void _drawHail(Canvas canvas) {
    final paint = Paint()..color = const Color(0xFFE8F4FF);
    for (var i = 0; i < 7; i++) {
      final phase = (i * 0.29 + _t * 0.55) % 1.0;
      final x = 50 + (i / 6 - 0.5) * 38 + ((i % 2) * 4 - 2);
      final y = 50 + phase * 32;
      final fade = math.sin(math.pi * phase).clamp(0.0, 1.0);
      paint.color = const Color(0xFFE8F4FF).withValues(alpha: 0.3 + 0.7 * fade);
      canvas.drawCircle(Offset(x, y), 2.6, paint);
    }
  }

  void _drawLightning(Canvas canvas) {
    final flash = 0.45 + 0.55 * (0.5 + 0.5 * math.sin(_t * 5.2));
    final path = Path()
      ..moveTo(54, 42)
      ..lineTo(42, 62)
      ..lineTo(51, 62)
      ..lineTo(45, 86)
      ..lineTo(66, 58)
      ..lineTo(56, 58)
      ..lineTo(63, 42)
      ..close();
    final glow = Paint()
      ..color = const Color(0xFFFFE066).withValues(alpha: 0.5 * flash)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawPath(path, glow);
    final fill = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFF3A8), Color(0xFFFFC21A)],
      ).createShader(const Rect.fromLTWH(40, 42, 28, 46));
    canvas.drawPath(path, fill);
    final edge = Paint()
      ..color = const Color(0xFFFFFBE0).withValues(alpha: flash)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, edge);
  }

  void _drawFogLines(Canvas canvas) {
    final paint = Paint()
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.88);
    for (var i = 0; i < 3; i++) {
      final shift = math.sin(_t * 0.9 + i * 1.3) * 5;
      final y = 60.0 + i * 9.5;
      final half = (i == 1 ? 24.0 : 19.0);
      final cx = 50 + shift + (i == 1 ? -3 : 3);
      canvas.drawLine(Offset(cx - half, y), Offset(cx + half, y), paint..color = Colors.white.withValues(alpha: 0.9 - i * 0.2));
    }
  }

  @override
  bool shouldRepaint(covariant _WeatherPainter oldDelegate) =>
      oldDelegate.kind != kind || oldDelegate.isDay != isDay || oldDelegate.progress != progress;
}