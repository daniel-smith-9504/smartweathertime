import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// 程序化绘制的模拟时钟表盘。
class AnalogClock extends StatelessWidget {
  const AnalogClock({super.key, required this.time, this.size = 112, this.accent, this.showSecond = true});

  final DateTime time;
  final double size;

  /// 秒针与装饰强调色，默认主题主色。
  final Color? accent;
  final bool showSecond;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _AnalogClockPainter(
          time: time,
          accent: accent ?? scheme.primary,
          face: isDark ? const Color(0xFF1D2A3B) : Colors.white,
          rim: scheme.outlineVariant.withValues(alpha: 0.8),
          tick: scheme.onSurfaceVariant.withValues(alpha: 0.65),
          hand: scheme.onSurface,
          showSecond: showSecond,
        ),
      ),
    );
  }
}

class _AnalogClockPainter extends CustomPainter {
  _AnalogClockPainter({
    required this.time,
    required this.accent,
    required this.face,
    required this.rim,
    required this.tick,
    required this.hand,
    required this.showSecond,
  });

  final DateTime time;
  final Color accent;
  final Color face;
  final Color rim;
  final Color tick;
  final Color hand;
  final bool showSecond;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide / 2 - 1;

    // 表盘底
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [face, Color.lerp(face, accent, 0.08)!],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    // 外圈
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = rim
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    // 内圈细线
    canvas.drawCircle(
      c,
      r * 0.86,
      Paint()
        ..color = rim.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    // 刻度
    for (var i = 0; i < 60; i++) {
      final major = i % 5 == 0;
      final angle = i * math.pi / 30 - math.pi / 2;
      final outer = r * 0.86;
      final inner = r * (major ? 0.76 : 0.82);
      final paint = Paint()
        ..color = major ? hand.withValues(alpha: 0.78) : tick.withValues(alpha: 0.6)
        ..strokeWidth = major ? (i % 15 == 0 ? 3.0 : 2.2) : 1.1
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        c + Offset(math.cos(angle), math.sin(angle)) * inner,
        c + Offset(math.cos(angle), math.sin(angle)) * outer,
        paint,
      );
    }

    final hours = time.hour % 12;
    final minutes = time.minute;
    final seconds = time.second + time.millisecond / 1000;

    final hourAngle = (hours + minutes / 60) * math.pi / 6 - math.pi / 2;
    final minuteAngle = (minutes + seconds / 60) * math.pi / 30 - math.pi / 2;
    final secondAngle = seconds * math.pi / 30 - math.pi / 2;

    void drawHand(double angle, double length, double width, Color color, {double tail = 0.0, List<Shadow>? shadows}) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(angle + math.pi / 2);
      final paint = Paint()
        ..color = color
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round;
      if (shadows != null) {
        final sp = Paint()
          ..color = Colors.black.withValues(alpha: 0.16)
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5);
        canvas.drawLine(const Offset(0, 0), Offset(0, -(length) + 2.5), sp);
      }
      canvas.drawLine(Offset(0, tail), Offset(0, -length), paint);
      canvas.restore();
    }

    drawHand(hourAngle, r * 0.46, r * 0.085, hand, tail: r * 0.06, shadows: const [Shadow()]);
    drawHand(minuteAngle, r * 0.68, r * 0.06, hand, tail: r * 0.08, shadows: const [Shadow()]);
    if (showSecond) {
      drawHand(secondAngle, r * 0.74, r * 0.028, accent, tail: r * 0.18);
    }

    // 中心轴
    canvas.drawCircle(c, r * 0.075, Paint()..color = accent);
    canvas.drawCircle(c, r * 0.035, Paint()..color = face);
  }

  @override
  bool shouldRepaint(covariant _AnalogClockPainter old) =>
      old.time.second != time.second ||
      old.time.minute != time.minute ||
      old.time.hour != time.hour ||
      old.accent != accent ||
      old.face != face ||
      old.showSecond != showSecond;
}