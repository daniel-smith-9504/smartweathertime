import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:timezone/timezone.dart' as tz;

import '../core/breezy_levels.dart';
import '../models/data_sources.dart';
import '../models/weather.dart';

/// 天气数据获取异常（带用户可读信息）。
class WeatherException implements Exception {
  WeatherException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// 多数据源天气服务：全部免费、无需用户自行申请 API Key。
///
/// - Open-Meteo（默认）：api.open-meteo.com + air-quality-api.open-meteo.com
/// - 中国天气：实现参考 Breezy Weather 的 China 数据源（小米天气接口 weatherapi.market.xiaomi.com）：
///   location/city/geo 解析 weathercn 城市代码 → weather/all（实况、逐小时、15 天预报、AQI、日出日落）
///   + weather/xm/forecast/minutely（未来 2 小时分钟级降水）。
///
/// 通过 [api] 在运行时切换数据源；返回统一的 [WeatherData] 模型。
class WeatherService {
  WeatherService({
    http.Client? client,
    this.timeout = const Duration(seconds: 14),
    this.api = WeatherApi.openMeteo,
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final Duration timeout;

  /// 当前使用的天气接口；由 AppState 根据用户设置写入。
  WeatherApi api;

  /// 请求头里的可识别 User-Agent。
  static const String userAgent = 'SmartWeatherTime/1.6 (https://github.com/daniel-smith-9504/smartweathertime)';

  static const String _forecastHost = 'api.open-meteo.com';
  static const String _airHost = 'air-quality-api.open-meteo.com';

  /// 拉取天气。`timezone` 为城市的 IANA 时区 ID；
  /// `cityName` / `isCurrentLocation` 供中国天气在经纬度查不到城市代码时兜底搜索，以及区分定位 / 收藏城市。
  Future<WeatherData> fetchWeather(
    double latitude,
    double longitude, {
    String? timezone,
    String? cityName,
    String? admin1,
    bool isCurrentLocation = false,
  }) async {
    switch (api) {
      case WeatherApi.openMeteo:
        return _fetchOpenMeteo(latitude, longitude);
      case WeatherApi.china:
        return _fetchChina(latitude, longitude, timezone, cityName, isCurrentLocation);
    }
  }

  // ===========================================================================
  // Open-Meteo
  // ===========================================================================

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
    'wind_gusts_10m',
    'uv_index',
    'pressure_msl',
    'rain',
    'showers',
    'snowfall',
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
    'sunshine_duration',
    'uv_index_max',
    'relative_humidity_2m_mean',
    'relative_humidity_2m_max',
    'relative_humidity_2m_min',
    'dew_point_2m_mean',
    'dew_point_2m_max',
    'dew_point_2m_min',
    'pressure_msl_mean',
    'pressure_msl_max',
    'pressure_msl_min',
    'cloud_cover_mean',
    'cloud_cover_max',
    'cloud_cover_min',
    'visibility_mean',
    'visibility_max',
    'visibility_min',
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
    'olive_pollen',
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
        'forecast_days': '16',
      });

  Uri airUri(double latitude, double longitude) => Uri.https(_airHost, '/v1/air-quality', {
        'latitude': latitude.toStringAsFixed(4),
        'longitude': longitude.toStringAsFixed(4),
        'current': _airVars,
        'hourly': _airVars,
        'timezone': 'auto',
        'forecast_days': '7',
        'past_days': '1',
      });

  /// 同时获取预报与空气质量；空气质量失败不影响主预报。
  Future<WeatherData> _fetchOpenMeteo(double latitude, double longitude) async {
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
    return _parseForecast(forecast, air: air.current, airHourly: air.hourly);
  }

  Future<String> _getText(Uri uri, {Map<String, String>? headers}) async {
    http.Response res;
    try {
      res = await _client.get(uri, headers: headers).timeout(timeout);
    } on TimeoutException {
      throw WeatherException('请求超时，请检查网络后重试');
    } catch (_) {
      throw WeatherException('网络连接失败，请检查网络后重试');
    }
    if (res.statusCode == 429) {
      throw WeatherException('请求过于频繁（429），请稍后再试或切换其他数据源');
    }
    if (res.statusCode != 200) {
      throw WeatherException('天气服务暂时不可用（${res.statusCode}）');
    }
    return utf8.decode(res.bodyBytes, allowMalformed: true);
  }

