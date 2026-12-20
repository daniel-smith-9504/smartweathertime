import 'package:lunar/lunar.dart';

/// 单日农历 / 节气 / 节日 / 宜忌信息。
class LunarDayInfo {
  const LunarDayInfo({
    required this.date,
    required this.lunarMonth,
    required this.lunarDay,
    required this.cellLabel,
    required this.festivals,
    required this.jieQi,
    required this.yearGanZhi,
    required this.shengXiao,
    required this.dayGanZhi,
    required this.xingZuo,
    required this.yi,
    required this.ji,
    required this.nextJieQiName,
    this.nextJieQiDate,
  });

  final DateTime date;

  /// 农历月，如 "冬月"、"正月"（含闰月前缀）。
  final String lunarMonth;

  /// 农历日，如 "十二"、"初一"。
  final String lunarDay;

  /// 月历格子中显示的短标签：节日 > 节气 > 初一显示月名 > 农历日。
  final String cellLabel;
  final List<String> festivals;

  /// 当天节气名，没有则为空字符串。
  final String jieQi;
  final String yearGanZhi;
  final String shengXiao;
  final String dayGanZhi;
  final String xingZuo;
  final List<String> yi;
  final List<String> ji;
  final String nextJieQiName;
  final DateTime? nextJieQiDate;

  bool get isJieQi => jieQi.isNotEmpty;
  bool get isFestival => festivals.isNotEmpty;

  /// 完整农历描述："农历冬月十二"。
  String get fullLunar => '农历$lunarMonth$lunarDay';

  /// 距离下一个节气还有多少天（若今天就是节气，则返回 null）。
  int? get daysToNextJieQi {
    if (nextJieQiDate == null || isJieQi) return null;
    final a = DateTime(date.year, date.month, date.day);
    final b = DateTime(nextJieQiDate!.year, nextJieQiDate!.month, nextJieQiDate!.day);
    return b.difference(a).inDays;
  }
}

const Set<String> _kMajorFestivals = {
  '元旦',
  '元旦节',
  '春节',
  '元宵节',
  '清明节',
  '劳动节',
  '端午节',
  '七夕节',
  '中秋节',
  '国庆节',
  '除夕',
};

/// 计算某天的农历信息（带简单缓存）。
class LunarCalendar {
  LunarCalendar._();

  static final Map<String, LunarDayInfo> _cache = {};

  static String _normalizeFestival(String f) {
    if (f == '元旦节') return '元旦';
    if (f == '劳动节') return '劳动节';
    return f;
  }

  static LunarDayInfo infoFor(DateTime date) {
    final key = '${date.year}-${date.month}-${date.day}';
    final cached = _cache[key];
    if (cached != null) return cached;

    final solar = Solar.fromYmd(date.year, date.month, date.day);
    final lunar = solar.getLunar();

    final festivals = <String>[];
    for (final f in lunar.getFestivals()) {
      festivals.add(_normalizeFestival(f));
    }
    for (final f in solar.getFestivals()) {
      final n = _normalizeFestival(f);
      if (!festivals.contains(n)) festivals.add(n);
    }
    // 主要节日排在前面。
    festivals.sort((a, b) {
      final am = _kMajorFestivals.contains(a) ? 0 : 1;
      final bm = _kMajorFestivals.contains(b) ? 0 : 1;
      return am.compareTo(bm);
    });

    final jieQi = lunar.getJieQi();
    final lunarMonth = '${lunar.getMonthInChinese()}月';
    final lunarDay = lunar.getDayInChinese();
    final dayNum = _lunarDayNumber(lunarDay);

    String cellLabel;
    if (festivals.isNotEmpty) {
      cellLabel = festivals.first;
    } else if (jieQi.isNotEmpty) {
      cellLabel = jieQi;
    } else if (dayNum == 1) {
      cellLabel = lunarMonth;
    } else {
      cellLabel = lunarDay;
    }

    JieQi? next;
    try {
      next = lunar.getNextJieQi(true);
    } catch (_) {
      next = null;
    }
    DateTime? nextDate;
    if (next != null) {
      final s = next.getSolar();
      nextDate = DateTime(s.getYear(), s.getMonth(), s.getDay());
    }

    final info = LunarDayInfo(
      date: DateTime(date.year, date.month, date.day),
      lunarMonth: lunarMonth,
      lunarDay: lunarDay,
      cellLabel: cellLabel,
      festivals: festivals,
      jieQi: jieQi,
      yearGanZhi: lunar.getYearInGanZhi(),
      shengXiao: lunar.getYearShengXiao(),
      dayGanZhi: lunar.getDayInGanZhi(),
      xingZuo: '${solar.getXingZuo()}座',
      yi: lunar.getDayYi().take(8).toList(),
      ji: lunar.getDayJi().take(8).toList(),
      nextJieQiName: next?.getName() ?? '',
      nextJieQiDate: nextDate,
    );
    _cache[key] = info;
    return info;
  }

  static int _lunarDayNumber(String chineseDay) {
    const days = [
      '初一', '初二', '初三', '初四', '初五', '初六', '初七', '初八', '初九', '初十',
      '十一', '十二', '十三', '十四', '十五', '十六', '十七', '十八', '十九', '二十',
      '廿一', '廿二', '廿三', '廿四', '廿五', '廿六', '廿七', '廿八', '廿九', '三十',
    ];
    final idx = days.indexOf(chineseDay);
    return idx >= 0 ? idx + 1 : 1;
  }
}