import 'lunar_utils.dart';

/// 今日文化推荐：节气 / 传统节日的诗句与「今日宜」。
class DailyCulture {
  const DailyCulture({
    required this.title,
    required this.badge,
    required this.poemTitle,
    required this.author,
    required this.lines,
    required this.suitable,
    this.note = '',
  });

  /// 节气 / 节日名，如「立春」「冬至」「春节」。
  final String title;

  /// 节气 / 节日 / 时令。
  final String badge;

  /// 诗题。
  final String poemTitle;
  final String author;

  /// 诗句（两句，可能含标点）。
  final String lines;

  /// 今日适合做的事。
  final List<String> suitable;

  /// 补充说明 / 民俗小贴士。
  final String note;
}

class _Poem {
  const _Poem(
    this.title,
    this.author,
    this.lines,
    this.suitable, [
    this.note = '',
  ]);
  final String title;
  final String author;
  final String lines;
  final List<String> suitable;
  final String note;
}

const Map<String, _Poem> _jieQiPoems = {
  '立春': _Poem('立春偶成', '张栻', '律回岁晚冰霜少，春到人间草木知。', [
    '咬春',
    '踏青',
    '规划新年',
  ], '东风解冻，万物复苏。'),
  '雨水': _Poem('春夜喜雨', '杜甫', '好雨知时节，当春乃发生。', [
    '春雨散步',
    '养肝健脾',
    '备好雨具',
  ], '气温回升，降水渐多。'),
  '惊蛰': _Poem('观田家', '韦应物', '微雨众卉新，一雷惊蛰始。', [
    '早睡早起',
    '舒展筋骨',
    '防春困',
  ], '春雷乍动，百虫苏醒。'),
  '春分': _Poem('惠崇春江晚景', '苏轼', '竹外桃花三两枝，春江水暖鸭先知。', [
    '放风筝',
    '踏青赏花',
    '早睡早起',
  ], '昼夜平分，春意正浓。'),
  '清明': _Poem('清明', '杜牧', '清明时节雨纷纷，路上行人欲断魂。', [
    '扫墓祭祖',
    '踏青插柳',
    '追思先人',
  ], '慎终追远，珍惜当下。'),
  '谷雨': _Poem('咏廿四气诗·谷雨三月中', '元稹', '谷雨春光晓，山川黛色青。', [
    '赏牡丹',
    '喝谷雨茶',
    '祛湿健脾',
  ], '雨生百谷，春将归去。'),
  '立夏': _Poem('山亭夏日', '高骈', '绿树阴浓夏日长，楼台倒影入池塘。', [
    '尝新',
    '午休养心',
    '轻装出行',
  ], '夏季开始，万物繁茂。'),
  '小满': _Poem('五绝·小满', '欧阳修', '夜莺啼绿柳，皓月醒长空。', [
    '吃苦菜',
    '防湿防热',
    '保持好心情',
  ], '麦粒渐满，小得盈满。'),
  '芒种': _Poem('时雨', '陆游', '时雨及芒种，四野皆插秧。', [
    '忙而不茫',
    '清淡饮食',
    '及时补水',
  ], '有芒之谷可种，仲夏开始。'),
  '夏至': _Poem('夏至避暑北池', '韦应物', '昼晷已云极，宵漏自此长。', [
    '吃面',
    '避暑',
    '静心养神',
  ], '白昼最长，阳气至极。'),
  '小暑': _Poem('咏廿四气诗·小暑六月节', '元稹', '倏忽温风至，因循小暑来。', [
    '晒书',
    '喝绿豆汤',
    '午后小憩',
  ], '小热开始，注意防暑。'),
  '大暑': _Poem('咏廿四气诗·大暑六月中', '元稹', '桂轮开子夜，萤火照空时。', [
    '赏荷',
    '避暑纳凉',
    '少食生冷',
  ], '一年最热，静心度夏。'),
  '立秋': _Poem('立秋', '刘翰', '睡起秋声无觅处，满阶梧桐月明中。', [
    '贴秋膘',
    '啃秋',
    '早睡养肺',
  ], '夏去秋来，暑气渐收。'),
  '处暑': _Poem('早秋曲江感怀', '白居易', '离离暑云散，袅袅凉风起。', [
    '出游迎秋',
    '早睡早起',
    '润燥',
  ], '暑气至此而止。'),
  '白露': _Poem('月夜忆舍弟', '杜甫', '露从今夜白，月是故乡明。', [
    '添衣',
    '饮白露茶',
    '思念亲友',
  ], '昼夜温差加大，记得添衣。'),
  '秋分': _Poem('点绛唇·金气秋分', '谢逸', '金气秋分，风清露冷秋期半。', [
    '竖蛋',
    '赏桂花',
    '均衡作息',
  ], '昼夜再次平分，秋意正浓。'),
  '寒露': _Poem('咏廿四气诗·寒露九月节', '元稹', '寒露惊秋晚，朝看菊渐黄。', [
    '赏菊',
    '登高',
    '足部保暖',
  ], '露水将凝，天气转凉。'),
  '霜降': _Poem('岁晚', '白居易', '霜降水返壑，风落木归山。', [
    '赏红叶',
    '吃柿子',
    '防秋燥',
  ], '深秋最后一节气，初霜出现。'),
  '立冬': _Poem('立冬', '李白', '冻笔新诗懒写，寒炉美酒时温。', [
    '吃饺子',
    '温补',
    '早睡晚起',
  ], '冬季开始，万物收藏。'),
  '小雪': _Poem('小雪', '戴叔伦', '花雪随风不厌看，更多还肯失林峦。', [
    '腌菜',
    '围炉',
    '防寒保暖',
  ], '气温下降，初雪将至。'),
  '大雪': _Poem('江雪', '柳宗元', '千山鸟飞绝，万径人踪灭。', ['赏雪', '进补', '减少熬夜'], '仲冬时节，雪意渐浓。'),
  '冬至': _Poem('小至', '杜甫', '天时人事日相催，冬至阳生春又来。', [
    '吃饺子',
    '吃汤圆',
    '早睡养阳',
  ], '冬至大如年，阳气初生。'),
  '小寒': _Poem('咏廿四气诗·小寒十二月节', '元稹', '小寒连大吕，欢鹊垒新巢。', [
    '喝腊八粥',
    '防寒',
    '适度运动',
  ], '小寒胜大寒，注意保暖。'),
  '大寒': _Poem('咏廿四气诗·大寒十二月中', '元稹', '大寒宜近火，无事莫开门。', [
    '备年货',
    '扫尘',
    '温补',
  ], '一年最后一个节气，岁末迎春。'),
};

