import 'package:material_ui/material_ui.dart';

import '../models/weather.dart';

/// 根据天气现象与昼夜生成的“天空配色”（参考 Breezy Weather 的渐变天空 + 大圆装饰）。
class SkyStyle {
  const SkyStyle({
    required this.top,
    required this.mid,
    required this.bottom,
    required this.onHero,
    required this.card,
    required this.cardBorder,
    required this.accent,
  });

  final Color top;
  final Color mid;
  final Color bottom;

  /// 主视觉区域上的文字颜色（深色天空用白色，浅色天空用深蓝黑）。
  final Color onHero;
  final Color card;
  final Color cardBorder;

  /// 主视觉区域的强调色（用于温度单位、装饰）。
  final Color accent;

  bool get isDeep => onHero.computeLuminance() > 0.5;

  Color get onHeroSoft => onHero.withValues(alpha: isDeep ? 0.82 : 0.64);

  Color get halo => isDeep ? Colors.white.withValues(alpha: 0.09) : Colors.white.withValues(alpha: 0.24);

  Color get pill => isDeep ? Colors.white.withValues(alpha: 0.14) : Colors.white.withValues(alpha: 0.46);

  LinearGradient get gradient => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [top, mid, bottom],
        stops: const [0.0, 0.40, 0.84],
      );

  static const Color _nightTint = Color(0xFF0C1830);
  static const Color _nightMid = Color(0xFF2A4068);
  static const Color _darkTint = Color(0xFF0A111B);
  static const Color _darkSurface = Color(0xFF0E151F);
  static const Color _lightSurface = Color(0xFFEFF4FA);

  /// 每种天气现象的白天基调：(顶部色, 中部色)。
  static const Map<WeatherKind, (int, int)> _dayBase = {
    WeatherKind.clear: (0xFF4DA3E8, 0xFF9BD3F6),
    WeatherKind.partlyCloudy: (0xFF5FA7DB, 0xFFA6CFEB),
    WeatherKind.cloudy: (0xFF7E9CB8, 0xFFB6C9DA),
    WeatherKind.overcast: (0xFF8296AB, 0xFFB9C5D1),
    WeatherKind.fog: (0xFF97A6B4, 0xFFC8D2DA),
    WeatherKind.drizzle: (0xFF5B8CB5, 0xFF96B8D2),
    WeatherKind.rain: (0xFF3F6F9C, 0xFF7BA3C5),
    WeatherKind.heavyRain: (0xFF2E5578, 0xFF6289AB),
    WeatherKind.snow: (0xFF8AB4DD, 0xFFC6DCF0),
    WeatherKind.sleet: (0xFF6E97BC, 0xFFA9C4DA),
    WeatherKind.thunder: (0xFF2B3E58, 0xFF5A718C),
    WeatherKind.hail: (0xFF34475F, 0xFF63798F),
  };

  static SkyStyle of(WeatherKind kind, {required bool isDay, required bool isDark}) {
    final base = _dayBase[kind] ?? _dayBase[WeatherKind.cloudy]!;
    Color top = Color(base.$1);
    Color mid = Color(base.$2);
    if (!isDay) {
      // 夜间：向深夜蓝过渡；晴夜保留更多通透感。
      final depth = kind == WeatherKind.clear ? 0.66 : 0.60;
      top = Color.lerp(top, _nightTint, depth)!;
      mid = Color.lerp(mid, _nightMid, depth * 0.82)!;
    }
    if (isDark) {
      top = Color.lerp(top, _darkTint, 0.42)!;
      mid = Color.lerp(mid, _darkTint, 0.34)!;
    }
    final bottom = isDark ? _darkSurface : _lightSurface;
    final deep = top.computeLuminance() < 0.24;
    final onHero = deep ? Colors.white : const Color(0xFF08233B);
    return SkyStyle(
      top: top,
      mid: mid,
      bottom: bottom,
      onHero: onHero,
      card: isDark ? const Color(0xFF17212E).withValues(alpha: 0.88) : Colors.white.withValues(alpha: 0.86),
      cardBorder: isDark ? Colors.white.withValues(alpha: 0.07) : Colors.white.withValues(alpha: 0.65),
      accent: deep ? const Color(0xFFBFE0FF) : const Color(0xFF0B5CAD),
    );
  }
}

