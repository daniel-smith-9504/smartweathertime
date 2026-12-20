/// 世界时钟城市模型与内置城市时区表。
library;

class WorldClockCity {
  const WorldClockCity({
    required this.id,
    required this.name,
    required this.timezone,
    this.country = '',
  });

  final String id;
  final String name;

  /// IANA 时区名，例如 Europe/London。
  final String timezone;
  final String country;

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'timezone': timezone, 'country': country};

  factory WorldClockCity.fromJson(Map<String, dynamic> j) => WorldClockCity(
        id: j['id'] as String? ?? j['timezone'] as String,
        name: j['name'] as String,
        timezone: j['timezone'] as String,
        country: j['country'] as String? ?? '',
      );
}

/// 世界时钟可添加的常用城市（按中文名拼音/地区排序）。
const List<WorldClockCity> kWorldCities = [
  WorldClockCity(id: 'bj', name: '北京', timezone: 'Asia/Shanghai', country: '中国'),
  WorldClockCity(id: 'sh', name: '上海', timezone: 'Asia/Shanghai', country: '中国'),
  WorldClockCity(id: 'hk', name: '香港', timezone: 'Asia/Hong_Kong', country: '中国'),
  WorldClockCity(id: 'tp', name: '台北', timezone: 'Asia/Taipei', country: '中国'),
  WorldClockCity(id: 'urumqi', name: '乌鲁木齐', timezone: 'Asia/Urumqi', country: '中国'),
  WorldClockCity(id: 'tokyo', name: '东京', timezone: 'Asia/Tokyo', country: '日本'),
  WorldClockCity(id: 'osaka', name: '大阪', timezone: 'Asia/Tokyo', country: '日本'),
  WorldClockCity(id: 'seoul', name: '首尔', timezone: 'Asia/Seoul', country: '韩国'),
  WorldClockCity(id: 'singapore', name: '新加坡', timezone: 'Asia/Singapore', country: '新加坡'),
  WorldClockCity(id: 'bangkok', name: '曼谷', timezone: 'Asia/Bangkok', country: '泰国'),
  WorldClockCity(id: 'hanoi', name: '河内', timezone: 'Asia/Ho_Chi_Minh', country: '越南'),
  WorldClockCity(id: 'hcmc', name: '胡志明市', timezone: 'Asia/Ho_Chi_Minh', country: '越南'),
  WorldClockCity(id: 'kualalumpur', name: '吉隆坡', timezone: 'Asia/Kuala_Lumpur', country: '马来西亚'),
  WorldClockCity(id: 'manila', name: '马尼拉', timezone: 'Asia/Manila', country: '菲律宾'),
  WorldClockCity(id: 'jakarta', name: '雅加达', timezone: 'Asia/Jakarta', country: '印度尼西亚'),
  WorldClockCity(id: 'dhaka', name: '达卡', timezone: 'Asia/Dhaka', country: '孟加拉国'),
  WorldClockCity(id: 'delhi', name: '新德里', timezone: 'Asia/Kolkata', country: '印度'),
  WorldClockCity(id: 'mumbai', name: '孟买', timezone: 'Asia/Kolkata', country: '印度'),
  WorldClockCity(id: 'karachi', name: '卡拉奇', timezone: 'Asia/Karachi', country: '巴基斯坦'),
  WorldClockCity(id: 'dubai', name: '迪拜', timezone: 'Asia/Dubai', country: '阿联酋'),
  WorldClockCity(id: 'doha', name: '多哈', timezone: 'Asia/Qatar', country: '卡塔尔'),
  WorldClockCity(id: 'riyadh', name: '利雅得', timezone: 'Asia/Riyadh', country: '沙特阿拉伯'),
  WorldClockCity(id: 'tehran', name: '德黑兰', timezone: 'Asia/Tehran', country: '伊朗'),
  WorldClockCity(id: 'istanbul', name: '伊斯坦布尔', timezone: 'Europe/Istanbul', country: '土耳其'),
  WorldClockCity(id: 'moscow', name: '莫斯科', timezone: 'Europe/Moscow', country: '俄罗斯'),
  WorldClockCity(id: 'athens', name: '雅典', timezone: 'Europe/Athens', country: '希腊'),
  WorldClockCity(id: 'helsinki', name: '赫尔辛基', timezone: 'Europe/Helsinki', country: '芬兰'),
  WorldClockCity(id: 'stockholm', name: '斯德哥尔摩', timezone: 'Europe/Stockholm', country: '瑞典'),
  WorldClockCity(id: 'berlin', name: '柏林', timezone: 'Europe/Berlin', country: '德国'),
  WorldClockCity(id: 'vienna', name: '维也纳', timezone: 'Europe/Vienna', country: '奥地利'),
  WorldClockCity(id: 'zurich', name: '苏黎世', timezone: 'Europe/Zurich', country: '瑞士'),
  WorldClockCity(id: 'rome', name: '罗马', timezone: 'Europe/Rome', country: '意大利'),
  WorldClockCity(id: 'paris', name: '巴黎', timezone: 'Europe/Paris', country: '法国'),
  WorldClockCity(id: 'amsterdam', name: '阿姆斯特丹', timezone: 'Europe/Amsterdam', country: '荷兰'),
  WorldClockCity(id: 'brussels', name: '布鲁塞尔', timezone: 'Europe/Brussels', country: '比利时'),
  WorldClockCity(id: 'madrid', name: '马德里', timezone: 'Europe/Madrid', country: '西班牙'),
  WorldClockCity(id: 'lisbon', name: '里斯本', timezone: 'Europe/Lisbon', country: '葡萄牙'),
  WorldClockCity(id: 'london', name: '伦敦', timezone: 'Europe/London', country: '英国'),
  WorldClockCity(id: 'dublin', name: '都柏林', timezone: 'Europe/Dublin', country: '爱尔兰'),
  WorldClockCity(id: 'reykjavik', name: '雷克雅未克', timezone: 'Atlantic/Reykjavik', country: '冰岛'),
  WorldClockCity(id: 'cairo', name: '开罗', timezone: 'Africa/Cairo', country: '埃及'),
  WorldClockCity(id: 'johannesburg', name: '约翰内斯堡', timezone: 'Africa/Johannesburg', country: '南非'),
  WorldClockCity(id: 'nyc', name: '纽约', timezone: 'America/New_York', country: '美国'),
  WorldClockCity(id: 'boston', name: '波士顿', timezone: 'America/New_York', country: '美国'),
  WorldClockCity(id: 'dc', name: '华盛顿', timezone: 'America/New_York', country: '美国'),
  WorldClockCity(id: 'miami', name: '迈阿密', timezone: 'America/New_York', country: '美国'),
  WorldClockCity(id: 'chicago', name: '芝加哥', timezone: 'America/Chicago', country: '美国'),
  WorldClockCity(id: 'dallas', name: '达拉斯', timezone: 'America/Chicago', country: '美国'),
  WorldClockCity(id: 'denver', name: '丹佛', timezone: 'America/Denver', country: '美国'),
  WorldClockCity(id: 'phoenix', name: '凤凰城', timezone: 'America/Phoenix', country: '美国'),
  WorldClockCity(id: 'la', name: '洛杉矶', timezone: 'America/Los_Angeles', country: '美国'),
  WorldClockCity(id: 'sf', name: '旧金山', timezone: 'America/Los_Angeles', country: '美国'),
  WorldClockCity(id: 'seattle', name: '西雅图', timezone: 'America/Los_Angeles', country: '美国'),
  WorldClockCity(id: 'anchorage', name: '安克雷奇', timezone: 'America/Anchorage', country: '美国'),
  WorldClockCity(id: 'honolulu', name: '檀香山', timezone: 'Pacific/Honolulu', country: '美国'),
  WorldClockCity(id: 'toronto', name: '多伦多', timezone: 'America/Toronto', country: '加拿大'),
  WorldClockCity(id: 'vancouver', name: '温哥华', timezone: 'America/Vancouver', country: '加拿大'),
  WorldClockCity(id: 'mexico', name: '墨西哥城', timezone: 'America/Mexico_City', country: '墨西哥'),
  WorldClockCity(id: 'bogota', name: '波哥大', timezone: 'America/Bogota', country: '哥伦比亚'),
  WorldClockCity(id: 'lima', name: '利马', timezone: 'America/Lima', country: '秘鲁'),
  WorldClockCity(id: 'santiago', name: '圣地亚哥', timezone: 'America/Santiago', country: '智利'),
  WorldClockCity(id: 'buenosaires', name: '布宜诺斯艾利斯', timezone: 'America/Argentina/Buenos_Aires', country: '阿根廷'),
  WorldClockCity(id: 'saopaulo', name: '圣保罗', timezone: 'America/Sao_Paulo', country: '巴西'),
  WorldClockCity(id: 'rio', name: '里约热内卢', timezone: 'America/Sao_Paulo', country: '巴西'),
  WorldClockCity(id: 'sydney', name: '悉尼', timezone: 'Australia/Sydney', country: '澳大利亚'),
  WorldClockCity(id: 'melbourne', name: '墨尔本', timezone: 'Australia/Melbourne', country: '澳大利亚'),
  WorldClockCity(id: 'brisbane', name: '布里斯班', timezone: 'Australia/Brisbane', country: '澳大利亚'),
  WorldClockCity(id: 'perth', name: '珀斯', timezone: 'Australia/Perth', country: '澳大利亚'),
  WorldClockCity(id: 'auckland', name: '奥克兰', timezone: 'Pacific/Auckland', country: '新西兰'),
  WorldClockCity(id: 'wellington', name: '惠灵顿', timezone: 'Pacific/Auckland', country: '新西兰'),
  WorldClockCity(id: 'suva', name: '苏瓦', timezone: 'Pacific/Fiji', country: '斐济'),
];