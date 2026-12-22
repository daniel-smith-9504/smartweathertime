/// 可选的天气数据源与 IP 定位服务：全部为免费、无需 API Key 的公开接口。
library;

/// 天气接口。用户在「设置 → 天气数据源」里自行选择。
enum WeatherApi {
  openMeteo(
    label: 'Open-Meteo',
    tagline: '功能最全 · 推荐',
    host: 'api.open-meteo.com',
    description: '逐小时 48 小时、7 天预报、15 分钟降水与空气质量（US AQI + 6 项污染物），支持中文城市与地名，全球覆盖。',
    attribution: '数据来源：Open-Meteo（CC BY 4.0）· 天气信息仅供参考',
    hasAirQuality: true,
    hasMinutely: true,
    hasSunrise: true,
  ),
  wttrIn(
    label: 'wttr.in',
    tagline: '轻量 · 3 天预报',
    host: 'wttr.in',
    description: 'WorldWeatherOnline 数据，3 天预报（每 3 小时一个节点），含体感、湿度、风速、紫外线与日出日落；无空气质量与分钟级降水。',
    attribution: '数据来源：wttr.in（WorldWeatherOnline）· 天气信息仅供参考',
    hasAirQuality: false,
    hasMinutely: false,
    hasSunrise: true,
  ),
  metNorway(
    label: 'MET Norway',
    tagline: '逐小时 · 7 天预报',
    host: 'api.met.no',
    description: '挪威气象研究所开放数据：逐小时约 65 小时、之后每 6 小时延伸至 10 天，含风力、湿度、气压与云量；无空气质量、分钟级降水与日出日落。',
    attribution: '数据来源：MET Norway（CC BY 4.0）· 天气信息仅供参考',
    hasAirQuality: false,
    hasMinutely: false,
    hasSunrise: false,
  ),
  weatherCn(
    label: '中国天气网',
    tagline: '国内官方 · 免 Key',
    host: 'd1.weather.com.cn',
    description: '中国气象局公共气象服务中心官方数据（免 API Key）：实况温度、天气、风向风速、湿度、气压、能见度、中国标准 AQI 与 5 天预报，覆盖国内省 / 市 / 县（含县级市，如霍州）；暂不含逐小时与分钟级降水。',
    attribution: '数据来源：中国天气网（weather.com.cn）· 天气信息仅供参考',
    hasAirQuality: true,
    hasMinutely: false,
    hasSunrise: false,
  );

  const WeatherApi({
    required this.label,
    required this.tagline,
    required this.host,
    required this.description,
    required this.attribution,
    required this.hasAirQuality,
    required this.hasMinutely,
    required this.hasSunrise,
  });

  final String label;

  /// 列表里的一句话特点。
  final String tagline;

  /// 接口域名（展示用）。
  final String host;

  /// 详细介绍与能力说明。
  final String description;

  /// 天气页底部的来源署名。
  final String attribution;

  final bool hasAirQuality;
  final bool hasMinutely;
  final bool hasSunrise;

  /// 持久化用的稳定标识（枚举名）。
  String get id => name;

  /// 后台原生层（Android 常驻通知 / 小组件）目前只直接实现了 Open-Meteo 拉取。
  bool get supportsNativeBackgroundRefresh => this == WeatherApi.openMeteo;

  static WeatherApi fromId(String? id) {
    for (final v in WeatherApi.values) {
      if (v.name == id) return v;
    }
    return WeatherApi.openMeteo;
  }
}

/// IP 粗略定位服务。用户在「设置 → 天气数据源」里自行选择；只会请求所选中的那一个。
enum IpGeoProvider {
  ipwhois(
    label: 'ipwho.is',
    host: 'ipwho.is',
    endpoint: 'https://ipwho.is/?lang=zh-CN',
    description: '默认 · 返回中文城市名与省 / 国家，含经纬度与 IANA 时区。',
  ),
  ipSb(
    label: 'ip.sb',
    host: 'api.ip.sb',
    endpoint: 'https://api.ip.sb/geoip',
    description: '英文城市名，响应快，含经纬度与时区。',
  ),
  geojs(
    label: 'GeoJS',
    host: 'get.geojs.io',
    endpoint: 'https://get.geojs.io/v1/ip/geo.json',
    description: '英文地区名（部分 IP 只精确到区域，自动用区域名代替城市），含经纬度与时区。',
  ),
  ipinfo(
    label: 'ipinfo.io',
    host: 'ipinfo.io',
    endpoint: 'https://ipinfo.io/json',
    description: '英文城市名，免费额度有限；国家字段为两位代码（如 CN）。',
  ),
  ipapiis(
    label: 'ipapi.is',
    host: 'api.ipapi.is',
    endpoint: 'https://api.ipapi.is/',
    description: '英文城市名，免费层有频率限制，含经纬度与时区。',
  );

  const IpGeoProvider({
    required this.label,
    required this.host,
    required this.endpoint,
    required this.description,
  });

  final String label;
  final String host;
  final String endpoint;
  final String description;

  /// 持久化用的稳定标识（枚举名）。
  String get id => name;

  static IpGeoProvider fromId(String? id) {
    for (final v in IpGeoProvider.values) {
      if (v.name == id) return v;
    }
    return IpGeoProvider.ipwhois;
  }
}