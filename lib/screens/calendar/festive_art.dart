import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// 圣诞树节日插画：飘雪、闪烁彩灯、顶部星星与礼物盒。
class ChristmasTreeArt extends StatefulWidget {
  const ChristmasTreeArt({super.key, this.height = 230});
  final double height;

  @override
  State<ChristmasTreeArt> createState() => _ChristmasTreeArtState();
}

class _ChristmasTreeArtState extends State<ChristmasTreeArt>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 8),
  )..repeat();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (context, _) =>
              CustomPaint(painter: _ChristmasPainter(_ctrl.value)),
        ),
      ),
    );
  }
}

class _ChristmasPainter extends CustomPainter {
  _ChristmasPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;
    // 冬夜渐变背景
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0E1B2C), Color(0xFF16324A), Color(0xFF20465C)],
        ).createShader(rect),
    );
    // 柔和月光
    canvas.drawCircle(
      Offset(w * 0.82, h * 0.18),
      h * 0.22,
      Paint()
        ..shader =
            const RadialGradient(
              colors: [Color(0x55CFE8FF), Colors.transparent],
            ).createShader(
              Rect.fromCircle(
                center: Offset(w * 0.82, h * 0.18),
                radius: h * 0.22,
              ),
            ),
    );
    // 飘雪
    for (var i = 0; i < 34; i++) {
      final seed = i * 97.13;
      final speed = 0.25 + (i % 5) * 0.11;
      final y = ((seed % h) + t * h * speed * 1.6) % (h + 8) - 4;
      final x = (seed * 1.73) % w + math.sin(t * math.pi * 2 + i) * 8;
      final r = 1.1 + (i % 3) * 0.8;
      canvas.drawCircle(
        Offset(x, y),
        r,
        Paint()..color = Colors.white.withValues(alpha: 0.38 + (i % 4) * 0.12),
      );
    }
    // 雪地
    final ground = Path()
      ..moveTo(0, h * 0.84)
      ..quadraticBezierTo(w * 0.3, h * 0.78, w * 0.55, h * 0.84)
      ..quadraticBezierTo(w * 0.8, h * 0.89, w, h * 0.82)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      ground,
      Paint()..color = const Color(0xFFEDF6FF).withValues(alpha: 0.92),
    );

    // 圣诞树主体
    final cx = w * 0.5;
    final baseY = h * 0.86;
    final treeH = h * 0.66;
    final trunk = Rect.fromCenter(
      center: Offset(cx, baseY - 4),
      width: w * 0.055,
      height: h * 0.09,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(trunk, const Radius.circular(4)),
      Paint()..color = const Color(0xFF7B4B2A),
    );

    final layers = [
      (baseY - treeH * 0.04, w * 0.27, treeH * 0.32),
      (baseY - treeH * 0.26, w * 0.22, treeH * 0.30),
      (baseY - treeH * 0.48, w * 0.165, treeH * 0.28),
    ];
    for (var i = 0; i < layers.length; i++) {
      final (y, halfW, lh) = layers[i];
      final path = Path()
        ..moveTo(cx, y - lh)
        ..quadraticBezierTo(cx + halfW * 0.35, y - lh * 0.55, cx + halfW, y)
        ..quadraticBezierTo(cx + halfW * 0.5, y + lh * 0.08, cx, y + lh * 0.04)
        ..quadraticBezierTo(cx - halfW * 0.5, y + lh * 0.08, cx - halfW, y)
        ..quadraticBezierTo(cx - halfW * 0.35, y - lh * 0.55, cx, y - lh)
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..shader =
              LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xFF2F9D63).withValues(alpha: 0.98),
                  const Color(0xFF145E3B),
                ],
              ).createShader(
                Rect.fromCenter(
                  center: Offset(cx, y - lh / 2),
                  width: halfW * 2,
                  height: lh,
                ),
              ),
      );
      // 积雪装饰
      canvas.drawPath(
        Path()
          ..moveTo(cx, y - lh)
          ..quadraticBezierTo(
            cx + halfW * 0.26,
            y - lh * 0.72,
            cx + halfW * 0.48,
            y - lh * 0.48,
          )
          ..quadraticBezierTo(
            cx + halfW * 0.2,
            y - lh * 0.62,
            cx,
            y - lh * 0.78,
          )
          ..close(),
        Paint()..color = Colors.white.withValues(alpha: 0.86),
      );
    }
    // 彩灯
    final colors = [
      const Color(0xFFFFD45C),
      const Color(0xFFFF6B6B),
      const Color(0xFF6FD6FF),
      const Color(0xFFFFF3C4),
    ];
    final bulbs = <Offset>[
      Offset(cx - w * 0.12, baseY - treeH * 0.15),
      Offset(cx + w * 0.11, baseY - treeH * 0.18),
      Offset(cx - w * 0.07, baseY - treeH * 0.31),
      Offset(cx + w * 0.08, baseY - treeH * 0.35),
      Offset(cx - w * 0.13, baseY - treeH * 0.42),
      Offset(cx + w * 0.12, baseY - treeH * 0.46),
      Offset(cx - w * 0.04, baseY - treeH * 0.52),
      Offset(cx + w * 0.045, baseY - treeH * 0.6),
    ];
    for (var i = 0; i < bulbs.length; i++) {
      final pulse =
          0.55 + 0.45 * (0.5 + 0.5 * math.sin(t * math.pi * 2 * 2 + i * 1.1));
      final c = colors[i % colors.length];
      canvas.drawCircle(
        bulbs[i],
        6.5,
        Paint()..color = c.withValues(alpha: 0.22 * pulse),
      );
      canvas.drawCircle(
        bulbs[i],
        3.0,
        Paint()..color = c.withValues(alpha: 0.55 + 0.45 * pulse),
      );
    }
    // 顶部星星
    final starCenter = Offset(cx, baseY - treeH + h * 0.005);
    final starPulse = 0.8 + 0.2 * math.sin(t * math.pi * 4);
    final star = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? 10.5 * starPulse : 4.6 * starPulse;
      final a = -math.pi / 2 + i * math.pi / 5;
      final p = Offset(
        starCenter.dx + math.cos(a) * r,
        starCenter.dy + math.sin(a) * r,
      );
      if (i == 0) {
        star.moveTo(p.dx, p.dy);
      } else {
        star.lineTo(p.dx, p.dy);
      }
    }
    star.close();
    canvas.drawCircle(starCenter, 18, Paint()..color = const Color(0x55FFE082));
    canvas.drawPath(star, Paint()..color = const Color(0xFFFFD54F));

    // 礼物盒
    void gift(
      double x,
      double y,
      double gw,
      double gh,
      Color box,
      Color ribbon,
    ) {
      final r = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(x, y), width: gw, height: gh),
        const Radius.circular(4),
      );
      canvas.drawRRect(r, Paint()..color = box);
      canvas.drawRect(
        Rect.fromCenter(center: Offset(x, y), width: gw * 0.16, height: gh),
        Paint()..color = ribbon,
      );
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(x, y - gh * 0.35),
          width: gw,
          height: gh * 0.16,
        ),
        Paint()..color = ribbon,
      );
    }

    gift(
      cx - w * 0.17,
      baseY + 2,
      w * 0.12,
      h * 0.09,
      const Color(0xFFD9534F),
      const Color(0xFFFFE08A),
    );
    gift(
      cx + w * 0.16,
      baseY + 4,
      w * 0.1,
      h * 0.075,
      const Color(0xFF4A90D9),
      const Color(0xFFF7E7B0),
    );
    gift(
      cx + w * 0.02,
      baseY + 8,
      w * 0.085,
      h * 0.065,
      const Color(0xFFF0B429),
      const Color(0xFFFFF3D6),
    );
  }

  @override
  bool shouldRepaint(covariant _ChristmasPainter oldDelegate) =>
      oldDelegate.t != t;
}

