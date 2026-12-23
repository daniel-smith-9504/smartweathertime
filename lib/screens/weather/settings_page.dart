import 'package:material_ui/material_ui.dart';

import '../../core/app_version.dart';
import '../../models/app_settings.dart';
import '../../models/data_sources.dart';
import '../../services/native_bridge.dart';
import '../../state/app_scope.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';
import 'background_guide_page.dart';

/// 设置页：主题、单位制、天气主页卡片显隐、数据说明。
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final settings = app.settings;

    return Scaffold(
      appBar: AppBar(
        title: const Text('设置'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 36),
        children: [
          // ---------------- 外观 ----------------
          const _GroupTitle(title: '外观'),
          BreezyCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _FieldLabel(title: '主题模式', subtitle: '深色模式会同时改变天气天空配色'),
                const SizedBox(height: 10),
                PillTabs<AppThemeMode>(
                  stretch: true,
                  values: const [AppThemeMode.system, AppThemeMode.light, AppThemeMode.dark],
                  labels: const ['跟随系统', '浅色', '深色'],
                  icons: const [Icons.brightness_auto_rounded, Icons.light_mode_outlined, Icons.dark_mode_outlined],
                  selected: settings.themeMode,
                  onChanged: (v) => app.updateSettings(settings.copyWith(themeMode: v)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ---------------- 单位 ----------------
          const _GroupTitle(title: '单位与时间'),
          BreezyCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _FieldLabel(title: '温度', subtitle: '当前：${settings.tempUnit == TempUnit.celsius ? '摄氏度 °C' : '华氏度 °F'}'),
                const SizedBox(height: 10),
                PillTabs<TempUnit>(
                  stretch: true,
                  values: const [TempUnit.celsius, TempUnit.fahrenheit],
                  labels: const ['摄氏度 °C', '华氏度 °F'],
                  selected: settings.tempUnit,
                  onChanged: (v) => app.updateSettings(settings.copyWith(tempUnit: v)),
                ),
                const SizedBox(height: 18),
                Divider(color: scheme.outlineVariant.withValues(alpha: 0.5)),
                const SizedBox(height: 16),
                _FieldLabel(title: '风速', subtitle: '当前：${_windName(settings.windUnit)}'),
                const SizedBox(height: 10),
                PillTabs<WindUnit>(
                  stretch: true,
                  values: const [WindUnit.kmh, WindUnit.ms, WindUnit.mph],
                  labels: const ['km/h', 'm/s', 'mph'],
                  selected: settings.windUnit,
                  onChanged: (v) => app.updateSettings(settings.copyWith(windUnit: v)),
                ),
                const SizedBox(height: 18),
                Divider(color: scheme.outlineVariant.withValues(alpha: 0.5)),
                const SizedBox(height: 16),
                _FieldLabel(title: '气压', subtitle: '当前：${_pressureName(settings.pressureUnit)}'),
                const SizedBox(height: 10),
                PillTabs<PressureUnit>(
                  stretch: true,
                  values: const [PressureUnit.hpa, PressureUnit.mmhg, PressureUnit.inhg],
                  labels: const ['hPa', 'mmHg', 'inHg'],
                  selected: settings.pressureUnit,
                  onChanged: (v) => app.updateSettings(settings.copyWith(pressureUnit: v)),
                ),
                const SizedBox(height: 18),
                Divider(color: scheme.outlineVariant.withValues(alpha: 0.5)),
                const SizedBox(height: 16),
                _FieldLabel(title: '时间格式', subtitle: '影响逐小时预报与世界时钟的显示'),
                const SizedBox(height: 10),
                PillTabs<bool>(
                  stretch: true,
                  values: const [true, false],
                  labels: const ['24 小时制', '12 小时制 AM/PM'],
                  selected: settings.timeFormat24,
                  onChanged: (v) => app.updateSettings(settings.copyWith(timeFormat24: v)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ---------------- 主界面卡片 ----------------
          const _GroupTitle(title: '天气主页卡片', subtitle: '像 Breezy 一样自由决定主页显示哪些模块'),
          BreezyCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Column(
              children: [
                for (var i = 0; i < WeatherSection.all.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: scheme.outlineVariant.withValues(alpha: 0.45)),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    child: Row(
                      children: [
                        SoftIcon(
                          icon: _sectionIcon(WeatherSection.all[i]),
                          size: 36,
                          color: settings.isSectionVisible(WeatherSection.all[i]) ? scheme.primary : scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                WeatherSection.titles[WeatherSection.all[i]]!,
                                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: scheme.onSurface),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                WeatherSection.descriptions[WeatherSection.all[i]]!,
                                style: TextStyle(fontSize: 11.5, color: scheme.onSurfaceVariant, height: 1.35),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: settings.isSectionVisible(WeatherSection.all[i]),
                          onChanged: (_) => app.toggleSection(WeatherSection.all[i]),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ---------------- 天气数据源 ----------------
          const _GroupTitle(title: '天气数据源', subtitle: '自行选择天气接口与 IP 定位服务，全部免费且无需 API Key'),
          const _DataSourceSection(),
          const SizedBox(height: 20),

          // ---------------- 后台运行与通知（仅 Android 原生能力） ----------------
          if (NativeBridge.supported) ...[
            const _GroupTitle(title: '后台运行与通知', subtitle: '系统闹钟、天气常驻通知、桌面小组件与自启动保护'),
            const _BackgroundSection(),
            const SizedBox(height: 20),
          ],

          // ---------------- 数据与隐私 ----------------
          const _GroupTitle(title: '数据与隐私'),
          BreezyCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _InfoRow(
                  icon: Icons.cloud_outlined,
                  title: '天气数据',
                  detail:
                      '当前使用 ${settings.weatherApi.label}（${settings.weatherApi.host}）；城市搜索使用 Open-Meteo 地理编码。全部为免费、无需自行申请 API Key 的公开接口，可在上方「天气数据源」中随时更换。',
                ),
                const SizedBox(height: 12),
                _InfoRow(
                  icon: Icons.privacy_tip_outlined,
                  title: '定位方式',
                  detail:
                      '${settings.preciseLocation ? '点击「使用我的位置」时优先调用系统定位（GPS / 网络，需授予位置权限），可精确到区县；关闭或不可用时改用 ' : '当前使用 '}${settings.geoProvider.label} 通过 IP 粗略定位（仅城市级，可能显示为运营商出口所在省会）。也可以手动搜索并添加任意城市，支持「霍州」等中文县级市。',
                ),
                const SizedBox(height: 12),
                const _InfoRow(icon: Icons.sync_rounded, title: '自动刷新', detail: '天气数据 10 分钟后视为过期；应用打开期间每 5 分钟检查并静默刷新，也支持下拉手动刷新。'),
                const SizedBox(height: 12),
                const _InfoRow(icon: Icons.phone_android_rounded, title: '本地存储', detail: '城市、设置、日程、闹钟与世界时钟仅保存在本机，不上传任何个人数据。'),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ---------------- 关于 ----------------
          const _GroupTitle(title: '关于'),
          BreezyCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF58B0F0), Color(0xFF1F6FD0)],
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(Icons.wb_sunny_rounded, color: Colors.white, size: 28),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('晴时 SmartWeatherTime', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: scheme.onSurface)),
                          const SizedBox(height: 3),
                          Text(
                            '版本 $kAppVersionName · 天气、日历、时钟三合一',
                            style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'github.com/daniel-smith-9504/smartweathertime',
                            style: TextStyle(fontSize: 11.5, color: scheme.primary, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Divider(height: 1, color: scheme.outlineVariant.withValues(alpha: 0.5)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.system_update_alt_rounded, size: 20, color: scheme.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _updateStatusText(app),
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: scheme.onSurfaceVariant),
                      ),
                    ),
                    TextButton(
                      onPressed: app.updateChecking || app.updateDownloading
                          ? null
                          : () async {
                              if (app.updateDownloaded) {
                                final st = await app.installUpdate();
                                if (st == 'needPermission' && context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('请在系统设置里允许「安装未知应用」，返回后再次点击安装')),
                                  );
                                }
                              } else if (app.updateAvailable || app.updateFailed) {
                                await app.startUpdate();
                              } else {
                                await app.checkForUpdate();
                              }
                            },
                      child: Text(app.updateDownloaded
                          ? '立即安装'
                          : app.updateDownloading
                              ? '下载中'
                              : (app.updateAvailable || app.updateFailed)
                                  ? (app.updateFailed ? '重试' : '更新')
                                  : '检查更新'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _updateStatusText(AppState app) {
    final info = app.availableUpdate;
    if (app.updateChecking) return '正在检查更新…';
    if (app.updateDownloading) return 'v${info?.versionName ?? ''} 正在后台下载 ${app.updateProgress}%';
    if (app.updateDownloaded) return 'v${info?.versionName ?? ''} 已下载，可立即安装';
    if (app.updateFailed) return '更新失败，点击重试';
    if (app.updateAvailable && info != null) return '发现新版本 v${info.versionName}';
    return app.updateMessage ?? '进入应用时自动检查更新';
  }

  static String _windName(WindUnit u) {
    switch (u) {
      case WindUnit.kmh:
        return '千米/小时 km/h';
      case WindUnit.ms:
        return '米/秒 m/s';
      case WindUnit.mph:
        return '英里/小时 mph';
    }
  }

  static String _pressureName(PressureUnit u) {
    switch (u) {
      case PressureUnit.hpa:
        return '百帕 hPa';
      case PressureUnit.mmhg:
        return '毫米汞柱 mmHg';
      case PressureUnit.inhg:
        return '英寸汞柱 inHg';
    }
  }

  static IconData _sectionIcon(String id) {
    switch (id) {
      case WeatherSection.nowcast:
        return Icons.water_drop_outlined;
      case WeatherSection.hourly:
        return Icons.schedule_rounded;
      case WeatherSection.daily:
        return Icons.calendar_month_rounded;
      case WeatherSection.air:
        return Icons.air_rounded;
      case WeatherSection.sunMoon:
        return Icons.wb_twilight_rounded;
      case WeatherSection.details:
        return Icons.grid_view_rounded;
      case WeatherSection.life:
        return Icons.lightbulb_outline_rounded;
      default:
        return Icons.widgets_outlined;
    }
  }
}

/// 天气数据源设置区：天气接口 + IP 定位服务（均只列出免费、无需 API Key 的公开接口）。
class _DataSourceSection extends StatelessWidget {
  const _DataSourceSection();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final settings = app.settings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BreezyCard(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _FieldLabel(
                title: '天气接口',
                subtitle: '当前：${settings.weatherApi.label} · ${settings.weatherApi.tagline}',
              ),
              const SizedBox(height: 4),
              for (var i = 0; i < WeatherApi.values.length; i++) ...[
                if (i > 0) Divider(height: 1, color: scheme.outlineVariant.withValues(alpha: 0.45)),
                _ChoiceTile(
                  selected: settings.weatherApi == WeatherApi.values[i],
                  title: WeatherApi.values[i].label,
                  badge: WeatherApi.values[i].tagline,
                  onTap: () {
                    final api = WeatherApi.values[i];
                    if (app.settings.weatherApi == api) return;
                    app.updateSettings(app.settings.copyWith(weatherApi: api));
                  },
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        BreezyCard(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(Icons.location_on_rounded, size: 20, color: scheme.primary),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '优先使用系统定位（更准确）',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: scheme.onSurface),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '开启后点击「使用我的位置」会请求系统位置权限，用 GPS / Wi-Fi / 基站定位到所在区县（例如山西临汾霍州），不再只靠 IP 定位到省会；关闭则改用下方所选的 IP 定位服务。',
                          style: TextStyle(fontSize: 12, height: 1.45, color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Switch(
                    value: settings.preciseLocation,
                    onChanged: (v) => app.updateSettings(app.settings.copyWith(preciseLocation: v)),
                  ),
                ],
              ),
              Divider(height: 24, color: scheme.outlineVariant.withValues(alpha: 0.45)),
              _FieldLabel(
                title: 'IP 定位服务',
                subtitle: settings.preciseLocation
                    ? '备用 · 当前：${settings.geoProvider.label}（${settings.geoProvider.host}）'
                    : '当前：${settings.geoProvider.label}（${settings.geoProvider.host}）',
              ),
              const SizedBox(height: 4),
              for (var i = 0; i < IpGeoProvider.values.length; i++) ...[
                if (i > 0) Divider(height: 1, color: scheme.outlineVariant.withValues(alpha: 0.45)),
                _ChoiceTile(
                  selected: settings.geoProvider == IpGeoProvider.values[i],
                  title: IpGeoProvider.values[i].label,
                  onTap: () {
                    final provider = IpGeoProvider.values[i];
                    if (app.settings.geoProvider == provider) return;
                    app.updateSettings(app.settings.copyWith(geoProvider: provider));
                  },
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// 单选样式的数据源选项。
class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.selected,
    required this.title,
    this.subtitle,
    required this.onTap,
    this.badge,
    this.footnote,
  });

  final bool selected;
  final String title;
  final String? badge;
  final String? subtitle;
  final String? footnote;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(
                selected ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded,
                size: 22,
                color: selected ? scheme.primary : scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: selected ? scheme.primary : scheme.onSurface,
                          ),
                        ),
                      ),
                      if (badge != null) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: scheme.primary.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            badge!,
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: scheme.primary, height: 1.2),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 3),
                    Text(subtitle!, style: TextStyle(fontSize: 12, height: 1.45, color: scheme.onSurfaceVariant)),
                  ],
                  if (footnote != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      footnote!,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurfaceVariant.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 后台运行与通知设置区：常驻服务开关 + 各系统权限 / 小组件状态与一键跳转。
class _BackgroundSection extends StatefulWidget {
  const _BackgroundSection();

  @override
  State<_BackgroundSection> createState() => _BackgroundSectionState();
}

class _BackgroundSectionState extends State<_BackgroundSection> with WidgetsBindingObserver {
  NativeStatus? _status;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final s = await NativeBridge.getStatus();
    if (mounted && s != null) setState(() => _status = s);
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    await _refresh();
  }

  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final status = _status;
    final sdk = status?.sdkInt ?? 0;
    final fullScreenOk = sdk < 34 || (status?.canUseFullScreenIntent ?? true);

    return Column(
      children: [
        BreezyCard(
          padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
          child: Row(
            children: [
              SoftIcon(icon: Icons.notifications_active_rounded, size: 40, color: scheme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('天气常驻通知', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: scheme.onSurface)),
                    const SizedBox(height: 2),
                    Text(
                      '通知栏常驻显示当前城市天气，并保持后台每约 30 分钟自动刷新与小组件更新。',
                      style: TextStyle(fontSize: 11.5, color: scheme.onSurfaceVariant, height: 1.4),
                    ),
                  ],
                ),
              ),
              Switch(
                value: app.settings.backgroundService,
                onChanged: (v) => app.updateSettings(app.settings.copyWith(backgroundService: v)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        BreezyCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Column(
            children: [
              _StatusTile(
                icon: Icons.notifications_outlined,
                title: '通知权限',
                ok: status?.notificationsEnabled,
                okText: '已允许',
                badText: '未允许，常驻通知与响铃提醒无法展示',
                actionLabel: '去开启',
                onAction: _busy
                    ? null
                    : () => _run(() async {
                          if (status?.notificationsEnabled == true) {
                            await NativeBridge.openNotificationSettings();
                          } else {
                            final granted = await NativeBridge.requestNotificationPermission();
                            if (!granted) await NativeBridge.openNotificationSettings();
                          }
                        }),
              ),
              Divider(height: 1, color: scheme.outlineVariant.withValues(alpha: 0.45)),
              _StatusTile(
                icon: Icons.battery_saver_outlined,
                title: '电池优化',
                ok: status?.ignoringBatteryOptimizations,
                okText: '已忽略，不受省电优化限制',
                badText: '仍受省电优化限制，息屏后可能被限制后台',
                actionLabel: '去设置',
                onAction: _busy
                    ? null
                    : () => _run(() async {
                          await NativeBridge.requestIgnoreBatteryOptimizations();
                          _snack('请在弹出的系统窗口中选择「允许」');
                        }),
              ),
              Divider(height: 1, color: scheme.outlineVariant.withValues(alpha: 0.45)),
              _StatusTile(
                icon: Icons.alarm_on_rounded,
                title: '系统闹钟与全屏提醒',
                ok: status == null ? null : fullScreenOk,
                okText: sdk >= 34 ? '全屏提醒已允许，锁屏也会弹出响铃界面' : '系统闹钟已就绪（setAlarmClock）',
                badText: '全屏提醒未允许，锁屏时可能只显示通知',
                actionLabel: '去设置',
                onAction: _busy
                    ? null
                    : () => _run(() async {
                          if (sdk >= 34) {
                            await NativeBridge.openFullScreenIntentSettings();
                          } else {
                            await NativeBridge.openExactAlarmSettings();
                          }
                        }),
              ),
              Divider(height: 1, color: scheme.outlineVariant.withValues(alpha: 0.45)),
              _StatusTile(
                icon: Icons.layers_rounded,
                title: '后台弹出界面',
                ok: status?.overlayAllowed,
                okText: '已允许，闹钟 / 计时器 / 日程提醒到点直接弹出全屏界面',
                badText: '未允许，亮屏时可能只弹出通知',
                actionLabel: '去开启',
                onAction: _busy
                    ? null
                    : () => _run(() async {
                          await NativeBridge.openOverlaySettings();
                          _snack('请允许晴时「显示在其他应用上层 / 后台弹出界面」，返回后自动检测状态');
                        }),
              ),
              Divider(height: 1, color: scheme.outlineVariant.withValues(alpha: 0.45)),
              _StatusTile(
                icon: Icons.rocket_launch_outlined,
                title: '自启动 / 后台运行',
                ok: null,
                okText: '',
                badText: '',
                neutralText: status == null ? '点击前往系统设置' : '${status.vendorName} · 需手动确认',
                actionLabel: '去设置',
                onAction: _busy
                    ? null
                    : () => _run(() async {
                          final opened = await NativeBridge.openAutoStartSettings();
                          if (!opened) _snack('已打开应用详情页：请手动找到「自启动 / 后台运行」并允许晴时');
                        }),
              ),
              Divider(height: 1, color: scheme.outlineVariant.withValues(alpha: 0.45)),
              _StatusTile(
                icon: Icons.widgets_outlined,
                title: '桌面小组件',
                ok: null,
                okText: '',
                badText: '',
                neutralText: status?.widgetPinSupported == true ? '4×2 天气小组件，可一键添加到桌面' : '长按桌面空白处 → 小组件 → 晴时',
                actionLabel: '添加',
                onAction: _busy
                    ? null
                    : () => _run(() async {
                          final ok = await NativeBridge.requestPinWidget();
                          if (!mounted) return;
                          _snack(ok ? '已发送添加小组件请求，请在桌面确认' : '当前桌面不支持一键添加：请长按桌面空白处 → 小组件 → 晴时');
                        }),
              ),
              Divider(height: 1, color: scheme.outlineVariant.withValues(alpha: 0.45)),
              _StatusTile(
                icon: Icons.sync_rounded,
                title: '常驻服务状态',
                ok: status?.serviceRunning,
                okText: '运行中',
                badText: app.settings.backgroundService ? '尚未启动' : '已关闭（常驻通知开关已关）',
                actionLabel: '立即刷新',
                onAction: _busy
                    ? null
                    : () => _run(() async {
                          await NativeBridge.refreshWeather();
                          _snack('已请求刷新天气，通知与小组件稍后更新');
                        }),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        BreezyCard(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: ListTile(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            leading: SoftIcon(icon: Icons.shield_moon_rounded, size: 38, color: scheme.primary),
            title: Text("后台运行保护指南（Don't kill my app）", style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: scheme.onSurface)),
            subtitle: Text('按机型一步步允许自启动、后台运行与电池白名单', style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant, height: 1.4)),
            trailing: Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
            onTap: () async {
              await openBackgroundGuide(context);
              _refresh();
            },
          ),
        ),
      ],
    );
  }
}

class _StatusTile extends StatelessWidget {
  const _StatusTile({
    required this.icon,
    required this.title,
    required this.ok,
    required this.okText,
    required this.badText,
    required this.actionLabel,
    this.neutralText,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final bool? ok;
  final String okText;
  final String badText;
  final String? neutralText;
  final String actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final okColor = dark ? const Color(0xFF5AD59A) : const Color(0xFF1E9E63);
    final badColor = dark ? const Color(0xFFFF9A8A) : const Color(0xFFD2453B);
    final text = ok == null ? (neutralText ?? '') : (ok! ? okText : badText);
    final color = ok == null ? scheme.onSurfaceVariant : (ok! ? okColor : badColor);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Icon(icon, size: 20, color: scheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: scheme.onSurface)),
                if (text.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (ok != null) ...[
                        Padding(
                          padding: const EdgeInsets.only(top: 1.5),
                          child: Icon(ok! ? Icons.check_circle_rounded : Icons.error_outline_rounded, size: 12, color: color),
                        ),
                        const SizedBox(width: 4),
                      ],
                      Expanded(child: Text(text, style: TextStyle(fontSize: 11.5, color: color, height: 1.35))),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 6),
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(0, 32),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(actionLabel, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}

class _GroupTitle extends StatelessWidget {
  const _GroupTitle({required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: scheme.onSurface)),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(subtitle!, style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant, height: 1.4)),
          ],
        ],
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: scheme.onSurface)),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(subtitle!, style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
        ],
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.title, required this.detail});

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 19, color: scheme.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: scheme.onSurface)),
              const SizedBox(height: 2),
              Text(detail, style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant, height: 1.5)),
            ],
          ),
        ),
      ],
    );
  }
}