  Future<Map<String, dynamic>> _getJson(Uri uri, {Map<String, String>? headers}) async {
    final body = await _getText(uri, headers: {'Accept': 'application/json', ...?headers});
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) return decoded;
      throw const FormatException('not a map');
    } catch (_) {
      throw WeatherException('天气数据解析失败');
    }
  }

  ({AirQuality? current, List<AirHourlyPoint> hourly}) _parseAir(Map<String, dynamic> json) {
    const pollenKeys = ['alder', 'birch', 'grass', 'mugwort', 'olive', 'ragweed'];

    AirQuality parseAirMap(Map<String, dynamic> m) {
      double? d(String k) => (m[k] as num?)?.toDouble();
      final pollen = <String, double?>{for (final k in pollenKeys) k: d('${k}_pollen')};
      return AirQuality(
        usAqi: d('us_aqi'),
        europeanAqi: d('european_aqi'),
        pm10: d('pm10'),
        pm25: d('pm2_5'),
        co: d('carbon_monoxide'),
        no2: d('nitrogen_dioxide'),
        so2: d('sulphur_dioxide'),
        o3: d('ozone'),
        pollen: pollen,
      );
    }

    final hourlyJson = json['hourly'];
    final hourly = <AirHourlyPoint>[];
    if (hourlyJson is Map<String, dynamic>) {
      final times = _times(hourlyJson['time']);
      final cols = <String, dynamic>{for (final e in hourlyJson.entries) e.key: e.value};
      for (var i = 0; i < times.length; i++) {
        final m = <String, dynamic>{};
        for (final e in cols.entries) {
          final v = e.value;
          if (v is List && i < v.length) m[e.key] = v[i];
        }
        final point = parseAirMap(m);
        if (!point.isEmpty || point.hasPollen) {
          hourly.add(AirHourlyPoint(time: times[i], air: point));
        }
      }
    }

    AirQuality? current;
    final curJson = json['current'];
    if (curJson is Map<String, dynamic>) {
      final point = parseAirMap(curJson);
      if (!point.isEmpty || point.hasPollen) current = point;
    }
    // 当前实况缺失或缺少花粉时，用最近的逐小时点补齐（Breezy 同样以逐小时空气质量为主）。
    if (hourly.isNotEmpty && (current == null || !current.hasPollen)) {
      final offset = _toInt(json['utc_offset_seconds']) ?? 0;
      final now = DateTime.now().toUtc().add(Duration(seconds: offset));
      AirHourlyPoint? nearest;
      for (final p in hourly) {
        if (!p.time.isAfter(now)) nearest = p;
      }
      nearest ??= hourly.first;
      if (current == null) {
        current = nearest.air;
      } else if (!current.hasPollen && nearest.air.hasPollen) {
        current = AirQuality(
          usAqi: current.usAqi,
          cnAqi: current.cnAqi,
          europeanAqi: current.europeanAqi,
          pm10: current.pm10,
          pm25: current.pm25,
          co: current.co,
          no2: current.no2,
          so2: current.so2,
          o3: current.o3,
          pollen: nearest.air.pollen,
        );
      }
    }
    return (current: current, hourly: hourly);
  }

  WeatherData _parseForecast(Map<String, dynamic> json, {AirQuality? air, List<AirHourlyPoint> airHourly = const []}) {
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
        windGusts: _d(hourlyJson['wind_gusts_10m'], i),
        uvIndex: _d(hourlyJson['uv_index'], i),
        pressure: _d(hourlyJson['pressure_msl'], i),
        rain: _d(hourlyJson['rain'], i),
        showers: _d(hourlyJson['showers'], i),
        snowfall: _d(hourlyJson['snowfall'], i),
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
        sunshineSeconds: _d(dailyJson['sunshine_duration'], i),
        humidityAvg: _d(dailyJson['relative_humidity_2m_mean'], i),
        humidityMax: _d(dailyJson['relative_humidity_2m_max'], i),
        humidityMin: _d(dailyJson['relative_humidity_2m_min'], i),
        dewPointAvg: _d(dailyJson['dew_point_2m_mean'], i),
        dewPointMax: _d(dailyJson['dew_point_2m_max'], i),
        dewPointMin: _d(dailyJson['dew_point_2m_min'], i),
        pressureAvg: _d(dailyJson['pressure_msl_mean'], i),
        pressureMax: _d(dailyJson['pressure_msl_max'], i),
        pressureMin: _d(dailyJson['pressure_msl_min'], i),
        cloudCoverAvg: _d(dailyJson['cloud_cover_mean'], i),
        cloudCoverMax: _d(dailyJson['cloud_cover_max'], i),
        cloudCoverMin: _d(dailyJson['cloud_cover_min'], i),
        visibilityAvg: _d(dailyJson['visibility_mean'], i),
        visibilityMax: _d(dailyJson['visibility_max'], i),
        visibilityMin: _d(dailyJson['visibility_min'], i),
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
      airHourly: airHourly,
    );
  }

