/// 天气数据模型：字段与 Open-Meteo 返回结构对应，并支持本地缓存序列化。
library;

/// 归一化后的天气现象类型（用于文案、图标与天空配色）。
enum WeatherKind {
  clear,
  partlyCloudy,
  cloudy,
  overcast,
  fog,
  drizzle,
  rain,
  heavyRain,
  snow,
  sleet,
  thunder,
  hail,
}

const Map<int, String> _kWeatherCodeLabels = {
  0: '晴',
  1: '晴间多云',
  2: '多云',
  3: '阴',
  45: '雾',
  48: '冻雾',
  51: '小毛毛雨',
  53: '毛毛雨',
  55: '大毛毛雨',
  56: '冻毛毛雨',
  57: '强冻毛毛雨',
  61: '小雨',
  63: '中雨',
  65: '大雨',
  66: '冻雨',
  67: '强冻雨',
  71: '小雪',
  73: '中雪',
  75: '大雪',
  77: '米雪',
  80: '小阵雨',
  81: '阵雨',
  82: '强阵雨',
  85: '小阵雪',
  86: '大阵雪',
  95: '雷阵雨',
  96: '雷阵雨伴冰雹',
  99: '强雷阵雨伴冰雹',
};

String weatherCodeLabel(int code) => _kWeatherCodeLabels[code] ?? '多云';

WeatherKind weatherKindFor(int code, {bool isDay = true}) {
  switch (code) {
    case 0:
      return WeatherKind.clear;
    case 1:
    case 2:
      return WeatherKind.partlyCloudy;
    case 3:
      return WeatherKind.overcast;
    case 45:
    case 48:
      return WeatherKind.fog;
    case 51:
    case 53:
    case 55:
      return WeatherKind.drizzle;
    case 56:
    case 57:
    case 66:
    case 67:
      return WeatherKind.sleet;
    case 61:
    case 63:
    case 80:
    case 81:
      return WeatherKind.rain;
    case 65:
    case 82:
      return WeatherKind.heavyRain;
    case 71:
    case 73:
    case 75:
    case 77:
    case 85:
    case 86:
      return WeatherKind.snow;
    case 95:
      return WeatherKind.thunder;
    case 96:
    case 99:
      return WeatherKind.hail;
    default:
      return WeatherKind.cloudy;
  }
}

double? _toDouble(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString());
}

int? _toInt(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.round();
  return int.tryParse(v.toString());
}

class HourlyPoint {
  const HourlyPoint({
    required this.time,
    this.temp,
    this.apparentTemp,
    this.humidity,
    this.dewPoint,
    this.precipProb,
    this.precip,
    this.weatherCode = 0,
    this.cloudCover,
    this.visibility,
    this.windSpeed,
    this.windDir,
    this.windGusts,
    this.uvIndex,
    this.pressure,
    this.rain,
    this.showers,
    this.snowfall,
    this.isDay = true,
  });

  /// 城市当地时间（无时区信息的“墙上时间”，与 Open-Meteo timezone=auto 一致）。
  final DateTime time;
  final double? temp;
  final double? apparentTemp;
  final double? humidity;
  final double? dewPoint;
  final double? precipProb;
  final double? precip;
  final int weatherCode;
  final double? cloudCover;
  final double? visibility;
  final double? windSpeed;
  final double? windDir;
  final double? windGusts;
  final double? uvIndex;
  final double? pressure;

  /// 以下降水分量与 Breezy / Open-Meteo 逐小时字段对齐（mm）：降雨、阵雨、降雪（cm）。
  final double? rain;
  final double? showers;
  final double? snowfall;
  final bool isDay;

  WeatherKind get kind => weatherKindFor(weatherCode, isDay: isDay);
  String get label => weatherCodeLabel(weatherCode);

  Map<String, dynamic> toJson() => {
        'time': time.toIso8601String(),
        'temp': temp,
        'apparentTemp': apparentTemp,
        'humidity': humidity,
        'dewPoint': dewPoint,
        'precipProb': precipProb,
        'precip': precip,
        'weatherCode': weatherCode,
        'cloudCover': cloudCover,
        'visibility': visibility,
        'windSpeed': windSpeed,
        'windDir': windDir,
        'windGusts': windGusts,
        'uvIndex': uvIndex,
        'pressure': pressure,
        'rain': rain,
        'showers': showers,
        'snowfall': snowfall,
        'isDay': isDay,
      };

