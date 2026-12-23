import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/app_settings.dart';
import '../../models/city.dart';
import '../../models/weather.dart';
import '../../state/app_scope.dart';
import '../../state/app_state.dart';
import '../../widgets/sky_background.dart';
import '../../widgets/weather_icon.dart';
import 'cities_page.dart';
import 'settings_page.dart';
import 'weather_cards.dart';
import 'weather_detail_page.dart';

/// 天气主页：Breezy 风格的大温度天空主视觉 + 可定制的圆角卡片流。
class WeatherPage extends StatefulWidget {
  const WeatherPage({super.key});

  @override
  State<WeatherPage> createState() => _WeatherPageState();
}

class _WeatherPageState extends State<WeatherPage> with WidgetsBindingObserver {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // 每 30 秒刷新一次“x 分钟前更新”等相对时间。
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      AppScope.read(context).refreshSelected(silent: true);
    }
  }

  Future<void> _openCities() => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const CitiesPage()),
      );

  Future<void> _openSettings() => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const SettingsPage()),
      );

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final city = app.selectedCity;
    final data = app.selectedWeather;
    final loading = city != null && app.isLoading(city);
    final error = city == null ? null : app.errorFor(city);

    final kind = data?.current.kind ?? WeatherKind.partlyCloudy;
    final isDay = data?.current.isDay ?? true;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sky = SkyStyle.of(kind, isDay: isDay, isDark: isDark);
    final scheme = Theme.of(context).colorScheme;

    Future<void> refresh() async {
      if (city != null) await app.refreshCity(city, force: true);
    }

    return Stack(
      children: [
        Positioned.fill(child: SkyBackground(sky: sky, kind: kind, isDay: isDay)),
        SettingsScope(
          settings: app.settings,
          child: RefreshIndicator(
          onRefresh: refresh,
          color: sky.isDeep ? const Color(0xFF1F6FD0) : scheme.primary,
          backgroundColor: Colors.white,
          edgeOffset: 4,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            slivers: [
              SliverToBoxAdapter(
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
                    child: Column(
                      children: [
                        _WeatherTopBar(
                          city: city,
                          sky: sky,
                          loading: loading,
                          onCityTap: _openCities,
                          onRefresh: refresh,
                          onSettings: _openSettings,
                        ),
                        const SizedBox(height: 4),
                        if (data != null)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(6, 8, 0, 2),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.access_time_rounded, size: 18, color: sky.onHero.withValues(alpha: 0.9)),
                                  const SizedBox(width: 7),
                                  Text(
                                    Fmt.updatedAgo(data.fetchedAt, DateTime.now()),
                                    style: TextStyle(fontSize: 15, color: sky.onHero.withValues(alpha: 0.92), fontWeight: FontWeight.w500),
                                  ),
                                ],
                              ),
                            ),
                          )
                        else
                          const SizedBox(height: 8),
                        if (data != null)
                          _WeatherHero(data: data, sky: sky)
                        else if (error != null)
                          _WeatherErrorView(message: error, sky: sky, onRetry: refresh, retrying: loading)
                        else
                          _WeatherLoadingView(sky: sky),
                      ],
                    ),
                  ),
                ),
              ),
              if (data != null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 26),
                    child: Column(
                      children: [
                        if (error != null) ...[
                          _RefreshFailedBanner(message: error, onRetry: refresh),
                          const SizedBox(height: 12),
                        ],
                        ..._buildCards(app, data, sky),
                        const SizedBox(height: 18),
                        Text(
                          app.settings.weatherApi.attribution,
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 11.5, color: scheme.onSurfaceVariant.withValues(alpha: 0.85)),
                        ),
                      ],
                    ),
                  ),
                )
              else
                const SliverToBoxAdapter(child: SizedBox(height: 60)),
            ],
          ),
        ),
        ),
      ],
    );
  }

  List<Widget> _buildCards(AppState app, WeatherData data, SkyStyle sky) {
    final settings = app.settings;
    final cards = <Widget>[];
    void add(Widget Function() builder, {String? id}) {
      if (id != null && !settings.isSectionVisible(id)) return;
      if (cards.isNotEmpty) cards.add(const SizedBox(height: 14));
      cards.add(builder());
    }

    // 与 Breezy 默认主页顺序一致：天气预警 → 分钟级降水 → 每日预报 → 逐小时预报 → 2 列指标卡片 → 生活建议。
    final activeAlerts = data.activeAlerts;
    if (activeAlerts.isNotEmpty) {
      add(() => AlertsCard(alerts: activeAlerts, sky: sky));
    }
    if (settings.isSectionVisible(WeatherSection.nowcast) && data.upcomingMinutely().isNotEmpty) {
      add(() => NowcastCard(key: ValueKey('nowcast-${data.fetchedAt}'), data: data, sky: sky), id: WeatherSection.nowcast);
    }
    add(() => DailyCard(key: ValueKey('daily-${data.fetchedAt}'), data: data, sky: sky), id: WeatherSection.daily);
    add(() => HourlyCard(key: ValueKey('hourly-${data.fetchedAt}'), data: data, sky: sky), id: WeatherSection.hourly);
    add(
      () => MetricGrid(
        data: data,
        sky: sky,
        settings: settings,
        onOpen: (chart) => openWeatherDetail(
          context,
          data: data,
          settings: settings,
          initialDayIndex: 0,
          initialChart: chart,
        ),
      ),
    );
    add(() => LifeAdviceCard(data: data, sky: sky), id: WeatherSection.life);
    return cards;
  }
}

// -----------------------------------------------------------------------------
// 顶栏
// -----------------------------------------------------------------------------

