import 'package:material_ui/material_ui.dart';

import 'core/theme.dart';
import 'models/app_settings.dart';
import 'screens/home_shell.dart';
import 'state/app_scope.dart';
import 'state/app_state.dart';

/// 应用根组件：主题、路由与宽屏居中画框。
class SmartWeatherTimeApp extends StatefulWidget {
  const SmartWeatherTimeApp({super.key, required this.state});

  final AppState state;

  @override
  State<SmartWeatherTimeApp> createState() => _SmartWeatherTimeAppState();
}

class _SmartWeatherTimeAppState extends State<SmartWeatherTimeApp> with WidgetsBindingObserver {
  /// 宽屏（Web / 桌面）下应用的最大内容宽度，呈现手机般的单列布局。
  static const double _frameMaxWidth = 520;

  @override
  void initState() {
    super.initState();
    widget.state.addListener(_onStateChanged);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.state.removeListener(_onStateChanged);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // 回到前台时合并原生响铃界面的「停止 / 稍后提醒」结果，并重新同步闹钟与天气。
    if (state == AppLifecycleState.resumed) {
      widget.state.syncWithNativeOnResume();
    }
  }

  void _onStateChanged() {
    if (mounted) setState(() {});
  }

  ThemeMode get _themeMode {
    switch (widget.state.settings.themeMode) {
      case AppThemeMode.system:
        return ThemeMode.system;
      case AppThemeMode.light:
        return ThemeMode.light;
      case AppThemeMode.dark:
        return ThemeMode.dark;
    }
  }

  Brightness get _effectiveBrightness {
    switch (widget.state.settings.themeMode) {
      case AppThemeMode.light:
        return Brightness.light;
      case AppThemeMode.dark:
        return Brightness.dark;
      case AppThemeMode.system:
        return MediaQuery.platformBrightnessOf(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: widget.state,
      child: MaterialApp(
        title: '晴时 · 天气日历时钟',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: _themeMode,
        home: const HomeShell(),
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          final w = mq.size.width;
          if (w <= 620 || child == null) return child ?? const SizedBox.shrink();
          final isDark = _effectiveBrightness == Brightness.dark;
          const frameW = _frameMaxWidth;
          return ColoredBox(
            color: isDark ? const Color(0xFF070C13) : const Color(0xFFD9E7F6),
            child: Stack(
              children: [
                // 画框外的柔和装饰圆
                Positioned(
                  top: -140,
                  left: -80,
                  child: _BackdropCircle(size: 360, color: (isDark ? const Color(0xFF1F6FD0) : Colors.white).withValues(alpha: isDark ? 0.10 : 0.45)),
                ),
                Positioned(
                  bottom: -160,
                  right: -100,
                  child: _BackdropCircle(size: 420, color: (isDark ? const Color(0xFF1F6FD0) : const Color(0xFF7FB6EE)).withValues(alpha: isDark ? 0.10 : 0.35)),
                ),
                Center(
                  child: Container(
                    width: frameW,
                    height: mq.size.height,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF0E151F) : const Color(0xFFF3F6FA),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: isDark ? 0.5 : 0.16),
                          blurRadius: 40,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: MediaQuery(
                      data: mq.copyWith(size: Size(frameW, mq.size.height)),
                      child: child,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _BackdropCircle extends StatelessWidget {
  const _BackdropCircle({required this.size, required this.color});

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