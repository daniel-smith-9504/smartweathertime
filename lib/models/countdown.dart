/// 纪念日 / 倒计时模型（生日、周年、圣诞节、跨年等）。
library;

class CountdownEvent {
  const CountdownEvent({
    required this.id,
    required this.title,
    required this.date,
    this.repeatYearly = true,
    this.emoji = '✨',
    this.note = '',
  });

  final String id;
  final String title;

  /// 原始日期（生日保留出生年份，用于计算年龄 / 周年数）。
  final DateTime date;

  /// 是否每年重复（生日、纪念日、圣诞、跨年等）。
  final bool repeatYearly;

  final String emoji;
  final String note;

  bool get isBirthday => title.contains('生日') || emoji == '🎂';
  bool get isChristmas =>
      title.contains('圣诞') || (date.month == 12 && date.day == 25);
  bool get isNewYear =>
      title.contains('跨年') ||
      title.contains('元旦') ||
      (date.month == 1 && date.day == 1);

  DateTime _clampDate(int year) {
    final lastDay = DateTime(year, date.month + 1, 0).day;
    return DateTime(year, date.month, date.day > lastDay ? lastDay : date.day);
  }

  /// 下一次发生的日期：每年重复会取今天或之后的最近一次；不重复则就是原始日期。
  DateTime nextOccurrence(DateTime today) {
    final t = DateTime(today.year, today.month, today.day);
    if (!repeatYearly) return DateTime(date.year, date.month, date.day);
    var next = _clampDate(t.year);
    if (next.isBefore(t)) next = _clampDate(t.year + 1);
    return next;
  }

  /// 距下一次还有多少天（今天为 0；不重复且已过则为负数）。
  int daysUntil(DateTime today) {
    final t = DateTime(today.year, today.month, today.day);
    final n = nextOccurrence(t);
    return DateTime(n.year, n.month, n.day).difference(t).inDays;
  }

  /// 下一次是第几个周年 / 多少岁；没有有效年份时返回 null。
  int? milestone(DateTime today) {
    if (!repeatYearly || date.year < 1900) return null;
    final next = nextOccurrence(today);
    final n = next.year - date.year;
    return n > 0 ? n : null;
  }

  bool isToday(DateTime today) => daysUntil(today) == 0;

  /// 已过去多少天（仅用于不重复且已过的日期）。
  int daysSince(DateTime today) {
    final t = DateTime(today.year, today.month, today.day);
    final d = DateTime(date.year, date.month, date.day);
    return t.difference(d).inDays;
  }

  String dateLabel() {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y年$m月$d日';
  }

  CountdownEvent copyWith({
    String? title,
    DateTime? date,
    bool? repeatYearly,
    String? emoji,
    String? note,
  }) => CountdownEvent(
    id: id,
    title: title ?? this.title,
    date: date ?? this.date,
    repeatYearly: repeatYearly ?? this.repeatYearly,
    emoji: emoji ?? this.emoji,
    note: note ?? this.note,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'date':
        '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
    'repeatYearly': repeatYearly,
    'emoji': emoji,
    'note': note,
  };

  factory CountdownEvent.fromJson(Map<String, dynamic> j) {
    final parsed =
        DateTime.tryParse(j['date']?.toString() ?? '') ?? DateTime.now();
    return CountdownEvent(
      id: j['id']?.toString() ?? 'cd-${DateTime.now().microsecondsSinceEpoch}',
      title: j['title']?.toString() ?? '纪念日',
      date: DateTime(parsed.year, parsed.month, parsed.day),
      repeatYearly: j['repeatYearly'] as bool? ?? true,
      emoji: j['emoji']?.toString() ?? '✨',
      note: j['note']?.toString() ?? '',
    );
  }
}

/// 预置的节日倒计时：圣诞节（圣诞树）与跨年（摩天轮）。
List<CountdownEvent> defaultCountdowns() => [
  CountdownEvent(
    id: 'festival-christmas',
    title: '圣诞节',
    date: DateTime(2026, 12, 25),
    repeatYearly: true,
    emoji: '🎄',
    note: 'Merry Christmas · 把心愿挂在圣诞树上',
  ),
  CountdownEvent(
    id: 'festival-new-year',
    title: '跨年',
    date: DateTime(2027, 1, 1),
    repeatYearly: true,
    emoji: '🎡',
    note: '新年快乐 · 一起坐上跨年摩天轮',
  ),
];

/// 按临近程度排序：未来的在前（最近优先），不重复且已过的排在最后。
int compareCountdowns(CountdownEvent a, CountdownEvent b, DateTime today) {
  final da = a.daysUntil(today);
  final db = b.daysUntil(today);
  final aPast = da < 0;
  final bPast = db < 0;
  if (aPast != bPast) return aPast ? 1 : -1;
  if (aPast) return db.compareTo(da); // 都已过：最近过去的在前
  return da.compareTo(db);
}
