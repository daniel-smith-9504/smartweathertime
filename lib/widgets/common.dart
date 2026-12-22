import 'package:material_ui/material_ui.dart';

/// Breezy 风格的大圆角卡片：浅色为半透明白，深色为半透明深蓝灰，带细描边。
class BreezyCard extends StatelessWidget {
  const BreezyCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.color,
    this.borderColor,
    this.radius = 26,
    this.onTap,
    this.margin,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;
  final double radius;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = color ?? (isDark ? scheme.surfaceContainerLow : Colors.white);
    final border = borderColor ?? scheme.outlineVariant.withValues(alpha: isDark ? 0.35 : 0.55);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(color: border, width: 1),
    );
    final content = Padding(padding: padding, child: child);
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: const Color(0xFF2B4C73).withValues(alpha: 0.07),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
      ),
      child: Material(
        color: bg,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: onTap == null ? content : InkWell(onTap: onTap, child: content),
      ),
    );
  }
}

/// 卡片标题行：圆角图标 + 标题 + 可选尾部控件。
class SectionTitle extends StatelessWidget {
  const SectionTitle({super.key, required this.icon, required this.title, this.trailing, this.iconColor});

  final IconData icon;
  final String title;
  final Widget? trailing;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = iconColor ?? scheme.primary;
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.13),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, size: 19, color: color),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
              letterSpacing: 0.1,
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// Breezy 风格的胶囊分段切换。
class PillTabs<T> extends StatelessWidget {
  const PillTabs({
    super.key,
    required this.values,
    required this.labels,
    required this.selected,
    required this.onChanged,
    this.icons,
    this.dense = false,
    this.stretch = false,
  });

  final List<T> values;
  final List<String> labels;
  final List<IconData>? icons;
  final T selected;
  final ValueChanged<T> onChanged;
  final bool dense;

  /// 为 true 时等宽铺满整行（设置页的单位/主题选择）。
  final bool stretch;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final pills = [
      for (var i = 0; i < values.length; i++)
        _Pill(
          label: labels[i],
          icon: icons == null ? null : icons![i],
          selected: values[i] == selected,
          dense: dense,
          expand: stretch,
          onTap: () => onChanged(values[i]),
          scheme: scheme,
        ),
    ];
    if (stretch) {
      return Row(
        children: [
          for (var i = 0; i < pills.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(child: pills[i]),
          ],
        ],
      );
    }
    return Wrap(spacing: 8, runSpacing: 8, children: pills);
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.scheme,
    required this.expand,
    this.dense = false,
  });

  final String label;
  final IconData? icon;
  final bool selected;
  final bool dense;
  final bool expand;
  final VoidCallback onTap;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final unselectedBg = isDark ? scheme.surfaceContainerHigh : scheme.surfaceContainerLow.withValues(alpha: 0.9);
    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      alignment: Alignment.centerLeft,
      child: Material(
        color: Colors.transparent,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            padding: EdgeInsets.symmetric(horizontal: dense ? 12 : 15, vertical: dense ? 7 : 8.5),
            decoration: BoxDecoration(
              color: selected ? scheme.primary : unselectedBg,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: expand ? MainAxisAlignment.center : MainAxisAlignment.start,
              children: [
                if (icon != null) ...[
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    transitionBuilder: (child, anim) => ScaleTransition(
                      scale: anim,
                      child: FadeTransition(opacity: anim, child: child),
                    ),
                    child: Icon(
                      selected ? Icons.check_rounded : icon,
                      key: ValueKey(selected),
                      size: dense ? 15 : 16,
                      color: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 5),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: dense ? 12.5 : 13.5,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                      color: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Breezy Weather（Material 3 Expressive）风格的胶囊切换组：
/// 选中项为强调色并带对勾，切换时尺寸（AnimatedSize）与底色平滑过渡。
class ExpressivePillGroup<T> extends StatelessWidget {
  const ExpressivePillGroup({
    super.key,
    required this.values,
    required this.labels,
    required this.selected,
    required this.onChanged,
    this.accent = const Color(0xFF4FC3F7),
    this.onAccent = const Color(0xFF08212B),
    this.unselectedBackground = const Color(0xFF23282E),
    this.unselectedForeground = const Color(0xFFE3EAF0),
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
    this.fontSize = 14,
  });

  final List<T> values;
  final List<String> labels;
  final T selected;
  final ValueChanged<T> onChanged;
  final Color accent;
  final Color onAccent;
  final Color unselectedBackground;
  final Color unselectedForeground;
  final EdgeInsets padding;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < values.length; i++)
          _ExpressivePill(
            label: labels[i],
            selected: values[i] == selected,
            onTap: () => onChanged(values[i]),
            accent: accent,
            onAccent: onAccent,
            bg: unselectedBackground,
            fg: unselectedForeground,
            padding: padding,
            fontSize: fontSize,
          ),
      ],
    );
  }
}