class _WeatherTopBar extends StatelessWidget {
  const _WeatherTopBar({
    required this.city,
    required this.sky,
    required this.loading,
    required this.onCityTap,
    required this.onRefresh,
    required this.onSettings,
  });

  final City? city;
  final SkyStyle sky;
  final bool loading;
  final VoidCallback onCityTap;
  final VoidCallback onRefresh;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final fg = sky.onHero;
    return Row(
      children: [
        _HeroIconButton(
          icon: Icons.menu_rounded,
          tooltip: '城市管理',
          sky: sky,
          onTap: onCityTap,
        ),
        const SizedBox(width: 2),
        Expanded(
          child: InkWell(
            onTap: onCityTap,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              child: Row(
                children: [
                  Icon(Icons.my_location_rounded, size: 20, color: fg.withValues(alpha: 0.95)),
                  const SizedBox(width: 9),
                  Flexible(
                    child: Text(
                      city?.name ?? '天气',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: fg, letterSpacing: 0.4),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (loading)
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2, color: fg.withValues(alpha: 0.85)),
            ),
          ),
        _HeroIconButton(
          icon: Icons.edit_outlined,
          tooltip: '编辑城市',
          sky: sky,
          onTap: onCityTap,
        ),
        _HeroIconButton(
          icon: Icons.more_vert_rounded,
          tooltip: '设置',
          sky: sky,
          onTap: onSettings,
        ),
      ],
    );
  }
}

class _HeroIconButton extends StatefulWidget {
  const _HeroIconButton({
    required this.icon,
    required this.tooltip,
    required this.sky,
    this.onTap,
    this.spinning = false,
  });

  final IconData icon;
  final String tooltip;
  final SkyStyle sky;
  final VoidCallback? onTap;
  final bool spinning;

  @override
  State<_HeroIconButton> createState() => _HeroIconButtonState();
}

class _HeroIconButtonState extends State<_HeroIconButton> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    if (widget.spinning) _controller.repeat();
  }

  @override
  void didUpdateWidget(covariant _HeroIconButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.spinning && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.spinning && _controller.isAnimating) {
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onTap,
          child: SizedBox(
            width: 42,
            height: 42,
            child: RotationTransition(
              turns: _controller,
              child: Icon(widget.icon, size: 24, color: widget.sky.onHero),
            ),
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// 主视觉
// -----------------------------------------------------------------------------

class _WeatherHero extends StatelessWidget {
  const _WeatherHero({required this.data, required this.sky});

  final WeatherData data;
  final SkyStyle sky;

  @override
  Widget build(BuildContext context) {
    final settings = SettingsScope.of(context);
    final cur = data.current;
    final today = data.today;
    final unit = settings.tempUnit;
    final low = today?.tempMin ?? cur.temp;
    final high = today?.tempMax ?? cur.temp;

    return TweenAnimationBuilder<double>(
      key: ValueKey('hero-${data.fetchedAt}'),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 620),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.translate(offset: Offset(0, 14 * (1 - t)), child: child),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 2, 8, 8),
        child: Column(
          children: [
            Text(
              cur.label,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w500, color: sky.onHero, letterSpacing: 0.5),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    Fmt.tempNumber(cur.temp, unit),
                    style: TextStyle(
                      fontSize: 132,
                      fontWeight: FontWeight.w300,
                      height: 1.0,
                      letterSpacing: -4,
                      color: sky.onHero,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 12, left: 4),
                    child: Text(
                      unit == TempUnit.fahrenheit ? '°F' : '°C',
                      style: TextStyle(fontSize: 44, fontWeight: FontWeight.w500, height: 1, color: sky.onHero),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '体感温度 ${Fmt.temp(cur.apparentTemp, unit)}',
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700, color: sky.onHero.withValues(alpha: 0.96)),
            ),
            const SizedBox(height: 6),
            if (today != null)
              Text(
                '晚间: ${Fmt.temp(low, unit)} · 白天: ${Fmt.temp(high, unit)}',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: sky.onHero.withValues(alpha: 0.86)),
              ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}

class _WeatherLoadingView extends StatelessWidget {
  const _WeatherLoadingView({required this.sky});

  final SkyStyle sky;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 34),
      child: Column(
        children: [
          Opacity(
            opacity: 0.85,
            child: WeatherIllustration(kind: WeatherKind.partlyCloudy, isDay: true, size: 118, animate: true),
          ),
          const SizedBox(height: 22),
          SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2.6, color: sky.onHero),
          ),
          const SizedBox(height: 14),
          Text(
            '正在获取天气…',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: sky.onHeroSoft),
          ),
        ],
      ),
    );
  }
}

class _WeatherErrorView extends StatelessWidget {
  const _WeatherErrorView({required this.message, required this.sky, required this.onRetry, required this.retrying});

  final String message;
  final SkyStyle sky;
  final VoidCallback onRetry;
  final bool retrying;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
      child: Column(
        children: [
          Icon(Icons.cloud_off_rounded, size: 66, color: sky.onHero.withValues(alpha: 0.85)),
          const SizedBox(height: 16),
          Text('天气加载失败', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: sky.onHero)),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13.5, height: 1.5, color: sky.onHeroSoft),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: retrying ? null : onRetry,
            icon: retrying
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.refresh_rounded, size: 18),
            label: Text(retrying ? '正在重试…' : '重新加载'),
          ),
        ],
      ),
    );
  }
}

class _RefreshFailedBanner extends StatelessWidget {
  const _RefreshFailedBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF08A24).withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const Icon(Icons.wifi_off_rounded, size: 17, color: Color(0xFFC96A12)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '刷新失败：$message',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: scheme.onSurface),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('重试')),
        ],
      ),
    );
  }
}