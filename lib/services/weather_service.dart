import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;
import 'package:timezone/timezone.dart' as tz;

import '../models/data_sources.dart';
import '../models/weather.dart';

/// 天气数据获取异常（带用户可读信息）。
class WeatherException implements Exception {
  WeatherException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// 多数据源天气服务：全部为免费、无需 API Key 的公开接口。
///
/// - Open-Meteo（默认）：api.open-meteo.com + air-quality-api.open-meteo.com
/// - wttr.in：wttr.in/{lat},{lon}?format=j1（3 天，每 3 小时）
/// - MET Norway：api.met.no/weatherapi/locationforecast/2.0/compact（逐小时约 65 小时，延伸至 10 天）
/// - 中国天气网：toy1.weather.com.cn 城市代码搜索 + d1.weather.com.cn/weather_index（实况、5 天预报、AQI）
///
/// 通过 [api] 在运行时切换数据源；返回统一的 [WeatherData] 模型。
/// wttr.in、MET Norway 与中国天气网不提供全部字段（空气质量、逐小时、分钟级降水、日出日落等），
/// 缺失字段为空，界面会优雅降级。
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

  /// 部分接口（MET Norway、wttr.in）要求带可识别的 User-Agent。
  static const String userAgent = 'SmartWeatherTime/1.5 (https://github.com/daniel-smith-9504/smartweathertime)';

  static const String _forecastHost = 'api.open-meteo.com';
  static const String _airHost = 'air-quality-api.open-meteo.com';

