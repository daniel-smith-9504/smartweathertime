import '../models/app_settings.dart';

/// 展示层格式化工具：温度、风速、气压、时间、相对时间等。
class Fmt {
  Fmt._();

  // ---- 温度 ----

  static double convertTemp(double celsius, TempUnit unit) =>
      unit == TempUnit.fahrenheit ? celsius * 9 / 5 + 32 : celsius;

  static String temp(double celsius, TempUnit unit, {bool withUnit = false}) {
    final v = convertTemp(celsius, unit).round();
    final suffix = withUnit ? (unit == TempUnit.fahrenheit ? '°F' : '°C') : '°';
    return '$v$suffix';
  }

  static String tempNumber(double celsius, TempUnit unit) => convertTemp(celsius, unit).round().toString();

  // ---- 风速 ----

  static String windUnitLabel(WindUnit unit) {
    switch (unit) {
      case WindUnit.kmh:
        return 'km/h';
      case WindUnit.ms:
        return 'm/s';
      case WindUnit.mph:
        return 'mph';
    }
  }

  static double convertWind(double kmh, WindUnit unit) {
    switch (unit) {
      case WindUnit.kmh:
        return kmh;
      case WindUnit.ms:
        return kmh / 3.6;
      case WindUnit.mph:
        return kmh / 1.609344;
    }
  }

  /// 返回带单位的数值，例如 "9 km/h"、"2.6 m/s"。
  static String wind(double kmh, WindUnit unit) {
    final v = convertWind(kmh, unit);
    final text = unit == WindUnit.kmh ? v.round().toString() : v.toStringAsFixed(1);
    return '$text ${windUnitLabel(unit)}';
  }

  // ---- 气压 ----

  static String pressureUnitLabel(PressureUnit unit) {
    switch (unit) {
      case PressureUnit.hpa:
        return 'hPa';
      case PressureUnit.mmhg:
        return 'mmHg';
      case PressureUnit.inhg:
        return 'inHg';
    }
  }

  static double convertPressure(double hPa, PressureUnit unit) {
    switch (unit) {
      case PressureUnit.hpa:
        return hPa;
      case PressureUnit.mmhg:
        return hPa * 0.750062;
      case PressureUnit.inhg:
        return hPa * 0.02953;
    }
  }

  static String pressure(double hPa, PressureUnit unit) {
    final v = convertPressure(hPa, unit);
    final text = unit == PressureUnit.inhg ? v.toStringAsFixed(2) : v.round().toString();
    return '$text ${pressureUnitLabel(unit)}';
  }

  // ---- 能见度 ----

  static String visibility(double meters) {
    if (meters >= 1000) {
      final km = meters / 1000;
      return '${km >= 10 ? km.round() : km.toStringAsFixed(1)} km';
    }
    return '${meters.round()} m';
  }

  // ---- 时间 ----

  static String two(int n) => n.toString().padLeft(2, '0');

  static String clock(DateTime t, bool use24) {
    if (use24) return '${two(t.hour)}:${two(t.minute)}';
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    return '$h:${two(t.minute)} ${t.hour < 12 ? 'AM' : 'PM'}';
  }

  static String clockWithSeconds(DateTime t, bool use24) {
    if (use24) return '${two(t.hour)}:${two(t.minute)}:${two(t.second)}';
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    return '$h:${two(t.minute)}:${two(t.second)} ${t.hour < 12 ? 'AM' : 'PM'}';
  }

  /// 小时标签：24 小时制 "14:00"，12 小时制 "2 PM"。
  static String hourLabel(DateTime t, bool use24) {
    if (use24) return '${two(t.hour)}:00';
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    return '$h ${t.hour < 12 ? 'AM' : 'PM'}';
  }

  static const List<String> _weekdaysShort = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
  static const List<String> _weekdaysLong = ['星期一', '星期二', '星期三', '星期四', '星期五', '星期六', '星期日'];

  static String weekdayShort(DateTime d) => _weekdaysShort[d.weekday - 1];
  static String weekdayLong(DateTime d) => _weekdaysLong[d.weekday - 1];

  static bool isSameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  static int daysBetween(DateTime from, DateTime to) {
    // 按“日历日”比较：用 UTC 午夜相减，避免夏令时切换日 23 / 25 小时导致少算一天。
    final a = DateTime.utc(from.year, from.month, from.day);
    final b = DateTime.utc(to.year, to.month, to.day);
    return b.difference(a).inDays;
  }

  /// 相对今天的日期标签：今天 / 明天 / 前天 或 周X。
  static String dayLabel(DateTime date, DateTime today) {
    final diff = daysBetween(today, date);
    if (diff == 0) return '今天';
    if (diff == 1) return '明天';
    if (diff == -1) return '昨天';
    if (diff == 2) return '后天';
    return weekdayShort(date);
  }

  /// "12月20日 周日"
  static String monthDayWeek(DateTime d) => '${d.month}月${d.day}日 ${weekdayShort(d)}';

  /// "2026年12月20日 星期日"
  static String fullDate(DateTime d) => '${d.year}年${d.month}月${d.day}日 ${weekdayLong(d)}';

  /// 更新时间描述："刚刚更新" / "5 分钟前更新"。
  static String updatedAgo(DateTime fetchedAt, DateTime now) {
    final diff = now.difference(fetchedAt);
    if (diff.inSeconds < 60) return '刚刚更新';
    if (diff.inMinutes < 60) return '${diff.inMinutes} 分钟前更新';
    if (diff.inHours < 24) return '${diff.inHours} 小时前更新';
    return '${diff.inDays} 天前更新';
  }

  /// 一天中的时段：凌晨 / 清晨 / 上午 / 中午 / 下午 / 傍晚 / 晚上。
  static String dayPart(DateTime t) {
    final h = t.hour;
    if (h < 5) return '凌晨';
    if (h < 8) return '清晨';
    if (h < 11) return '上午';
    if (h < 13) return '中午';
    if (h < 17) return '下午';
    if (h < 19) return '傍晚';
    return '晚上';
  }

  static String durationCn(int seconds) {
    final s = seconds.abs();
    final h = s ~/ 3600;
    final m = (s % 3600) ~/ 60;
    if (h > 0 && m > 0) return '$h 小时 $m 分钟';
    if (h > 0) return '$h 小时';
    if (m > 0) return '$m 分钟';
    return '$s 秒';
  }

  /// 白昼时长："9 小时 41 分"
  static String daylight(double seconds) {
    final total = seconds.round();
    final h = total ~/ 3600;
    final m = (total % 3600) ~/ 60;
    return '$h 小时 $m 分';
  }
}