import 'package:material_ui/material_ui.dart';

import '../../models/app_settings.dart';
import '../../state/app_scope.dart';
import '../../widgets/common.dart';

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

          // ---------------- 数据与隐私 ----------------
          const _GroupTitle(title: '数据与隐私'),
          BreezyCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: const [
                _InfoRow(icon: Icons.cloud_outlined, title: '天气数据', detail: 'Open-Meteo 免费开源气象 API（预报、空气质量、地理编码），无需 API Key。'),
                SizedBox(height: 12),
                _InfoRow(icon: Icons.privacy_tip_outlined, title: '定位方式', detail: '通过 IP 粗略定位，不申请 GPS 权限；也可以手动搜索并添加任意城市。'),
                SizedBox(height: 12),
                _InfoRow(icon: Icons.sync_rounded, title: '自动刷新', detail: '天气数据 10 分钟后视为过期；应用打开期间每 5 分钟检查并静默刷新，也支持下拉手动刷新。'),
                SizedBox(height: 12),
                _InfoRow(icon: Icons.phone_android_rounded, title: '本地存储', detail: '城市、设置、日程、闹钟与世界时钟仅保存在本机，不上传任何个人数据。'),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ---------------- 关于 ----------------
          const _GroupTitle(title: '关于'),
          BreezyCard(
            padding: const EdgeInsets.all(16),
            child: Row(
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
                        '版本 1.0.0 · 天气、日历、时钟三合一',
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
          ),
        ],
      ),
    );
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