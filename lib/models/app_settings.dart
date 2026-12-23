/// 应用设置：单位制、主题、主界面卡片显示、天气与定位数据源。
library;

import 'data_sources.dart';

enum TempUnit { celsius, fahrenheit }

enum WindUnit { kmh, ms, mph }

enum PressureUnit { hpa, mmhg, inhg }

enum AppThemeMode { system, light, dark }

/// 天气主页可开关的模块 ID。
class WeatherSection {
  static const String nowcast = 'nowcast';
  static const String hourly = 'hourly';
  static const String daily = 'daily';
  static const String air = 'air';
  static const String sunMoon = 'sunMoon';
  static const String details = 'details';
  static const String life = 'life';

  static const List<String> all = [
    nowcast,
    hourly,
    daily,
    air,
    sunMoon,
    details,
    life,
  ];

  static const Map<String, String> titles = {
    nowcast: '分钟级降水摘要',
    hourly: '逐小时预报',
    daily: '每日预报',
    air: '空气质量',
    sunMoon: '日出日落与月相',
    details: '详细指标',
    life: '生活建议',
  };

  static const Map<String, String> descriptions = {
    nowcast: '显示在逐小时预报卡片顶部的未来两小时降水提示',
    hourly: '逐小时温度、风况与体感温度曲线（可横向滑动）',
    daily: '横向每日预报：5 列可见，可横滑查看全部 15 天高低温与夜间天气',
    air: 'AQI 与主要污染物浓度',
    sunMoon: '日出日落轨迹、白昼时长与月相',
    details: '体感、湿度、气压、能见度、紫外线等',
    life: '根据实时天气生成的出行与穿衣建议',
  };
}

class AppSettings {
  const AppSettings({
    this.tempUnit = TempUnit.celsius,
    this.windUnit = WindUnit.kmh,
    this.pressureUnit = PressureUnit.hpa,
    this.timeFormat24 = true,
    this.themeMode = AppThemeMode.system,
    this.hiddenSections = const <String>{},
    this.backgroundService = true,
    this.weatherApi = WeatherApi.openMeteo,
    this.weatherApiExplicit = false,
    this.geoProvider = IpGeoProvider.ipwhois,
    this.preciseLocation = true,
  });

  final TempUnit tempUnit;
  final WindUnit windUnit;
  final PressureUnit pressureUnit;
  final bool timeFormat24;
  final AppThemeMode themeMode;
  final Set<String> hiddenSections;

  /// Android：是否开启天气常驻通知（前台服务），并让后台小组件与闹钟保持调度。
  final bool backgroundService;

  /// 天气接口（仅免 API Key 的公开接口）。
  final WeatherApi weatherApi;

  /// 用户是否在设置里主动选择过天气接口。旧版本设置文件没有该标记时，
  /// 一律按新默认值 Open-Meteo 处理；主动选择过则保留用户的选择。
  final bool weatherApiExplicit;

  /// IP 粗略定位服务（仅在关闭 [preciseLocation] 或启动时静默定位使用）。
  final IpGeoProvider geoProvider;

  /// 点击「使用我的位置」时是否优先使用系统定位（GPS / 网络位置，精确到区县，需授予位置权限）。
  /// 关闭后改用 [geoProvider] 做 IP 粗略定位（只能到城市级，可能显示为省会）。
  final bool preciseLocation;

  bool isSectionVisible(String id) => !hiddenSections.contains(id);

  AppSettings copyWith({
    TempUnit? tempUnit,
    WindUnit? windUnit,
    PressureUnit? pressureUnit,
    bool? timeFormat24,
    AppThemeMode? themeMode,
    Set<String>? hiddenSections,
    bool? backgroundService,
    WeatherApi? weatherApi,
    bool? weatherApiExplicit,
    IpGeoProvider? geoProvider,
    bool? preciseLocation,
  }) => AppSettings(
    tempUnit: tempUnit ?? this.tempUnit,
    windUnit: windUnit ?? this.windUnit,
    pressureUnit: pressureUnit ?? this.pressureUnit,
    timeFormat24: timeFormat24 ?? this.timeFormat24,
    themeMode: themeMode ?? this.themeMode,
    hiddenSections: hiddenSections ?? this.hiddenSections,
    backgroundService: backgroundService ?? this.backgroundService,
    weatherApi: weatherApi ?? this.weatherApi,
    weatherApiExplicit:
        weatherApiExplicit ??
        (weatherApi != null ? true : this.weatherApiExplicit),
    geoProvider: geoProvider ?? this.geoProvider,
    preciseLocation: preciseLocation ?? this.preciseLocation,
  );

  Map<String, dynamic> toJson() => {
    'tempUnit': tempUnit.name,
    'windUnit': windUnit.name,
    'pressureUnit': pressureUnit.name,
    'timeFormat24': timeFormat24,
    'themeMode': themeMode.name,
    'hiddenSections': hiddenSections.toList(),
    'backgroundService': backgroundService,
    'weatherApi': weatherApi.name,
    'weatherApiExplicit':
        weatherApiExplicit || weatherApi != WeatherApi.openMeteo,
    'geoProvider': geoProvider.name,
    'preciseLocation': preciseLocation,
  };

  factory AppSettings.fromJson(Map<String, dynamic> j) => AppSettings(
    tempUnit: TempUnit.values.firstWhere(
      (e) => e.name == j['tempUnit'],
      orElse: () => TempUnit.celsius,
    ),
    windUnit: WindUnit.values.firstWhere(
      (e) => e.name == j['windUnit'],
      orElse: () => WindUnit.kmh,
    ),
    pressureUnit: PressureUnit.values.firstWhere(
      (e) => e.name == j['pressureUnit'],
      orElse: () => PressureUnit.hpa,
    ),
    timeFormat24: j['timeFormat24'] as bool? ?? true,
    themeMode: AppThemeMode.values.firstWhere(
      (e) => e.name == j['themeMode'],
      orElse: () => AppThemeMode.system,
    ),
    hiddenSections: ((j['hiddenSections'] as List?) ?? [])
        .map((e) => e.toString())
        .toSet(),
    backgroundService: j['backgroundService'] as bool? ?? true,
    weatherApi: j['weatherApiExplicit'] == true
        ? WeatherApi.fromId(j['weatherApi']?.toString())
        : WeatherApi.openMeteo,
    weatherApiExplicit: j['weatherApiExplicit'] == true,
    geoProvider: IpGeoProvider.fromId(j['geoProvider']?.toString()),
    preciseLocation: j['preciseLocation'] as bool? ?? true,
  );
}
