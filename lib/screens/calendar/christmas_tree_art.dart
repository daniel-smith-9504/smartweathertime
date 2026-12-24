import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../models/christmas_tree.dart';

const treeSceneTabs = ['经典', '卡通', '限定', '典藏', '玩偶'];

class _TreePalette {
  const _TreePalette(
    this.light,
    this.dark,
    this.snow,
    this.glow,
    this.ornaments,
  );
  final Color light;
  final Color dark;
  final Color snow;
  final Color glow;
  final List<Color> ornaments;
}

_TreePalette _paletteFor(ChristmasTreeStyle style) => switch (style) {
  ChristmasTreeStyle.forest => const _TreePalette(
    Color(0xFF2F8B59),
    Color(0xFF0F4A2E),
    Color(0xFFE9F7F0),
    Color(0xFFFFD166),
    [
      Color(0xFFE74C3C),
      Color(0xFFFFD166),
      Color(0xFF7FDBFF),
      Color(0xFFFF8FB1),
    ],
  ),
  ChristmasTreeStyle.firstSnow => const _TreePalette(
    Color(0xFF3D9C6A),
    Color(0xFF155B3A),
    Color(0xFFF7FCFF),
    Color(0xFFFFD166),
    [
      Color(0xFFE74C3C),
      Color(0xFFFFD166),
      Color(0xFFFFFFFF),
      Color(0xFF6FD6FF),
    ],
  ),
  ChristmasTreeStyle.berry => const _TreePalette(
    Color(0xFFF3B0C8),
    Color(0xFFB95C8A),
    Color(0xFFFFF3F8),
    Color(0xFFFFD9E8),
    [
      Color(0xFFE84A7A),
      Color(0xFFFFF0F5),
      Color(0xFFFFC857),
      Color(0xFFB388EB),
    ],
  ),
  ChristmasTreeStyle.warmGold => const _TreePalette(
    Color(0xFFD8B25B),
    Color(0xFF8A6A2B),
    Color(0xFFFFF3D6),
    Color(0xFFFFC857),
    [
      Color(0xFF9E2A2B),
      Color(0xFFFFE08A),
      Color(0xFFFFF7E0),
      Color(0xFFE0A43A),
    ],
  ),
  ChristmasTreeStyle.iceBlue => const _TreePalette(
    Color(0xFF8DD4F0),
    Color(0xFF3F86B8),
    Color(0xFFF2FBFF),
    Color(0xFF9BE7FF),
    [
      Color(0xFFFFFFFF),
      Color(0xFF8AC8FF),
      Color(0xFFB197FC),
      Color(0xFF5CD6E8),
    ],
  ),
  ChristmasTreeStyle.mint => const _TreePalette(
    Color(0xFF86DEB7),
    Color(0xFF3B9B79),
    Color(0xFFF0FFF8),
    Color(0xFF7CFFD1),
    [
      Color(0xFFFFFFFF),
      Color(0xFFFFD166),
      Color(0xFF6FD6FF),
      Color(0xFFFF9FBE),
    ],
  ),
  ChristmasTreeStyle.moonlight => const _TreePalette(
    Color(0xFFE3EDF8),
    Color(0xFF93ADC4),
    Color(0xFFFFFFFF),
    Color(0xFFCFE8FF),
    [
      Color(0xFFFFFFFF),
      Color(0xFFCFE8FF),
      Color(0xFFFFE08A),
      Color(0xFFB8C7D9),
    ],
  ),
  ChristmasTreeStyle.purple => const _TreePalette(
    Color(0xFFA186E8),
    Color(0xFF503CA6),
    Color(0xFFF1EBFF),
    Color(0xFFD6B8FF),
    [
      Color(0xFFFFE08A),
      Color(0xFFFF8FB1),
      Color(0xFFB8F1FF),
      Color(0xFFFFFFFF),
    ],
  ),
};

/// 带雪夜场景的圣诞树全幅预览（首页 / 装扮页 / 最终展示共用）。
class PaintedChristmasTree extends StatefulWidget {
  const PaintedChristmasTree({
    super.key,
    required this.style,
    required this.top,
    this.scene = 0,
    this.height = 360,
    this.showScene = true,
    this.caption,
    this.overlay,
  });

  final ChristmasTreeStyle style;
  final ChristmasTreeTop top;
  final int scene;
  final double height;
  final bool showScene;
  final Widget? caption;
  final Widget? overlay;

