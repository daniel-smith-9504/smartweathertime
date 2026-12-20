import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartweathertime/models/weather.dart';
import 'package:smartweathertime/services/geo_service.dart';
import 'package:smartweathertime/services/storage.dart';
import 'package:smartweathertime/services/weather_service.dart';

Map<String, dynamic> forecastPayload() => {
      'latitude': 39.9,
      'longitude': 116.4,
      'utc_offset_seconds': 28800,
      'timezone': 'Asia/Shanghai',
      'current': {
        'time': '2026-12-20T21:45',
        'temperature_2m': -5.0,
        'apparent_temperature': -9.0,
        'relative_humidity_2m': 52,
        'weather_code': 0,
        'is_day': 0,
        'precipitation': 0,
        'cloud_cover': 0,
        'pressure_msl': 1030.2,
        'wind_speed_10m': 5.4,
        'wind_direction_10m': 220,
        'wind_gusts_10m': 12.0,
        'dew_point_2m': -13.0,
        'uv_index': 0,
        'visibility': 19000,
      },
      'hourly': {
        'time': ['2026-12-20T20:00', '2026-12-20T21:00', '2026-12-20T22:00'],
        'temperature_2m': [-4.5, -5.0, -5.5],
        'apparent_temperature': [-8.5, -9.0, -9.5],
        'relative_humidity_2m': [50, 52, 54],
        'dew_point_2m': [-13, -13, -14],
        'precipitation_probability': [0, 0, 5],
        'precipitation': [0, 0, 0.2],
        'weather_code': [0, 0, 1],
        'cloud_cover': [0, 0, 10],
        'visibility': [20000, 19000, 18000],
        'wind_speed_10m': [4.8, 5.4, 6.0],
        'wind_direction_10m': [210, 220, 230],
        'uv_index': [0, 0, 0],
        'is_day': [0, 0, 0],
      },
      'daily': {
        'time': ['2026-12-20', '2026-12-21'],
        'weather_code': [0, 1],
        'temperature_2m_max': [0.2, 1.8],
        'temperature_2m_min': [-9.6, -9.2],
        'apparent_temperature_max': [0, -2],
        'apparent_temperature_min': [-13, -13],
        'sunrise': ['2026-12-20T07:31', '2026-12-21T07:32'],
        'sunset': ['2026-12-20T16:52', '2026-12-21T16:53'],
        'daylight_duration': [33600, 33660],
        'uv_index_max': [2.0, 2.1],
        'precipitation_sum': [0, 0],
        'rain_sum': [0, 0],
        'snowfall_sum': [0, 0],
        'precipitation_hours': [0, 0],
        'precipitation_probability_max': [0, 5],
        'wind_speed_10m_max': [8, 10],
        'wind_gusts_10m_max': [17, 19],
        'wind_direction_10m_dominant': [220, 230],
      },
      'minutely_15': {
        'time': ['2026-12-20T21:45', '2026-12-20T22:00'],
        'precipitation': [0.0, 0.3],
      },
    };

Map<String, dynamic> airPayload() => {
      'current': {
        'us_aqi': 238,
        'european_aqi': 110,
        'pm10': 199,
        'pm2_5': 196,
        'carbon_monoxide': 5397,
        'nitrogen_dioxide': 71,
        'sulphur_dioxide': 47,
        'ozone': 0,
        'alder_pollen': null,
        'birch_pollen': null,
        'grass_pollen': null,
        'mugwort_pollen': null,
        'ragweed_pollen': null,
      },
    };

http.Response jsonResponse(Object body, {int status = 200}) =>
    http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json; charset=utf-8'});

