import 'package:material_ui/material_ui.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../core/formatters.dart';
import '../../models/world_clock_city.dart';
import '../../state/app_scope.dart';
import '../../widgets/analog_clock.dart';
import '../../widgets/clock_ticker.dart';
import '../../widgets/common.dart';

/// 世界时钟：本地大表盘 + 已添加城市（模拟表盘 + 数字时间 + 日期差）。
class WorldClockView extends StatelessWidget {
  const WorldClockView({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final app = AppScope.of(context);
    final settings = app.settings;

    return ClockBuilder(
      builder: (context, now) {
        final localClock = Fmt.clockWithSeconds(now, settings.timeFormat24);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          children: [
            // 本地时间主卡片
            BreezyCard(
              padding: const EdgeInsets.all(18),
              color: scheme.primaryContainer.withValues(alpha: Theme.of(context).brightness == Brightness.dark ? 0.5 : 0.62),
              borderColor: scheme.primary.withValues(alpha: 0.18),
              child: Row(
                children: [
                  AnalogClock(time: now, size: 122, accent: scheme.primary),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.my_location_rounded, size: 14, color: scheme.primary),
                            const SizedBox(width: 4),
                            Text(
                              '本地时间',
                              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: scheme.primary),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            localClock,
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                              color: scheme.onSurface,
                              letterSpacing: 0.5,
                              height: 1.1,
                            ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          Fmt.monthDayWeek(now),
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: scheme.onSurfaceVariant),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${_utcOffsetLabel(now.timeZoneOffset)} · 24 小时制可在设置中切换',
                          style: TextStyle(fontSize: 11.5, color: scheme.onSurfaceVariant.withValues(alpha: 0.85)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Row(
                children: [
                  Text('世界时钟', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: scheme.onSurface)),
                  const SizedBox(width: 6),
                  Text('${app.worldClocks.length} 个城市', style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant)),
                ],
              ),
            ),
            if (app.worldClocks.isEmpty)
              BreezyCard(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    SoftIcon(icon: Icons.public_rounded, size: 40, color: scheme.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '还没有添加世界时钟。点击下方「添加城市」，随时掌握远方亲友的当地时间。',
                        style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant, height: 1.45),
                      ),
                    ),
                  ],
                ),
              )
            else
              for (final city in app.worldClocks) ...[
                _WorldCityCard(city: city, now: now, use24: settings.timeFormat24),
                const SizedBox(height: 10),
              ],
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _showAddCitySheet(context),
                icon: const Icon(Icons.add_rounded, size: 20),
                label: const Text('添加城市'),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showAddCitySheet(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: isDark ? const Color(0xFF141D29) : const Color(0xFFF7F9FC),
      builder: (_) => const _AddWorldCitySheet(),
    );
  }

  static String _utcOffsetLabel(Duration d) {
    final sign = d.isNegative ? '-' : '+';
    final totalMinutes = d.inMinutes.abs();
    final h = totalMinutes ~/ 60;
    final m = totalMinutes % 60;
    return 'UTC$sign$h${m == 0 ? '' : ':${m.toString().padLeft(2, '0')}'}';
  }
}

class _WorldCityCard extends StatelessWidget {
  const _WorldCityCard({required this.city, required this.now, required this.use24});

  final WorldClockCity city;
  final DateTime now;
  final bool use24;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final app = AppScope.read(context);

    tz.TZDateTime? cityTime;
    try {
      cityTime = tz.TZDateTime.from(now, tz.getLocation(city.timezone));
    } catch (_) {
      cityTime = null;
    }

    if (cityTime == null) {
      return const SizedBox.shrink();
    }

    final diff = Fmt.daysBetween(now, cityTime);
    String diffLabel;
    Color diffColor;
    if (diff == 0) {
      diffLabel = '今天';
      diffColor = const Color(0xFF22A06B);
    } else if (diff > 0) {
      diffLabel = '明天 · 早 $diff 天';
      diffColor = const Color(0xFFF08A24);
    } else {
      diffLabel = '昨天 · 晚 ${-diff} 天';
      diffColor = const Color(0xFF7C6BD6);
    }

    final isDaytime = cityTime.hour >= 6 && cityTime.hour < 18;

    return BreezyCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
      child: Row(
        children: [
          AnalogClock(time: cityTime, size: 78, accent: diffColor),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        city.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: scheme.onSurface),
                      ),
                    ),
                    if (city.country.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      Text(city.country, style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
                    ],
                    const SizedBox(width: 6),
                    Icon(
                      isDaytime ? Icons.wb_sunny_rounded : Icons.nightlight_round,
                      size: 14,
                      color: isDaytime ? const Color(0xFFF0A500) : const Color(0xFF7C6BD6),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    Fmt.clock(cityTime, use24),
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                      height: 1.1,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  runSpacing: 2,
                  children: [
                    Text(
                      Fmt.monthDayWeek(cityTime),
                      style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant, fontWeight: FontWeight.w500),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: diffColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        diffLabel,
                        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: diffColor),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: '移除',
            icon: Icon(Icons.close_rounded, size: 20, color: scheme.onSurfaceVariant.withValues(alpha: 0.8)),
            onPressed: () => app.removeWorldClock(city.id),
          ),
        ],
      ),
    );
  }
}

class _AddWorldCitySheet extends StatefulWidget {
  const _AddWorldCitySheet();

  @override
  State<_AddWorldCitySheet> createState() => _AddWorldCitySheetState();
}

class _AddWorldCitySheetState extends State<_AddWorldCitySheet> {
  final TextEditingController _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final app = AppScope.of(context);
    final q = _query.text.trim().toLowerCase();
    final list = kWorldCities.where((c) {
      if (q.isEmpty) return true;
      return c.name.toLowerCase().contains(q) ||
          c.country.toLowerCase().contains(q) ||
          c.timezone.toLowerCase().contains(q);
    }).toList();

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.74,
        child: ClockBuilder(
          builder: (context, now) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: SheetHeader(
                title: '添加世界时钟',
                subtitle: '选择城市，随时查看当地时间和日期差',
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextField(
                controller: _query,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: '搜索城市、国家或时区，如：东京、伦敦',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: list.isEmpty
                  ? const EmptyHint(icon: Icons.public_off_rounded, title: '没有匹配的城市', subtitle: '试试城市中文名、国家名或时区名')
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      itemCount: list.length,
                      itemBuilder: (context, i) {
                        final city = list[i];
                        final added = app.hasWorldClock(city);
                        DateTime? cityTime;
                        try {
                          cityTime = tz.TZDateTime.from(now, tz.getLocation(city.timezone));
                        } catch (_) {
                          cityTime = null;
                        }
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Material(
                            color: scheme.surfaceContainerLowest,
                            borderRadius: BorderRadius.circular(18),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: added
                                  ? null
                                  : () async {
                                      await app.addWorldClock(city);
                                      if (context.mounted) Navigator.of(context).pop();
                                    },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                                child: Row(
                                  children: [
                                    SoftIcon(icon: Icons.schedule_rounded, size: 38, color: scheme.primary),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            city.name,
                                            style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: scheme.onSurface),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${city.country} · ${city.timezone}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(fontSize: 11.5, color: scheme.onSurfaceVariant),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (cityTime != null)
                                      Text(
                                        Fmt.clock(cityTime, true),
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                    const SizedBox(width: 10),
                                    Icon(
                                      added ? Icons.check_circle_rounded : Icons.add_circle_outline_rounded,
                                      size: 22,
                                      color: added ? scheme.onSurfaceVariant.withValues(alpha: 0.6) : scheme.primary,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}