  @override
  State<PaintedChristmasTree> createState() => _PaintedChristmasTreeState();
}

class _PaintedChristmasTreeState extends State<PaintedChristmasTree>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 10),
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
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: _ctrl,
            builder: (context, _) => CustomPaint(
              painter: _TreeScenePainter(
                style: widget.style,
                top: widget.top,
                t: _ctrl.value,
                scene: widget.scene,
                showScene: widget.showScene,
              ),
            ),
          ),
          if (widget.overlay != null) widget.overlay!,
          if (widget.caption != null) widget.caption!,
        ],
      ),
    );
  }
}

class _TreeScenePainter extends CustomPainter {
  _TreeScenePainter({
    required this.style,
    required this.top,
    required this.t,
    required this.scene,
    required this.showScene,
  });
  final ChristmasTreeStyle style;
  final ChristmasTreeTop top;
  final double t;
  final int scene;
  final bool showScene;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;
    if (showScene) {
      _paintScene(canvas, size, rect);
      canvas.save();
      canvas.clipRect(rect);
    }
    // 树的整体位置
    final cx = w * 0.5;
    final groundY = showScene ? h * 0.86 : h * 0.92;
    final treeTopY = showScene ? h * 0.15 : h * 0.12;
    final treeH = groundY - treeTopY;
    final pal = _paletteFor(style);