  factory HourlyPoint.fromJson(Map<String, dynamic> j) => HourlyPoint(
        time: DateTime.parse(j['time'] as String),
        temp: _toDouble(j['temp']),
        apparentTemp: _toDouble(j['apparentTemp']),
        humidity: _toDouble(j['humidity']),
        dewPoint: _toDouble(j['dewPoint']),
        precipProb: _toDouble(j['precipProb']),
        precip: _toDouble(j['precip']),
        weatherCode: _toInt(j['weatherCode']) ?? 0,
        cloudCover: _toDouble(j['cloudCover']),
        visibility: _toDouble(j['visibility']),
        windSpeed: _toDouble(j['windSpeed']),
        windDir: _toDouble(j['windDir']),
        windGusts: _toDouble(j['windGusts']),
        uvIndex: _toDouble(j['uvIndex']),
        pressure: _toDouble(j['pressure']),
        rain: _toDouble(j['rain']),
        showers: _toDouble(j['showers']),
        snowfall: _toDouble(j['snowfall']),
        isDay: j['isDay'] as bool? ?? true,
      );
}

class DailyPoint {
  const DailyPoint({
    required this.date,
    this.weatherCode = 0,
    this.nightWeatherCode,
    this.tempMax,
    this.tempMin,
    this.apparentMax,
    this.apparentMin,
    this.sunrise,
    this.sunset,
    this.daylightSeconds,
    this.uvMax,
    this.precipSum,
    this.rainSum,
    this.snowfallSum,
    this.precipHours,
    this.precipProbMax,
    this.windMax,
    this.gustMax,
    this.windDirDominant,
    this.sunshineSeconds,
    this.humidityAvg,
    this.humidityMax,
    this.humidityMin,
    this.dewPointAvg,
    this.dewPointMax,
    this.dewPointMin,
    this.pressureAvg,
    this.pressureMax,
    this.pressureMin,
    this.cloudCoverAvg,
    this.cloudCoverMax,
    this.cloudCoverMin,
    this.visibilityAvg,
    this.visibilityMax,
    this.visibilityMin,
  });

  /// 当地日期（当天 00:00）。
  final DateTime date;
  final int weatherCode;

  /// 夜间天气代码（中国天气的每日「夜间 to」；Open-Meteo 无此字段时为 null，退回 [weatherCode]）。
  final int? nightWeatherCode;
  final double? tempMax;
  final double? tempMin;
  final double? apparentMax;
  final double? apparentMin;
  final DateTime? sunrise;
  final DateTime? sunset;
  final double? daylightSeconds;
  final double? uvMax;
  final double? precipSum;
  final double? rainSum;
  final double? snowfallSum;
  final double? precipHours;
  final double? precipProbMax;
  final double? windMax;
  final double? gustMax;
  final double? windDirDominant;

  /// 日照时长（秒）与逐日均值 / 最高 / 最低指标，对齐 Breezy 的 Daily* 模型。
  final double? sunshineSeconds;
  final double? humidityAvg;
  final double? humidityMax;
  final double? humidityMin;
  final double? dewPointAvg;
  final double? dewPointMax;
  final double? dewPointMin;
  final double? pressureAvg;
  final double? pressureMax;
  final double? pressureMin;
  final double? cloudCoverAvg;
  final double? cloudCoverMax;
  final double? cloudCoverMin;
  final double? visibilityAvg;
  final double? visibilityMax;
  final double? visibilityMin;

  WeatherKind get kind => weatherKindFor(weatherCode);
  String get label => weatherCodeLabel(weatherCode);

  /// 夜间天气代码与名称、图标类型（Open-Meteo 无夜间代码时沿用日间代码）。
  int get nightCode => nightWeatherCode ?? weatherCode;
  WeatherKind get nightKind => weatherKindFor(nightCode, isDay: false);
  String get nightLabel => weatherCodeLabel(nightCode);

