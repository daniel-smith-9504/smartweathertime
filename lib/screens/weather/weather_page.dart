import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../core/weather_utils.dart';
import '../../models/app_settings.dart';
import '../../models/city.dart';
import '../../models/weather.dart';
import '../../state/app_scope.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';
import '../../widgets/sky_background.dart';
import '../../widgets/weather_icon.dart';
import 'cities_page.dart';
import 'settings_page.dart';
import 'weather_cards.dart';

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
        Positioned.fill(child: SkyBackground(sky: sky)),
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
                          Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: Text(
                              '${Fmt.updatedAgo(data.fetchedAt, DateTime.now())} · 数据来源 ${app.settings.weatherApi.label}',
                              style: TextStyle(fontSize: 12, color: sky.onHeroSoft, fontWeight: FontWeight.w500),
                            ),
                          ),
                        const SizedBox(height: 6),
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
                    padding: const EdgeInsets.fromLTRB(14, 22, 14, 26),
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
    void add(String id, Widget Function() builder) {
      if (!settings.isSectionVisible(id)) return;
      if (cards.isNotEmpty) cards.add(const SizedBox(height: 14));
      cards.add(builder());
    }

    add(WeatherSection.nowcast, () => NowcastCard(key: ValueKey('nowcast-${data.fetchedAt}'), data: data, sky: sky));
    add(WeatherSection.hourly, () => HourlyCard(data: data, sky: sky));
    add(WeatherSection.daily, () => DailyCard(data: data, sky: sky));
    add(WeatherSection.air, () => AirQualityCard(data: data, sky: sky));
    add(WeatherSection.sunMoon, () => SunMoonCard(data: data, sky: sky));
    add(WeatherSection.details, () => DetailsCard(data: data, sky: sky));
    add(WeatherSection.life, () => LifeAdviceCard(data: data, sky: sky));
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
    final subtitle = city == null
        ? ''
        : city!.isCurrentLocation
            ? (city!.subtitle.isEmpty ? '我的位置' : '我的位置 · ${city!.subtitle}')
            : city!.subtitle;
    return Row(
      children: [
        _HeroIconButton(
          icon: Icons.add_location_alt_outlined,
          tooltip: '城市管理',
          sky: sky,
          onTap: onCityTap,
        ),
        Expanded(
          child: InkWell(
            onTap: onCityTap,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          city?.name ?? '天气',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: sky.onHero, letterSpacing: 0.2),
                        ),
                      ),
                      const SizedBox(width: 3),
                      Icon(Icons.expand_more_rounded, size: 21, color: sky.onHero),
                    ],
                  ),
                  if (subtitle.isNotEmpty)
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: sky.onHeroSoft),
                    ),
                ],
              ),
            ),
          ),
        ),
        _HeroIconButton(
          icon: Icons.refresh_rounded,
          tooltip: '刷新',
          sky: sky,
          onTap: loading ? null : onRefresh,
          spinning: loading,
        ),
        const SizedBox(width: 2),
        _HeroIconButton(
          icon: Icons.tune_rounded,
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
        color: widget.sky.pill,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onTap,
          child: SizedBox(
            width: 42,
            height: 42,
            child: RotationTransition(
              turns: _controller,
              child: Icon(widget.icon, size: 21, color: widget.sky.onHero),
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
    final windUnit = settings.windUnit;

    final beaufort = WeatherUtils.beaufort(cur.windSpeed ?? 0);
    final uv = cur.uvIndex ?? 0;
    final uvLevel = WeatherUtils.uvLevel(uv);

    return Column(
      children: [
        WeatherIllustration(kind: cur.kind, isDay: cur.isDay, size: 138, animate: true),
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
                  fontSize: 104,
                  fontWeight: FontWeight.w300,
                  height: 0.98,
                  letterSpacing: -4,
                  color: sky.onHero,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 10, left: 2),
                child: Text(
                  '°',
                  style: TextStyle(fontSize: 52, fontWeight: FontWeight.w300, height: 1, color: sky.onHero.withValues(alpha: 0.9)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          cur.label,
          style: TextStyle(fontSize: 21, fontWeight: FontWeight.w600, color: sky.onHero, letterSpacing: 0.4),
        ),
        const SizedBox(height: 6),
        if (today != null)
          Text(
            '最高 ${Fmt.temp(today.tempMax ?? cur.temp, unit)} · 最低 ${Fmt.temp(today.tempMin ?? cur.temp, unit)} · 体感 ${Fmt.temp(cur.apparentTemp, unit)}',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: sky.onHeroSoft),
          ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: GlassPill(
                icon: Icons.thermostat_rounded,
                label: '体感',
                value: Fmt.temp(cur.apparentTemp, unit),
                background: sky.pill,
                foreground: sky.onHero,
                subColor: sky.onHeroSoft,
              ),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: GlassPill(
                icon: Icons.air_rounded,
                label: '风速 · ${beaufort.$2}',
                value: Fmt.wind(cur.windSpeed ?? 0, windUnit),
                background: sky.pill,
                foreground: sky.onHero,
                subColor: sky.onHeroSoft,
              ),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: GlassPill(
                icon: Icons.water_drop_outlined,
                label: '湿度',
                value: '${cur.humidity.round()}%',
                background: sky.pill,
                foreground: sky.onHero,
                subColor: sky.onHeroSoft,
              ),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: GlassPill(
                icon: Icons.wb_sunny_outlined,
                label: '紫外线 · ${uvLevel.$1}',
                value: uv.round().toString(),
                background: sky.pill,
                foreground: sky.onHero,
                subColor: sky.onHeroSoft,
              ),
            ),
          ],
        ),
      ],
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