class _ExpressivePill extends StatelessWidget {
  const _ExpressivePill({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.accent,
    required this.onAccent,
    required this.bg,
    required this.fg,
    required this.padding,
    required this.fontSize,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color accent;
  final Color onAccent;
  final Color bg;
  final Color fg;
  final EdgeInsets padding;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      alignment: Alignment.centerLeft,
      child: Material(
        color: Colors.transparent,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            padding: padding,
            decoration: BoxDecoration(color: selected ? accent : bg, borderRadius: BorderRadius.circular(30)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (selected) ...[
                  Icon(Icons.check_rounded, size: fontSize + 5, color: onAccent),
                  const SizedBox(width: 5),
                ],
                Text(
                  label,
                  style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w600, color: selected ? onAccent : fg),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 卡片按压缩放反馈（按下缩小到 0.96，松开弹回），给卡片点击带来丝滑的触感。
class PressableScale extends StatefulWidget {
  const PressableScale({super.key, required this.child, this.onTap, this.scale = 0.96});

  final Widget child;
  final VoidCallback? onTap;
  final double scale;

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? widget.scale : 1.0,
        duration: const Duration(milliseconds: 170),
        curve: _pressed ? Curves.easeOut : Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

/// 玻璃拟态胶囊：用于天空主视觉区域的概览数据。
class GlassPill extends StatelessWidget {
  const GlassPill({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.background,
    required this.foreground,
    this.subColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color background;
  final Color foreground;
  final Color? subColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: foreground),
              const SizedBox(width: 4),
              Flexible(
                // 窄屏或长单位（如 "12 km/h"）时等比缩小，避免出现省略号。
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    value,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: foreground, height: 1.15),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: subColor ?? foreground.withValues(alpha: 0.7)),
          ),
        ],
      ),
    );
  }
}

/// 小圆角图标底板。
class SoftIcon extends StatelessWidget {
  const SoftIcon({super.key, required this.icon, this.color, this.size = 38, this.iconSize, this.background});

  final IconData icon;
  final Color? color;
  final Color? background;
  final double size;
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = color ?? scheme.primary;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background ?? c.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(size * 0.34),
      ),
      child: Icon(icon, size: iconSize ?? size * 0.54, color: c),
    );
  }
}

/// 底部弹层顶部的标题区。
class SheetHeader extends StatelessWidget {
  const SheetHeader({super.key, required this.title, this.subtitle, this.trailing});

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: scheme.onSurface)),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(subtitle!, style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant, fontWeight: FontWeight.w500)),
                ],
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// 通用空状态提示。
class EmptyHint extends StatelessWidget {
  const EmptyHint({super.key, required this.icon, required this.title, this.subtitle, this.action});

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 30, color: scheme.primary),
            ),
            const SizedBox(height: 14),
            Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: scheme.onSurface)),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, color: scheme.onSurfaceVariant, height: 1.5),
              ),
            ],
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}

/// 生活建议图标映射。
IconData lifeAdviceIcon(String key) {
  switch (key) {
    case 'checkroom':
      return Icons.checkroom;
    case 'umbrella':
      return Icons.umbrella_outlined;
    case 'sports':
      return Icons.directions_run;
    case 'dry':
      return Icons.dry_cleaning_outlined;
    case 'sun':
      return Icons.wb_sunny_outlined;
    case 'mask':
      return Icons.masks_outlined;
    default:
      return Icons.lightbulb_outline;
  }
}

/// 风向箭头：以“风吹去的方向”旋转（气象风向为来向，故 +180°）。
class WindArrow extends StatelessWidget {
  const WindArrow({super.key, required this.degrees, required this.size, required this.color});

  final double? degrees;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final rad = ((degrees ?? 0) + 180) * 3.1415926 / 180;
    return Transform.rotate(
      angle: rad,
      child: Icon(Icons.navigation_rounded, size: size, color: color),
    );
  }
}