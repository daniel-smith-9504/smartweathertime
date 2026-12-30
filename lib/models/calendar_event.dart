/// 日历日程事件模型。
library;

/// 日期键：yyyy-MM-dd。
String dateKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime parseDateKey(String key) {
  final p = key.split('-');
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

/// 日程提醒可选偏移（分钟，提前量）；null 表示不提醒，0 表示准时提醒。
const List<int?> kEventRemindOptions = [null, 0, 5, 15, 30, 60];

/// 把提醒提前量转成中文标签：null → 不提醒，0 → 准时提醒，5 → 提前 5 分钟，60 → 提前 1 小时。
String eventRemindLabel(int? before) {
  if (before == null) return '不提醒';
  if (before <= 0) return '准时提醒';
  if (before % 60 == 0) return '提前 ${before ~/ 60} 小时';
  return '提前 $before 分钟';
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
    this.remindBefore,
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

  /// 提醒提前量（分钟）：null = 不提醒，0 = 准时提醒，5/15/30/60 = 提前相应分钟；全天事件不提醒。
  final int? remindBefore;

  bool get isAllDay => minutes == null;

  /// 提醒触发时刻；未设置提醒或全天事件时为 null。
  DateTime? get remindAt {
    if (minutes == null || remindBefore == null) return null;
    return dateTime.subtract(Duration(minutes: remindBefore!));
  }

  String get remindLabel => eventRemindLabel(remindBefore);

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
    int? remindBefore,
    bool clearRemind = false,
  }) =>
      CalendarEvent(
        id: id,
        title: title ?? this.title,
        date: date ?? this.date,
        minutes: clearTime ? null : (minutes ?? this.minutes),
        note: note ?? this.note,
        colorIndex: colorIndex ?? this.colorIndex,
        createdAt: createdAt,
        remindBefore: clearRemind ? null : (remindBefore ?? this.remindBefore),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'date': date,
        'minutes': minutes,
        'note': note,
        'colorIndex': colorIndex,
        'createdAt': createdAt?.toIso8601String(),
        'remindBefore': remindBefore,
      };

  factory CalendarEvent.fromJson(Map<String, dynamic> j) {
    final id = j['id'];
    final date = j['date'];
    if (id is! String || id.isEmpty || date is! String) {
      throw const FormatException('日程缺少 id 或日期');
    }
    // 校验 yyyy-MM-dd，避免损坏的日期在后续提醒 / 展示时崩溃。
    final p = date.split('-');
    if (p.length != 3) throw const FormatException('日程日期格式错误');
    final y = int.tryParse(p[0]);
    final m = int.tryParse(p[1]);
    final d = int.tryParse(p[2]);
    if (y == null || m == null || d == null) {
      throw const FormatException('日程日期格式错误');
    }
    final parsed = DateTime(y, m, d);
    if (parsed.year != y || parsed.month != m || parsed.day != d) {
      throw const FormatException('日程日期不存在');
    }
    final rawMinutes = (j['minutes'] as num?)?.toInt();
    return CalendarEvent(
      id: id,
      title: j['title'] as String? ?? '',
      date: date,
      minutes: rawMinutes?.clamp(0, 1439).toInt(),
      note: j['note'] as String? ?? '',
      colorIndex: (j['colorIndex'] as num?)?.toInt() ?? 0,
      createdAt: j['createdAt'] == null ? null : DateTime.tryParse(j['createdAt'] as String),
      remindBefore: (j['remindBefore'] as num?)?.toInt(),
    );
  }
}