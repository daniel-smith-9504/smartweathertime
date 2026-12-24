import 'package:material_ui/material_ui.dart';

import '../../models/christmas_tree.dart';
import '../../models/countdown.dart';
import '../../state/app_scope.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';
import 'christmas_tree_art.dart';
import 'christmas_tree_page.dart';
import 'festive_art.dart';

const _emojiChoices = [
  '🎂',
  '❤️',
  '🎄',
  '🎡',
  '🎁',
  '📚',
  '✈️',
  '✨',
  '🏆',
  '🌸',
  '🎓',
  '💍',
];

String _weekdayName(int weekday) =>
    const ['周一', '周二', '周三', '周四', '周五', '周六', '周日'][weekday - 1];

DateTime _nextFixedDate(DateTime today, int month, int day) {
  final t = DateTime(today.year, today.month, today.day);
  var d = DateTime(t.year, month, day);
  if (d.isBefore(t)) d = DateTime(t.year + 1, month, day);
  return d;
}

/// 日历页上的倒计时入口卡片：展示最近一个纪念日与节日小图标。
class CountdownEntryCard extends StatelessWidget {
  const CountdownEntryCard({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final today = DateTime.now();
    final sorted = app.sortedCountdowns(today);
    final nearest = sorted.isEmpty ? null : sorted.first;
    final String subtitle;
    if (nearest == null) {
      subtitle = '还没有纪念日，点这里添加生日或重要日子';
    } else {
      final d = nearest.daysUntil(today);
      final when = d == 0 ? '就是今天' : (d > 0 ? '还有 $d 天' : '已过去 ${-d} 天');
      subtitle = '${nearest.title} · $when';
    }
    return BreezyCard(
      onTap: () =>
          Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const CountdownPage())),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      color: isDark ? const Color(0xFF1B2438) : const Color(0xFFF3F0FF),
      borderColor: const Color(0xFF8B7CF6)
          .withValues(alpha: isDark ? 0.4 : 0.35),
      radius: 22,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF8B7CF6), Color(0xFF6C5CE7)],
              ),
            ),
            child: Text(
              nearest?.emoji ?? '⏳',
              style: const TextStyle(fontSize: 22),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      '纪念日倒计时',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF8B7CF6).withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        '圣诞树 · 跨年摩天轮',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF6C5CE7),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
        ],
      ),
    );
  }
}

/// 纪念日 / 倒计时页：顶部节日氛围画（圣诞树、跨年摩天轮）+ 倒计时列表。
class CountdownPage extends StatefulWidget {
  const CountdownPage({super.key});

  @override
  State<CountdownPage> createState() => _CountdownPageState();
}

