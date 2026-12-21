/// 应用设置：单位制、主题、主界面卡片显示。
library;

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

  static const List<String> all = [nowcast, hourly, daily, air, sunMoon, details, life];

  static const Map<String, String> titles = {
    nowcast: '分钟级降水',
    hourly: '24 小时预报',
    daily: '7 天预报',
    air: '空气质量',
    sunMoon: '日出日落与月相',
    details: '详细指标',
    life: '生活建议',
  };

  static const Map<String, String> descriptions = {
    nowcast: '未来一小时每 15 分钟的降水强度',
    hourly: '逐小时温度、降水概率与风速曲线',
    daily: '未来七天高低温走势与天气现象',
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
  });

  final TempUnit tempUnit;
  final WindUnit windUnit;
  final PressureUnit pressureUnit;
  final bool timeFormat24;
  final AppThemeMode themeMode;
  final Set<String> hiddenSections;

  /// Android：是否开启天气常驻通知（前台服务），并让后台小组件与闹钟保持调度。
  final bool backgroundService;

  bool isSectionVisible(String id) => !hiddenSections.contains(id);

  AppSettings copyWith({
    TempUnit? tempUnit,
    WindUnit? windUnit,
    PressureUnit? pressureUnit,
    bool? timeFormat24,
    AppThemeMode? themeMode,
    Set<String>? hiddenSections,
    bool? backgroundService,
  }) =>
      AppSettings(
        tempUnit: tempUnit ?? this.tempUnit,
        windUnit: windUnit ?? this.windUnit,
        pressureUnit: pressureUnit ?? this.pressureUnit,
        timeFormat24: timeFormat24 ?? this.timeFormat24,
        themeMode: themeMode ?? this.themeMode,
        hiddenSections: hiddenSections ?? this.hiddenSections,
        backgroundService: backgroundService ?? this.backgroundService,
      );

  Map<String, dynamic> toJson() => {
        'tempUnit': tempUnit.name,
        'windUnit': windUnit.name,
        'pressureUnit': pressureUnit.name,
        'timeFormat24': timeFormat24,
        'themeMode': themeMode.name,
        'hiddenSections': hiddenSections.toList(),
        'backgroundService': backgroundService,
      };

  factory AppSettings.fromJson(Map<String, dynamic> j) => AppSettings(
        tempUnit: TempUnit.values.firstWhere((e) => e.name == j['tempUnit'], orElse: () => TempUnit.celsius),
        windUnit: WindUnit.values.firstWhere((e) => e.name == j['windUnit'], orElse: () => WindUnit.kmh),
        pressureUnit:
            PressureUnit.values.firstWhere((e) => e.name == j['pressureUnit'], orElse: () => PressureUnit.hpa),
        timeFormat24: j['timeFormat24'] as bool? ?? true,
        themeMode:
            AppThemeMode.values.firstWhere((e) => e.name == j['themeMode'], orElse: () => AppThemeMode.system),
        hiddenSections: ((j['hiddenSections'] as List?) ?? []).map((e) => e.toString()).toSet(),
        backgroundService: j['backgroundService'] as bool? ?? true,
      );
}