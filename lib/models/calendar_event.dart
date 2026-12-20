/// 日历日程事件模型。
library;

/// 日期键：yyyy-MM-dd。
String dateKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime parseDateKey(String key) {
  final p = key.split('-');
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

class CalendarEvent {
  const CalendarEvent({
    required this.id,
    required this.title,
    required this.date,
    this.minutes,
    this.note = '',
    this.colorIndex = 0,
    this.createdAt,
  });

  final String id;
  final String title;

  /// yyyy-MM-dd
  final String date;

  /// 当天的分钟数（0-1439）；为 null 表示全天事件。
  final int? minutes;
  final String note;

  /// 事件颜色在调色板中的下标。
  final int colorIndex;
  final DateTime? createdAt;

  bool get isAllDay => minutes == null;

  DateTime get dateTime {
    final d = parseDateKey(date);
    final m = minutes ?? 0;
    return DateTime(d.year, d.month, d.day, m ~/ 60, m % 60);
  }

  String get timeLabel {
    if (minutes == null) return '全天';
    final h = (minutes! ~/ 60).toString().padLeft(2, '0');
    final m = (minutes! % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }

  CalendarEvent copyWith({
    String? title,
    String? date,
    int? minutes,
    bool clearTime = false,
    String? note,
    int? colorIndex,
  }) =>
      CalendarEvent(
        id: id,
        title: title ?? this.title,
        date: date ?? this.date,
        minutes: clearTime ? null : (minutes ?? this.minutes),
        note: note ?? this.note,
        colorIndex: colorIndex ?? this.colorIndex,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'date': date,
        'minutes': minutes,
        'note': note,
        'colorIndex': colorIndex,
        'createdAt': createdAt?.toIso8601String(),
      };

  factory CalendarEvent.fromJson(Map<String, dynamic> j) => CalendarEvent(
        id: j['id'] as String,
        title: j['title'] as String? ?? '',
        date: j['date'] as String,
        minutes: (j['minutes'] as num?)?.toInt(),
        note: j['note'] as String? ?? '',
        colorIndex: (j['colorIndex'] as num?)?.toInt() ?? 0,
        createdAt: j['createdAt'] == null ? null : DateTime.tryParse(j['createdAt'] as String),
      );
}