    // 地面光晕与落影
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, groundY + h * 0.015),
        width: w * 0.5,
        height: h * 0.07,
      ),
      Paint()
        ..color = pal.glow.withValues(alpha: 0.16)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, groundY + 2),
        width: w * 0.36,
        height: h * 0.035,
      ),
      Paint()..color = const Color(0x33000000),
    );

    // 花盆
    final potW = w * (showScene ? 0.17 : 0.24);
    final potH = treeH * 0.13;
    final potTop = groundY - potH * 0.72;
    final pot = Path()
      ..moveTo(cx - potW * 0.54, potTop)
      ..lineTo(cx + potW * 0.54, potTop)
      ..lineTo(cx + potW * 0.42, potTop + potH)
      ..quadraticBezierTo(
        cx,
        potTop + potH + 5,
        cx - potW * 0.42,
        potTop + potH,
      )
      ..close();
    canvas.drawPath(
      pot,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFD9413F), Color(0xFF9E1F27)],
        ).createShader(Rect.fromLTWH(cx - potW / 2, potTop, potW, potH)),
    );
    // 花盆积雪边
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, potTop),
          width: potW * 1.12,
          height: potH * 0.24,
        ),
        const Radius.circular(8),
      ),
      Paint()..color = const Color(0xFFF4FAFF),
    );
    // 花盆蝴蝶结
    final bowY = potTop + potH * 0.52;
    final bowPaint = Paint()
      ..color = const Color(0xFFFFF8E7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(cx - potW * 0.14, bowY),
        width: potW * 0.24,
        height: potH * 0.3,
      ),
      -0.8,
      4.3,
      false,
      bowPaint,
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(cx + potW * 0.14, bowY),
        width: potW * 0.24,
        height: potH * 0.3,
      ),
      -0.7,
      4.3,
      false,
      bowPaint,
    );
    canvas.drawLine(
      Offset(cx, bowY - potH * 0.1),
      Offset(cx - potW * 0.06, bowY + potH * 0.3),
      bowPaint,
    );
    canvas.drawLine(
      Offset(cx, bowY - potH * 0.1),
      Offset(cx + potW * 0.07, bowY + potH * 0.28),
      bowPaint,
    );

    // 树干
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, potTop - treeH * 0.03),
          width: w * 0.045,
          height: treeH * 0.12,
        ),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFF5B3A22),
    );

    // 五层树冠（从下到上）
    final layers = showScene ? 5 : 5;
    final baseHalf = w * (showScene ? 0.245 : 0.36);
    for (var i = 0; i < layers; i++) {
      final frac = i / (layers - 1); // 0 bottom -> 1 top
      final yBase = potTop - treeH * (0.04 + 0.145 * i);
      final halfW = baseHalf * (1 - 0.68 * frac);
      final layerH = treeH * (0.27 - 0.025 * (1 - frac));
      final path = Path()
        ..moveTo(cx, yBase - layerH)
        ..quadraticBezierTo(
          cx + halfW * 0.45,
          yBase - layerH * 0.6,
          cx + halfW,
          yBase,
        )
        ..quadraticBezierTo(
          cx + halfW * 0.72,
          yBase + layerH * 0.12,
          cx + halfW * 0.42,
          yBase + layerH * 0.06,
        )
        ..quadraticBezierTo(
          cx + halfW * 0.2,
          yBase + layerH * 0.16,
          cx,
          yBase + layerH * 0.1,
        )
        ..quadraticBezierTo(
          cx - halfW * 0.2,
          yBase + layerH * 0.16,
          cx - halfW * 0.42,
          yBase + layerH * 0.06,
        )
        ..quadraticBezierTo(
          cx - halfW * 0.72,
          yBase + layerH * 0.12,
          cx - halfW,
          yBase,
        )
        ..quadraticBezierTo(
          cx - halfW * 0.45,
          yBase - layerH * 0.6,
          cx,
          yBase - layerH,
        )
        ..close();
      final layerRect = Rect.fromCenter(
        center: Offset(cx, yBase - layerH * 0.4),
        width: halfW * 2.2,
        height: layerH * 1.2,
      );
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [pal.light, pal.dark],
          ).createShader(layerRect),
      );
      // 枝雪
      final snowAmount = switch (style) {
        ChristmasTreeStyle.forest => 0.45,
        ChristmasTreeStyle.warmGold => 0.35,
        ChristmasTreeStyle.moonlight => 0.95,
        _ => 0.78,
      };
      final snowPath = Path()
        ..moveTo(cx, yBase - layerH)
        ..quadraticBezierTo(
          cx + halfW * 0.36,
          yBase - layerH * 0.68,
          cx + halfW * 0.95,
          yBase - layerH * 0.02,
        )
        ..quadraticBezierTo(
          cx + halfW * 0.72,
          yBase + layerH * 0.02,
          cx + halfW * 0.54,
          yBase - layerH * 0.04,
        )
        ..quadraticBezierTo(
          cx + halfW * 0.34,
          yBase - layerH * 0.2,
          cx + halfW * 0.12,
          yBase - layerH * 0.35,
        )
        ..quadraticBezierTo(
          cx - halfW * 0.1,
          yBase - layerH * 0.18,
          cx - halfW * 0.3,
          yBase - layerH * 0.36,
        )
        ..quadraticBezierTo(
          cx - halfW * 0.52,
          yBase - layerH * 0.14,
          cx - halfW * 0.72,
          yBase - layerH * 0.02,
        )
        ..quadraticBezierTo(
          cx - halfW * 0.4,
          yBase - layerH * 0.66,
          cx,
          yBase - layerH,
        )
        ..close();
      canvas.drawPath(
        snowPath,
        Paint()..color = pal.snow.withValues(alpha: snowAmount),
      );
    }

    // 金色灯串（螺旋绕树）
    final lights = Path();
    final layersCount = 6;
    for (var k = 0; k < layersCount; k++) {
      final frac = k / (layersCount - 1);
      final y = potTop - treeH * (0.07 + 0.68 * frac);
      final half = baseHalf * (1 - 0.68 * frac) * 0.92;
      lights.moveTo(cx - half, y);
      lights.quadraticBezierTo(
        cx,
        y + treeH * 0.035,
        cx + half,
        y - treeH * 0.015,
      );
    }
    canvas.drawPath(
      lights,
      Paint()
        ..color = pal.glow.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );
    for (var k = 0; k < layersCount; k++) {
      final frac = k / (layersCount - 1);
      final y = potTop - treeH * (0.07 + 0.68 * frac);
      final half = baseHalf * (1 - 0.68 * frac) * 0.92;
      final count = 5 + (4 - k ~/ 2);
      for (var j = 0; j < count; j++) {
        final x = cx - half + (j + 0.5) / count * half * 2;
        final yy =
            y +
            math.sin((j + 0.5) / count * math.pi) * treeH * 0.026 -
            treeH * 0.014 * (j / count);
        final pulse =
            0.55 +
            0.45 *
                (0.5 + 0.5 * math.sin(t * math.pi * 2 * 4 + k * 1.3 + j * 0.9));
        final r = (showScene ? 2.4 : 3.4) * (0.85 + 0.25 * pulse);
        canvas.drawCircle(
          Offset(x, yy),
          r * 2.6,
          Paint()..color = pal.glow.withValues(alpha: 0.16 * pulse),
        );
        canvas.drawCircle(
          Offset(x, yy),
          r,
          Paint()
            ..color = const Color(0xFFFFF3B0)
                .withValues(alpha: 0.65 + 0.35 * pulse),
        );
      }
    }

    // 挂饰球
    final ornamentSeed = math.Random(style.index * 13 + 3);
    for (var i = 0; i < 18; i++) {
      final frac = 0.12 + ornamentSeed.nextDouble() * 0.78;
      final y = potTop - treeH * (0.08 + 0.62 * frac);
      final maxHalf = baseHalf * (1 - 0.68 * frac) * 0.82;
      final x = cx + (ornamentSeed.nextDouble() * 2 - 1) * maxHalf;
      final c = pal.ornaments[i % pal.ornaments.length];
      final r = (showScene ? 3.6 : 5.0) + ornamentSeed.nextDouble() * 1.4;
      canvas.drawCircle(
        Offset(x, y),
        r + 2,
        Paint()..color = c.withValues(alpha: 0.22),
      );
      canvas.drawCircle(Offset(x, y), r, Paint()..color = c);
      canvas.drawCircle(
        Offset(x - r * 0.3, y - r * 0.32),
        r * 0.3,
        Paint()..color = Colors.white.withValues(alpha: 0.55),
      );
    }

    // 树顶装饰
    _paintTop(
      canvas,
      Offset(cx, treeTopY - (showScene ? 0 : 4)),
      showScene ? w * 0.055 : w * 0.09,
      pal,
    );

    if (showScene) {
      // 飘雪（覆盖在树前）
      for (var i = 0; i < 40; i++) {
        final seed = i * 97.13;
        final speed = 0.28 + (i % 5) * 0.1;
        final y = ((seed % h) + t * h * speed * 1.7) % (h + 8) - 4;
        final x = (seed * 1.73) % w + math.sin(t * math.pi * 2 + i) * 9;
        final r = 0.9 + (i % 3) * 0.75;
        canvas.drawCircle(
          Offset(x, y),
          r,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.34 + (i % 4) * 0.13),
        );
      }
      canvas.restore();
      // 前景雪地柔光
      canvas.drawRect(
        Rect.fromLTWH(0, h * 0.82, w, h * 0.18),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.transparent, const Color(0x220A1E3A)],
          ).createShader(Rect.fromLTWH(0, h * 0.82, w, h * 0.18)),
      );
    }
  }

  void _paintScene(Canvas canvas, Size size, Rect rect) {
    final w = size.width;
    final h = size.height;
    final colors = switch (scene) {
      1 => const [Color(0xFF3B2960), Color(0xFF7B4E9D), Color(0xFFE0A1C8)],
      2 => const [Color(0xFF041526), Color(0xFF0E4C5C), Color(0xFF3C8A8E)],
      3 => const [Color(0xFF17110A), Color(0xFF3D2C12), Color(0xFF7B5A24)],
      4 => const [Color(0xFF27123C), Color(0xFF4F2273), Color(0xFF8A4BA8)],
      _ => const [Color(0xFF071630), Color(0xFF123763), Color(0xFF3C6C9E)],
    };
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ).createShader(rect),
    );
    // 星星
    for (var i = 0; i < 42; i++) {
      final x = (i * 53.7) % w;
      final y = (i * 29.3) % (h * 0.5);
      final tw =
          0.3 + 0.7 * (0.5 + 0.5 * math.sin(t * math.pi * 2 * 2 + i * 0.8));
      canvas.drawCircle(
        Offset(x, y),
        0.7 + (i % 3) * 0.45,
        Paint()..color = Colors.white.withValues(alpha: 0.18 + 0.45 * tw),
      );
    }
    // 月晕
    canvas.drawCircle(
      Offset(w * 0.8, h * 0.13),
      h * 0.12,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                Colors.white.withValues(alpha: 0.18),
                Colors.transparent,
              ],
            ).createShader(
              Rect.fromCircle(
                center: Offset(w * 0.8, h * 0.13),
                radius: h * 0.12,
              ),
            ),
    );
    // 远山
    final far = Path()
      ..moveTo(0, h * 0.52)
      ..quadraticBezierTo(w * 0.18, h * 0.38, w * 0.36, h * 0.5)
      ..quadraticBezierTo(w * 0.55, h * 0.35, w * 0.74, h * 0.49)
      ..quadraticBezierTo(w * 0.9, h * 0.4, w, h * 0.46)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      far,
      Paint()..color = const Color(0xFF254C79).withValues(alpha: 0.72),
    );
    // 近雪坡
    final near = Path()
      ..moveTo(0, h * 0.68)
      ..quadraticBezierTo(w * 0.28, h * 0.6, w * 0.52, h * 0.69)
      ..quadraticBezierTo(w * 0.78, h * 0.76, w, h * 0.65)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      near,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFDCEBFA), Color(0xFF8FB4D8)],
        ).createShader(Rect.fromLTWH(0, h * 0.6, w, h * 0.4)),
    );
    // 两侧松树剪影
    void pine(double x, double baseY, double ph, Color c) {
      for (var i = 0; i < 4; i++) {
        final y = baseY - ph * i * 0.22;
        final half = ph * (0.32 - i * 0.05);
        final p = Path()
          ..moveTo(x, y - ph * 0.34)
          ..lineTo(x + half, y)
          ..lineTo(x - half, y)
          ..close();
        canvas.drawPath(p, Paint()..color = c);
      }
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(x, baseY + 4),
          width: ph * 0.1,
          height: ph * 0.14,
        ),
        Paint()..color = const Color(0xFF3A2A1A),
      );
    }

    pine(w * 0.06, h * 0.82, h * 0.46, const Color(0xFF133D4A));
    pine(w * 0.94, h * 0.85, h * 0.5, const Color(0xFF123A47));
    // 两侧灯串
    final wire = Path()
      ..moveTo(0, h * 0.42)
      ..quadraticBezierTo(w * 0.15, h * 0.48, w * 0.3, h * 0.43);
    canvas.drawPath(
      wire,
      Paint()
        ..color = const Color(0x55FFE9A8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    for (var i = 1; i < 7; i++) {
      final x = w * 0.3 * i / 7;
      final y = h * 0.42 + math.sin(i / 7 * math.pi) * h * 0.045;
      final pulse = 0.55 + 0.45 * math.sin(t * math.pi * 2 * 3 + i);
      canvas.drawCircle(
        Offset(x, y),
        3.4,
        Paint()
          ..color = const Color(0xFFFFD166).withValues(alpha: 0.22 * pulse),
      );
      canvas.drawCircle(
        Offset(x, y),
        1.6,
        Paint()
          ..color = const Color(0xFFFFF0B8)
              .withValues(alpha: 0.5 + 0.5 * pulse),
      );
    }
    // 礼物盒
    void gift(double x, double baseY, double gw, Color c) {
      final r = Rect.fromCenter(
        center: Offset(x, baseY),
        width: gw,
        height: gw * 0.7,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, const Radius.circular(4)),
        Paint()..color = c,
      );
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(x, baseY),
          width: gw * 0.16,
          height: gw * 0.7,
        ),
        Paint()..color = const Color(0xFFFFF0B8),
      );
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(x, baseY - gw * 0.2),
          width: gw,
          height: gw * 0.16,
        ),
        Paint()..color = const Color(0xFFFFF0B8),
      );
    }

    gift(w * 0.1, h * 0.9, w * 0.075, const Color(0xFFC0392B));
    gift(w * 0.17, h * 0.92, w * 0.055, const Color(0xFF2E86C1));
    gift(w * 0.9, h * 0.9, w * 0.07, const Color(0xFFD4A017));
  }

  void _paintTop(Canvas canvas, Offset c, double size, _TreePalette pal) {
    final pulse = 0.82 + 0.18 * math.sin(t * math.pi * 2 * 2.5);
    switch (top) {
      case ChristmasTreeTop.wishingStar:
        canvas.drawCircle(
          c,
          size * 2.4,
          Paint()
            ..color = pal.glow.withValues(alpha: 0.2 * pulse)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16),
        );
        final star = Path();
        for (var i = 0; i < 10; i++) {
          final r = (i.isEven ? size : size * 0.44) * pulse;
          final a = -math.pi / 2 + i * math.pi / 5;
          final p = Offset(c.dx + math.cos(a) * r, c.dy + math.sin(a) * r);
          i == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
        }
        star.close();
        canvas.drawPath(
          star,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFFF6C2), Color(0xFFFFC857), Color(0xFFE59A2F)],
            ).createShader(Rect.fromCircle(center: c, radius: size)),
        );
        canvas.drawCircle(
          c,
          size * 0.22,
          Paint()..color = Colors.white.withValues(alpha: 0.65),
        );
      case ChristmasTreeTop.redRibbon:
        final ribbon = Paint()..color = const Color(0xFFE63946);
        canvas.drawCircle(
          c + Offset(-size * 0.55, 0),
          size * 0.62,
          ribbon
            ..style = PaintingStyle.stroke
            ..strokeWidth = size * 0.34,
        );
        canvas.drawCircle(
          c + Offset(size * 0.55, 0),
          size * 0.62,
          ribbon
            ..style = PaintingStyle.stroke
            ..strokeWidth = size * 0.34,
        );
        canvas.drawCircle(
          c,
          size * 0.28,
          Paint()..color = const Color(0xFFB71C2B),
        );
        canvas.drawLine(
          c + Offset(-size * 0.1, size * 0.2),
          c + Offset(-size * 0.45, size * 1.15),
          Paint()
            ..color = const Color(0xFFE63946)
            ..strokeWidth = size * 0.26
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawLine(
          c + Offset(size * 0.1, size * 0.2),
          c + Offset(size * 0.45, size * 1.15),
          Paint()
            ..color = const Color(0xFFE63946)
            ..strokeWidth = size * 0.26
            ..strokeCap = StrokeCap.round,
        );
      case ChristmasTreeTop.goodnightMoon:
        final moon = Path.combine(
          PathOperation.difference,
          Path()..addOval(Rect.fromCircle(center: c, radius: size)),
          Path()..addOval(
            Rect.fromCircle(
              center: c + Offset(size * 0.5, -size * 0.18),
              radius: size * 0.86,
            ),
          ),
        );
        canvas.drawCircle(
          c,
          size * 2,
          Paint()..color = const Color(0xFFFFE9A8).withValues(alpha: 0.15),
        );
        canvas.drawPath(moon, Paint()..color = const Color(0xFFFFE08A));
        canvas.drawCircle(
          c + Offset(-size * 1.05, -size * 0.6),
          size * 0.16,
          Paint()..color = Colors.white.withValues(alpha: 0.8),
        );
        canvas.drawCircle(
          c + Offset(size * 0.9, size * 0.65),
          size * 0.12,
          Paint()..color = Colors.white.withValues(alpha: 0.7),
        );
      case ChristmasTreeTop.crystalSnowflake:
        canvas.drawCircle(
          c,
          size * 1.8,
          Paint()
            ..color = const Color(0xFF9BE7FF).withValues(alpha: 0.22)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
        );
        final sp = Paint()
          ..color = const Color(0xFFEFFBFF)
          ..strokeWidth = size * 0.16
          ..strokeCap = StrokeCap.round;
        for (var i = 0; i < 6; i++) {
          final a = i * math.pi / 3 + t * 0.35;
          final tip = c + Offset(math.cos(a) * size, math.sin(a) * size);
          canvas.drawLine(c, tip, sp);
          for (final d in [-0.6, 0.6]) {
            final base = Offset.lerp(c, tip, 0.62)!;
            final aa = a + d;
            canvas.drawLine(
              base,
              base +
                  Offset(
                    math.cos(aa) * size * 0.34,
                    math.sin(aa) * size * 0.34,
                  ),
              sp..strokeWidth = size * 0.11,
            );
          }
        }
        canvas.drawCircle(
          c,
          size * 0.2,
          Paint()..color = const Color(0xFF9BE7FF),
        );
      case ChristmasTreeTop.pearlBow:
        final stroke = Paint()
          ..color = const Color(0xFFF8F4EC)
          ..style = PaintingStyle.stroke
          ..strokeWidth = size * 0.3;
        canvas.drawCircle(c + Offset(-size * 0.5, 0), size * 0.55, stroke);
        canvas.drawCircle(c + Offset(size * 0.5, 0), size * 0.55, stroke);
        canvas.drawCircle(
          c,
          size * 0.26,
          Paint()..color = const Color(0xFFE7D6B5),
        );
        canvas.drawCircle(
          c + Offset(-size * 0.85, -size * 0.45),
          size * 0.13,
          Paint()..color = Colors.white,
        );
        canvas.drawCircle(
          c + Offset(size * 0.85, -size * 0.45),
          size * 0.13,
          Paint()..color = Colors.white,
        );
      case ChristmasTreeTop.wishingAngel:
        canvas.drawCircle(
          c,
          size * 2.2,
          Paint()
            ..color = const Color(0xFFFFE9A8).withValues(alpha: 0.2)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
        );
        final wing = Paint()..color = const Color(0xFFFFF3C4);
        canvas.drawOval(
          Rect.fromCenter(
            center: c + Offset(-size * 0.65, size * 0.1),
            width: size * 0.95,
            height: size * 0.55,
          ),
          wing,
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: c + Offset(size * 0.65, size * 0.1),
            width: size * 0.95,
            height: size * 0.55,
          ),
          wing,
        );
        canvas.drawPath(
          Path()
            ..moveTo(c.dx, c.dy - size * 0.15)
            ..lineTo(c.dx + size * 0.55, c.dy + size * 0.95)
            ..quadraticBezierTo(
              c.dx,
              c.dy + size * 1.2,
              c.dx - size * 0.55,
              c.dy + size * 0.95,
            )
            ..close(),
          Paint()..color = const Color(0xFFFFE8A3),
        );
        canvas.drawCircle(
          c + Offset(0, -size * 0.42),
          size * 0.36,
          Paint()..color = const Color(0xFFFFEFC2),
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: c + Offset(0, -size * 1.02),
            width: size * 0.8,
            height: size * 0.2,
          ),
          Paint()
            ..style = PaintingStyle.stroke
            ..color = const Color(0xFFFFF6C2)
            ..strokeWidth = size * 0.14,
        );
    }
  }

  @override
  bool shouldRepaint(covariant _TreeScenePainter old) =>
      old.t != t ||
      old.style != style ||
      old.top != top ||
      old.scene != scene ||
      old.showScene != showScene;
}

