/// 可选的天气数据源与 IP 定位服务：全部免费、无需用户自行申请 API Key。
library;

/// 天气接口。用户在「设置 → 天气数据源」里自行选择。
enum WeatherApi {
  openMeteo(
    label: 'Open-Meteo',
    tagline: '全球覆盖 · 功能最全',
    host: 'api.open-meteo.com',
    description: '逐小时 48 小时、16 天预报、15 分钟降水、空气质量（US AQI + 6 项污染物）、逐小时空气质量与 6 种花粉，支持中文城市与地名，全球覆盖。',
    attribution: '数据来源：Open-Meteo（CC BY 4.0）· 天气信息仅供参考',
    hasAirQuality: true,
    hasMinutely: true,
    hasSunrise: true,
  ),
  china(
    label: '中国天气',
    tagline: '国内首选 · 15 天预报',
    host: 'weatherapi.market.xiaomi.com',
    description: '数据与实现参考开源项目 Breezy Weather 的 China 数据源（小米天气接口，数据来自北京天气 / 彩云天气 / 中国环境监测总站）：实况、逐小时预报、15 天预报、2 小时分钟级降水、空气质量（AQI 与 6 项污染物）、日出日落；覆盖中国大陆城市，使用内置公开 appKey，无需自行申请。',
    attribution: '数据来源：北京天气 · 彩云天气 · 中国环境监测总站（经小米天气接口）· 天气信息仅供参考',
    hasAirQuality: true,
    hasMinutely: true,
    hasSunrise: true,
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
    // v1.5.0 曾提供「中国天气网（weatherCn）」，现已改为参考 Breezy Weather 实现的「中国天气（china）」。
    if (id == 'weatherCn') return WeatherApi.china;
    for (final v in WeatherApi.values) {
      if (v.name == id) return v;
    }
    // 未设置或未知值时默认使用 Open-Meteo（全球覆盖、字段最全）。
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