// ===========================================================================
  // 中国天气（实现参考 Breezy Weather 的 China 数据源 / 小米天气接口）
  //
  // 流程与 Breezy ChinaService 一致：
  //   1) location/city/geo（或 location/city/search）解析 weathercn:xxxx 城市代码；
  //   2) weather/all 拉取实况、逐小时、15 天预报、AQI、日出日落（days=15）；
  //   3) weather/xm/forecast/minutely 拉取未来 2 小时逐分钟降水（失败不影响主预报）。
  // 数据来源：北京天气、彩云天气、中国环境监测总站（经小米天气接口）。
  // ===========================================================================
  static const String _chinaHost = 'weatherapi.market.xiaomi.com';
  static const String _chinaAppKey = 'weather20151024';
  static const String _chinaSign = 'zUFJoAR2ZVrDy1vF3D07';
  static const String _chinaPrefix = 'weathercn:';

  /// 坐标 → weathercn 城市代码缓存（与 Breezy 的 locationKey 参数等价）。
  final Map<String, String> _chinaLocationCache = {};

  Uri chinaGeoUri(double latitude, double longitude) => Uri.https(_chinaHost, '/wtr-v3/location/city/geo', {
        'latitude': latitude.toString(),
        'longitude': longitude.toString(),
        'locale': 'zh_CN',
      });

  Uri chinaSearchUri(String name) => Uri.https(_chinaHost, '/wtr-v3/location/city/search', {
        'name': name,
        'locale': 'zh_CN',
      });

  Uri chinaWeatherUri(double latitude, double longitude, String code, {bool isLocated = false}) =>
      Uri.https(_chinaHost, '/wtr-v3/weather/all', {
        'latitude': latitude.toString(),
        'longitude': longitude.toString(),
        'isLocated': isLocated.toString(),
        'locationKey': '$_chinaPrefix$code',
        'days': '15',
        'appKey': _chinaAppKey,
        'sign': _chinaSign,
        'isGlobal': 'false',
        'locale': 'zh_cn',
      });

  Uri chinaMinutelyUri(double latitude, double longitude, String code) =>
      Uri.https(_chinaHost, '/wtr-v3/weather/xm/forecast/minutely', {
        'latitude': latitude.toString(),
        'longitude': longitude.toString(),
        'locale': 'zh_cn',
        'isGlobal': 'false',
        'appKey': _chinaAppKey,
        'locationKey': '$_chinaPrefix$code',
        'sign': _chinaSign,
      });

  Future<WeatherData> _fetchChina(
    double latitude,
    double longitude,
    String? timezone,
    String? cityName,
    bool isCurrentLocation,
  ) async {
    final headers = {'User-Agent': userAgent};
    final code = await _resolveChinaLocation(latitude, longitude, cityName);
    final main = await _getJson(
      chinaWeatherUri(latitude, longitude, code, isLocated: isCurrentLocation),
      headers: headers,
    );
    if (main['current'] is! Map) {
      throw WeatherException('中国天气返回的数据格式异常，请稍后重试');
    }
    // 分钟级降水与主预报分开请求（与 Breezy 一致）：失败时只隐藏分钟级卡片，不影响其余数据。
    var minutely = const <MinutelyPoint>[];
    try {
      final minJson = await _getJson(chinaMinutelyUri(latitude, longitude, code), headers: headers);
      minutely = _parseChinaMinutely(minJson, timezone: timezone);
    } catch (_) {
      minutely = const <MinutelyPoint>[];
    }
    try {
      return _parseChinaWeather(main, timezone: timezone, minutely: minutely);
    } on WeatherException {
      rethrow;
    } catch (_) {
      throw WeatherException('中国天气返回的数据格式异常，请稍后重试');
    }
  }

  /// 解析 `weathercn:101100711` 形式的 locationKey；优先用经纬度（Breezy 的 requestLocationParameters 做法），
  /// 找不到时再用城市名搜索兜底。
  Future<String> _resolveChinaLocation(double latitude, double longitude, String? cityName) async {
    final cacheKey = '${latitude.toStringAsFixed(3)},${longitude.toStringAsFixed(3)}';
    final cached = _chinaLocationCache[cacheKey];
    if (cached != null) return cached;
    final headers = {'User-Agent': userAgent};

    String? code;
    WeatherException? lastError;
    try {
      final geo = await _getJsonList(chinaGeoUri(latitude, longitude), headers: headers);
      code = _pickChinaLocationCode(geo, latitude, longitude);
    } on WeatherException catch (e) {
      lastError = e;
      code = null;
    } catch (_) {
      code = null;
    }
    final name = (cityName ?? '').trim();
    if (code == null && name.isNotEmpty) {
      for (final q in <String>[name, _stripCnAdmin(name)]) {
        if (q.isEmpty) continue;
        try {
          final found = await _getJsonList(chinaSearchUri(q), headers: headers);
          code = _pickChinaLocationCode(found, latitude, longitude);
          if (code != null) break;
        } on WeatherException catch (e) {
          lastError = e;
        } catch (_) {
          // 继续尝试下一个候选名。
        }
      }
    }
    if (code == null) {
      if (lastError != null) throw lastError;
      throw WeatherException('中国天气暂不支持该地区（仅覆盖中国大陆城市），请切换 Open-Meteo 数据源');
    }
    _chinaLocationCache[cacheKey] = code;
    return code;
  }

  static String? _pickChinaLocationCode(List<Map<String, dynamic>> list, double latitude, double longitude) {
    Map<String, dynamic>? best;
    var bestDist = double.infinity;
    for (final item in list) {
      final key = item['locationKey']?.toString() ?? '';
      if (_toInt(item['status']) != 0 || !key.startsWith(_chinaPrefix)) continue;
      final lat = _toDouble(item['latitude']);
      final lon = _toDouble(item['longitude']);
      final d = (lat == null || lon == null) ? 0.0 : (lat - latitude).abs() + (lon - longitude).abs();
      if (best == null || d < bestDist) {
        best = item;
        bestDist = d;
      }
    }
    if (best == null) return null;
    return best['locationKey']!.toString().substring(_chinaPrefix.length);
  }

  Future<List<Map<String, dynamic>>> _getJsonList(Uri uri, {Map<String, String>? headers}) async {
    final body = await _getText(uri, headers: {'Accept': 'application/json', ...?headers});
    try {
      final decoded = jsonDecode(body);
      if (decoded is List) return decoded.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      throw const FormatException('not a list');
    } catch (_) {
      throw WeatherException('天气数据解析失败');
    }
  }

  static String _stripCnAdmin(String s) {
    var t = s.trim();
    for (final suffix in const ['特别行政区', '维吾尔自治区', '壮族自治区', '回族自治区', '自治区', '省', '市']) {
      if (t.length > suffix.length && t.endsWith(suffix)) {
        t = t.substring(0, t.length - suffix.length);
        break;
      }
    }
    return t;
  }

  static double? _chinaUnitValue(dynamic obj) {
    if (obj is Map) return _toDouble(obj['value']);
    return _toDouble(obj);
  }

  /// 把带时区偏移的 ISO 时间字符串转为城市“墙上时间”（与 Open-Meteo timezone=auto 的模型一致）。
  static String _chinaAlertSeverity(String level) {
    if (level.contains('红')) return 'extreme';
    if (level.contains('橙') || level.contains('橘')) return 'severe';
    if (level.contains('黄')) return 'moderate';
    if (level.contains('蓝')) return 'minor';
    return 'unknown';
  }

  static int _chinaAlertColor(String level) {
    switch (_chinaAlertSeverity(level)) {
      case 'extreme':
        return 0xFFD42D41;
      case 'severe':
        return 0xFFF08C11;
      case 'moderate':
        return 0xFFF4CF00;
      case 'minor':
        return 0xFF399CC7;
      default:
        return 0xFF82A8DF;
    }
  }

  static DateTime _chinaWallFromIso(String? iso, int offsetSeconds) {
    final dt = DateTime.tryParse(iso ?? '');
    if (dt == null) {
      final n = DateTime.now().toUtc().add(Duration(seconds: offsetSeconds));
      return DateTime(n.year, n.month, n.day, n.hour, n.minute);
    }
    final wall = dt.toUtc().add(Duration(seconds: offsetSeconds));
    return DateTime(wall.year, wall.month, wall.day, wall.hour, wall.minute);
  }

  WeatherData _parseChinaWeather(
    Map<String, dynamic> json, {
    String? timezone,
    List<MinutelyPoint> minutely = const [],
  }) {
    List<dynamic> listOf(dynamic v) => v is List ? v : const [];
    Map<String, dynamic> mapOf(dynamic v) => v is Map ? Map<String, dynamic>.from(v) : const <String, dynamic>{};

    final cur = mapOf(json['current']);
    final offset = _offsetForTimezone(timezone) ?? 8 * 3600;
    final pubWall = _chinaWallFromIso(cur['pubTime']?.toString(), offset);
    final today = DateTime(pubWall.year, pubWall.month, pubWall.day);
    final curHumidity = _chinaUnitValue(cur['humidity']);
    final curWindRaw = mapOf(cur['wind']);
    final curWindKmh = curWindRaw.isEmpty ? null : _chinaUnitValue(curWindRaw['speed']);

    // ---- 15 天预报（每日含白天 from / 夜间 to 两组数据） ----
    final dailyRaw = mapOf(json['forecastDaily']);
    final dailyWeather = listOf(mapOf(dailyRaw['weather'])['value']);
    final dailyTemp = listOf(mapOf(dailyRaw['temperature'])['value']);
    final dailyPop = listOf(mapOf(dailyRaw['precipitationProbability'])['value']);
    final dailyWind = mapOf(dailyRaw['wind']);
    final dailyWindSpeed = listOf(mapOf(dailyWind['speed'])['value']);
    final dailyWindDir = listOf(mapOf(dailyWind['direction'])['value']);
    final dailySun = listOf(mapOf(dailyRaw['sunRiseSet'])['value']);

    final daily = <DailyPoint>[];
    for (var i = 0; i < dailyWeather.length; i++) {
      final w = mapOf(dailyWeather[i]);
      final t = mapOf(i < dailyTemp.length ? dailyTemp[i] : null);
      final sr = mapOf(i < dailySun.length ? dailySun[i] : null);
      final ws = mapOf(i < dailyWindSpeed.length ? dailyWindSpeed[i] : null);
      final wd = mapOf(i < dailyWindDir.length ? dailyWindDir[i] : null);
      final sunrise = sr['from'] == null ? null : _chinaWallFromIso(sr['from'].toString(), offset);
      final sunset = sr['to'] == null ? null : _chinaWallFromIso(sr['to'].toString(), offset);
      // 与 Breezy 一致：以当前实况的发布日期为第 0 天，逐日顺延。
      final date = today.add(Duration(days: i));
      final dWind = _toDouble(ws['from']);
      final dHigh = _toDouble(t['from']);
      final dLow = _toDouble(t['to']);
      daily.add(DailyPoint(
        date: date,
        weatherCode: chinaWeatherIconToWmo(w['from']?.toString()),
        nightWeatherCode: w['to'] == null ? null : chinaWeatherIconToWmo(w['to'].toString()),
        tempMax: dHigh,
        tempMin: dLow,
        // 中国天气逐日预报不含体感温度：按气温 + 当前湿度 + 当日风速估算，
        // 让「天气情况 / 体感温度」切换能真实体现体感差异（并在详情页注明为估算）。
        apparentMax: dHigh == null ? null : apparentTemperature(tempC: dHigh, humidity: curHumidity, windKmh: dWind ?? curWindKmh),
        apparentMin: dLow == null ? null : apparentTemperature(tempC: dLow, humidity: curHumidity, windKmh: dWind ?? curWindKmh),
        sunrise: sunrise,
        sunset: sunset,
        daylightSeconds: (sunrise != null && sunset != null && sunset.isAfter(sunrise))
            ? sunset.difference(sunrise).inSeconds.toDouble()
            : null,
        precipProbMax: i < dailyPop.length ? _toDouble(dailyPop[i]) : null,
        windMax: _toDouble(ws['from']),
        windDirDominant: _toDouble(wd['from']),
      ));
    }

    // 当天日出日落，用于判断实况与逐小时是否白天。
    DailyPoint? todayDaily;
    for (final d in daily) {
      if (d.date == today) {
        todayDaily = d;
        break;
      }
    }
    final todaySunrise = todayDaily?.sunrise;
    final todaySunset = todayDaily?.sunset;
    bool dayAt(DateTime t) {
      if (todaySunrise != null && todaySunset != null && todaySunset.isAfter(todaySunrise)) {
        return !t.isBefore(todaySunrise) && t.isBefore(todaySunset);
      }
      return t.hour >= 6 && t.hour < 18;
    }

    // ---- 逐小时预报（约 24 小时，含温度、天气现象、风向风速） ----
    final hourlyRaw = mapOf(json['forecastHourly']);
    final hTempWrap = mapOf(hourlyRaw['temperature']);
    final hWeatherWrap = mapOf(hourlyRaw['weather']);
    final hWindWrap = mapOf(hourlyRaw['wind']);
    final hTemps = listOf(hTempWrap['value']);
    final hWeather = listOf(hWeatherWrap['value']);
    final hWind = listOf(hWindWrap['value']);
    final hPubIso = (hTempWrap['pubTime'] ?? hWeatherWrap['pubTime'] ?? cur['pubTime'])?.toString();
    final hBase = _chinaWallFromIso(hPubIso, offset);
    final hBaseHour = DateTime(hBase.year, hBase.month, hBase.day, hBase.hour);
    final hourly = <HourlyPoint>[];
    var hCount = hTemps.length;
    if (hWeather.length > hCount) hCount = hWeather.length;
    if (hWind.length > hCount) hCount = hWind.length;
    for (var i = 0; i < hCount; i++) {
      final time = hBaseHour.add(Duration(hours: i));
      final windItem = mapOf(i < hWind.length ? hWind[i] : null);
      final hTemp = i < hTemps.length ? _toDouble(hTemps[i]) : null;
      final hWindSpeed = _toDouble(windItem['speed']);
      hourly.add(HourlyPoint(
        time: time,
        temp: hTemp,
        // 中国天气逐小时不含体感温度：按逐小时气温、风速 + 当前湿度估算。
        apparentTemp: hTemp == null ? null : apparentTemperature(tempC: hTemp, humidity: curHumidity, windKmh: hWindSpeed ?? curWindKmh),
        weatherCode: chinaWeatherIconToWmo(i < hWeather.length ? hWeather[i]?.toString() : null),
        windSpeed: hWindSpeed,
        windDir: _toDouble(windItem['direction']),
        isDay: dayAt(time),
      ));
    }

    // ---- 实况 ----
    final temp = _chinaUnitValue(cur['temperature']);
    if (temp == null) {
      throw WeatherException('中国天气返回的数据格式异常，请稍后重试');
    }
    final windRaw = curWindRaw;
    final visKm = _chinaUnitValue(cur['visibility']);

    final providerFeels = _chinaUnitValue(cur['feelsLike']);
    final derivedFeels = apparentTemperature(tempC: temp, humidity: curHumidity, windKmh: curWindKmh);
    final current = CurrentWeather(
      time: pubWall,
      temp: temp,
      // 优先使用数据源给出的实况体感温度；若数据源只是把气温原样重复（或缺失），
      // 则按气温 / 湿度 / 风速估算，确保「体感温度」与实测气温有实际区别。
      apparentTemp: (providerFeels != null && (providerFeels - temp).abs() >= 0.05) ? providerFeels : derivedFeels,
      humidity: curHumidity ?? 0,
      weatherCode: chinaWeatherIconToWmo(cur['weather']?.toString()),
      isDay: dayAt(pubWall),
      pressure: _chinaUnitValue(cur['pressure']),
      windSpeed: windRaw.isEmpty ? null : _chinaUnitValue(windRaw['speed']),
      windDir: windRaw.isEmpty ? null : _chinaUnitValue(windRaw['direction']),
      uvIndex: _toDouble(cur['uvIndex']),
      visibility: visKm == null ? null : visKm * 1000,
    );

    // ---- 空气质量（AQI 为中国标准；CO 由 mg/m³ 换算为 μg/m³ 以与 Open-Meteo 展示单位一致） ----
    AirQuality? air;
    if (json['aqi'] is Map) {
      final a = mapOf(json['aqi']);
      final coMg = _toDouble(a['co']);
      final q = AirQuality(
        cnAqi: _toDouble(a['aqi']),
        pm25: _toDouble(a['pm25']),
        pm10: _toDouble(a['pm10']),
        o3: _toDouble(a['o3']),
        so2: _toDouble(a['so2']),
        no2: _toDouble(a['no2']),
        co: coMg == null ? null : coMg * 1000,
      );
      if (!q.isEmpty) air = q;
    }

    // ---- 天气预警（与 Breezy ChinaService getAlertList 一致） ----
    final alerts = <WeatherAlert>[];
    final alertList = listOf(json['alerts']);
    for (final raw in alertList) {
      final a = mapOf(raw);
      if (a.isEmpty) continue;
      final title = a['title']?.toString();
      final level = a['level']?.toString() ?? '';
      final detail = a['detail']?.toString();
      final pubRaw = a['pubTime']?.toString();
      final pubTime = pubRaw == null ? null : _chinaWallFromIso(pubRaw, offset);
      final id = a['alertId']?.toString() ??
          '${title ?? ''}|$level|${pubTime?.millisecondsSinceEpoch ?? DateTime.now().millisecondsSinceEpoch}';
      alerts.add(WeatherAlert(
        alertId: id,
        headline: (title == null || title.isEmpty) ? '天气预警' : title,
        description: detail,
        startDate: pubTime,
        color: _chinaAlertColor(level),
        severity: _chinaAlertSeverity(level),
      ));
    }

    return WeatherData(
      fetchedAt: DateTime.now(),
      timezone: timezone ?? 'Asia/Shanghai',
      utcOffsetSeconds: offset,
      current: current,
      hourly: hourly,
      daily: daily,
      minutely: minutely,
      air: air,
      alerts: alerts,
    );
  }

  /// 未来 2 小时逐分钟降水（mm/min）→ 聚合为 15 分钟一档的降水量（mm/15 分钟），与 Open-Meteo 的 minutely 口径一致。
  List<MinutelyPoint> _parseChinaMinutely(Map<String, dynamic> json, {String? timezone}) {
    // 与 Breezy 一致：status == -1 表示分钟级降水数据不可用。
    if (_toInt(json['status']) == -1) return const [];
    final p = json['precipitation'];
    if (p is! Map) return const [];
    final values = p['value'];
    if (values is! List || values.isEmpty) return const [];
    final offset = _offsetForTimezone(timezone) ?? 8 * 3600;
    final pubWall = _chinaWallFromIso(p['pubTime']?.toString(), offset);
    final start = DateTime(pubWall.year, pubWall.month, pubWall.day, pubWall.hour, (pubWall.minute ~/ 15) * 15);
    final points = <MinutelyPoint>[];
    for (var b = 0; b * 15 < values.length && b < 8; b++) {
      var sum = 0.0;
      for (var j = b * 15; j < b * 15 + 15 && j < values.length; j++) {
        sum += _toDouble(values[j]) ?? 0;
      }
      points.add(MinutelyPoint(time: start.add(Duration(minutes: b * 15)), precip: sum));
    }
    return points;
  }

  /// 通过 IANA 时区 ID 计算当前 UTC 偏移（秒）；数据库未初始化或时区未知时返回 null。
  static int? _offsetForTimezone(String? tzId) {
    if (tzId == null || tzId.isEmpty || tzId == 'auto') return null;
    try {
      final loc = tz.getLocation(tzId);
      return tz.TZDateTime.now(loc).timeZoneOffset.inSeconds;
    } catch (_) {
      return null;
    }
  }

  // ===========================================================================
  // 通用工具
  // ===========================================================================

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