  Map<String, dynamic> toJson() => {
        'date': date.toIso8601String(),
        'weatherCode': weatherCode,
        'nightWeatherCode': nightWeatherCode,
        'tempMax': tempMax,
        'tempMin': tempMin,
        'apparentMax': apparentMax,
        'apparentMin': apparentMin,
        'sunrise': sunrise?.toIso8601String(),
        'sunset': sunset?.toIso8601String(),
        'daylightSeconds': daylightSeconds,
        'uvMax': uvMax,
        'precipSum': precipSum,
        'rainSum': rainSum,
        'snowfallSum': snowfallSum,
        'precipHours': precipHours,
        'precipProbMax': precipProbMax,
        'windMax': windMax,
        'gustMax': gustMax,
        'windDirDominant': windDirDominant,
        'sunshineSeconds': sunshineSeconds,
        'humidityAvg': humidityAvg,
        'humidityMax': humidityMax,
        'humidityMin': humidityMin,
        'dewPointAvg': dewPointAvg,
        'dewPointMax': dewPointMax,
        'dewPointMin': dewPointMin,
        'pressureAvg': pressureAvg,
        'pressureMax': pressureMax,
        'pressureMin': pressureMin,
        'cloudCoverAvg': cloudCoverAvg,
        'cloudCoverMax': cloudCoverMax,
        'cloudCoverMin': cloudCoverMin,
        'visibilityAvg': visibilityAvg,
        'visibilityMax': visibilityMax,
        'visibilityMin': visibilityMin,
      };

  factory DailyPoint.fromJson(Map<String, dynamic> j) => DailyPoint(
        date: DateTime.parse(j['date'] as String),
        weatherCode: _toInt(j['weatherCode']) ?? 0,
        nightWeatherCode: _toInt(j['nightWeatherCode']),
        tempMax: _toDouble(j['tempMax']),
        tempMin: _toDouble(j['tempMin']),
        apparentMax: _toDouble(j['apparentMax']),
        apparentMin: _toDouble(j['apparentMin']),
        sunrise: j['sunrise'] == null ? null : DateTime.tryParse(j['sunrise'] as String),
        sunset: j['sunset'] == null ? null : DateTime.tryParse(j['sunset'] as String),
        daylightSeconds: _toDouble(j['daylightSeconds']),
        uvMax: _toDouble(j['uvMax']),
        precipSum: _toDouble(j['precipSum']),
        rainSum: _toDouble(j['rainSum']),
        snowfallSum: _toDouble(j['snowfallSum']),
        precipHours: _toDouble(j['precipHours']),
        precipProbMax: _toDouble(j['precipProbMax']),
        windMax: _toDouble(j['windMax']),
        gustMax: _toDouble(j['gustMax']),
        windDirDominant: _toDouble(j['windDirDominant']),
        sunshineSeconds: _toDouble(j['sunshineSeconds']),
        humidityAvg: _toDouble(j['humidityAvg']),
        humidityMax: _toDouble(j['humidityMax']),
        humidityMin: _toDouble(j['humidityMin']),
        dewPointAvg: _toDouble(j['dewPointAvg']),
        dewPointMax: _toDouble(j['dewPointMax']),
        dewPointMin: _toDouble(j['dewPointMin']),
        pressureAvg: _toDouble(j['pressureAvg']),
        pressureMax: _toDouble(j['pressureMax']),
        pressureMin: _toDouble(j['pressureMin']),
        cloudCoverAvg: _toDouble(j['cloudCoverAvg']),
        cloudCoverMax: _toDouble(j['cloudCoverMax']),
        cloudCoverMin: _toDouble(j['cloudCoverMin']),
        visibilityAvg: _toDouble(j['visibilityAvg']),
        visibilityMax: _toDouble(j['visibilityMax']),
        visibilityMin: _toDouble(j['visibilityMin']),
      );
}

class MinutelyPoint {
  const MinutelyPoint({required this.time, required this.precip});

  final DateTime time;
  final double precip;

  Map<String, dynamic> toJson() => {'time': time.toIso8601String(), 'precip': precip};

  factory MinutelyPoint.fromJson(Map<String, dynamic> j) =>
      MinutelyPoint(time: DateTime.parse(j['time'] as String), precip: _toDouble(j['precip']) ?? 0);
}

class AirQuality {
  const AirQuality({
    this.usAqi,
    this.cnAqi,
    this.europeanAqi,
    this.pm10,
    this.pm25,
    this.co,
    this.no2,
    this.so2,
    this.o3,
    this.pollen,
  });

  final double? usAqi;

