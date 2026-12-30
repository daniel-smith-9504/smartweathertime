import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../core/daily_culture.dart';
import '../../core/lunar_utils.dart';
import '../../models/calendar_event.dart';
import '../../state/app_scope.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';
import 'event_editor_sheet.dart';

/// 日历页：月视图 + 农历 / 节气 / 节日 / 宜忌 + 日程管理。
class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage>
    with WidgetsBindingObserver {
  late DateTime _month; // 当前展示月份的第一天
  late DateTime _selected; // 选中的日期（00:00）
  late DateTime _knownToday; // 页面当前认定的“今天”，跨过午夜时自动更新
  Timer? _midnightTimer;

  DateTime get _today {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final t = _today;
    _knownToday = t;
    _month = DateTime(t.year, t.month, 1);
    _selected = t;
    _scheduleMidnightRefresh();
  }

  @override
  void dispose() {
    _midnightTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// 应用常驻后台时计时器可能被延迟，回到前台时再核对一次日期。
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshForNewDay();
  }

  void _scheduleMidnightRefresh() {
    _midnightTimer?.cancel();
    final now = DateTime.now();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1);
    // 多等 1 秒，避免系统时间精度导致触发时仍处于前一天 23:59:59。
    _midnightTimer = Timer(
      nextMidnight.difference(now) + const Duration(seconds: 1),
      _refreshForNewDay,
    );
  }

  /// 跨过午夜后刷新“今天”：如果原本选中的是旧“今天”，自动跟随到新一天；
  /// 如果原本停在旧“今天”所在月份，也跟随切到新月份。
  void _refreshForNewDay() {
    if (!mounted) return;
    final t = _today;
    if (t != _knownToday) {
      final wasTodaySelected = _selected == _knownToday;
      final wasViewingTodayMonth =
          _month.year == _knownToday.year && _month.month == _knownToday.month;
      setState(() {
        _knownToday = t;
        if (wasTodaySelected) {
          _selected = t;
          _month = DateTime(t.year, t.month, 1);
        } else if (wasViewingTodayMonth) {
          _month = DateTime(t.year, t.month, 1);
        }
      });
    }
    _scheduleMidnightRefresh();
  }

  void _changeMonth(int delta) {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta, 1);
    });
  }

  void _goToday() {
    final t = _today;
    setState(() {
      _knownToday = t;
      _month = DateTime(t.year, t.month, 1);
      _selected = t;
    });
    _scheduleMidnightRefresh();
  }

  void _select(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    setState(() {
      _selected = d;
      if (d.year != _month.year || d.month != _month.month) {
        _month = DateTime(d.year, d.month, 1);
      }
    });
  }

  Future<void> _pickMonth() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final picked = await showModalBottomSheet<DateTime>(
      context: context,
      useSafeArea: true,
      backgroundColor: isDark
          ? const Color(0xFF141D29)
          : const Color(0xFFF7F9FC),
      builder: (_) => _MonthPickerSheet(initial: _month),
    );
    if (picked != null && mounted) {
      setState(() => _month = DateTime(picked.year, picked.month, 1));
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final today = _today;
    final todayInfo = LunarCalendar.infoFor(today);

    // 计算 6 行内的所有日期（按周一起始）。
    final firstWeekday = DateTime(_month.year, _month.month, 1).weekday; // 1=周一
    final leading = firstWeekday - 1;
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final totalCells = ((leading + daysInMonth + 6) ~/ 7) * 7;
    final firstCellDate = DateTime(_month.year, _month.month, 1 - leading);
    final weeks = totalCells ~/ 7;

    return Scaffold(
      backgroundColor: scheme.surface,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverToBoxAdapter(
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '日历',
                                style: TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w800,
                                  color: scheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${Fmt.monthDayWeek(today)} · 农历${todayInfo.lunarMonth}${todayInfo.lunarDay}',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: scheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: _goToday,
                          icon: const Icon(Icons.today_rounded, size: 17),
                          label: const Text('回到今天'),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 9,
                            ),
                            textStyle: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        IconButton.filledTonal(
                          tooltip: '上个月',
                          onPressed: () => _changeMonth(-1),
                          icon: const Icon(Icons.chevron_left_rounded),
                        ),
                        Expanded(
                          child: InkWell(
                            onTap: _pickMonth,
                            borderRadius: BorderRadius.circular(16),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Flexible(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        '${_month.year}年${_month.month}月',
                                        style: TextStyle(
                                          fontSize: 21,
                                          fontWeight: FontWeight.w800,
                                          color: scheme.onSurface,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  Icon(
                                    Icons.expand_more_rounded,
                                    size: 21,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        IconButton.filledTonal(
                          tooltip: '下个月',
                          onPressed: () => _changeMonth(1),
                          icon: const Icon(Icons.chevron_right_rounded),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ---------------- 今日诗句 / 宜做 ----------------
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
              child: Column(
                children: [_TodayCultureCard(today: today, info: todayInfo)],
              ),
            ),
          ),

          // ---------------- 月历网格 ----------------
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              child: BreezyCard(
                padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
                child: Column(
                  children: [
                    Row(
                      children: [
                        for (var i = 0; i < 7; i++)
                          Expanded(
                            child: Center(
                              child: Text(
                                const ['一', '二', '三', '四', '五', '六', '日'][i],
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: i >= 5
                                      ? scheme.primary
                                      : scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onHorizontalDragEnd: (d) {
                        final v = d.primaryVelocity ?? 0;
                        if (v > 260) _changeMonth(-1);
                        if (v < -260) _changeMonth(1);
                      },
                      child: Column(
                        children: [
                          for (var w = 0; w < weeks; w++)
                            Row(
                              children: [
                                for (var i = 0; i < 7; i++)
                                  Expanded(
                                    child: _buildCell(
                                      date: firstCellDate.add(
                                        Duration(days: w * 7 + i),
                                      ),
                                      today: today,
                                      app: app,
                                    ),
                                  ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ---------------- 选中日期详情 + 日程 ----------------
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 30),
              child: Column(
                children: [
                  _SelectedDayCard(
                    date: _selected,
                    isToday: Fmt.isSameDay(_selected, today),
                  ),
                  const SizedBox(height: 14),
                  _ScheduleCard(date: _selected),
                  const SizedBox(height: 14),
                  _MonthAgendaCard(
                    month: _month,
                    selected: _selected,
                    onTapDate: _select,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCell({
    required DateTime date,
    required DateTime today,
    required AppState app,
  }) {
    final info = LunarCalendar.infoFor(date);
    final events = app.eventsOn(date);
    return _DayCell(
      date: date,
      info: info,
      inMonth: date.month == _month.month && date.year == _month.year,
      isToday: Fmt.isSameDay(date, today),
      isSelected: Fmt.isSameDay(date, _selected),
      eventColor: events.isEmpty ? null : eventColor(events.first.colorIndex),
      onTap: () => _select(date),
    );
  }
}

// -----------------------------------------------------------------------------
// 日期格子
// -----------------------------------------------------------------------------

/// 今日文化卡片：自动匹配节气 / 节日 / 时令诗句与今日适合做的事。
class _TodayCultureCard extends StatelessWidget {
  const _TodayCultureCard({required this.today, required this.info});

  final DateTime today;
  final LunarDayInfo info;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final culture = cultureFor(today);
    final season = switch (today.month) {
      3 || 4 || 5 => (const Color(0xFF4CAF7A), const Color(0xFFDDF6E8)),
      6 || 7 || 8 => (const Color(0xFF2F9BD8), const Color(0xFFDDF2FD)),
      9 || 10 || 11 => (const Color(0xFFD9822B), const Color(0xFFFBEDD9)),
      _ => (const Color(0xFF5B6CB8), const Color(0xFFE7EAFA)),
    };
    final accent = season.$1;
    final soft = isDark ? accent.withValues(alpha: 0.18) : season.$2;
    final suitable = <String>[];
    for (final item in [...culture.suitable, ...info.yi]) {
      final t = item.trim();
      if (t.isNotEmpty && !suitable.contains(t)) suitable.add(t);
      if (suitable.length >= 5) break;
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [accent.withValues(alpha: 0.28), scheme.surfaceContainerLow]
              : [soft, Colors.white],
        ),
        border: Border.all(
          color: accent.withValues(alpha: isDark ? 0.35 : 0.22),
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: accent.withValues(alpha: 0.10),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  culture.badge,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '今日 · ${culture.title}',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              Text(
                '${today.month}月${today.day}日',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            culture.lines,
            style: TextStyle(
              fontSize: 17.5,
              height: 1.58,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              '—— ${culture.author}《${culture.poemTitle}》',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          if (culture.note.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              culture.note,
              style: TextStyle(
                fontSize: 11.5,
                height: 1.4,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
          if (suitable.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3.5,
                  ),
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    '今日宜',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                for (final s in suitable)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? scheme.surfaceContainerHighest.withValues(
                              alpha: 0.55,
                            )
                          : Colors.white.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: accent.withValues(alpha: 0.18)),
                    ),
                    child: Text(
                      s,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.date,
    required this.info,
    required this.inMonth,
    required this.isToday,
    required this.isSelected,
    required this.eventColor,
    required this.onTap,
  });

  final DateTime date;
  final LunarDayInfo info;
  final bool inMonth;
  final bool isToday;
  final bool isSelected;
  final Color? eventColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isWeekend = date.weekday >= 6;

    Color numColor;
    if (isToday) {
      numColor = scheme.onPrimary;
    } else if (!inMonth) {
      numColor = scheme.onSurface.withValues(alpha: 0.30);
    } else if (isWeekend) {
      numColor = scheme.primary;
    } else {
      numColor = scheme.onSurface;
    }

    Color subColor;
    if (info.isFestival) {
      subColor = const Color(0xFFD6453D);
    } else if (info.isJieQi) {
      subColor = const Color(0xFF1A8F6E);
    } else {
      subColor = scheme.onSurfaceVariant;
    }
    if (!inMonth) {
      subColor = subColor.withValues(alpha: 0.38);
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        height: 56,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 32,
              height: 30,
              decoration: BoxDecoration(
                color: isToday
                    ? scheme.primary
                    : isSelected
                    ? scheme.primary.withValues(alpha: 0.13)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(isToday ? 11 : 10),
                border: isSelected && !isToday
                    ? Border.all(
                        color: scheme.primary.withValues(alpha: 0.55),
                        width: 1.4,
                      )
                    : null,
              ),
              alignment: Alignment.center,
              child: Text(
                '${date.day}',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: numColor,
                  height: 1.1,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              info.cellLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: subColor,
                height: 1.15,
              ),
            ),
            const SizedBox(height: 2),
            SizedBox(
              height: 5,
              child: eventColor == null
                  ? null
                  : Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: eventColor,
                        shape: BoxShape.circle,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// 选中日期：农历信息卡片
// -----------------------------------------------------------------------------

class _SelectedDayCard extends StatelessWidget {
  const _SelectedDayCard({required this.date, required this.isToday});

  final DateTime date;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final info = LunarCalendar.infoFor(date);
    final daysToJq = info.daysToNextJieQi;

    Widget chip(String text, {Color? color}) {
      final c = color ?? scheme.onSurfaceVariant;
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: c.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: c,
          ),
        ),
      );
    }

    return BreezyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '${date.month}月${date.day}日',
                          style: TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.w800,
                            color: scheme.onSurface,
                            height: 1.1,
                          ),
                        ),
                        if (isToday) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.primary,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Text(
                              '今天',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: scheme.onPrimary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${Fmt.weekdayLong(date)} · ${info.xingZuo} · ${date.year}年',
                      style: TextStyle(
                        fontSize: 13,
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Text(
                      info.isFestival ? info.cellLabel : info.lunarMonth,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: scheme.primary,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      info.lunarDay,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              chip('${info.yearGanZhi}年 · 属${info.shengXiao}'),
              chip('${info.dayGanZhi}日'),
              if (info.isJieQi)
                chip('节气 · ${info.jieQi}', color: const Color(0xFF1A8F6E)),
              for (final f in info.festivals)
                chip(f, color: const Color(0xFFD6453D)),
              if (daysToJq != null && daysToJq > 0)
                chip('距${info.nextJieQiName} $daysToJq 天'),
            ],
          ),
          const SizedBox(height: 14),
          Divider(color: scheme.outlineVariant.withValues(alpha: 0.5)),
          const SizedBox(height: 12),
          _YiJiRow(label: '宜', color: const Color(0xFF22A06B), items: info.yi),
          const SizedBox(height: 9),
          _YiJiRow(label: '忌', color: const Color(0xFFD6453D), items: info.ji),
        ],
      ),
    );
  }
}

class _YiJiRow extends StatelessWidget {
  const _YiJiRow({
    required this.label,
    required this.color,
    required this.items,
  });

  final String label;
  final Color color;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text(
              items.isEmpty ? '诸事不宜' : items.join('  '),
              style: TextStyle(
                fontSize: 12.5,
                height: 1.55,
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// 当日日程
// -----------------------------------------------------------------------------

class _ScheduleCard extends StatelessWidget {
  const _ScheduleCard({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final events = app.eventsOn(date);

    return BreezyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: SectionTitle(
                  icon: Icons.event_note_rounded,
                  title: '日程安排',
                  trailing: events.isEmpty
                      ? null
                      : Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${events.length} 项',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: scheme.primary,
                            ),
                          ),
                        ),
                ),
              ),
              FilledButton.tonalIcon(
                onPressed: () => showEventEditor(context, date: date),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('添加日程'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 8,
                  ),
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (events.isEmpty)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow.withValues(alpha: 0.8),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.event_available_rounded,
                    size: 22,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.75),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '这一天还没有日程。点击「添加日程」，记录会议、待办或纪念日。',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: scheme.onSurfaceVariant,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            for (var i = 0; i < events.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              _EventTile(event: events[i]),
            ],
        ],
      ),
    );
  }
}

class _EventTile extends StatelessWidget {
  const _EventTile({required this.event});

  final CalendarEvent event;

  Future<void> _delete(BuildContext context, AppState app) async {
    final messenger = ScaffoldMessenger.of(context);
    await app.deleteEvent(event.id);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text('已删除日程「${event.title}」'),
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: '撤销',
          textColor: const Color(0xFF9BD0FF),
          onPressed: () => app.addEvent(event),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = eventColor(event.colorIndex);
    final app = AppScope.read(context);
    return Container(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.085),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      padding: const EdgeInsets.fromLTRB(10, 8, 4, 8),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 38,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 46,
            child: Text(
              event.timeLabel,
              style: TextStyle(
                fontSize: event.isAllDay ? 12.5 : 14,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
                if (event.note.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    event.note,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                      height: 1.35,
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: '编辑',
            visualDensity: VisualDensity.compact,
            icon: Icon(
              Icons.edit_outlined,
              size: 19,
              color: scheme.onSurfaceVariant,
            ),
            onPressed: () => showEventEditor(
              context,
              date: parseDateKey(event.date),
              event: event,
            ),
          ),
          IconButton(
            tooltip: '删除',
            visualDensity: VisualDensity.compact,
            icon: Icon(
              Icons.delete_outline_rounded,
              size: 20,
              color: scheme.onSurfaceVariant,
            ),
            onPressed: () => _delete(context, app),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// 本月日程一览
// -----------------------------------------------------------------------------

class _MonthAgendaCard extends StatelessWidget {
  const _MonthAgendaCard({
    required this.month,
    required this.selected,
    required this.onTapDate,
  });

  final DateTime month;
  final DateTime selected;
  final ValueChanged<DateTime> onTapDate;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final prefix =
        '${month.year.toString().padLeft(4, '0')}-${month.month.toString().padLeft(2, '0')}-';
    final list = app.events.where((e) => e.date.startsWith(prefix)).toList()
      ..sort((a, b) {
        final byDate = a.date.compareTo(b.date);
        if (byDate != 0) return byDate;
        return (a.minutes ?? -1).compareTo(b.minutes ?? -1);
      });
    if (list.isEmpty) return const SizedBox.shrink();

    return BreezyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(
            icon: Icons.view_agenda_outlined,
            title: '${month.month} 月日程',
            trailing: Text(
              '共 ${list.length} 项',
              style: TextStyle(
                fontSize: 12,
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < list.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                color: scheme.outlineVariant.withValues(alpha: 0.4),
              ),
            _AgendaRow(
              event: list[i],
              highlighted: list[i].date == dateKey(selected),
              onTap: () => onTapDate(parseDateKey(list[i].date)),
            ),
          ],
        ],
      ),
    );
  }
}

class _AgendaRow extends StatelessWidget {
  const _AgendaRow({
    required this.event,
    required this.highlighted,
    required this.onTap,
  });

  final CalendarEvent event;
  final bool highlighted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final d = parseDateKey(event.date);
    final color = eventColor(event.colorIndex);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 2),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: color.withValues(alpha: highlighted ? 0.22 : 0.11),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${d.day}',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: color,
                      height: 1.05,
                    ),
                  ),
                  Text(
                    Fmt.weekdayShort(d),
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: color,
                      height: 1.1,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    event.isAllDay
                        ? '全天'
                        : '${event.timeLabel}${event.note.isEmpty ? '' : ' · ${event.note}'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// 年月选择弹层
// -----------------------------------------------------------------------------

class _MonthPickerSheet extends StatefulWidget {
  const _MonthPickerSheet({required this.initial});

  final DateTime initial;

  @override
  State<_MonthPickerSheet> createState() => _MonthPickerSheetState();
}

class _MonthPickerSheetState extends State<_MonthPickerSheet> {
  late int _year;

  @override
  void initState() {
    super.initState();
    _year = widget.initial.year;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final selectedMonth = (widget.initial.year == _year)
        ? widget.initial.month
        : -1;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                IconButton.filledTonal(
                  onPressed: () => setState(() => _year--),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      '$_year年',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                ),
                IconButton.filledTonal(
                  onPressed: () => setState(() => _year++),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
            const SizedBox(height: 14),
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.9,
              children: [
                for (var m = 1; m <= 12; m++)
                  _MonthCell(
                    month: m,
                    selected: m == selectedMonth,
                    isCurrent: _year == now.year && m == now.month,
                    onTap: () => Navigator.of(context).pop(DateTime(_year, m)),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () =>
                    Navigator.of(context).pop(DateTime(now.year, now.month)),
                child: const Text('回到本月'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthCell extends StatelessWidget {
  const _MonthCell({
    required this.month,
    required this.selected,
    required this.isCurrent,
    required this.onTap,
  });

  final int month;
  final bool selected;
  final bool isCurrent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: selected
          ? scheme.primary
          : isCurrent
          ? scheme.primary.withValues(alpha: 0.13)
          : scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Center(
          child: Text(
            '$month 月',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: selected
                  ? scheme.onPrimary
                  : (isCurrent ? scheme.primary : scheme.onSurface),
            ),
          ),
        ),
      ),
    );
  }
}