/// 树身款式缩略图（装扮网格 / 发现卡片使用）。
class TreeStyleThumb extends StatelessWidget {
  const TreeStyleThumb({
    super.key,
    required this.style,
    this.top = ChristmasTreeTop.wishingStar,
    this.size = const Size(66, 76),
  });
  final ChristmasTreeStyle style;
  final ChristmasTreeTop top;
  final Size size;

  @override
  Widget build(BuildContext context) {
    final pal = _paletteFor(style);
    return SizedBox(
      width: size.width,
      height: size.height,
      child: CustomPaint(
        painter: _MiniTreePainter(style: style, top: top, pal: pal),
      ),
    );
  }
}

class _MiniTreePainter extends CustomPainter {
  _MiniTreePainter({required this.style, required this.top, required this.pal});
  final ChristmasTreeStyle style;
  final ChristmasTreeTop top;
  final _TreePalette pal;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    // 背景圆角卡
    final bg = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(12),
    );
    canvas.drawRRect(
      bg,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [const Color(0xFF0F2B4D), const Color(0xFF34628C)],
        ).createShader(Offset.zero & size),
    );
    canvas.save();
    canvas.clipRRect(bg);
    // 雪地
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, h * 1.02),
        width: w * 1.4,
        height: h * 0.5,
      ),
      Paint()..color = const Color(0xFFDCEBFA),
    );
    final topY = h * 0.16;
    final baseY = h * 0.74;
    final treeH = baseY - topY;
    // 花盆
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, h * 0.8),
          width: w * 0.3,
          height: h * 0.14,
        ),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFFC33232),
    );
    // 树冠
    for (var i = 0; i < 4; i++) {
      final frac = i / 3;
      final yb = baseY - treeH * (0.03 + 0.17 * i);
      final half = w * (0.32 - 0.19 * frac);
      final lh = treeH * (0.38 - 0.05 * frac);
      final p = Path()
        ..moveTo(cx, yb - lh)
        ..quadraticBezierTo(cx + half * 0.55, yb - lh * 0.5, cx + half, yb)
        ..quadraticBezierTo(cx, yb + lh * 0.1, cx - half, yb)
        ..quadraticBezierTo(cx - half * 0.55, yb - lh * 0.5, cx, yb - lh)
        ..close();
      canvas.drawPath(
        p,
        Paint()
          ..shader =
              LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [pal.light, pal.dark],
              ).createShader(
                Rect.fromCircle(
                  center: Offset(cx, yb - lh / 2),
                  radius: half * 1.2,
                ),
              ),
      );
      final snow = Path()
        ..moveTo(cx, yb - lh)
        ..quadraticBezierTo(
          cx + half * 0.5,
          yb - lh * 0.58,
          cx + half * 0.92,
          yb - lh * 0.02,
        )
        ..quadraticBezierTo(cx + half * 0.3, yb - lh * 0.2, cx, yb - lh * 0.48)
        ..quadraticBezierTo(
          cx - half * 0.3,
          yb - lh * 0.2,
          cx - half * 0.92,
          yb - lh * 0.02,
        )
        ..quadraticBezierTo(cx - half * 0.5, yb - lh * 0.58, cx, yb - lh)
        ..close();
      canvas.drawPath(snow, Paint()..color = pal.snow.withValues(alpha: 0.62));
    }
    // 顶部与灯点
    canvas.drawCircle(Offset(cx, topY), w * 0.09, Paint()..color = pal.glow);
    for (var i = 0; i < 8; i++) {
      final y = topY + treeH * (0.2 + i * 0.065);
      final x = cx + (i.isEven ? -1 : 1) * w * (0.1 - i * 0.008);
      canvas.drawCircle(
        Offset(x, y),
        1.5,
        Paint()..color = const Color(0xFFFFF0B8),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MiniTreePainter old) =>
      old.style != style || old.top != top;
}

