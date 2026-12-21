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
///
/// 通过 [api] 在运行时切换数据源；返回统一的 [WeatherData] 模型。
/// wttr.in 与 MET Norway 不提供空气质量与分钟级降水，对应字段为空，界面会优雅降级。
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
  static const String userAgent = 'SmartWeatherTime/1.2 (https://github.com/daniel-smith-9504/smartweathertime)';

  static const String _forecastHost = 'api.open-meteo.com';
  static const String _airHost = 'air-quality-api.open-meteo.com';

  /// 拉取天气。`timezone` 为城市的 IANA 时区 ID（用于 wttr.in / MET Norway 计算当地偏移）。
  Future<WeatherData> fetchWeather(double latitude, double longitude, {String? timezone}) async {
    switch (api) {
      case WeatherApi.openMeteo:
        return _fetchOpenMeteo(latitude, longitude);
      case WeatherApi.wttrIn:
        return _fetchWttrIn(latitude, longitude, timezone);
      case WeatherApi.metNorway:
        return _fetchMetNorway(latitude, longitude, timezone);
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

  Future<Map<String, dynamic>> _getJson(Uri uri, {Map<String, String>? headers}) async {
    http.Response res;
    try {
      res = await _client
          .get(uri, headers: {'Accept': 'application/json', ...?headers})
          .timeout(timeout);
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