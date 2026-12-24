/// 「我的圣诞树」装扮配置：树名、树身风格、树顶装饰与祝福。
library;

enum ChristmasTreeStyle {
  forest,
  firstSnow,
  berry,
  warmGold,
  iceBlue,
  mint,
  moonlight,
  purple,
}

extension ChristmasTreeStyleInfo on ChristmasTreeStyle {
  String get id => name;

  String get label => switch (this) {
    ChristmasTreeStyle.forest => '森林来信',
    ChristmasTreeStyle.firstSnow => '初雪松林',
    ChristmasTreeStyle.berry => '莓果甜梦',
    ChristmasTreeStyle.warmGold => '暖金时光',
    ChristmasTreeStyle.iceBlue => '冰蓝流光',
    ChristmasTreeStyle.mint => '薄荷雪境',
    ChristmasTreeStyle.moonlight => '月光银杉',
    ChristmasTreeStyle.purple => '暮紫星河',
  };

  String get category => switch (this) {
    ChristmasTreeStyle.forest || ChristmasTreeStyle.firstSnow => '经典',
    ChristmasTreeStyle.berry || ChristmasTreeStyle.mint => '卡通',
    ChristmasTreeStyle.warmGold || ChristmasTreeStyle.iceBlue => '限定',
    ChristmasTreeStyle.moonlight => '典藏',
    ChristmasTreeStyle.purple => '玩偶',
  };

  String get description => switch (this) {
    ChristmasTreeStyle.forest => '经典冬夜 · 松针上落着细雪',
    ChristmasTreeStyle.firstSnow => '初雪松林 · 最受欢迎的白雪松',
    ChristmasTreeStyle.berry => '莓果甜梦 · 粉色糖霜与莓果挂饰',
    ChristmasTreeStyle.warmGold => '暖金时光 · 暖金色灯光与琥珀雪',
    ChristmasTreeStyle.iceBlue => '冰蓝流光 · 冰晶蓝雪与银色丝带',
    ChristmasTreeStyle.mint => '薄荷雪境 · 清透薄荷绿雪松',
    ChristmasTreeStyle.moonlight => '月光银杉 · 月白霜雪与银辉',
    ChristmasTreeStyle.purple => '暮紫星河 · 紫罗兰暮色与星尘',
  };

  static ChristmasTreeStyle fromId(String? id) {
    for (final s in ChristmasTreeStyle.values) {
      if (s.id == id) return s;
    }
    return ChristmasTreeStyle.firstSnow;
  }
}

enum ChristmasTreeTop {
  wishingStar,
  redRibbon,
  goodnightMoon,
  crystalSnowflake,
  pearlBow,
  wishingAngel,
}

extension ChristmasTreeTopInfo on ChristmasTreeTop {
  String get id => name;

  String get label => switch (this) {
    ChristmasTreeTop.wishingStar => '许愿星',
    ChristmasTreeTop.redRibbon => '红丝带',
    ChristmasTreeTop.goodnightMoon => '晚安月亮',
    ChristmasTreeTop.crystalSnowflake => '水晶雪花',
    ChristmasTreeTop.pearlBow => '珍珠绸结',
    ChristmasTreeTop.wishingAngel => '许愿天使',
  };

  String get emoji => switch (this) {
    ChristmasTreeTop.wishingStar => '⭐',
    ChristmasTreeTop.redRibbon => '🎀',
    ChristmasTreeTop.goodnightMoon => '🌙',
    ChristmasTreeTop.crystalSnowflake => '❄️',
    ChristmasTreeTop.pearlBow => '🤍',
    ChristmasTreeTop.wishingAngel => '👼',
  };

  static ChristmasTreeTop fromId(String? id) {
    for (final t in ChristmasTreeTop.values) {
      if (t.id == id) return t;
    }
    return ChristmasTreeTop.wishingStar;
  }
}

/// 挂在圣诞树上的一条祝福。
class ChristmasTreeWish {
  const ChristmasTreeWish({
    required this.id,
    required this.text,
    required this.createdAt,
  });

  final String id;
  final String text;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'text': text,
    'createdAt': createdAt.toIso8601String(),
  };

  factory ChristmasTreeWish.fromJson(
    Map<String, dynamic> j,
  ) => ChristmasTreeWish(
    id: j['id']?.toString() ?? 'wish-${DateTime.now().microsecondsSinceEpoch}',
    text: j['text']?.toString() ?? '',
    createdAt:
        DateTime.tryParse(j['createdAt']?.toString() ?? '') ?? DateTime.now(),
  );
}

class ChristmasTreeConfig {
  const ChristmasTreeConfig({
    required this.name,
    required this.style,
    required this.top,
    required this.treeNo,
    required this.createdAt,
    this.wishes = const [],
  });

  final String name;
  final ChristmasTreeStyle style;
  final ChristmasTreeTop top;

  /// 树编号，例如 40404。
  final int treeNo;
  final DateTime createdAt;
  final List<ChristmasTreeWish> wishes;

  int get wishCount => wishes.length;
  int get wishWordCount =>
      wishes.fold(0, (sum, w) => sum + w.text.charactersCount);

  ChristmasTreeConfig copyWith({
    String? name,
    ChristmasTreeStyle? style,
    ChristmasTreeTop? top,
    int? treeNo,
    DateTime? createdAt,
    List<ChristmasTreeWish>? wishes,
  }) => ChristmasTreeConfig(
    name: name ?? this.name,
    style: style ?? this.style,
    top: top ?? this.top,
    treeNo: treeNo ?? this.treeNo,
    createdAt: createdAt ?? this.createdAt,
    wishes: wishes ?? this.wishes,
  );

  ChristmasTreeConfig addWish(ChristmasTreeWish wish) =>
      copyWith(wishes: [...wishes, wish]);

  Map<String, dynamic> toJson() => {
    'name': name,
    'style': style.id,
    'top': top.id,
    'treeNo': treeNo,
    'createdAt': createdAt.toIso8601String(),
    'wishes': wishes.map((w) => w.toJson()).toList(),
  };

  factory ChristmasTreeConfig.fromJson(Map<String, dynamic> j) {
    final created =
        DateTime.tryParse(j['createdAt']?.toString() ?? '') ?? DateTime.now();
    final rawWishes = j['wishes'];
    final wishes = rawWishes is List
        ? rawWishes
              .whereType<Map>()
              .map(
                (e) => ChristmasTreeWish.fromJson(Map<String, dynamic>.from(e)),
              )
              .toList()
        : <ChristmasTreeWish>[];
    return ChristmasTreeConfig(
      name: j['name']?.toString() ?? '我的圣诞树',
      style: ChristmasTreeStyleInfo.fromId(j['style']?.toString()),
      top: ChristmasTreeTopInfo.fromId(j['top']?.toString()),
      treeNo: (j['treeNo'] as num?)?.toInt() ?? generateTreeNo(created),
      createdAt: created,
      wishes: wishes,
    );
  }

  static int generateTreeNo(DateTime createdAt) =>
      40000 + (createdAt.millisecondsSinceEpoch ~/ 1000 % 10000);
}

extension on String {
  int get charactersCount => runes.length;
}
