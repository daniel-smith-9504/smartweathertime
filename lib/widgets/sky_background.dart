import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';

/// 天空渐变背景：顶部为天气主题色，底部过渡到页面底色；顶部叠放 Breezy 风格的大圆装饰。
class SkyBackground extends StatelessWidget {
  const SkyBackground({super.key, required this.sky});

  final SkyStyle sky;

  @override
  Widget build(BuildContext context) {
    final strong = sky.halo;
    final soft = sky.halo.withValues(alpha: (sky.halo.a - 0.07).clamp(0.0, 1.0));
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(gradient: sky.gradient),
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned(top: -78, right: -62, child: _Halo(size: 236, color: strong)),
            Positioned(top: 96, left: -96, child: _Halo(size: 208, color: soft)),
            Positioned(top: -34, left: 108, child: _Halo(size: 96, color: soft)),
            Positioned(top: 190, right: 34, child: _Halo(size: 58, color: soft)),
          ],
        ),
      ),
    );
  }
}

class _Halo extends StatelessWidget {
  const _Halo({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}