  /// 拉取天气。`timezone` 为城市的 IANA 时区 ID（用于 wttr.in / MET Norway 计算当地偏移）；
  /// `cityName` / `admin1` 为中国天气网按城市名解析官方城市代码时使用（可选）。
  Future<WeatherData> fetchWeather(
    double latitude,
    double longitude, {
    String? timezone,
    String? cityName,
    String? admin1,
  }) async {
    switch (api) {
      case WeatherApi.openMeteo:
        return _fetchOpenMeteo(latitude, longitude);
      case WeatherApi.wttrIn:
        return _fetchWttrIn(latitude, longitude, timezone);
      case WeatherApi.metNorway:
        return _fetchMetNorway(latitude, longitude, timezone);
      case WeatherApi.weatherCn:
        return _fetchWeatherCn(latitude, longitude, timezone, cityName, admin1);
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
    return _parseForecast(forecast, air: air);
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

  // ===========================================================================
  // wttr.in（WorldWeatherOnline 数据）
  // ===========================================================================

  Uri wttrUri(double latitude, double longitude) => Uri.https(
        'wttr.in',
        '/${latitude.toStringAsFixed(4)},${longitude.toStringAsFixed(4)}',
        {'format': 'j1', 'lang': 'zh'},
      );

  Future<WeatherData> _fetchWttrIn(double latitude, double longitude, String? timezone) async {
    final json = await _getJson(wttrUri(latitude, longitude), headers: {'User-Agent': userAgent});
    final ccList = json['current_condition'];
    final daysRaw = json['weather'];
    if (ccList is! List || ccList.isEmpty || ccList.first is! Map) {
      throw WeatherException('wttr.in 返回的数据格式异常，请稍后重试');
    }
    if (daysRaw is! List || daysRaw.isEmpty) {
      throw WeatherException('wttr.in 返回的数据格式异常，请稍后重试');
    }
    final cc = Map<String, dynamic>.from(ccList.first as Map);
    final obsTime = cc['observation_time']?.toString();
    final offset = _offsetForTimezone(timezone) ?? _offsetFromObservation(obsTime) ?? _offsetFromLongitude(longitude);
    final nowRaw = DateTime.now().toUtc().add(Duration(seconds: offset));
    final nowWall = DateTime(nowRaw.year, nowRaw.month, nowRaw.day, nowRaw.hour, nowRaw.minute, nowRaw.second);

    final hourly = <HourlyPoint>[];
    final daily = <DailyPoint>[];
    var todaySunrise = _parse12hTime(daysRaw.first is Map ? daysRaw.first['date']?.toString() : null,
        daysRaw.first is Map ? _firstAstronomy(daysRaw.first, 'sunrise') : null);
    var todaySunset = _parse12hTime(daysRaw.first is Map ? daysRaw.first['date']?.toString() : null,
        daysRaw.first is Map ? _firstAstronomy(daysRaw.first, 'sunset') : null);
    final todayKey = DateTime(nowWall.year, nowWall.month, nowWall.day);

    for (final rawDay in daysRaw) {
      if (rawDay is! Map) continue;
      final day = Map<String, dynamic>.from(rawDay);
      final date = DateTime.tryParse(day['date']?.toString() ?? '');
      if (date == null) continue;
      final dateOnly = DateTime(date.year, date.month, date.day);
      final sunrise = _parse12hTime(day['date']?.toString(), _firstAstronomy(day, 'sunrise'));
      final sunset = _parse12hTime(day['date']?.toString(), _firstAstronomy(day, 'sunset'));
      final hoursRaw = day['hourly'];
      final hours = hoursRaw is List ? hoursRaw.whereType<Map>().toList() : const <Map>[];

      double? tempMax = _toDouble(day['maxtempC']);
      double? tempMin = _toDouble(day['mintempC']);
      double? precipSum;
      var precipHours = 0.0;
      double? precipProbMax;
      double? windMax;
      double? gustMax;
      double? windDirMid;
      int? codeMid;
      int? midMinDiff;

      for (final hRaw in hours) {
        final h = Map<String, dynamic>.from(hRaw);
        // wttr.in 的 hourly.time 是 24 小时制 HHMM（如 "0"、"300"、"1200"），需换算为当天分钟数。
        final hhmm = _toInt(h['time']) ?? 0;
        final clockMinutes = (hhmm ~/ 100) * 60 + (hhmm % 100);
        final t = dateOnly.add(Duration(minutes: clockMinutes));
        final temp = _toDouble(h['tempC']);
        final code = wwoToWmo(_toInt(h['weatherCode']));
        final precip = _toDouble(h['precipMM']);
        final probRain = _toDouble(h['chanceofrain']) ?? 0;
        final probSnow = _toDouble(h['chanceofsnow']) ?? 0;
        final probThunder = _toDouble(h['chanceofthunder']) ?? 0;
        final prob = [probRain, probSnow, probThunder].reduce((a, b) => a > b ? a : b);
        final wind = _toDouble(h['windspeedKmph']);
        final gust = _toDouble(h['WindGustKmph']);
        final dir = _toDouble(h['winddirDegree']);
        final visKm = _toDouble(h['visibility']);
        final isDay = _isDayAt(t, sunrise, sunset);
        hourly.add(HourlyPoint(
          time: t,
          temp: temp,
          apparentTemp: _toDouble(h['FeelsLikeC']),
          humidity: _toDouble(h['humidity']),
          dewPoint: _toDouble(h['DewPointC']),
          precipProb: prob,
          precip: precip,
          weatherCode: code,
          cloudCover: _toDouble(h['cloudcover']),
          visibility: visKm == null ? null : visKm * 1000,
          windSpeed: wind,
          windDir: dir,
          uvIndex: _toDouble(h['uvIndex']),
          isDay: isDay,
        ));

        if (temp != null) {
          tempMax = tempMax == null ? temp : (temp > tempMax ? temp : tempMax);
          tempMin = tempMin == null ? temp : (temp < tempMin ? temp : tempMin);
        }
        if (precip != null) {
          precipSum = (precipSum ?? 0) + precip;
          if (precip > 0) precipHours += 3;
        }
        if (prob > (precipProbMax ?? -1)) precipProbMax = prob;
        if (wind != null && wind > (windMax ?? -1)) windMax = wind;
        if (gust != null && gust > (gustMax ?? -1)) gustMax = gust;

        // 取最接近当地 12:00 的节点作为当天代表天气与风向。
        final diff = (clockMinutes - 720).abs();
        if (midMinDiff == null || diff < midMinDiff) {
          midMinDiff = diff;
          codeMid = code;
          windDirMid = dir;
          if (dateOnly == todayKey) {
            todaySunrise = sunrise;
            todaySunset = sunset;
          }
        }
      }
      if (hours.isEmpty) {
        // 极少数情况没有 hourly：退化为 3 小时后的平均温度。
        tempMax ??= _toDouble(day['avgtempC']);
        tempMin ??= _toDouble(day['avgtempC']);
      }
      daily.add(DailyPoint(
        date: dateOnly,
        weatherCode: codeMid ?? wwoToWmo(_toInt(cc['weatherCode'])),
        tempMax: tempMax,
        tempMin: tempMin,
        sunrise: sunrise,
        sunset: sunset,
        daylightSeconds: (sunrise != null && sunset != null) ? sunset.difference(sunrise).inSeconds.toDouble() : null,
        uvMax: _toDouble(day['uvIndex']),
        precipSum: precipSum,
        precipHours: precipHours > 0 ? precipHours : null,
        precipProbMax: precipProbMax,
        windMax: windMax,
        gustMax: gustMax,
        windDirDominant: windDirMid,
      ));
    }
    if (daily.isEmpty) {
      throw WeatherException('wttr.in 返回的数据格式异常，请稍后重试');
    }

    final temp = _toDouble(cc['temp_C']) ?? daily.first.tempMax ?? 0;
    final humidity = _toDouble(cc['humidity']);
    final visKm = _toDouble(cc['visibility']);
    final curIsDay = _isDayAt(nowWall, todaySunrise, todaySunset);
    final current = CurrentWeather(
      time: nowWall,
      temp: temp,
      apparentTemp: _toDouble(cc['FeelsLikeC']) ?? temp,
      humidity: humidity ?? 0,
      weatherCode: wwoToWmo(_toInt(cc['weatherCode'])),
      isDay: curIsDay,
      precip: _toDouble(cc['precipMM']),
      cloudCover: _toDouble(cc['cloudcover']),
      pressure: _toDouble(cc['pressure']),
      windSpeed: _toDouble(cc['windspeedKmph']),
      windDir: _toDouble(cc['winddirDegree']),
      windGusts: null,
      dewPoint: _dewPoint(temp, humidity),
      uvIndex: _toDouble(cc['uvIndex']),
      visibility: visKm == null ? null : visKm * 1000,
    );

    return WeatherData(
      fetchedAt: DateTime.now(),
      timezone: timezone ?? 'auto',
      utcOffsetSeconds: offset,
      current: current,
      hourly: hourly,
      daily: daily,
      minutely: const [],
      air: null,
    );
  }

  static String? _firstAstronomy(Map day, String key) {
    final astro = day['astronomy'];
    if (astro is List && astro.isNotEmpty && astro.first is Map) {
      return (astro.first as Map)[key]?.toString();
    }
    return null;
  }

  static DateTime? _parse12hTime(String? dateStr, String? timeStr) {
    final date = DateTime.tryParse(dateStr ?? '');
    if (date == null || timeStr == null) return null;
    final m = RegExp(r'(\d{1,2}):(\d{2})\s*(AM|PM)', caseSensitive: false).firstMatch(timeStr);
    if (m == null) return null;
    var h = int.parse(m.group(1)!);
    final mi = int.parse(m.group(2)!);
    final pm = m.group(3)!.toUpperCase() == 'PM';
    if (h == 12) h = 0;
    if (pm) h += 12;
    return DateTime(date.year, date.month, date.day, h, mi);
  }

  static bool _isDayAt(DateTime t, DateTime? sunrise, DateTime? sunset) {
    if (sunrise != null && sunset != null && sunset.isAfter(sunrise)) {
      return !t.isBefore(sunrise) && t.isBefore(sunset);
    }
    return t.hour >= 6 && t.hour < 18;
  }

  /// 用观测时间（当地时间 HH:mm AM/PM）与当前 UTC 时间估算时区偏移，取 15 分钟整数倍。
  static int? _offsetFromObservation(String? obsTime) {
    if (obsTime == null) return null;
    final m = RegExp(r'(\d{1,2}):(\d{2})\s*(AM|PM)', caseSensitive: false).firstMatch(obsTime);
    if (m == null) return null;
    var h = int.parse(m.group(1)!);
    final mi = int.parse(m.group(2)!);
    final pm = m.group(3)!.toUpperCase() == 'PM';
    if (h == 12) h = 0;
    if (pm) h += 12;
    final utc = DateTime.now().toUtc();
    var diff = (h * 60 + mi) - (utc.hour * 60 + utc.minute);
    while (diff > 12 * 60) {
      diff -= 24 * 60;
    }
    while (diff < -12 * 60) {
      diff += 24 * 60;
    }
    final rounded = (diff / 15).round() * 15;
    return rounded * 60;
  }

  static int _offsetFromLongitude(double longitude) => ((longitude / 15).round() * 3600);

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

  /// Magnus 公式估算露点（湿度缺失时返回 null）。
  static double? _dewPoint(double temp, double? humidity) {
    if (humidity == null || humidity <= 0) return null;
    const a = 17.62, b = 243.12;
    final rh = humidity.clamp(1.0, 100.0);
    final gamma = math.log(rh / 100.0) + a * temp / (b + temp);
    return b * gamma / (a - gamma);
  }

  // ===========================================================================
  // MET Norway（Locationforecast 2.0 compact）
  // ===========================================================================

  Uri metNorwayUri(double latitude, double longitude) => Uri.https('api.met.no', '/weatherapi/locationforecast/2.0/compact', {
        'lat': latitude.toStringAsFixed(4),
        'lon': longitude.toStringAsFixed(4),
      });

  Future<WeatherData> _fetchMetNorway(double latitude, double longitude, String? timezone) async {
    final json = await _getJson(metNorwayUri(latitude, longitude), headers: {'User-Agent': userAgent});
    final props = json['properties'];
    final series = props is Map ? props['timeseries'] : null;
    if (series is! List || series.isEmpty) {
      throw WeatherException('MET Norway 返回的数据格式异常，请稍后重试');
    }
    final offset = _offsetForTimezone(timezone) ?? _offsetFromLongitude(longitude);
    final points = <_MetPoint>[];
    for (final raw in series) {
      if (raw is! Map) continue;
      final entry = Map<String, dynamic>.from(raw);
      final utc = DateTime.tryParse(entry['time']?.toString() ?? '')?.toUtc();
      final data = entry['data'];
      if (utc == null || data is! Map) continue;
      final instantRaw = data['instant'];
      final details = instantRaw is Map ? instantRaw['details'] : null;
      if (details is! Map) continue;
      final n1 = data['next_1_hours'];
      final n6 = data['next_6_hours'];
      final n12 = data['next_12_hours'];
      final symbol = _metSymbol(n1) ?? _metSymbol(n6) ?? _metSymbol(n12) ?? '';
      final wallRaw = utc.add(Duration(seconds: offset));
      final wall = DateTime(wallRaw.year, wallRaw.month, wallRaw.day, wallRaw.hour, wallRaw.minute);
      final temp = _toDouble(details['air_temperature']);
      final windMs = _toDouble(details['wind_speed']);
      final p1 = _metDetails(n1);
      final p6 = _metDetails(n6);
      points.add(_MetPoint(
        utc: utc,
        wall: wall,
        temp: temp,
        humidity: _toDouble(details['relative_humidity']),
        dewPoint: _toDouble(details['dew_point_temperature']),
        pressure: _toDouble(details['air_pressure_at_sea_level']),
        cloudCover: _toDouble(details['cloud_area_fraction']),
        windDir: _toDouble(details['wind_from_direction']),
        windSpeed: windMs == null ? null : windMs * 3.6,
        windGusts: (() {
          final g = _toDouble(details['wind_speed_of_gust']);
          return g == null ? null : g * 3.6;
        })(),
        uvIndex: _toDouble(details['ultraviolet_index_clear_sky']),
        weatherCode: metSymbolToWmo(symbol),
        isDay: symbol.endsWith('_day')
            ? true
            : symbol.endsWith('_night')
                ? false
                : (wall.hour >= 6 && wall.hour < 18),
        precip: p1 == null ? null : _toDouble(p1['precipitation_amount']),
        precipProb: _toDouble(p1?['probability_of_precipitation']) ?? _toDouble(p6?['probability_of_precipitation']),
      ));
    }
    if (points.isEmpty) {
      throw WeatherException('MET Norway 返回的数据格式异常，请稍后重试');
    }

    final first = points.first;
    final current = CurrentWeather(
      time: first.wall,
      temp: first.temp ?? 0,
      apparentTemp: first.temp ?? 0,
      humidity: first.humidity ?? 0,
      weatherCode: first.weatherCode,
      isDay: first.isDay,
      precip: first.precip,
      cloudCover: first.cloudCover,
      pressure: first.pressure,
      windSpeed: first.windSpeed,
      windDir: first.windDir,
      windGusts: first.windGusts,
      dewPoint: first.dewPoint,
      uvIndex: first.uvIndex,
    );

    final hourly = points
        .map((p) => HourlyPoint(
              time: p.wall,
              temp: p.temp,
              humidity: p.humidity,
              dewPoint: p.dewPoint,
              precipProb: p.precipProb,
              precip: p.precip,
              weatherCode: p.weatherCode,
              cloudCover: p.cloudCover,
              windSpeed: p.windSpeed,
              windDir: p.windDir,
              uvIndex: p.uvIndex,
              isDay: p.isDay,
            ))
        .toList();

    // 按当地日期聚合出每日预报（MET Norway compact 不直接提供逐日数据）。
    final grouped = <DateTime, List<_MetPoint>>{};
    for (final p in points) {
      final d = DateTime(p.wall.year, p.wall.month, p.wall.day);
      grouped.putIfAbsent(d, () => []).add(p);
    }
    final daily = <DailyPoint>[];
    final keys = grouped.keys.toList()..sort();
    for (final d in keys.take(7)) {
      final list = grouped[d]!;
      double? maxTemp, minTemp, maxWind, maxGust, maxUv, precipSum, maxProb, midDir;
      var midDiff = 1 << 30;
      var midCode = list.first.weatherCode;
      for (final p in list) {
        final t = p.temp;
        if (t != null) {
          maxTemp = maxTemp == null ? t : (t > maxTemp ? t : maxTemp);
          minTemp = minTemp == null ? t : (t < minTemp ? t : minTemp);
        }
        if (p.windSpeed != null && p.windSpeed! > (maxWind ?? -1)) maxWind = p.windSpeed;
        if (p.windGusts != null && p.windGusts! > (maxGust ?? -1)) maxGust = p.windGusts;
        if (p.uvIndex != null && p.uvIndex! > (maxUv ?? -1)) maxUv = p.uvIndex;
        if (p.precip != null) precipSum = (precipSum ?? 0) + p.precip!;
        if (p.precipProb != null && p.precipProb! > (maxProb ?? -1)) maxProb = p.precipProb;
        final diff = (p.wall.hour * 60 + p.wall.minute - 720).abs();
        if (diff < midDiff) {
          midDiff = diff;
          midCode = p.weatherCode;
          midDir = p.windDir;
        }
      }
      daily.add(DailyPoint(
        date: d,
        weatherCode: midCode,
        tempMax: maxTemp,
        tempMin: minTemp,
        uvMax: maxUv,
        precipSum: precipSum,
        precipProbMax: maxProb,
        windMax: maxWind,
        gustMax: maxGust,
        windDirDominant: midDir,
      ));
    }

    return WeatherData(
      fetchedAt: DateTime.now(),
      timezone: timezone ?? 'auto',
      utcOffsetSeconds: offset,
      current: current,
      hourly: hourly,
      daily: daily,
      minutely: const [],
      air: null,
    );
  }

  static String? _metSymbol(dynamic block) {
    if (block is Map) {
      final summary = block['summary'];
      if (summary is Map) return summary['symbol_code']?.toString();
    }
    return null;
  }

  static Map? _metDetails(dynamic block) {
    if (block is Map) {
      final details = block['details'];
      if (details is Map) return details;
    }
    return null;
  }

  // ===========================================================================
  // 中国天气网（weather.com.cn，免 API Key）
  // ===========================================================================
  static const String _cnReferer = 'https://www.weather.com.cn/';

  /// 城市名 → 中国天气网 9 位城市代码的缓存（key: 城市名|省份）。
  final Map<String, String> _weatherCnCodeCache = {};

  Uri weatherCnSearchUri(String query, {DateTime? now}) => Uri.https('toy1.weather.com.cn', '/search', {
        'cityname': query,
        // toy1 不带时间戳时会返回空数组，加 `_` 缓存击穿参数即可稳定拿到 JSONP 列表。
        '_': (now ?? DateTime.now()).millisecondsSinceEpoch.toString(),
      });

  Uri weatherCnIndexUri(String code) => Uri.https('d1.weather.com.cn', '/weather_index/$code.html');

  Future<WeatherData> _fetchWeatherCn(
    double latitude,
    double longitude,
    String? timezone,
    String? cityName,
    String? admin1,
  ) async {
    final name = (cityName ?? '').trim();
    if (name.isEmpty) {
      throw WeatherException('中国天气网需要城市名称，请重新搜索并选择城市后再试');
    }
    final code = await _resolveWeatherCnCode(name, admin1);
    final body = await _getText(
      weatherCnIndexUri(code),
      headers: {'User-Agent': userAgent, 'Referer': _cnReferer},
    );
    try {
      return _parseWeatherCn(body, timezone: timezone);
    } on WeatherException {
      rethrow;
    } catch (_) {
      throw WeatherException('中国天气网返回的数据格式异常，请稍后重试');
    }
  }

  Future<String> _resolveWeatherCnCode(String name, String? admin1) async {
    final province = _stripCnAdmin(admin1 ?? '');
    final stripped = _stripCnAdmin(name);
    final cacheKey = '${stripped.isEmpty ? name : stripped}|$province';
    final cached = _weatherCnCodeCache[cacheKey];
    if (cached != null) return cached;

    final queries = <String>[];
    for (final q in [name, stripped]) {
      final t = q.trim();
      if (t.isNotEmpty && !queries.contains(t)) queries.add(t);
    }
    final headers = {'User-Agent': userAgent, 'Referer': _cnReferer};
    for (final q in queries) {
      final raw = await _getText(weatherCnSearchUri(q), headers: headers);
      final code = _pickWeatherCnCode(raw, q, name, province);
      if (code != null) {
        _weatherCnCodeCache[cacheKey] = code;
        return code;
      }
    }
    throw WeatherException('中国天气网暂未收录「$name」的天气数据，请换一个城市或切换其他数据源');
  }

  /// 从 toy1 搜索结果（形如 `([{"ref":"101100711~shanxi~霍州~..."}])`）里挑出最匹配的 9 位城市代码。
  static String? _pickWeatherCnCode(String raw, String query, String name, String province) {
    var text = raw.trim();
    if (text.startsWith('(') && text.endsWith(')')) {
      text = text.substring(1, text.length - 1).trim();
    }
    if (text.isEmpty || text == 'null') return null;
    dynamic decoded;
    try {
      decoded = jsonDecode(text);
    } catch (_) {
      return null;
    }
    if (decoded is! List) return null;
    final q = query.toLowerCase();
    String? best;
    var bestScore = -1;
    for (final item in decoded) {
      if (item is! Map) continue;
      final parts = (item['ref']?.toString() ?? '').split('~');
      if (parts.length < 3) continue;
      final code = parts[0].trim();
      // 只接受 9 位城市 / 区县代码，忽略 12 位乡镇街道代码。
      if (!RegExp(r'^\d{9}$').hasMatch(code)) continue;
      final itemName = parts[2].trim();
      final pinyin = parts.length > 3 ? parts[3].trim().toLowerCase() : '';
      final itemProvince = parts.length > 9 ? parts[9].trim() : '';

      var score = 0;
      if (itemName == query || itemName == name) {
        score += 10;
      } else if (pinyin.isNotEmpty && pinyin == q) {
        score += 9;
      } else if (itemName.isNotEmpty && (itemName.contains(query) || query.contains(itemName))) {
        score += 4;
      } else {
        continue;
      }
      if (province.isNotEmpty && itemProvince.isNotEmpty) {
        if (itemProvince == province || province.contains(itemProvince) || itemProvince.contains(province)) {
          score += 5;
        } else {
          score -= 2;
        }
      }
      if (score > bestScore) {
        bestScore = score;
        best = code;
      }
    }
    return bestScore >= 9 ? best : null;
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

  WeatherData _parseWeatherCn(String body, {String? timezone}) {
    final sk = _extractJsVar(body, 'dataSK');
    final fc = _extractJsVar(body, 'fc');
    final zsWrap = _extractJsVar(body, 'dataZS');
    final cityDz = _extractJsVar(body, 'cityDZ');
    if (sk == null || sk.isEmpty) {
      throw WeatherException('中国天气网返回的数据格式异常，请稍后重试');
    }
    final info = cityDz?['weatherinfo'] is Map ? Map<String, dynamic>.from(cityDz!['weatherinfo'] as Map) : const <String, dynamic>{};
    final forecastRaw = fc?['f'];
    final forecast = forecastRaw is List ? forecastRaw.whereType<Map>().toList() : const <Map>[];
    if (forecast.isEmpty) {
      throw WeatherException('中国天气网暂未返回该城市的预报数据，请稍后重试');
    }

    final offset = _offsetForTimezone(timezone) ?? 8 * 3600;
    final nowRaw = DateTime.now().toUtc().add(Duration(seconds: offset));
    final nowWall = DateTime(nowRaw.year, nowRaw.month, nowRaw.day, nowRaw.hour, nowRaw.minute);
    final today = DateTime(nowWall.year, nowWall.month, nowWall.day);

    final temp = _cnNum(sk['temp']) ?? _cnNum(info['temp']);
    if (temp == null) {
      throw WeatherException('中国天气网返回的数据格式异常，请稍后重试');
    }
    final weatherText = sk['weather']?.toString() ?? info['weather']?.toString() ?? '';
    final iconCode = sk['weathercode']?.toString() ?? '';
    final code = weatherText.trim().isNotEmpty
        ? weatherCnTextToWmo(weatherText)
        : weatherCnIconToWmo(iconCode.replaceFirst(RegExp('^[dnDN]'), ''));
    final isDay = iconCode.toLowerCase().startsWith('n')
        ? false
        : (iconCode.toLowerCase().startsWith('d') ? true : (nowWall.hour >= 6 && nowWall.hour < 18));

    final zs = zsWrap?['zs'] is Map ? Map<String, dynamic>.from(zsWrap!['zs'] as Map) : const <String, dynamic>{};
    final uv = _uvFromCnHint(zs['uv_hint']?.toString()) ?? _uvFromCnHint(zs['uv_des_s']?.toString());
    final aqi = _cnNum(sk['aqi']);
    final pm25 = _cnNum(sk['aqi_pm25']);
    final air = (aqi != null || pm25 != null) ? AirQuality(cnAqi: aqi, pm25: pm25) : null;

    final current = CurrentWeather(
      time: nowWall,
      temp: temp,
      apparentTemp: temp,
      humidity: _cnNum(sk['SD']) ?? 0,
      weatherCode: code,
      isDay: isDay,
      precip: _cnNum(sk['rain']),
      pressure: _cnNum(sk['qy']),
      windSpeed: _cnWindSpeed(sk['wse'], sk['WS']),
      windDir: windCnToDegrees(sk['WD']?.toString()),
      uvIndex: uv,
      visibility: _cnVisibilityMeters(sk['njd']),
    );

    final daily = <DailyPoint>[];
    for (var i = 0; i < forecast.length; i++) {
      final f = Map<String, dynamic>.from(forecast[i]);
      final date = _cnForecastDate(f['fi']?.toString(), today);
      if (date == null) continue;
      final icon = f['fa']?.toString() ?? f['fb']?.toString() ?? '';
      daily.add(DailyPoint(
        date: date,
        weatherCode: weatherCnIconToWmo(icon),
        tempMax: _cnNum(f['fc']),
        tempMin: _cnNum(f['fd']),
        uvMax: i == 0 ? uv : null,
        windMax: _cnMaxWindKmh('${f['fg'] ?? ''} ${f['fh'] ?? ''}'),
        windDirDominant: windCnToDegrees(f['fe']?.toString() ?? f['ff']?.toString()),
      ));
    }
    if (daily.isEmpty) {
      throw WeatherException('中国天气网返回的数据格式异常，请稍后重试');
    }

    return WeatherData(
      fetchedAt: DateTime.now(),
      timezone: timezone ?? 'Asia/Shanghai',
      utcOffsetSeconds: offset,
      current: current,
      hourly: const [],
      daily: daily,
      minutely: const [],
      air: air,
    );
  }

  /// 从 `var name = {...};var ...` 形式的天气网 JS 变量里提取 JSON 对象。
  static Map<String, dynamic>? _extractJsVar(String body, String name) {
    final m = RegExp('var\\s+$name\\s*=\\s*').firstMatch(body);
    if (m == null) return null;
    final rest = body.substring(m.end);
    final next = RegExp(r';\s*var\s+\w+\s*=').firstMatch(rest);
    var chunk = (next == null ? rest : rest.substring(0, next.start)).trim();
    if (chunk.endsWith(';')) chunk = chunk.substring(0, chunk.length - 1).trim();
    if (!chunk.startsWith('{')) return null;
    try {
      final decoded = jsonDecode(chunk);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
    } catch (_) {
      return null;
    }
  }

  static double? _cnNum(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    final m = RegExp(r'-?\d+(?:\.\d+)?').firstMatch(v.toString());
    return m == null ? null : double.tryParse(m.group(0)!);
  }

  static double? _cnVisibilityMeters(dynamic v) {
    if (v == null) return null;
    final s = v.toString().toLowerCase().trim();
    final n = _cnNum(s);
    if (n == null) return null;
    return s.contains('km') || s.contains('公里') ? n * 1000 : (s.contains('m') || s.contains('米') ? n : n * 1000);
  }

  static const List<double> _cnBeaufortKmh = [
    0, 1, 6, 12, 20, 29, 39, 50, 62, 75, 89, 103, 118, 133, 149, 166, 184, 202,
  ];

  static double? _cnBeaufortToKmh(int level) {
    final i = level.clamp(0, _cnBeaufortKmh.length - 1);
    return _cnBeaufortKmh[i];
  }

  /// 当前风速：优先解析 wse（如 `4km/h`），缺失时用风力等级 WS（如 `3级`）换算。
  static double? _cnWindSpeed(dynamic wse, dynamic ws) {
    final speed = _cnNum(wse);
    if (speed != null) return speed;
    if (ws == null) return null;
    final digits = RegExp(r'\d+').allMatches(ws.toString()).map((m) => int.tryParse(m.group(0)!) ?? 0).toList();
    if (digits.isEmpty) return ws.toString().contains('微风') ? 6 : null;
    return _cnBeaufortToKmh(digits.reduce((a, b) => a > b ? a : b));
  }

  /// 预报风力（如 `3-4级`）取最大等级换算成 km/h，用于 DailyPoint.windMax。
  static double? _cnMaxWindKmh(String levels) {
    if (levels.trim().isEmpty) return null;
    final digits = RegExp(r'\d+').allMatches(levels).map((m) => int.tryParse(m.group(0)!) ?? 0).toList();
    if (digits.isEmpty) return levels.contains('微风') ? 6 : null;
    return _cnBeaufortToKmh(digits.reduce((a, b) => a > b ? a : b));
  }

  static double? _uvFromCnHint(String? hint) {
    if (hint == null || hint.trim().isEmpty) return null;
    final h = hint.trim();
    if (h.contains('极强') || h.contains('最强')) return 10;
    if (h.contains('很强')) return 8;
    if (h.contains('强')) return 6;
    if (h.contains('中等') || h.contains('中')) return 4;
    if (h.contains('弱')) return 1;
    return null;
  }

  static DateTime? _cnForecastDate(String? raw, DateTime today) {
    if (raw == null) return null;
    final m = RegExp(r'(\d{1,2})\s*[/\-月]\s*(\d{1,2})').firstMatch(raw);
    if (m == null) return null;
    final month = int.parse(m.group(1)!);
    final day = int.parse(m.group(2)!);
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    var candidate = DateTime(today.year, month, day);
    final delta = candidate.difference(today).inDays;
    // 跨年处理：12 月底看到 1 月日期 → 明年；1 月初看到 12 月日期 → 去年。
    if (delta < -180) {
      candidate = DateTime(today.year + 1, month, day);
    } else if (delta > 180) {
      candidate = DateTime(today.year - 1, month, day);
    }
    return candidate;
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

/// MET Norway 的内部时间序列点。
class _MetPoint {
  const _MetPoint({
    required this.utc,
    required this.wall,
    required this.temp,
    required this.humidity,
    required this.dewPoint,
    required this.pressure,
    required this.cloudCover,
    required this.windDir,
    required this.windSpeed,
    required this.windGusts,
    required this.uvIndex,
    required this.weatherCode,
    required this.isDay,
    required this.precip,
    required this.precipProb,
  });

  final DateTime utc;
  final DateTime wall;
  final double? temp;
  final double? humidity;
  final double? dewPoint;
  final double? pressure;
  final double? cloudCover;
  final double? windDir;
  final double? windSpeed;
  final double? windGusts;
  final double? uvIndex;
  final int weatherCode;
  final bool isDay;
  final double? precip;
  final double? precipProb;
}

/// 中国天气网天气现象文字 → WMO 天气码（本应用内部统一使用）。
int weatherCnTextToWmo(String? text) {
  final t = (text ?? '').trim();
  if (t.isEmpty) return 2;
  if (t.contains('雷')) {
    return (t.contains('冰雹') || t.contains('雹')) ? 96 : 95;
  }
  if (t.contains('雨夹雪') || t.contains('雨雪')) return 66;
  if (t.contains('冻雨')) return 67;
  if (t.contains('暴雨') || t.contains('大暴雨') || t.contains('特大暴雨')) return 65;
  if (t.contains('大雨')) return 65;
  if (t.contains('中雨')) return 63;
  if (t.contains('阵雨')) return 80;
  if (t.contains('雨')) return 61;
  if (t.contains('暴雪')) return 75;
  if (t.contains('大雪')) return 75;
  if (t.contains('中雪')) return 73;
  if (t.contains('阵雪')) return 85;
  if (t.contains('雪')) return 71;
  if (t.contains('冰粒') || t.contains('霰')) return 77;
  if (t.contains('雾') || t.contains('霾') || t.contains('沙尘') || t.contains('浮尘') || t.contains('扬沙')) return 45;
  if (t.contains('阴')) return 3;
  if (t.contains('晴间') || t.contains('晴转') || t.contains('少云')) return 1;
  if (t.contains('多云')) return 2;
  if (t.contains('晴')) return 0;
  if (t.contains('毛毛雨')) return 53;
  return 2;
}

/// 中国天气网天气现象图标代码（如 `00` 晴、`01` 多云、`07` 小雨）→ WMO 天气码。
int weatherCnIconToWmo(String? icon) {
  var code = (icon ?? '').trim();
  if (code.length == 3 && (code.startsWith('d') || code.startsWith('n') || code.startsWith('D') || code.startsWith('N'))) {
    code = code.substring(1);
  }
  final n = int.tryParse(code);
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
      return 75; // 中到大雪
    case 28:
      return 75; // 大到暴雪
    case 49:
    case 53:
    case 54:
    case 55:
    case 56:
      return 45; // 霾 / 不同等级霾
    default:
      return 2;
  }
}

/// 中文风向（如 `南风`、`东北风转北风`）→ 角度（度，北=0，顺时针）。
double? windCnToDegrees(String? text) {
  if (text == null) return null;
  final first = text.split('转').first.trim();
  const dirs = <String, double>{
    '北': 0,
    '东北': 45,
    '东': 90,
    '东南': 135,
    '南': 180,
    '西南': 225,
    '西': 270,
    '西北': 315,
  };
  for (final key in const ['东北', '东南', '西南', '西北', '北', '东', '南', '西']) {
    if (first.contains(key)) return dirs[key];
  }
  return null;
}

/// WorldWeatherOnline 天气码（wttr.in 使用）→ WMO 天气码（本应用内部统一使用）。
int wwoToWmo(int? code) {
  if (code == null) return 2;
  switch (code) {
    case 113:
      return 0; // Sunny / Clear
    case 116:
      return 2; // Partly cloudy
    case 119:
    case 122:
      return 3; // Cloudy / Overcast
    case 143:
    case 248:
      return 45; // Mist / Fog
    case 260:
      return 48; // Freezing fog
    case 176:
    case 353:
      return 80; // Patchy rain / Light rain shower
    case 179:
    case 368:
      return 85; // Patchy snow / Light snow showers
    case 182:
    case 317:
    case 362:
      return 66; // Patchy sleet / Light sleet
    case 185:
    case 281:
      return 56; // Freezing drizzle
    case 200:
      return 95; // Thundery outbreaks possible
    case 263:
      return 51; // Patchy light drizzle
    case 266:
      return 53; // Light drizzle
    case 284:
      return 57; // Heavy freezing drizzle
    case 293:
    case 296:
      return 61; // Light rain
    case 299:
    case 302:
      return 63; // Moderate rain
    case 305:
    case 308:
      return 65; // Heavy rain
    case 311:
    case 314:
      return 66; // Freezing rain
    case 320:
    case 365:
      return 67; // Sleet
    case 350:
    case 374:
    case 377:
      return 77; // Ice pellets
    case 356:
      return 81; // Moderate / heavy rain shower
    case 359:
      return 82; // Torrential rain shower
    case 371:
    case 392:
    case 395:
      return code == 371 ? 86 : 95; // Snow showers / Thunder
    case 386:
    case 389:
      return 95; // Rain with thunder
    default:
      return 2;
  }
}

/// MET Norway symbol_code → WMO 天气码。
int metSymbolToWmo(String symbol) {
  final base = symbol.toLowerCase().split('_').first;
  if (base.contains('thunder')) return 95;
  if (base.contains('sleet')) {
    if (base.contains('heavy')) return 67;
    return 66;
  }
  if (base.contains('snow')) {
    if (base.contains('shower')) return base.contains('heavy') ? 86 : 85;
    if (base.contains('heavy')) return 75;
    if (base.contains('light')) return 71;
    return 73;
  }
  if (base.contains('rain')) {
    if (base.contains('shower')) {
      if (base.contains('heavy')) return 82;
      if (base.contains('light')) return 80;
      return 81;
    }
    if (base.contains('heavy')) return 65;
    if (base.contains('light')) return 61;
    return 63;
  }
  switch (base) {
    case 'clearsky':
      return 0;
    case 'fair':
      return 1;
    case 'partlycloudy':
      return 2;
    case 'cloudy':
      return 3;
    case 'fog':
      return 45;
    default:
      return base.contains('drizzle') ? 53 : 2;
  }
}