/// 应用主题（Material 3，天蓝色种子色）。
class AppTheme {
  AppTheme._();

  static const Color seed = Color(0xFF2B7CD3);

  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final base = ColorScheme.fromSeed(seedColor: seed, brightness: brightness);
    final scheme = base.copyWith(
      primary: isDark ? const Color(0xFF8FC2FF) : const Color(0xFF1F6FD0),
      onPrimary: isDark ? const Color(0xFF052D58) : Colors.white,
      primaryContainer: isDark ? const Color(0xFF1C4377) : const Color(0xFFD4E6FF),
      onPrimaryContainer: isDark ? const Color(0xFFD6E7FF) : const Color(0xFF082C55),
      secondary: isDark ? const Color(0xFFA9C2DA) : const Color(0xFF4C6379),
      surface: isDark ? const Color(0xFF0E151F) : const Color(0xFFF3F6FA),
      onSurface: isDark ? const Color(0xFFE3EAF2) : const Color(0xFF10202F),
      onSurfaceVariant: isDark ? const Color(0xFFA9BACB) : const Color(0xFF4D6072),
      surfaceContainerLowest: isDark ? const Color(0xFF0A1119) : Colors.white,
      surfaceContainerLow: isDark ? const Color(0xFF141D29) : const Color(0xFFEDF3F9),
      surfaceContainer: isDark ? const Color(0xFF182331) : const Color(0xFFE8EFF6),
      surfaceContainerHigh: isDark ? const Color(0xFF1E2A3A) : const Color(0xFFE2EAF2),
      surfaceContainerHighest: isDark ? const Color(0xFF253344) : const Color(0xFFDCE5EE),
      outline: isDark ? const Color(0xFF8CA0B5) : const Color(0xFF6C7F92),
      outlineVariant: isDark ? const Color(0xFF33445A) : const Color(0xFFC9D6E2),
    );

    final textTheme = (isDark ? Typography.material2021(platform: TargetPlatform.android).white : Typography.material2021(platform: TargetPlatform.android).black)
        .apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      textTheme: textTheme,
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700, fontSize: 20),
      ),
      cardTheme: CardThemeData(
        color: isDark ? const Color(0xFF17212E) : Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 24,
            color: selected ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
          );
        }),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          side: BorderSide(color: scheme.outlineVariant),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStateProperty.resolveWith(
            (states) => SportyStadiumBorder(selected: states.contains(WidgetState.selected)),
          ),
          textStyle: const WidgetStatePropertyAll(TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
          visualDensity: VisualDensity.compact,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? const Color(0xFF1B2635) : Colors.white,
        hintStyle: TextStyle(color: scheme.onSurfaceVariant.withValues(alpha: 0.8), fontSize: 15),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: isDark ? const Color(0xFF18222F) : Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        titleTextStyle: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700, fontSize: 20),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: isDark ? const Color(0xFF141D29) : const Color(0xFFF7F9FC),
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: scheme.outlineVariant,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? const Color(0xFF263445) : const Color(0xFF1B2A3A),
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant.withValues(alpha: 0.55), thickness: 1, space: 1),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? Colors.white : scheme.outline,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? scheme.primary : scheme.surfaceContainerHighest,
        ),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
    );
  }
}

/// 分段按钮的胶囊圆角（选中时圆角更大，呼应 Material 3 Expressive）。
class SportyStadiumBorder extends OutlinedBorder {
  const SportyStadiumBorder({this.selected = false, super.side = BorderSide.none});

  final bool selected;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  ShapeBorder scale(double t) => this;

  @override
  OutlinedBorder copyWith({BorderSide? side}) => SportyStadiumBorder(selected: selected, side: side ?? this.side);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => getOuterPath(rect, textDirection: textDirection);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final radius = Radius.circular(rect.height / 2);
    return Path()..addRRect(RRect.fromRectAndRadius(rect.deflate(1), radius));
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}
}