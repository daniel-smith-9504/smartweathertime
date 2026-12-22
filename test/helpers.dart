import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smartweathertime/models/city.dart';
import 'package:smartweathertime/models/data_sources.dart';
import 'package:smartweathertime/models/weather.dart';
import 'package:smartweathertime/services/geo_service.dart';
import 'package:smartweathertime/services/weather_service.dart';

/// 生成一份结构完整的示例天气数据，时间基准为“当前时刻”。
WeatherData buildSampleWeather({
  double temp = 12.5,
  double apparent = 10.0,
  double humidity = 60,
  int weatherCode = 1,
  bool isDay = true,
  double windSpeed = 9,
  double? windDir = 225,
  double windGusts = 18,
  double pressure = 1015,
  double dewPoint = 4.5,
  double uvIndex = 2.5,
  double visibility = 18000,
  double cloudCover = 35,
  double? usAqi = 62,
  double? pm25 = 28,
  double? pm10 = 45,
  List<double>? minutelyPrecip,
  DateTime? utcNow,
  int dailyCount = 7,
}) {
  const offsetSeconds = 8 * 3600;
  final u = (utcNow ?? DateTime.now().toUtc());
  final cityNow = u.add(const Duration(seconds: offsetSeconds));
  final hourStart = DateTime(cityNow.year, cityNow.month, cityNow.day, cityNow.hour);
  final quarterStart = DateTime(cityNow.year, cityNow.month, cityNow.day, cityNow.hour, (cityNow.minute ~/ 15) * 15);

  final hourly = List<HourlyPoint>.generate(48, (i) {
    final t = hourStart.add(Duration(hours: i - 2));
    final day = i % 24 >= 7 && i % 24 < 18;
    return HourlyPoint(
      time: t,
      temp: temp + (i % 8) * 0.5,
      apparentTemp: apparent,
      humidity: humidity,
      dewPoint: dewPoint,
      precipProb: (i * 7) % 100,
      precip: i % 5 == 0 ? 0.2 : 0.0,
      weatherCode: i % 3 == 0 ? 61 : weatherCode,
      windSpeed: windSpeed + (i % 4),
      windDir: windDir,
      uvIndex: day ? uvIndex : 0,
      isDay: day,
    );
  });

  final daily = List<DailyPoint>.generate(dailyCount, (i) {
    final d = DateTime(cityNow.year, cityNow.month, cityNow.day).add(Duration(days: i));
    return DailyPoint(
      date: d,
      weatherCode: i == 2 ? 63 : weatherCode,
      tempMax: temp + 4 + i * 0.3,
      tempMin: temp - 5 + i * 0.2,
      apparentMax: apparent + 4,
      apparentMin: apparent - 5,
      sunrise: DateTime(d.year, d.month, d.day, 6, 40),
      sunset: DateTime(d.year, d.month, d.day, 17, 20),
      daylightSeconds: 38400,
      uvMax: 4.0,
      precipSum: i == 2 ? 3.2 : 0,
      precipHours: i == 2 ? 2.0 : 0,
      precipProbMax: i == 2 ? 80 : 15,
      windMax: windSpeed + 5,
      gustMax: windGusts + 4,
      windDirDominant: windDir,
    );
  });

  final minutely = List<MinutelyPoint>.generate(12, (i) {
    final t = quarterStart.add(Duration(minutes: 15 * i));
    final p = minutelyPrecip == null ? 0.0 : (i < minutelyPrecip.length ? minutelyPrecip[i] : 0.0);
    return MinutelyPoint(time: t, precip: p);
  });

  return WeatherData(
    fetchedAt: DateTime.now(),
    timezone: 'Asia/Shanghai',
    utcOffsetSeconds: offsetSeconds,
    current: CurrentWeather(
      time: cityNow,
      temp: temp,
      apparentTemp: apparent,
      humidity: humidity,
      weatherCode: weatherCode,
      isDay: isDay,
      precip: 0,
      cloudCover: cloudCover,
      pressure: pressure,
      windSpeed: windSpeed,
      windDir: windDir,
      windGusts: windGusts,
      dewPoint: dewPoint,
      uvIndex: uvIndex,
      visibility: visibility,
    ),
    hourly: hourly,
    daily: daily,
    minutely: minutely,
    air: usAqi == null
        ? null
        : AirQuality(
            usAqi: usAqi,
            europeanAqi: 40,
            pm10: pm10,
            pm25: pm25,
            co: 320,
            no2: 18,
            so2: 5,
            o3: 70,
          ),
  );
}

/// 仅用于满足父类构造的客户端：所有请求都返回 500，绝不会访问真实网络。
http.Client offlineClient() => MockClient((_) async => http.Response('offline', 500));

/// 可编程的假天气服务：按队列返回数据或抛出异常。
class FakeWeatherService extends WeatherService {
  FakeWeatherService({List<WeatherData>? results}) : _results = results ?? [buildSampleWeather()], super(client: offlineClient());

  final List<WeatherData> _results;
  int calls = 0;
  String? lastError;

  /// 最近一次调用时服务上生效的数据源与传入的城市时区（用于验证 AppState 的切换逻辑）。
  WeatherApi? lastApi;
  String? lastTimezone;
  String? lastCityName;
  String? lastAdmin1;
  bool lastIsCurrentLocation = false;

  /// 设置下一次（及之后）fetchWeather 抛出的错误消息；传 null 恢复成功。
  void failWith(String? message) => lastError = message;

  @override
  Future<WeatherData> fetchWeather(double latitude, double longitude, {String? timezone, String? cityName, String? admin1, bool isCurrentLocation = false}) async {
    lastCityName = cityName;
    lastAdmin1 = admin1;
    lastIsCurrentLocation = isCurrentLocation;
    lastApi = api;
    lastTimezone = timezone;
    final index = calls < _results.length ? calls : _results.length - 1;
    calls++;
    if (lastError != null) throw WeatherException(lastError!);
    return _results[index];
  }
}

/// 可编程的假地理服务。
class FakeGeoService extends GeoService {
  FakeGeoService({this.location, this.searchResults = const []});

  City? location;
  List<City> searchResults;

  /// 系统定位返回的城市；为空时沿用 [location]。设置 [deviceError] 可模拟定位失败。
  City? deviceCity;
  String? deviceError;
  int deviceCalls = 0;

  /// 最近一次 ipLocation 调用时生效的定位服务。
  IpGeoProvider? lastProvider;

  @override
  Future<City?> ipLocation() async {
    lastProvider = ipProvider;
    return location;
  }

  @override
  Future<City?> deviceLocation() async {
    deviceCalls++;
    if (deviceError != null) {
      lastError = deviceError;
      return null;
    }
    lastError = null;
    return deviceCity ?? location;
  }

  @override
  Future<List<City>> search(String query) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    return searchResults.where((c) => c.name.toLowerCase().contains(q) || c.country.toLowerCase().contains(q)).toList();
  }
}