const Map<String, _Poem> _festivalPoems = {
  '元旦': _Poem('元日', '王安石', '爆竹声中一岁除，春风送暖入屠苏。', ['迎新', '许下新年愿望', '陪伴家人']),
  '春节': _Poem('元日', '王安石', '爆竹声中一岁除，春风送暖入屠苏。', ['拜年', '守岁', '阖家团圆']),
  '元宵节': _Poem('青玉案·元夕', '辛弃疾', '众里寻他千百度，蓦然回首，那人却在，灯火阑珊处。', [
    '赏花灯',
    '吃元宵',
    '猜灯谜',
  ]),
  '清明节': _Poem('清明', '杜牧', '清明时节雨纷纷，路上行人欲断魂。', ['扫墓', '踏青', '插柳']),
  '端午节': _Poem('浣溪沙·端午', '苏轼', '彩线轻缠红玉臂，小符斜挂绿云鬟。', ['包粽子', '挂艾草', '看龙舟']),
  '七夕节': _Poem('鹊桥仙', '秦观', '两情若是久长时，又岂在朝朝暮暮。', ['许愿', '看星空', '表达心意']),
  '中秋节': _Poem('水调歌头', '苏轼', '但愿人长久，千里共婵娟。', ['赏月', '吃月饼', '团圆']),
  '重阳节': _Poem('九月九日忆山东兄弟', '王维', '独在异乡为异客，每逢佳节倍思亲。', ['登高', '赏菊', '敬老']),
  '除夕': _Poem('守岁', '苏轼', '儿童强不睡，相守夜欢哗。', ['年夜饭', '守岁', '贴春联']),
  '腊八节': _Poem('腊日', '杜甫', '腊日常年暖尚遥，今年腊日冻全消。', ['喝腊八粥', '腌腊八蒜', '备年货']),
};

const Map<String, _Poem> _seasonPoems = {
  'spring': _Poem('春日', '朱熹', '等闲识得东风面，万紫千红总是春。', ['踏青', '赏花', '舒展身心']),
  'summer': _Poem('晓出净慈寺送林子方', '杨万里', '接天莲叶无穷碧，映日荷花别样红。', ['避暑', '饮茶', '傍晚散步']),
  'autumn': _Poem('山行', '杜牧', '停车坐爱枫林晚，霜叶红于二月花。', ['登高', '赏秋', '润燥']),
  'winter': _Poem('问刘十九', '白居易', '晚来天欲雪，能饮一杯无？', ['围炉', '温补', '早睡']),
};

/// 自动为指定日期挑选今日文化内容：
/// 主要节日 > 当天节气 > 时令诗句。
DailyCulture cultureFor(DateTime date) {
  final info = LunarCalendar.infoFor(date);
  for (final f in info.festivals) {
    final poem = _festivalPoems[f];
    if (poem != null) {
      return DailyCulture(
        title: f,
        badge: '节日',
        poemTitle: poem.title,
        author: poem.author,
        lines: poem.lines,
        suitable: poem.suitable,
        note: poem.note,
      );
    }
  }
  if (info.jieQi.isNotEmpty && _jieQiPoems.containsKey(info.jieQi)) {
    final poem = _jieQiPoems[info.jieQi]!;
    return DailyCulture(
      title: info.jieQi,
      badge: '节气',
      poemTitle: poem.title,
      author: poem.author,
      lines: poem.lines,
      suitable: poem.suitable,
      note: poem.note,
    );
  }
  final season = switch (date.month) {
    3 || 4 || 5 => 'spring',
    6 || 7 || 8 => 'summer',
    9 || 10 || 11 => 'autumn',
    _ => 'winter',
  };
  final poem = _seasonPoems[season]!;
  final seasonName = const {
    'spring': '春',
    'summer': '夏',
    'autumn': '秋',
    'winter': '冬',
  }[season]!;
  return DailyCulture(
    title: '$seasonName日时令',
    badge: '时令',
    poemTitle: poem.title,
    author: poem.author,
    lines: poem.lines,
    suitable: poem.suitable,
    note: '${info.lunarMonth}${info.lunarDay} · 四时有序，顺时而居。',
  );
}