  /// 中国标准 AQI（中国天气网等国内数据源提供；与 US AQI 分级口径不同，单独存放避免误标）。
  final double? cnAqi;
  final double? europeanAqi;
  final double? pm10;
  final double? pm25;
  final double? co;
  final double? no2;
  final double? so2;
  final double? o3;
  final Map<String, double?>? pollen;

  bool get isEmpty => usAqi == null && cnAqi == null && europeanAqi == null && pm25 == null && pm10 == null;

  bool get hasPollen => pollen != null && pollen!.values.any((v) => v != null);

  Map<String, dynamic> toJson() => {
        'usAqi': usAqi,
        'cnAqi': cnAqi,
        'europeanAqi': europeanAqi,
        'pm10': pm10,
        'pm25': pm25,
        'co': co,
        'no2': no2,
        'so2': so2,
        'o3': o3,
        'pollen': pollen,
      };

  factory AirQuality.fromJson(Map<String, dynamic> j) => AirQuality(
        usAqi: _toDouble(j['usAqi']),
        cnAqi: _toDouble(j['cnAqi']),
        europeanAqi: _toDouble(j['europeanAqi']),
        pm10: _toDouble(j['pm10']),
        pm25: _toDouble(j['pm25']),
        co: _toDouble(j['co']),
        no2: _toDouble(j['no2']),
        so2: _toDouble(j['so2']),
        o3: _toDouble(j['o3']),
        pollen: (j['pollen'] as Map?)?.map((k, v) => MapEntry(k as String, _toDouble(v))),
      );
}


/// 逐小时空气质量（Open-Meteo 空气质量接口支持逐小时污染物与花粉预报）。
class AirHourlyPoint {
  const AirHourlyPoint({required this.time, required this.air});
  final DateTime time;
  final AirQuality air;

  Map<String, dynamic> toJson() => {'time': time.toIso8601String(), 'air': air.toJson()};

  factory AirHourlyPoint.fromJson(Map<String, dynamic> j) => AirHourlyPoint(
        time: DateTime.parse(j['time'] as String),
        air: AirQuality.fromJson(j['air'] as Map<String, dynamic>),
      );
}

/// 单日花粉浓度（每项取当日逐小时最大值，与 Breezy 的 getDailyPollenFromHourlyList 一致）。
class DailyPollen {
  const DailyPollen({required this.date, required this.values});
  final DateTime date;
  final Map<String, double?> values;

  bool get isValid => values.values.any((v) => v != null);
  double? operator [](String key) => values[key];
}

/// 天气预警（对应 Breezy 的 Alert；中国天气源提供，Open-Meteo 不提供）。
class WeatherAlert {
  const WeatherAlert({
    required this.alertId,
    required this.headline,
    required this.color,
    this.startDate,
    this.endDate,
    this.description,
    this.instruction,
    this.source,
    this.severity = 'unknown',
  });

  final String alertId;
  final String headline;
  final int color;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? description;
  final String? instruction;
  final String? source;

  /// extreme / severe / moderate / minor / unknown。
  final String severity;

  Map<String, dynamic> toJson() => {
        'alertId': alertId,
        'headline': headline,
        'color': color,
        'startDate': startDate?.toIso8601String(),
        'endDate': endDate?.toIso8601String(),
        'description': description,
        'instruction': instruction,
        'source': source,
        'severity': severity,
      };

  factory WeatherAlert.fromJson(Map<String, dynamic> j) => WeatherAlert(
        alertId: j['alertId']?.toString() ?? '',
        headline: j['headline']?.toString() ?? '天气预警',
        color: _toInt(j['color']) ?? 0xFF82A8DF,
        startDate: j['startDate'] == null ? null : DateTime.tryParse(j['startDate'].toString()),
        endDate: j['endDate'] == null ? null : DateTime.tryParse(j['endDate'].toString()),
        description: j['description']?.toString(),
        instruction: j['instruction']?.toString(),
        source: j['source']?.toString(),
        severity: j['severity']?.toString() ?? 'unknown',
      );
}

class CurrentWeather {
  const CurrentWeather({
    required this.time,
    required this.temp,
    required this.apparentTemp,
    required this.humidity,
    required this.weatherCode,
    required this.isDay,
    this.precip,
    this.cloudCover,
    this.pressure,
    this.windSpeed,
    this.windDir,
    this.windGusts,
    this.dewPoint,
    this.uvIndex,
    this.visibility,
  });

