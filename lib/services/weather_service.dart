import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/weather.dart';

/// 天气数据获取异常（带用户可读信息）。
class WeatherException implements Exception {
  WeatherException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Open-Meteo 天气服务：免费、无需 API Key、全球覆盖。
///
/// - 预报：https://api.open-meteo.com/v1/forecast
/// - 空气质量：https://air-quality-api.open-meteo.com/v1/air-quality
class WeatherService {
  WeatherService({http.Client? client, this.timeout = const Duration(seconds: 14)})
      : _client = client ?? http.Client();

  final http.Client _client;
  final Duration timeout;

  static const String _forecastHost = 'api.open-meteo.com';
  static const String _airHost = 'air-quality-api.open-meteo.com';

  static final String _currentVars = [
    'temperature_2m',
    'relative_humidity_2m',
    'apparent_temperature',
    'is_day',
    'precipitation',
    'rain',
    'showers',
    'snowfall',
    'weather_code',
    'cloud_cover',
    'pressure_msl',
    'wind_speed_10m',
    'wind_direction_10m',
    'wind_gusts_10m',
    'dew_point_2m',
    'visibility',
    'uv_index',
  ].join(',');

  static final String _hourlyVars = [
    'temperature_2m',
    'relative_humidity_2m',
    'dew_point_2m',
    'apparent_temperature',
    'precipitation_probability',
    'precipitation',
    'weather_code',
    'cloud_cover',
    'visibility',
    'wind_speed_10m',
    'wind_direction_10m',
    'uv_index',
    'is_day',
  ].join(',');

  static final String _dailyVars = [
    'weather_code',
    'temperature_2m_max',
    'temperature_2m_min',
    'apparent_temperature_max',
    'apparent_temperature_min',
    'sunrise',
    'sunset',
    'daylight_duration',
    'uv_index_max',
    'precipitation_sum',
    'rain_sum',
    'showers_sum',
    'snowfall_sum',
    'precipitation_hours',
    'precipitation_probability_max',
    'wind_speed_10m_max',
    'wind_gusts_10m_max',
    'wind_direction_10m_dominant',
  ].join(',');

  static final String _airVars = [
    'us_aqi',
    'european_aqi',
    'pm10',
    'pm2_5',
    'carbon_monoxide',
    'nitrogen_dioxide',
    'sulphur_dioxide',
    'ozone',
    'alder_pollen',
    'birch_pollen',
    'grass_pollen',
    'mugwort_pollen',
    'ragweed_pollen',
  ].join(',');

  Uri forecastUri(double latitude, double longitude) => Uri.https(_forecastHost, '/v1/forecast', {
        'latitude': latitude.toStringAsFixed(4),
        'longitude': longitude.toStringAsFixed(4),
        'current': _currentVars,
        'hourly': _hourlyVars,
        'minutely_15': 'precipitation,precipitation_probability',
        'daily': _dailyVars,
        'timezone': 'auto',
        'forecast_days': '7',
      });

  Uri airUri(double latitude, double longitude) => Uri.https(_airHost, '/v1/air-quality', {
        'latitude': latitude.toStringAsFixed(4),
        'longitude': longitude.toStringAsFixed(4),
        'current': _airVars,
        'timezone': 'auto',
      });

  /// 同时获取预报与空气质量；空气质量失败不影响主预报。
  Future<WeatherData> fetchWeather(double latitude, double longitude) async {
    final results = await Future.wait([
      _getJson(forecastUri(latitude, longitude)),
      _getJson(airUri(latitude, longitude)).catchError((_) => <String, dynamic>{}),
    ]);
    final forecast = results[0];
    final airJson = results[1];
    if (forecast.containsKey('error')) {
      throw WeatherException('天气服务返回错误：${forecast['reason'] ?? '未知原因'}');
    }
    if (!forecast.containsKey('current') || !forecast.containsKey('hourly') || !forecast.containsKey('daily')) {
      throw WeatherException('天气数据格式异常，请稍后重试');
    }
    final air = _parseAir(airJson);
    return _parseForecast(forecast, air: air);
  }

  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    http.Response res;
    try {
      res = await _client.get(uri, headers: {'Accept': 'application/json'}).timeout(timeout);
    } on TimeoutException {
      throw WeatherException('请求超时，请检查网络后重试');
    } catch (_) {
      throw WeatherException('网络连接失败，请检查网络后重试');
    }
    if (res.statusCode != 200) {
      throw WeatherException('天气服务暂时不可用（${res.statusCode}）');
    }
    try {
      final decoded = jsonDecode(utf8.decode(res.bodyBytes));
      if (decoded is Map<String, dynamic>) return decoded;
      throw const FormatException('not a map');
    } catch (_) {
      throw WeatherException('天气数据解析失败');
    }
  }