/// 跨年摩天轮插画：旋转座舱、烟花与新年夜空。
class NewYearWheelArt extends StatefulWidget {
  const NewYearWheelArt({super.key, required this.year, this.height = 230});
  final int year;
  final double height;

  @override
  State<NewYearWheelArt> createState() => _NewYearWheelArtState();
}

class _NewYearWheelArtState extends State<NewYearWheelArt>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 18),
  )..repeat();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (context, _) =>
              CustomPaint(painter: _WheelPainter(_ctrl.value, widget.year)),
        ),
      ),
    );
  }
}

class _WheelPainter extends CustomPainter {
  _WheelPainter(this.t, this.year);
  final double t;
  final int year;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF0B1230),
            Color(0xFF1B2458),
            Color(0xFF3B2A6A),
            Color(0xFF6B3F7A),
          ],
        ).createShader(rect),
    );
    // 星星
    for (var i = 0; i < 46; i++) {
      final x = (i * 53.7) % w;
      final y = (i * 29.3) % (h * 0.64);
      final tw = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(t * math.pi * 2 * 3 + i));
      canvas.drawCircle(
        Offset(x, y),
        0.8 + (i % 3) * 0.55,
        Paint()..color = Colors.white.withValues(alpha: 0.25 + 0.55 * tw),
      );
    }
    // 烟花
    void firework(Offset center, double radius, Color color, double phase) {
      final prog = (t + phase) % 1.0;
      final r = radius * (0.35 + 0.65 * prog);
      final alpha = ((1 - prog) * 0.9).clamp(0.0, 1.0);
      for (var i = 0; i < 12; i++) {
        final a = i * math.pi * 2 / 12;
        final p = Offset(
          center.dx + math.cos(a) * r,
          center.dy + math.sin(a) * r,
        );
        canvas.drawCircle(
          p,
          2.0,
          Paint()..color = color.withValues(alpha: alpha),
        );
        canvas.drawLine(
          Offset(
            center.dx + math.cos(a) * r * 0.72,
            center.dy + math.sin(a) * r * 0.72,
          ),
          p,
          Paint()
            ..color = color.withValues(alpha: alpha * 0.65)
            ..strokeWidth = 1.4
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    firework(
      Offset(w * 0.2, h * 0.22),
      h * 0.16,
      const Color(0xFFFFD166),
      0.05,
    );
    firework(
      Offset(w * 0.8, h * 0.18),
      h * 0.14,
      const Color(0xFF7FDBFF),
      0.38,
    );
    firework(Offset(w * 0.7, h * 0.4), h * 0.11, const Color(0xFFFF7EB6), 0.66);

    // 城市剪影
    final city = Path()..moveTo(0, h);
    final heights = [0.1, 0.16, 0.09, 0.2, 0.12, 0.17, 0.08, 0.14, 0.2, 0.11];
    final step = w / heights.length;
    for (var i = 0; i < heights.length; i++) {
      final bx = i * step;
      final top = h * (0.78 - heights[i]);
      city.lineTo(bx, top);
      city.lineTo(bx + step * 0.78, top);
      city.lineTo(bx + step * 0.78, h * 0.82);
      city.lineTo(bx + step, h * 0.82);
      city.lineTo(bx + step, h);
    }
    city.close();
    canvas.drawPath(city, Paint()..color = const Color(0xFF0A1026));
    // 城市灯光
    for (var i = 0; i < 38; i++) {
      final x = (i * 41.7) % w;
      final y = h * (0.72 + ((i * 13) % 18) / 100);
      canvas.drawRect(
        Rect.fromLTWH(x, y, 2.4, 3.2),
        Paint()
          ..color = const Color(0xFFFFE08A)
              .withValues(alpha: 0.45 + (i % 3) * 0.18),
      );
    }

    // 摩天轮
    final cx = w * 0.5;
    final cy = h * 0.54;
    final radius = h * 0.34;
    final baseY = h * 0.86;
    // 支架
    final leg = Paint()
      ..color = const Color(0xFFB9C8FF).withValues(alpha: 0.6)
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(cx, cy), Offset(cx - radius * 0.62, baseY), leg);
    canvas.drawLine(Offset(cx, cy), Offset(cx + radius * 0.62, baseY), leg);
    canvas.drawLine(
      Offset(cx - radius * 0.7, baseY),
      Offset(cx + radius * 0.7, baseY),
      leg,
    );
    // 外圈发光
    canvas.drawCircle(
      Offset(cx, cy),
      radius + 6,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..color = const Color(0xFF8AC8FF).withValues(alpha: 0.12),
    );
    canvas.drawCircle(
      Offset(cx, cy),
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.4
        ..shader = const SweepGradient(
          colors: [
            Color(0xFFFFD166),
            Color(0xFFFF7EB6),
            Color(0xFF7FDBFF),
            Color(0xFFB197FC),
            Color(0xFFFFD166),
          ],
        ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: radius)),
    );
    final rotation = t * math.pi * 2;
    const cabinColors = [
      Color(0xFFFF6B6B),
      Color(0xFFFFD166),
      Color(0xFF6FD6FF),
      Color(0xFFB197FC),
      Color(0xFF70E1A1),
      Color(0xFFFF9F68),
      Color(0xFFFF7EB6),
      Color(0xFF8AC8FF),
    ];
    const cabins = 8;
    for (var i = 0; i < cabins; i++) {
      final a = rotation + i * math.pi * 2 / cabins;
      final end = Offset(cx + math.cos(a) * radius, cy + math.sin(a) * radius);
      canvas.drawLine(
        Offset(cx, cy),
        end,
        Paint()
          ..color = const Color(0xFFD8E2FF).withValues(alpha: 0.34)
          ..strokeWidth = 1.4,
      );
      final cabinColor = cabinColors[i % cabinColors.length];
      canvas.drawCircle(end, 9.5, Paint()..color = const Color(0xFF0C1430));
      canvas.drawCircle(
        end,
        7.2,
        Paint()..color = cabinColor.withValues(alpha: 0.95),
      );
      canvas.drawCircle(
        end + const Offset(-2.2, -2.2),
        2.3,
        Paint()..color = Colors.white.withValues(alpha: 0.55),
      );
    }
    // 轮毂
    canvas.drawCircle(
      Offset(cx, cy),
      14,
      Paint()..color = const Color(0xFF0C1430),
    );
    canvas.drawCircle(
      Offset(cx, cy),
      9,
      Paint()..color = const Color(0xFFFFD166),
    );

    // 新年文字
    final tp = TextPainter(
      text: TextSpan(
        text: '$year',
        style: TextStyle(
          fontSize: h * 0.2,
          fontWeight: FontWeight.w900,
          letterSpacing: 2,
          foreground: Paint()
            ..shader = const LinearGradient(
              colors: [Color(0xFFFFF3B0), Color(0xFFFFC857), Color(0xFFFF8FA3)],
            ).createShader(Rect.fromLTWH(0, 0, w * 0.6, h * 0.2)),
          shadows: const [Shadow(color: Color(0xAAFFD166), blurRadius: 18)],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset((w - tp.width) / 2, h * 0.015));
    final sub = TextPainter(
      text: const TextSpan(
        text: 'HAPPY NEW YEAR',
        style: TextStyle(
          fontSize: 11,
          letterSpacing: 3.2,
          fontWeight: FontWeight.w700,
          color: Color(0xFFD8E2FF),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    sub.paint(canvas, Offset((w - sub.width) / 2, h * 0.015 + tp.height - 2));
  }

  @override
  bool shouldRepaint(covariant _WheelPainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.year != year;
}