  final DateTime time;
  final double temp;
  final double apparentTemp;
  final double humidity;
  final int weatherCode;
  final bool isDay;
  final double? precip;
  final double? cloudCover;
  final double? pressure;
  final double? windSpeed;
  final double? windDir;
  final double? windGusts;
  final double? dewPoint;
  final double? uvIndex;
  final double? visibility;

  WeatherKind get kind => weatherKindFor(weatherCode, isDay: isDay);
  String get label => weatherCodeLabel(weatherCode);

  Map<String, dynamic> toJson() => {
        'time': time.toIso8601String(),
        'temp': temp,
        'apparentTemp': apparentTemp,
        'humidity': humidity,
        'weatherCode': weatherCode,
        'isDay': isDay,
        'precip': precip,
        'cloudCover': cloudCover,
        'pressure': pressure,
        'windSpeed': windSpeed,
        'windDir': windDir,
        'windGusts': windGusts,
        'dewPoint': dewPoint,
        'uvIndex': uvIndex,
        'visibility': visibility,
      };

  factory CurrentWeather.fromJson(Map<String, dynamic> j) => CurrentWeather(
        time: DateTime.parse(j['time'] as String),
        temp: _toDouble(j['temp']) ?? 0,
        apparentTemp: _toDouble(j['apparentTemp']) ?? 0,
        humidity: _toDouble(j['humidity']) ?? 0,
        weatherCode: _toInt(j['weatherCode']) ?? 0,
        isDay: j['isDay'] as bool? ?? true,
        precip: _toDouble(j['precip']),
        cloudCover: _toDouble(j['cloudCover']),
        pressure: _toDouble(j['pressure']),
        windSpeed: _toDouble(j['windSpeed']),
        windDir: _toDouble(j['windDir']),
        windGusts: _toDouble(j['windGusts']),
        dewPoint: _toDouble(j['dewPoint']),
        uvIndex: _toDouble(j['uvIndex']),
        visibility: _toDouble(j['visibility']),
      );
}

class WeatherData {
  const WeatherData({
    required this.fetchedAt,
    required this.timezone,
    required this.utcOffsetSeconds,
    required this.current,
    required this.hourly,
    required this.daily,
    this.minutely = const [],
    this.air,
    this.airHourly = const [],
    this.alerts = const [],
  });

  final DateTime fetchedAt;
  final String timezone;
  final int utcOffsetSeconds;
  final CurrentWeather current;
  final List<HourlyPoint> hourly;
  final List<DailyPoint> daily;
  final List<MinutelyPoint> minutely;
  final AirQuality? air;

  /// 逐小时空气质量与花粉（Open-Meteo 提供；中国天气源为空）。
  final List<AirHourlyPoint> airHourly;

  /// 天气预警（中国天气源提供；Open-Meteo 为空）。
  final List<WeatherAlert> alerts;

  WeatherData copyWith({AirQuality? air, List<AirHourlyPoint>? airHourly, List<WeatherAlert>? alerts}) => WeatherData(
        fetchedAt: fetchedAt,
        timezone: timezone,
        utcOffsetSeconds: utcOffsetSeconds,
        current: current,
        hourly: hourly,
        daily: daily,
        minutely: minutely,
        air: air ?? this.air,
        airHourly: airHourly ?? this.airHourly,
        alerts: alerts ?? this.alerts,
      );

  /// 未过期预警（结束时间为空或晚于当前时刻）。
  List<WeatherAlert> get activeAlerts {
    final now = DateTime.now();
    return alerts.where((a) => a.endDate == null || a.endDate!.isAfter(now)).toList();
  }

  /// 指定日期的逐小时空气质量。
  List<AirHourlyPoint> airHoursForDate(DateTime date) => airHourly
      .where((p) => p.time.year == date.year && p.time.month == date.month && p.time.day == date.day)
      .toList();

  /// 指定日期的逐小时天气。
  List<HourlyPoint> hoursForDate(DateTime date) => hourly
      .where((p) => p.time.year == date.year && p.time.month == date.month && p.time.day == date.day)
      .toList();

