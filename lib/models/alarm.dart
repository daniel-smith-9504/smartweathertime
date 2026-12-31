/// 闹钟模型。
library;

class Alarm {
  const Alarm({
    required this.id,
    required this.hour,
    required this.minute,
    this.label = '',
    this.enabled = true,
    this.repeatDays = const <int>{},
    this.snoozeUntil,
    this.soundPath = '',
    this.soundName = '',
  });

  final String id;
  final int hour;
  final int minute;
  final String label;
  final bool enabled;

  /// 重复的星期：1=周一 … 7=周日；空集合表示仅响一次。
  final Set<int> repeatDays;

  /// 稍后提醒的触发时间（仅本次有效）。
  final DateTime? snoozeUntil;

  /// 自定义闹钟铃音的本地路径（应用私有目录）；空字符串表示使用系统默认闹钟铃声。
  final String soundPath;

  /// 自定义铃音的显示名称（如「我的录音」「雨天钢琴.mp3」）。
  final String soundName;

  bool get hasCustomSound => soundPath.isNotEmpty;

  String get soundLabel =>
      hasCustomSound ? (soundName.isNotEmpty ? soundName : '自定义音频') : '系统默认铃声';

  bool get isOnce => repeatDays.isEmpty;

  String get timeText =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  String get repeatLabel {
    if (repeatDays.isEmpty) return '仅一次';
    if (repeatDays.length == 7) return '每天';
    if (repeatDays.length == 5 && [1, 2, 3, 4, 5].every(repeatDays.contains)) {
      return '工作日';
    }
    if (repeatDays.length == 2 &&
        repeatDays.contains(6) &&
        repeatDays.contains(7)) {
      return '周末';
    }
    const names = {
      1: '周一',
      2: '周二',
      3: '周三',
      4: '周四',
      5: '周五',
      6: '周六',
      7: '周日',
    };
    final sorted = repeatDays.toList()..sort();
    return sorted.map((d) => names[d] ?? '').join(' ');
  }

  /// 判断在 [now] 这一分钟是否应该响铃（本地时间，秒数为 0 的那一秒触发）。
  bool shouldRing(DateTime now, {DateTime? lastRung, bool checkSnooze = true}) {
    final thisMinute = DateTime(
      now.year,
      now.month,
      now.day,
      now.hour,
      now.minute,
    );
    if (checkSnooze && snoozeUntil != null) {
      final s = snoozeUntil!;
      if (s.year == now.year &&
          s.month == now.month &&
          s.day == now.day &&
          s.hour == now.hour &&
          s.minute == now.minute) {
        // 稍后提醒与主闹钟一样，同一分钟内只响一次。
        return lastRung == null || lastRung.isBefore(thisMinute);
      }
    }
    if (!enabled) return false;
    if (hour != now.hour || minute != now.minute) return false;
    if (lastRung != null && !lastRung.isBefore(thisMinute)) return false;
    if (repeatDays.isNotEmpty && !repeatDays.contains(now.weekday)) {
      return false;
    }
    return true;
  }

  Alarm copyWith({
    int? hour,
    int? minute,
    String? label,
    bool? enabled,
    Set<int>? repeatDays,
    DateTime? snoozeUntil,
    bool clearSnooze = false,
    String? soundPath,
    String? soundName,
    bool clearSound = false,
  }) => Alarm(
    id: id,
    hour: hour ?? this.hour,
    minute: minute ?? this.minute,
    label: label ?? this.label,
    enabled: enabled ?? this.enabled,
    repeatDays: repeatDays ?? this.repeatDays,
    snoozeUntil: clearSnooze ? null : (snoozeUntil ?? this.snoozeUntil),
    soundPath: clearSound ? '' : (soundPath ?? this.soundPath),
    soundName: clearSound ? '' : (soundName ?? this.soundName),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'hour': hour,
    'minute': minute,
    'label': label,
    'enabled': enabled,
    'repeatDays': repeatDays.toList()..sort(),
    'snoozeUntil': snoozeUntil?.toIso8601String(),
    'soundPath': soundPath,
    'soundName': soundName,
  };

  factory Alarm.fromJson(Map<String, dynamic> j) {
    final id = j['id'] as String? ?? '';
    final hour = (j['hour'] as num?)?.toInt();
    final minute = (j['minute'] as num?)?.toInt();
    if (id.isEmpty || hour == null || minute == null) {
      throw const FormatException('闹钟缺少必要字段');
    }
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
      throw const FormatException('闹钟时间超出范围');
    }
    final rawDays = (j['repeatDays'] as List?) ?? const [];
    final repeatDays = <int>{};
    for (final e in rawDays) {
      if (e is! num) continue;
      final d = e.toInt();
      if (d >= 1 && d <= 7) repeatDays.add(d);
    }
    return Alarm(
      id: id,
      hour: hour,
      minute: minute,
      label: j['label'] as String? ?? '',
      enabled: j['enabled'] as bool? ?? true,
      repeatDays: repeatDays,
      snoozeUntil: j['snoozeUntil'] == null
          ? null
          : DateTime.tryParse(j['snoozeUntil'] as String),
      soundPath: j['soundPath'] as String? ?? '',
      soundName: j['soundName'] as String? ?? '',
    );
  }
}