/// 中国天气（小米天气接口）天气现象图标代码 → WMO 天气码（本应用内部统一使用）。
/// 图标编码与含义对照 Breezy Weather 的 ChinaService：00 晴、01 多云、02 阴、03 阵雨、04 雷阵雨、
/// 05 雷阵雨伴冰雹、06 雨夹雪、07 小雨、08 中雨、09 大雨、10-12 暴雨级别、13 阵雪、14 小雪、
/// 15 中雪、16-17 大雪 / 暴雪、18 雾、19 冻雨、20-31 沙尘类、53-56 霾。
int chinaWeatherIconToWmo(String? iconRaw) {
  final raw = (iconRaw ?? '').trim();
  if (raw.isEmpty) return 2;
  final n = int.tryParse(raw);
  if (n == null) return 2;
  switch (n) {
    case 0:
      return 0; // 晴
    case 1:
      return 2; // 多云
    case 2:
      return 3; // 阴
    case 3:
      return 80; // 阵雨
    case 4:
      return 95; // 雷阵雨
    case 5:
      return 96; // 雷阵雨伴有冰雹
    case 6:
      return 66; // 雨夹雪
    case 7:
      return 61; // 小雨
    case 8:
      return 63; // 中雨
    case 9:
    case 10:
    case 11:
    case 12:
      return 65; // 大雨 / 暴雨 / 大暴雨 / 特大暴雨
    case 13:
      return 85; // 阵雪
    case 14:
      return 71; // 小雪
    case 15:
      return 73; // 中雪
    case 16:
    case 17:
      return 75; // 大雪 / 暴雪
    case 18:
    case 32:
    case 49:
    case 57:
      return 45; // 雾 / 浓雾
    case 19:
      return 67; // 冻雨
    case 20:
    case 29:
    case 30:
    case 31:
      return 45; // 沙尘暴 / 浮尘 / 扬沙 / 强沙尘暴
    case 21:
    case 22:
      return 63; // 小到中雨 / 中到大雨
    case 23:
    case 24:
    case 25:
      return 65; // 大到暴雨 / 暴雨到大暴雨 / 大暴雨到特大暴雨
    case 26:
      return 73; // 小到中雪
    case 27:
    case 28:
      return 75; // 中到大雪 / 大到暴雪
    case 53:
    case 54:
    case 55:
    case 56:
      return 45; // 霾
    default:
      return 2;
  }
}