  AirQuality? _parseAir(Map<String, dynamic> json) {
    final current = json['current'];
    if (current is! Map<String, dynamic>) return null;
    double? d(String k) => (current[k] as num?)?.toDouble();
    final air = AirQuality(
      usAqi: d('us_aqi'),
      europeanAqi: d('european_aqi'),
      pm10: d('pm10'),
      pm25: d('pm2_5'),
      co: d('carbon_monoxide'),
      no2: d('nitrogen_dioxide'),
      so2: d('sulphur_dioxide'),
      o3: d('ozone'),
      pollen: {
        'alder': d('alder_pollen'),
        'birch': d('birch_pollen'),
        'grass': d('grass_pollen'),
        'mugwort': d('mugwort_pollen'),
        'ragweed': d('ragweed_pollen'),
      },
    );
    return air.isEmpty ? null : air;
  }

  WeatherData _parseForecast(Map<String, dynamic> json, {AirQuality? air}) {
    final utcOffset = (json['utc_offset_seconds'] as num?)?.toInt() ?? 0;

    // 先取逐小时数据，作为当前时刻若干参数的兜底来源。
    final hourlyJson = json['hourly'] as Map<String, dynamic>? ?? const {};
    final hourlyTimes = _times(hourlyJson['time']);
    final hourly = <HourlyPoint>[];
    for (var i = 0; i < hourlyTimes.length; i++) {
      hourly.add(HourlyPoint(
        time: hourlyTimes[i],
        temp: _d(hourlyJson['temperature_2m'], i),
        apparentTemp: _d(hourlyJson['apparent_temperature'], i),
        humidity: _d(hourlyJson['relative_humidity_2m'], i),
        dewPoint: _d(hourlyJson['dew_point_2m'], i),
        precipProb: _d(hourlyJson['precipitation_probability'], i),
        precip: _d(hourlyJson['precipitation'], i),
        weatherCode: _i(hourlyJson['weather_code'], i) ?? 0,
        cloudCover: _d(hourlyJson['cloud_cover'], i),
        visibility: _d(hourlyJson['visibility'], i),
        windSpeed: _d(hourlyJson['wind_speed_10m'], i),
        windDir: _d(hourlyJson['wind_direction_10m'], i),
        uvIndex: _d(hourlyJson['uv_index'], i),
        isDay: _b(hourlyJson['is_day'], i) ?? true,
      ));
    }

    final curJson = json['current'] as Map<String, dynamic>? ?? const {};
    final curTime = DateTime.tryParse(curJson['time']?.toString() ?? '') ?? DateTime.now();
    // 找到与当前时刻最接近的逐小时点，用于补齐缺失字段。
    HourlyPoint? nearest;
    for (final h in hourly) {
      if (!h.time.isAfter(curTime)) {
        nearest = h;
      } else {
        break;
      }
    }
    nearest ??= hourly.isEmpty ? null : hourly.first;

    final current = CurrentWeather(
      time: curTime,
      temp: _toDouble(curJson['temperature_2m']) ?? nearest?.temp ?? 0,
      apparentTemp: _toDouble(curJson['apparent_temperature']) ?? nearest?.apparentTemp ?? 0,
      humidity: _toDouble(curJson['relative_humidity_2m']) ?? nearest?.humidity ?? 0,
      weatherCode: _toInt(curJson['weather_code']) ?? nearest?.weatherCode ?? 0,
      isDay: (_toInt(curJson['is_day']) ?? 1) == 1,
      precip: _toDouble(curJson['precipitation']),
      cloudCover: _toDouble(curJson['cloud_cover']) ?? nearest?.cloudCover,
      pressure: _toDouble(curJson['pressure_msl']),
      windSpeed: _toDouble(curJson['wind_speed_10m']) ?? nearest?.windSpeed,
      windDir: _toDouble(curJson['wind_direction_10m']) ?? nearest?.windDir,
      windGusts: _toDouble(curJson['wind_gusts_10m']),
      dewPoint: _toDouble(curJson['dew_point_2m']) ?? nearest?.dewPoint,
      uvIndex: _toDouble(curJson['uv_index']) ?? nearest?.uvIndex,
      visibility: _toDouble(curJson['visibility']) ?? nearest?.visibility,
    );

    // 逐日
    final dailyJson = json['daily'] as Map<String, dynamic>? ?? const {};
    final dailyTimes = _times(dailyJson['time']);
    final daily = <DailyPoint>[];
    for (var i = 0; i < dailyTimes.length; i++) {
      daily.add(DailyPoint(
        date: dailyTimes[i],
        weatherCode: _i(dailyJson['weather_code'], i) ?? 0,
        tempMax: _d(dailyJson['temperature_2m_max'], i),
        tempMin: _d(dailyJson['temperature_2m_min'], i),
        apparentMax: _d(dailyJson['apparent_temperature_max'], i),
        apparentMin: _d(dailyJson['apparent_temperature_min'], i),
        sunrise: _dateTimeAt(dailyJson['sunrise'], i),
        sunset: _dateTimeAt(dailyJson['sunset'], i),
        daylightSeconds: _d(dailyJson['daylight_duration'], i),
        uvMax: _d(dailyJson['uv_index_max'], i),
        precipSum: _d(dailyJson['precipitation_sum'], i),
        rainSum: _d(dailyJson['rain_sum'], i),
        snowfallSum: _d(dailyJson['snowfall_sum'], i),
        precipHours: _d(dailyJson['precipitation_hours'], i),
        precipProbMax: _d(dailyJson['precipitation_probability_max'], i),
        windMax: _d(dailyJson['wind_speed_10m_max'], i),
        gustMax: _d(dailyJson['wind_gusts_10m_max'], i),
        windDirDominant: _d(dailyJson['wind_direction_10m_dominant'], i),
      ));
    }

    // 15 分钟降水
    final minJson = json['minutely_15'] as Map<String, dynamic>? ?? const {};
    final minTimes = _times(minJson['time']);
    final minutely = <MinutelyPoint>[];
    for (var i = 0; i < minTimes.length; i++) {
      final p = _d(minJson['precipitation'], i);
      if (p != null) minutely.add(MinutelyPoint(time: minTimes[i], precip: p));
    }

    return WeatherData(
      fetchedAt: DateTime.now(),
      timezone: json['timezone']?.toString() ?? 'auto',
      utcOffsetSeconds: utcOffset,
      current: current,
      hourly: hourly,
      daily: daily,
      minutely: minutely,
      air: air,
    );
  }

  static List<DateTime> _times(dynamic raw) {
    if (raw is! List) return const [];
    return raw.map((e) => DateTime.tryParse(e.toString())).whereType<DateTime>().toList();
  }

  static double? _toDouble(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v');
  static int? _toInt(dynamic v) => v is num ? v.round() : int.tryParse('$v');

  static double? _d(dynamic list, int i) {
    if (list is! List || i >= list.length) return null;
    return _toDouble(list[i]);
  }

  static int? _i(dynamic list, int i) {
    if (list is! List || i >= list.length) return null;
    return _toInt(list[i]);
  }

  static bool? _b(dynamic list, int i) {
    if (list is! List || i >= list.length) return null;
    final v = list[i];
    if (v is num) return v == 1;
    if (v is bool) return v;
    return null;
  }

  static DateTime? _dateTimeAt(dynamic list, int i) {
    if (list is! List || i >= list.length || list[i] == null) return null;
    return DateTime.tryParse(list[i].toString());
  }
}