class _CountdownPageState extends State<CountdownPage> {
  final PageController _pageCtrl = PageController(viewportFraction: 0.92);
  int _page = 0;

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final today = DateTime.now();
    final sorted = app.sortedCountdowns(today);
    final christmas = _nextFixedDate(today, 12, 25);
    final newYear = _nextFixedDate(today, 1, 1);
    final christmasDays = christmas
        .difference(DateTime(today.year, today.month, today.day))
        .inDays;
    final newYearDays = newYear
        .difference(DateTime(today.year, today.month, today.day))
        .inDays;
    final latestYear = newYear.year;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          '纪念日倒计时',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 19),
        ),
        actions: [
          IconButton(
            tooltip: '添加纪念日',
            onPressed: () => showCountdownEditor(context),
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showCountdownEditor(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          '添加纪念日',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(0, 4, 0, 96),
        children: [
          // 节日氛围轮播：圣诞树 / 跨年摩天轮
          SizedBox(
            height: 252,
            child: PageView(
              controller: _pageCtrl,
              onPageChanged: (i) => setState(() => _page = i),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const ChristmasTreePage(),
                      ),
                    ),
                    child: Stack(
                      children: [
                        ChristmasTreeArt(height: 252),
                        Positioned(
                          left: 18,
                          bottom: 16,
                          right: 18,
                          child: Row(
                            children: [
                              const Text(
                                '🎄 圣诞树',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  shadows: [
                                    Shadow(
                                      color: Colors.black54,
                                      blurRadius: 8,
                                    ),
                                  ],
                                ),
                              ),
                              const Spacer(),
                              Text(
                                christmasDays == 0
                                    ? '圣诞快乐！'
                                    : '距离圣诞节 $christmasDays 天',
                                style: const TextStyle(
                                  color: Color(0xFFEAF4FF),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  shadows: [
                                    Shadow(
                                      color: Colors.black54,
                                      blurRadius: 8,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xCC0A1E38),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(0x66FFFFFF),
                                  ),
                                ),
                                child: const Text(
                                  '去种树 ›',
                                  style: TextStyle(
                                    color: Color(0xFF9EEFD3),
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Stack(
                    children: [
                      NewYearWheelArt(year: latestYear, height: 252),
                      Positioned(
                        left: 18,
                        bottom: 16,
                        right: 18,
                        child: Row(
                          children: [
                            const Text(
                              '🎡 跨年摩天轮',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                shadows: [
                                  Shadow(color: Colors.black54, blurRadius: 8),
                                ],
                              ),
                            ),
                            const Spacer(),
                            Text(
                              newYearDays == 0
                                  ? '新年快乐！'
                                  : '距离 $latestYear 年 $newYearDays 天',
                              style: const TextStyle(
                                color: Color(0xFFEAF4FF),
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                shadows: [
                                  Shadow(color: Colors.black54, blurRadius: 8),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < 2; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: _page == i ? 20 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: _page == i ? scheme.primary : scheme.outlineVariant,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          // 「我的圣诞树」入口：可种树、选树身与树顶、写祝福
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 4),
            child: GestureDetector(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ChristmasTreePage()),
              ),
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: const LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [Color(0xFF0B2340), Color(0xFF1B4A78)],
                  ),
                  border: Border.all(color: const Color(0x559EEFD3)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x334A90E2),
                      blurRadius: 16,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    if (app.christmasTree != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: TreeStyleThumb(
                          style: app.christmasTree!.style,
                          top: app.christmasTree!.top,
                          size: const Size(48, 54),
                        ),
                      )
                    else
                      Container(
                        width: 48,
                        height: 54,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: const Color(0x339EEFD3),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Text('🎄', style: TextStyle(fontSize: 28)),
                      ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Text(
                                '我的圣诞树',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1.5,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0x339EEFD3),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text(
                                  'NEW',
                                  style: TextStyle(
                                    color: Color(0xFF9EEFD3),
                                    fontSize: 9,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            app.christmasTree == null
                                ? '种下一棵属于自己的树，选树身、树顶和祝福'
                                : '「${app.christmasTree!.name}」· ${app.christmasTree!.style.label} · 去换装',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFFD4E4F4),
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: Color(0xFF9EEFD3),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '我的纪念日',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '生日、周年，以及每一个值得期待的日子',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (sorted.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
              child: BreezyCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 28,
                ),
                child: Column(
                  children: [
                    Text('🎈', style: TextStyle(fontSize: 40)),
                    const SizedBox(height: 10),
                    Text(
                      '还没有纪念日',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '添加一个生日或重要日子，让期待每天都被看见。',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 14),
                    FilledButton.tonalIcon(
                      onPressed: () => showCountdownEditor(context),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('添加第一个纪念日'),
                    ),
                  ],
                ),
              ),
            )
          else
            for (final event in sorted)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                child: _CountdownCard(
                  event: event,
                  today: today,
                  onTap: () => showCountdownEditor(context, event: event),
                  onDelete: () => _confirmDelete(context, app, event),
                ),
              ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    AppState app,
    CountdownEvent event,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('删除「${event.title}」？'),
        content: const Text('删除后这个倒计时将不再显示。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (ok == true) await app.deleteCountdown(event.id);
  }
}

class _CountdownCard extends StatelessWidget {
  const _CountdownCard({
    required this.event,
    required this.today,
    required this.onTap,
    required this.onDelete,
  });
  final CountdownEvent event;
  final DateTime today;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final days = event.daysUntil(today);
    final past = days < 0;
    final next = event.nextOccurrence(today);
    final milestone = event.milestone(today);
    final accent = event.isChristmas
        ? const Color(0xFF2F9D63)
        : event.isNewYear
        ? const Color(0xFF6C5CE7)
        : event.isBirthday
        ? const Color(0xFFE86A92)
        : const Color(0xFF3C8DDE);

    String detail;
    if (past) {
      detail = '${event.dateLabel()} · 已过去 ${-days} 天';
    } else if (days == 0) {
      detail =
          '${next.month}月${next.day}日 ${_weekdayName(next.weekday)} · 就是今天 🎉';
    } else {
      final repeatLabel = event.repeatYearly ? '每年重复' : '不重复';
      detail =
          '${next.month}月${next.day}日 ${_weekdayName(next.weekday)} · $repeatLabel';
    }
    String? badge;
    if (days >= 0 && event.repeatYearly && milestone != null) {
      badge = event.isBirthday ? '$milestone 岁生日' : '第 $milestone 个周年';
    }

    return BreezyCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
      radius: 22,
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: isDark ? 0.22 : 0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(event.emoji, style: const TextStyle(fontSize: 24)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        event.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                    if (badge != null) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          badge,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: accent,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  detail,
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (event.note.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    event.note.trim(),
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
          const SizedBox(width: 8),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (past)
                Text(
                  '-${-days}',
                  style: TextStyle(
                    fontSize: 24,
                    height: 1,
                    fontWeight: FontWeight.w900,
                    color: scheme.onSurfaceVariant,
                  ),
                )
              else if (days == 0)
                Text(
                  '今天',
                  style: TextStyle(
                    fontSize: 18,
                    height: 1.1,
                    fontWeight: FontWeight.w900,
                    color: accent,
                  ),
                )
              else
                Text(
                  '$days',
                  style: TextStyle(
                    fontSize: 28,
                    height: 1,
                    fontWeight: FontWeight.w900,
                    color: accent,
                  ),
                ),
              const SizedBox(height: 2),
              Text(
                past ? '天前' : (days == 0 ? '' : '天'),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              InkWell(
                onTap: onDelete,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Icon(
                    Icons.delete_outline_rounded,
                    size: 17,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.75),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 添加 / 编辑纪念日底部弹层。
Future<void> showCountdownEditor(
  BuildContext context, {
  CountdownEvent? event,
}) async {
  final app = AppScope.read(context);
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _CountdownEditorSheet(app: app, initial: event),
  );
}

class _CountdownEditorSheet extends StatefulWidget {
  const _CountdownEditorSheet({required this.app, this.initial});
  final AppState app;
  final CountdownEvent? initial;

  @override
  State<_CountdownEditorSheet> createState() => _CountdownEditorSheetState();
}

class _CountdownEditorSheetState extends State<_CountdownEditorSheet> {
  late final TextEditingController _title;
  late final TextEditingController _note;
  late DateTime _date;
  late bool _repeat;
  late String _emoji;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.initial;
    final now = DateTime.now();
    _title = TextEditingController(text: e?.title ?? '');
    _note = TextEditingController(text: e?.note ?? '');
    _date = e?.date ?? DateTime(now.year, now.month, now.day);
    _repeat = e?.repeatYearly ?? true;
    _emoji = e?.emoji ?? '🎂';
  }

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  void _applyPreset(String title, String emoji) {
    setState(() {
      if (_title.text.trim().isEmpty) _title.text = title;
      _title.text = title;
      _emoji = emoji;
      _repeat = true;
      if (title == '圣诞节') _date = _nextFixedDate(DateTime.now(), 12, 25);
      if (title == '跨年') _date = _nextFixedDate(DateTime.now(), 1, 1);
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100, 12, 31),
      helpText: '选择日期（生日可保留出生年份）',
    );
    if (picked != null && mounted)
      setState(() => _date = DateTime(picked.year, picked.month, picked.day));
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _error = '请先填写纪念日名称');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final e = CountdownEvent(
      id: widget.initial?.id ?? 'cd-${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      date: _date,
      repeatYearly: _repeat,
      emoji: _emoji,
      note: _note.text.trim(),
    );
    await widget.app.saveCountdown(e);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF141D29) : const Color(0xFFF7F9FC);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Material(
        color: bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        clipBehavior: Clip.antiAlias,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: scheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Text(
                    widget.initial == null ? '添加纪念日' : '编辑纪念日',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: scheme.onSurface,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '快捷选择',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final p in const [
                    ('生日', '🎂'),
                    ('恋爱纪念日', '❤️'),
                    ('考试', '📚'),
                    ('旅行', '✈️'),
                    ('圣诞节', '🎄'),
                    ('跨年', '🎡'),
                  ])
                    ActionChip(
                      label: Text(
                        '${p.$2} ${p.$1}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onPressed: () => _applyPreset(p.$1, p.$2),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _title,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  labelText: '名称',
                  hintText: '例如：我的生日、结婚纪念日',
                  errorText: _error,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(16),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: '日期',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    suffixIcon: const Icon(Icons.calendar_month_rounded),
                  ),
                  child: Text(
                    '${_date.year}年${_date.month}月${_date.day}日 · ${_weekdayName(_date.weekday)}',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '图标',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final e in _emojiChoices)
                    InkWell(
                      onTap: () => setState(() => _emoji = e),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: 42,
                        height: 42,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _emoji == e
                              ? scheme.primary.withValues(alpha: 0.16)
                              : scheme.surfaceContainerHighest.withValues(
                                  alpha: 0.5,
                                ),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _emoji == e
                                ? scheme.primary
                                : Colors.transparent,
                            width: 1.6,
                          ),
                        ),
                        child: Text(e, style: const TextStyle(fontSize: 21)),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  '每年重复',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
                subtitle: Text(
                  '生日、纪念日会自动按年倒计时',
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                value: _repeat,
                onChanged: (v) => setState(() => _repeat = v),
              ),
              TextField(
                controller: _note,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: '备注（可选）',
                  hintText: '写下想对自己说的话',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  if (widget.initial != null)
                    Builder(
                      builder: (btnContext) => TextButton.icon(
                        onPressed: _saving
                            ? null
                            : () async {
                                final navigator = Navigator.of(btnContext);
                                await widget.app.deleteCountdown(
                                  widget.initial!.id,
                                );
                                if (!mounted) return;
                                navigator.pop();
                              },
                        icon: const Icon(Icons.delete_outline_rounded),
                        label: const Text('删除'),
                      ),
                    ),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: const Icon(Icons.check_rounded, size: 19),
                    label: Text(widget.initial == null ? '添加' : '保存'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 13,
                      ),
                      textStyle: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