/// 深蓝雪夜背景：用于「我的圣诞树」首页 / 发现 / 我的。
class ChristmasBackdrop extends StatelessWidget {
  const ChristmasBackdrop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF07142B),
                Color(0xFF102E55),
                Color(0xFF1E4C7D),
                Color(0xFF3B6C97),
              ],
            ),
          ),
        ),
        const Positioned.fill(child: CustomPaint(painter: _BackdropPainter())),
        child,
      ],
    );
  }
}

class _BackdropPainter extends CustomPainter {
  const _BackdropPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    for (var i = 0; i < 46; i++) {
      final x = (i * 67.3) % w;
      final y = (i * 37.1) % (h * 0.55);
      canvas.drawCircle(
        Offset(x, y),
        0.8 + (i % 3) * 0.5,
        Paint()..color = Colors.white.withValues(alpha: 0.14 + (i % 4) * 0.1),
      );
    }
    // 远山
    final m1 = Path()
      ..moveTo(0, h * 0.34)
      ..quadraticBezierTo(w * 0.18, h * 0.24, w * 0.36, h * 0.33)
      ..quadraticBezierTo(w * 0.58, h * 0.2, w * 0.78, h * 0.32)
      ..quadraticBezierTo(w * 0.92, h * 0.25, w, h * 0.3)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      m1,
      Paint()..color = const Color(0xFF1B3F6B).withValues(alpha: 0.8),
    );
    final m2 = Path()
      ..moveTo(0, h * 0.45)
      ..quadraticBezierTo(w * 0.22, h * 0.38, w * 0.45, h * 0.47)
      ..quadraticBezierTo(w * 0.72, h * 0.4, w, h * 0.48)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      m2,
      Paint()..color = const Color(0xFF244E7D).withValues(alpha: 0.72),
    );
    // 雪坡
    final snow = Path()
      ..moveTo(0, h * 0.62)
      ..quadraticBezierTo(w * 0.28, h * 0.57, w * 0.55, h * 0.65)
      ..quadraticBezierTo(w * 0.8, h * 0.7, w, h * 0.62)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      snow,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x88BBD6F0), Color(0x334B79A8)],
        ).createShader(Rect.fromLTWH(0, h * 0.56, w, h * 0.44)),
    );
    // 两侧松树
    void pine(double x, double baseY, double ph, Color c) {
      for (var i = 0; i < 5; i++) {
        final y = baseY - ph * i * 0.18;
        final half = ph * (0.28 - i * 0.04);
        final p = Path()
          ..moveTo(x, y - ph * 0.32)
          ..lineTo(x + half, y)
          ..lineTo(x - half, y)
          ..close();
        canvas.drawPath(p, Paint()..color = c);
      }
    }

    pine(w * 0.03, h * 0.72, h * 0.42, const Color(0xAA0E3440));
    pine(w * 0.97, h * 0.76, h * 0.45, const Color(0xAA0D3140));
    // 暖色小灯
    for (var i = 0; i < 8; i++) {
      final x = i.isEven ? w * 0.06 : w * 0.94;
      final y = h * (0.4 + (i % 4) * 0.08);
      canvas.drawCircle(
        Offset(x, y),
        7,
        Paint()..color = const Color(0x55FFD166),
      );
      canvas.drawCircle(
        Offset(x, y),
        2,
        Paint()..color = const Color(0xFFFFE9A8),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BackdropPainter old) => false;
}
