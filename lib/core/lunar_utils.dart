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

/// lunar 包内置节日之外，补充重要纪念日（键为公历 `月-日`）。
/// 优先级高于内置的「非正式节日」，确保 12 月 18 日优先显示改革开放纪念日。
const Map<String, List<String>> _kExtraSolarFestivals = {
  '1-24': ['国际教育日'],
  '3-5': ['学雷锋纪念日'],
  '5-18': ['国际博物馆日'],
  '5-30': ['全国科技工作者日'],
  '8-15': ['全国生态日'],
  '12-4': ['国家宪法日'],
  '12-18': ['改革开放纪念日'],
  '12-20': ['澳门回归纪念日'],
};

/// 月历格子空间有限，长节日名显示短标签（详情卡片仍展示完整名称）。
const Map<String, String> _kShortFestivalNames = {
  '改革开放纪念日': '改革开放',
  '澳门回归纪念日': '澳门回归',
  '南京大屠杀死难者国家公祭日': '国家公祭日',
  '中国人民抗日战争胜利纪念日': '抗战胜利',
  '中国烈士纪念日': '烈士纪念日',
  '国际志愿人员日': '志愿者日',
  '全国防灾减灾日': '防灾减灾',
  '世界防治结核病日': '结核病日',
  '世界野生动植物日': '野生动植物',
  '国际生物多样性日': '生物多样性',
  '世界防治荒漠化与干旱日': '防治荒漠化',
  '全国交通安全反思日': '交通安全',
  '全民国家安全教育日': '国家安全',
  '中国黄花岗七十二烈士殉难纪念日': '黄花岗',
  '中国少年先锋队诞辰日': '少先队',
  '世界知识产权日': '知识产权',
  '全国科技工作者日': '科技工作者',
  '国际消除种族歧视日': '反歧视日',
  '全国中小学生安全教育日': '安全教育',
  '全国科技人才活动日': '科技人才',
  '世界清洁地球日': '清洁地球',
  '国际臭氧层保护日': '臭氧层日',
  '全国测绘法宣传日': '测绘日',
  '世界人道主义日': '人道主义日',
  '国际老年人日': '老年人日',
  '国际大学生节': '大学生节',
  '全国法制宣传日': '法制宣传日',
  '国家宪法日': '宪法日',
  '世界弱能人士日': '弱能人士日',
  '毛泽东诞辰纪念日': '毛泽东',
  '毛泽东逝世纪念日': '毛泽东',
  '邓小平诞辰纪念日': '邓小平',
  '邓小平逝世纪念日': '邓小平',
  '周恩来诞辰纪念日': '周恩来',
  '周恩来逝世纪念日': '周恩来',
  '孙中山诞辰纪念日': '孙中山',
  '孙中山逝世纪念日': '孙中山',
  '马克思诞辰纪念日': '马克思',
  '马克思逝世纪念日': '马克思',
  '朱德逝世纪念日': '朱德',
  '列宁诞辰纪念日': '列宁',
  '列宁逝世纪念日': '列宁',
  '京汉铁路罢工纪念日': '二七纪念',
  '中国五卅运动纪念日': '五卅运动',
  '七七事变纪念日': '七七事变',
  '九一八事变纪念日': '九一八',
  '西安事变纪念日': '西安事变',
  '香港回归纪念日': '香港回归',
  '抗美援朝纪念日': '抗美援朝',
  '中国人民警察节': '警察节',
  '国际儿童图书日': '儿童图书日',
  '国际珍稀动物保护日': '珍稀动物',
  '国际新闻自由日': '新闻自由',
  '世界新闻自由日': '新闻自由',
  '国际大屠杀纪念日': '大屠杀纪念',
  '世界发展信息日': '发展信息日',
  '国际声援巴勒斯坦人民日': '声援巴勒斯坦',
  '国际移徙者日': '移徙者日',
  '中国抗日战争胜利纪念日': '抗战胜利',
  '世界防治荒漠化日': '防治荒漠化',
  '全国爱耳日': '爱耳日',
  '世界青光眼日': '青光眼日',
  '世界无烟日': '无烟日',
};

/// 计算某天的农历信息（带简单缓存）。
class LunarCalendar {
  LunarCalendar._();

  static final Map<String, LunarDayInfo> _cache = {};

  static String _normalizeFestival(String f) {
    if (f == '元旦节') return '元旦';
    if (f == '国家公祭日') return '南京大屠杀死难者国家公祭日';
    if (f == '中国抗日战争胜利纪念日') return '中国人民抗日战争胜利纪念日';
    if (f == '全国扶贫日') return '国家扶贫日';
    return f;
  }

  static LunarDayInfo infoFor(DateTime date) {
    final key = '${date.year}-${date.month}-${date.day}';
    final cached = _cache[key];
    if (cached != null) return cached;

    final solar = Solar.fromYmd(date.year, date.month, date.day);
    final lunar = solar.getLunar();

    // 节日优先级：0 主要节日 > 1 补充纪念日 > 2 lunar 包内置的非正式节日。
    final entries = <(int, String)>[];
    void add(String raw, int priority) {
      final n = _normalizeFestival(raw);
      if (n.isEmpty) return;
      if (entries.any((e) => e.$2 == n)) return;
      entries.add((priority, n));
    }

    for (final f in lunar.getFestivals()) {
      add(f, 0);
    }
    for (final f in solar.getFestivals()) {
      add(f, 0);
    }
    final extra = _kExtraSolarFestivals['${date.month}-${date.day}'];
    if (extra != null) {
      for (final f in extra) {
        add(f, 1);
      }
    }
    for (final f in solar.getOtherFestivals()) {
      add(f, 2);
    }
    for (final f in lunar.getOtherFestivals()) {
      add(f, 2);
    }
    // 同优先级按名称稳定排序前先按优先级；再让主要中文纪念日优先于内置冷门节日。
    final indexed = entries.asMap().entries.toList();
    indexed.sort((a, b) {
      final pc = a.value.$1.compareTo(b.value.$1);
      if (pc != 0) return pc;
      final am = _kMajorFestivals.contains(a.value.$2) ? 0 : 1;
      final bm = _kMajorFestivals.contains(b.value.$2) ? 0 : 1;
      final mc = am.compareTo(bm);
      if (mc != 0) return mc;
      return a.key.compareTo(b.key);
    });
    final festivals = [for (final e in indexed) e.value.$2];

    final jieQi = lunar.getJieQi();
    final lunarMonth = '${lunar.getMonthInChinese()}月';
    final lunarDay = lunar.getDayInChinese();
    final dayNum = _lunarDayNumber(lunarDay);

    String cellLabel;
    if (festivals.isNotEmpty) {
      cellLabel = _kShortFestivalNames[festivals.first] ?? festivals.first;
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