  /// 指定日期的每日花粉：取当天逐小时浓度最大值；不足 18 小时时不估算，
  /// 今天可用当前实况花粉兜底（与 Breezy 的 getDailyPollenFromHourlyList 一致）。
  DailyPollen? pollenForDate(DateTime date) {
    final points = airHoursForDate(date);
    if (points.length >= 18) {
      final keys = <String>{};
      for (final p in points) {
        final map = p.air.pollen;
        if (map != null) keys.addAll(map.keys);
      }
      final out = <String, double?>{};
      for (final k in keys) {
        double? maxV;
        for (final p in points) {
          final v = p.air.pollen?[k];
          if (v != null && (maxV == null || v > maxV)) maxV = v;
        }
        if (maxV != null) out[k] = maxV;
      }
      final daily = DailyPollen(date: date, values: out);
      if (daily.isValid) return daily;
    }
    final todayDay = today;
    final isToday = todayDay != null &&
        todayDay.date.year == date.year &&
        todayDay.date.month == date.month &&
        todayDay.date.day == date.day;
    if (isToday && air?.hasPollen == true) {
      final out = <String, double?>{};
      air!.pollen!.forEach((k, v) {
        if (v != null) out[k] = v;
      });
      if (out.isNotEmpty) return DailyPollen(date: date, values: out);
    }
    return null;
  }


  /// 城市当地的“现在”（无时区信息的墙上时间）。
  DateTime cityNow([DateTime? utcNow]) {
    final u = (utcNow ?? DateTime.now()).toUtc();
    return u.add(Duration(seconds: utcOffsetSeconds));
  }

  /// 从当前小时开始的 24 条逐小时预报。
  List<HourlyPoint> upcomingHours([int count = 24]) {
    final now = cityNow();
    final start = DateTime(now.year, now.month, now.day, now.hour);
    var index = hourly.indexWhere((h) => !h.time.isBefore(start));
    if (index < 0) index = 0;
    return hourly.skip(index).take(count).toList();
  }

  /// 未来 [minutes] 分钟内的 15 分钟粒度降水序列。
  List<MinutelyPoint> upcomingMinutely({int minutes = 60}) {
    final now = cityNow();
    final start = DateTime(now.year, now.month, now.day, now.hour, (now.minute ~/ 15) * 15);
    return minutely.where((m) => !m.time.isBefore(start)).take((minutes / 15).ceil()).toList();
  }

  DailyPoint? get today {
    final now = cityNow();
    final day = DateTime(now.year, now.month, now.day);
    for (final d in daily) {
      if (d.date.year == day.year && d.date.month == day.month && d.date.day == day.day) {
        return d;
      }
    }
    return daily.isEmpty ? null : daily.first;
  }

  Map<String, dynamic> toJson() => {
        'fetchedAt': fetchedAt.toIso8601String(),
        'timezone': timezone,
        'utcOffsetSeconds': utcOffsetSeconds,
        'current': current.toJson(),
        'hourly': hourly.map((e) => e.toJson()).toList(),
        'daily': daily.map((e) => e.toJson()).toList(),
        'minutely': minutely.map((e) => e.toJson()).toList(),
        'air': air?.toJson(),
        'airHourly': airHourly.map((e) => e.toJson()).toList(),
        'alerts': alerts.map((e) => e.toJson()).toList(),
      };

  factory WeatherData.fromJson(Map<String, dynamic> j) => WeatherData(
        fetchedAt: DateTime.parse(j['fetchedAt'] as String),
        timezone: j['timezone'] as String? ?? 'auto',
        utcOffsetSeconds: _toInt(j['utcOffsetSeconds']) ?? 0,
        current: CurrentWeather.fromJson(j['current'] as Map<String, dynamic>),
        hourly: (j['hourly'] as List? ?? []).map((e) => HourlyPoint.fromJson(e as Map<String, dynamic>)).toList(),
        daily: (j['daily'] as List? ?? []).map((e) => DailyPoint.fromJson(e as Map<String, dynamic>)).toList(),
        minutely: (j['minutely'] as List? ?? []).map((e) => MinutelyPoint.fromJson(e as Map<String, dynamic>)).toList(),
        air: j['air'] == null ? null : AirQuality.fromJson(j['air'] as Map<String, dynamic>),
        airHourly: (j['airHourly'] as List? ?? []).map((e) => AirHourlyPoint.fromJson(e as Map<String, dynamic>)).toList(),
        alerts: (j['alerts'] as List? ?? []).map((e) => WeatherAlert.fromJson(e as Map<String, dynamic>)).toList(),
      );
}