void main() {
  group('WeatherService 请求地址', () {
    test('forecastUri 携带必要的 current/hourly/daily/minutely_15 变量', () {
      final uri = WeatherService().forecastUri(39.9075, 116.39723);
      expect(uri.scheme, 'https');
      expect(uri.host, 'api.open-meteo.com');
      expect(uri.path, '/v1/forecast');
      final q = uri.queryParameters;
      expect(q['latitude'], '39.9075');
      expect(q['longitude'], '116.3972');
      expect(q['timezone'], 'auto');
      expect(q['forecast_days'], '7');
      expect(q['current'], contains('temperature_2m'));
      expect(q['current'], contains('apparent_temperature'));
      expect(q['current'], contains('wind_speed_10m'));
      expect(q['current'], contains('uv_index'));
      expect(q['current'], contains('visibility'));
      expect(q['hourly'], contains('precipitation_probability'));
      expect(q['hourly'], contains('wind_speed_10m'));
      expect(q['daily'], contains('temperature_2m_max'));
      expect(q['daily'], contains('sunrise'));
      expect(q['minutely_15'], contains('precipitation'));
    });

    test('airUri 指向空气质量接口', () {
      final uri = WeatherService().airUri(39.9075, 116.39723);
      expect(uri.host, 'air-quality-api.open-meteo.com');
      expect(uri.path, '/v1/air-quality');
      expect(uri.queryParameters['latitude'], '39.9075');
      expect(uri.queryParameters['longitude'], '116.3972');
      expect(uri.queryParameters['current'], contains('us_aqi'));
      expect(uri.queryParameters['current'], contains('pm2_5'));
      expect(uri.queryParameters['timezone'], 'auto');
    });
  });

  group('WeatherService.fetchWeather', () {
    test('合并预报与空气质量并正确解析字段', () async {
      final requested = <Uri>[];
      final client = MockClient((req) async {
        requested.add(req.url);
        if (req.url.host == 'air-quality-api.open-meteo.com') return jsonResponse(airPayload());
        return jsonResponse(forecastPayload());
      });
      final before = DateTime.now();
      final data = await WeatherService(client: client).fetchWeather(39.9075, 116.39723);
      expect(requested.length, 2);
      expect(requested.map((u) => u.host).toSet(), {'api.open-meteo.com', 'air-quality-api.open-meteo.com'});

      expect(data.timezone, 'Asia/Shanghai');
      expect(data.utcOffsetSeconds, 28800);
      expect(data.fetchedAt.isAfter(before.subtract(const Duration(seconds: 1))), isTrue);

      final cur = data.current;
      expect(cur.time, DateTime(2026, 12, 20, 21, 45));
      expect(cur.temp, -5.0);
      expect(cur.apparentTemp, -9.0);
      expect(cur.humidity, 52);
      expect(cur.weatherCode, 0);
      expect(cur.isDay, isFalse);
      expect(cur.kind, WeatherKind.clear);
      expect(cur.label, '晴');
      expect(cur.pressure, 1030.2);
      expect(cur.windSpeed, 5.4);
      expect(cur.windDir, 220);
      expect(cur.windGusts, 12.0);
      expect(cur.dewPoint, -13.0);
      expect(cur.uvIndex, 0);
      expect(cur.visibility, 19000);

      expect(data.hourly.length, 3);
      expect(data.hourly[2].time, DateTime(2026, 12, 20, 22));
      expect(data.hourly[2].weatherCode, 1);
      expect(data.hourly[2].precip, 0.2);
      expect(data.hourly[2].precipProb, 5);
      expect(data.hourly[2].isDay, isFalse);
      expect(data.hourly[0].visibility, 20000);
      expect(data.hourly[1].windDir, 220);

      expect(data.daily.length, 2);
      expect(data.daily[0].date, DateTime(2026, 12, 20));
      expect(data.daily[0].tempMax, 0.2);
      expect(data.daily[0].tempMin, -9.6);
      expect(data.daily[0].sunrise, DateTime(2026, 12, 20, 7, 31));
      expect(data.daily[0].sunset, DateTime(2026, 12, 20, 16, 52));
      expect(data.daily[0].daylightSeconds, 33600);
      expect(data.daily[0].uvMax, 2.0);
      expect(data.daily[0].precipHours, 0);
      expect(data.daily[0].precipProbMax, 0);
      expect(data.daily[0].windMax, 8);
      expect(data.daily[0].gustMax, 17);
      expect(data.daily[0].windDirDominant, 220);
      expect(data.daily[1].weatherCode, 1);

      expect(data.minutely.length, 2);
      expect(data.minutely[0].time, DateTime(2026, 12, 20, 21, 45));
      expect(data.minutely[1].precip, 0.3);

      final air = data.air!;
      expect(air.usAqi, 238);
      expect(air.europeanAqi, 110);
      expect(air.pm10, 199);
      expect(air.pm25, 196);
      expect(air.co, 5397);
      expect(air.no2, 71);
      expect(air.so2, 47);
      expect(air.o3, 0);
      expect(air.pollen!['grass'], isNull);
    });

    test('空气质量接口失败不影响主预报', () async {
      final client = MockClient((req) async {
        if (req.url.host == 'air-quality-api.open-meteo.com') return http.Response('oops', 500);
        return jsonResponse(forecastPayload());
      });
      final data = await WeatherService(client: client).fetchWeather(39.9, 116.4);
      expect(data.air, isNull);
      expect(data.current.temp, -5.0);
      expect(data.daily.length, 2);
    });

    test('空气质量为空对象时 air 为 null', () async {
      final client = MockClient((req) async {
        if (req.url.host == 'air-quality-api.open-meteo.com') return jsonResponse({'current': <String, dynamic>{}});
        return jsonResponse(forecastPayload());
      });
      final data = await WeatherService(client: client).fetchWeather(39.9, 116.4);
      expect(data.air, isNull);
    });

    test('current 缺字段时用最近的逐小时数据补齐', () async {
      final payload = forecastPayload();
      payload['current'] = {'time': '2026-12-20T21:30'};
      final client = MockClient((req) async {
        if (req.url.host == 'air-quality-api.open-meteo.com') return jsonResponse(airPayload());
        return jsonResponse(payload);
      });
      final data = await WeatherService(client: client).fetchWeather(39.9, 116.4);
      final cur = data.current;
      expect(cur.time, DateTime(2026, 12, 20, 21, 30));
      expect(cur.temp, -5.0, reason: '取 21:00 的逐小时温度');
      expect(cur.apparentTemp, -9.0);
      expect(cur.humidity, 52);
      expect(cur.weatherCode, 0);
      expect(cur.windSpeed, 5.4);
      expect(cur.cloudCover, 0);
      expect(cur.dewPoint, -13);
      expect(cur.visibility, 19000);
      expect(cur.isDay, isTrue, reason: 'current 未给 is_day 时默认为白天');
    });

    test('预报接口返回非 200 时抛出友好错误', () async {
      final client = MockClient((req) async {
        if (req.url.host == 'air-quality-api.open-meteo.com') return jsonResponse(airPayload());
        return http.Response('unavailable', 503);
      });
      await expectLater(
        WeatherService(client: client).fetchWeather(39.9, 116.4),
        throwsA(isA<WeatherException>().having((e) => e.message, 'message', '天气服务暂时不可用（503）')),
      );
    });

    test('接口返回 error 对象时透传原因', () async {
      final client = MockClient((req) async {
        if (req.url.host == 'air-quality-api.open-meteo.com') return jsonResponse(airPayload());
        return jsonResponse({'error': true, 'reason': 'Latitude must be in range'});
      });
      await expectLater(
        WeatherService(client: client).fetchWeather(999, 116.4),
        throwsA(isA<WeatherException>().having((e) => e.message, 'message', contains('Latitude must be in range'))),
      );
    });

    test('缺少必要字段时抛出格式异常', () async {
      final client = MockClient((req) async {
        if (req.url.host == 'air-quality-api.open-meteo.com') return jsonResponse(airPayload());
        return jsonResponse({'timezone': 'Asia/Shanghai'});
      });
      await expectLater(
        WeatherService(client: client).fetchWeather(39.9, 116.4),
        throwsA(isA<WeatherException>().having((e) => e.message, 'message', '天气数据格式异常，请稍后重试')),
      );
    });

    test('响应不是合法 JSON 时抛出解析失败', () async {
      final client = MockClient((req) async {
        if (req.url.host == 'air-quality-api.open-meteo.com') return jsonResponse(airPayload());
        return http.Response('<html>not json</html>', 200);
      });
      await expectLater(
        WeatherService(client: client).fetchWeather(39.9, 116.4),
        throwsA(isA<WeatherException>().having((e) => e.message, 'message', '天气数据解析失败')),
      );
    });

    test('网络异常时抛出连接失败', () async {
      final client = MockClient((req) async => throw Exception('socket closed'));
      await expectLater(
        WeatherService(client: client).fetchWeather(39.9, 116.4),
        throwsA(isA<WeatherException>().having((e) => e.message, 'message', '网络连接失败，请检查网络后重试')),
      );
    });
  });

  group('GeoService', () {
    test('search 解析城市列表并跳过不完整条目', () async {
      late Uri requested;
      final client = MockClient((req) async {
        requested = req.url;
        return jsonResponse({
          'results': [
            {
              'id': 1796236,
              'name': '上海',
              'latitude': 31.22222,
              'longitude': 121.45806,
              'timezone': 'Asia/Shanghai',
              'country': '中国',
              'admin1': '上海市',
            },
            {
              'name': 'Shanghai',
              'latitude': 42.7,
              'longitude': -82.5,
              'country': 'United States',
              'admin1': 'Michigan',
            },
            {'name': '缺坐标'},
          ],
        });
      });
      final cities = await GeoService(client: client).search(' 上海 ');
      expect(requested.host, 'geocoding-api.open-meteo.com');
      expect(requested.path, '/v1/search');
      expect(requested.queryParameters['name'], '上海');
      expect(requested.queryParameters['language'], 'zh');
      expect(requested.queryParameters['count'], '12');
      expect(cities.length, 2);
      expect(cities[0].id, 1796236);
      expect(cities[0].name, '上海');
      expect(cities[0].admin1, '上海市');
      expect(cities[0].country, '中国');
      expect(cities[0].timezone, 'Asia/Shanghai');
      expect(cities[0].latitude, closeTo(31.22222, 1e-9));
      expect(cities[0].isCurrentLocation, isFalse);
      expect(cities[1].id, 0);
      expect(cities[1].name, 'Shanghai');
      expect(cities[1].timezone, 'auto');
      expect(cities[1].country, 'United States');
    });

    test('search 无结果时返回空列表', () async {
      final client = MockClient((req) async => jsonResponse({'generationtime_ms': 0.3}));
      expect(await GeoService(client: client).search('不存在的地名'), isEmpty);
    });

    test('search 空查询不发起请求', () async {
      final client = MockClient((req) async => throw StateError('不应发起请求'));
      expect(await GeoService(client: client).search('   '), isEmpty);
    });

    test('ipLocation 优先使用 ipwho.is', () async {
      final client = MockClient((req) async {
        expect(req.url.host, 'ipwho.is');
        return jsonResponse({
          'success': true,
          'city': '临汾',
          'region': '山西',
          'country': '中国',
          'latitude': 36.088,
          'longitude': 111.519,
          'timezone': {'id': 'Asia/Shanghai'},
        });
      });
      final city = await GeoService(client: client).ipLocation();
      expect(city, isNotNull);
      expect(city!.name, '临汾');
      expect(city.admin1, '山西');
      expect(city.country, '中国');
      expect(city.latitude, 36.088);
      expect(city.longitude, 111.519);
      expect(city.timezone, 'Asia/Shanghai');
      expect(city.isCurrentLocation, isTrue);
      expect(city.id, 0);
    });

    test('ipwho.is 失败时回退到 ipapi.co', () async {
      final hosts = <String>[];
      final client = MockClient((req) async {
        hosts.add(req.url.host);
        if (req.url.host == 'ipwho.is') return http.Response('rate limited', 429);
        return jsonResponse({
          'city': 'Linfen',
          'region': 'Shanxi',
          'country_name': 'China',
          'latitude': 36.09,
          'longitude': 111.52,
          'timezone': 'Asia/Shanghai',
        });
      });
      final city = await GeoService(client: client).ipLocation();
      expect(hosts, ['ipwho.is', 'ipapi.co']);
      expect(city!.name, 'Linfen');
      expect(city.country, 'China');
      expect(city.isCurrentLocation, isTrue);
    });

    test('ipwho.is 返回 success=false 时回退；全部失败返回 null', () async {
      final client = MockClient((req) async {
        if (req.url.host == 'ipwho.is') return jsonResponse({'success': false, 'message': 'Reserved range'});
        return http.Response('error', 502);
      });
      expect(await GeoService(client: client).ipLocation(), isNull);
    });

    test('定位结果缺城市名时视为失败', () async {
      final client = MockClient((req) async => jsonResponse({'success': true, 'latitude': 1.0, 'longitude': 2.0}));
      expect(await GeoService(client: client).ipLocation(), isNull);
    });
  });

  group('Storage', () {
    test('JSON 读写、删除与损坏数据容错', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = await Storage.create();
      expect(storage.readJson(Storage.kSettings), isNull);
      expect(storage.initialized, isFalse);

      await storage.writeJson(Storage.kSettings, {'tempUnit': 'fahrenheit', 'n': 3});
      expect(storage.readJson(Storage.kSettings), {'tempUnit': 'fahrenheit', 'n': 3});

      await storage.writeJson(Storage.kSettings, null);
      expect(storage.readJson(Storage.kSettings), isNull);

      await storage.writeJson(Storage.kEvents, [1, 2, 3]);
      expect(storage.readJson(Storage.kEvents), [1, 2, 3]);

      await storage.markInitialized();
      expect(storage.initialized, isTrue);

      // 直接写入非法 JSON，读取时应安全返回 null
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(Storage.kAlarms, '{not valid json');
      expect(storage.readJson(Storage.kAlarms), isNull);
    });
  });
}