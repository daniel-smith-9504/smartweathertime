import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartweathertime/models/app_settings.dart';
import 'package:smartweathertime/services/native_bridge.dart';
import 'package:smartweathertime/models/calendar_event.dart';
import 'package:smartweathertime/models/city.dart';
import 'package:smartweathertime/models/data_sources.dart';
import 'package:smartweathertime/models/weather.dart';
import 'package:smartweathertime/services/geo_service.dart';
import 'package:smartweathertime/services/storage.dart';
import 'package:smartweathertime/services/weather_service.dart';
import 'package:smartweathertime/state/app_state.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'helpers.dart';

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

/// wttr.in `?format=j1` 的简化样例：2 天，每天 3 个时段（0:00 / 12:00 / 15:00）。
Map<String, dynamic> wttrPayload() => {
      'current_condition': [
        {
          'temp_C': '-5',
          'FeelsLikeC': '-8',
          'humidity': '63',
          'cloudcover': '5',
          'precipMM': '0.0',
          'pressure': '1027',
          'uvIndex': '0',
          'visibility': '2',
          'weatherCode': '146',
          'winddirDegree': '265',
          'windspeedKmph': '4',
          'observation_time': '01:22 PM',
        },
      ],
      'nearest_area': [
        {'areaName': [{'value': 'Beijing'}]},
      ],
      'weather': [
        {
          'date': '2026-12-21',
          'maxtempC': '1',
          'mintempC': '-7',
          'avgtempC': '-3',
          'uvIndex': '2',
          'astronomy': [{'sunrise': '07:33 AM', 'sunset': '04:52 PM'}],
          'hourly': [
            {
              'time': '0', 'tempC': '-6', 'FeelsLikeC': '-10', 'DewPointC': '-12', 'humidity': '60',
              'cloudcover': '10', 'precipMM': '0.0', 'pressure': '1030', 'uvIndex': '0', 'visibility': '10',
              'weatherCode': '113', 'winddirDegree': '320', 'windspeedKmph': '5', 'WindGustKmph': '13',
              'chanceofrain': '10', 'chanceofsnow': '0', 'chanceofthunder': '0',
            },
            {
              'time': '1200', 'tempC': '1', 'FeelsLikeC': '-2', 'DewPointC': '-8', 'humidity': '40',
              'cloudcover': '40', 'precipMM': '0.2', 'pressure': '1024', 'uvIndex': '2', 'visibility': '10',
              'weatherCode': '296', 'winddirDegree': '220', 'windspeedKmph': '12', 'WindGustKmph': '24',
              'chanceofrain': '80', 'chanceofsnow': '0', 'chanceofthunder': '0',
            },
            {
              'time': '1500', 'tempC': '0', 'FeelsLikeC': '-3', 'DewPointC': '-8', 'humidity': '45',
              'cloudcover': '60', 'precipMM': '0.8', 'pressure': '1023', 'uvIndex': '1', 'visibility': '8',
              'weatherCode': '302', 'winddirDegree': '230', 'windspeedKmph': '14', 'WindGustKmph': '27',
              'chanceofrain': '90', 'chanceofsnow': '0', 'chanceofthunder': '0',
            },
          ],
        },
        {
          'date': '2026-12-22',
          'maxtempC': '2',
          'mintempC': '-5',
          'avgtempC': '-1',
          'uvIndex': '1',
          'astronomy': [{'sunrise': '07:34 AM', 'sunset': '04:53 PM'}],
          'hourly': [
            {
              'time': '900', 'tempC': '0', 'FeelsLikeC': '-2', 'DewPointC': '-6', 'humidity': '50',
              'cloudcover': '70', 'precipMM': '0.0', 'pressure': '1020', 'uvIndex': '1', 'visibility': '10',
              'weatherCode': '119', 'winddirDegree': '180', 'windspeedKmph': '8', 'WindGustKmph': '16',
              'chanceofrain': '20', 'chanceofsnow': '0', 'chanceofthunder': '0',
            },
          ],
        },
      ],
    };

/// MET Norway `locationforecast/2.0/compact` 的简化样例：跨两个当地日期（Asia/Shanghai）。
Map<String, dynamic> metNoPayload() => {
      'type': 'Feature',
      'properties': {
        'meta': {'updated_at': '2026-12-21T04:15:52Z'},
        'timeseries': [
          {
            'time': '2026-12-21T02:00:00Z',
            'data': {
              'instant': {
                'details': {
                  'air_temperature': -6.0, 'cloud_area_fraction': 30.0, 'relative_humidity': 60.0,
                  'wind_from_direction': 200.0, 'wind_speed': 2.2, 'air_pressure_at_sea_level': 1026.6,
                  'dew_point_temperature': -12.0,
                },
              },
              'next_1_hours': {
                'summary': {'symbol_code': 'partlycloudy_day'},
                'details': {'precipitation_amount': 0.0},
              },
            },
          },
          {
            'time': '2026-12-21T03:00:00Z',
            'data': {
              'instant': {
                'details': {
                  'air_temperature': -2.0, 'cloud_area_fraction': 50.0, 'relative_humidity': 55.0,
                  'wind_from_direction': 190.0, 'wind_speed': 3.0, 'air_pressure_at_sea_level': 1025.8,
                },
              },
              'next_1_hours': {
                'summary': {'symbol_code': 'partlycloudy_day'},
                'details': {'precipitation_amount': 0.2, 'probability_of_precipitation': 30.0},
              },
            },
          },
          {
            'time': '2026-12-21T04:00:00Z',
            'data': {
              'instant': {
                'details': {
                  'air_temperature': 0.5, 'cloud_area_fraction': 80.0, 'relative_humidity': 55.0,
                  'wind_from_direction': 180.0, 'wind_speed': 4.0, 'wind_speed_of_gust': 7.0,
                  'air_pressure_at_sea_level': 1025.0,
                },
              },
              'next_1_hours': {
                'summary': {'symbol_code': 'rain'},
                'details': {'precipitation_amount': 1.2, 'probability_of_precipitation': 85.0},
              },
              'next_6_hours': {
                'summary': {'symbol_code': 'heavyrain'},
                'details': {'precipitation_amount': 9.9},
              },
            },
          },
          {
            'time': '2026-12-21T10:00:00Z',
            'data': {
              'instant': {
                'details': {
                  'air_temperature': 1.5, 'cloud_area_fraction': 40.0, 'relative_humidity': 50.0,
                  'wind_from_direction': 170.0, 'wind_speed': 1.0, 'air_pressure_at_sea_level': 1024.0,
                },
              },
              'next_6_hours': {
                'summary': {'symbol_code': 'cloudy'},
                'details': {'precipitation_amount': 0.0},
              },
            },
          },
          {
            'time': '2026-12-21T22:00:00Z',
            'data': {
              'instant': {
                'details': {
                  'air_temperature': -5.0, 'cloud_area_fraction': 90.0, 'relative_humidity': 70.0,
                  'wind_from_direction': 90.0, 'wind_speed': 2.0, 'air_pressure_at_sea_level': 1021.0,
                },
              },
              'next_1_hours': {
                'summary': {'symbol_code': 'snowshowers'},
                'details': {'precipitation_amount': 1.0},
              },
            },
          },
        ],
      },
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    tzdata.initializeTimeZones();
  });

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

    test('ipwho.is 是默认定位服务；失败时返回 null，不再请求其他定位服务', () async {
      final hosts = <String>[];
      final client = MockClient((req) async {
        hosts.add(req.url.host);
        return http.Response('rate limited', 429);
      });
      final geo = GeoService(client: client);
      expect(geo.ipProvider, IpGeoProvider.ipwhois);
      expect(await geo.ipLocation(), isNull);
      expect(hosts, ['ipwho.is'], reason: '只应请求用户选中的服务，不偷偷回退到其他接口');
    });

    test('ipwho.is 返回 success=false 时返回 null', () async {
      final client = MockClient((req) async => jsonResponse({'success': false, 'message': 'Reserved range'}));
      expect(await GeoService(client: client).ipLocation(), isNull);
    });

    test('定位结果缺城市名时视为失败', () async {
      final client = MockClient((req) async => jsonResponse({'success': true, 'latitude': 1.0, 'longitude': 2.0}));
      expect(await GeoService(client: client).ipLocation(), isNull);
    });

    test('切换到 ip.sb：只请求 api.ip.sb 并解析英文城市名', () async {
      final reqs = <Uri>[];
      final client = MockClient((req) async {
        reqs.add(req.url);
        return jsonResponse({
          'city': 'Linfen',
          'region': 'Shanxi',
          'country': 'China',
          'latitude': 36.088,
          'longitude': 111.519,
          'timezone': 'Asia/Shanghai',
        });
      });
      final geo = GeoService(client: client, ipProvider: IpGeoProvider.ipSb);
      final city = await geo.ipLocation();
      expect(reqs.single.host, 'api.ip.sb');
      expect(reqs.single.path, '/geoip');
      expect(city!.name, 'Linfen');
      expect(city.admin1, 'Shanxi');
      expect(city.country, 'China');
      expect(city.latitude, 36.088);
      expect(city.longitude, 111.519);
      expect(city.timezone, 'Asia/Shanghai');
      expect(city.isCurrentLocation, isTrue);
    });

    test('切换到 GeoJS：没有 city 时用 region 兜底，字符串坐标可解析', () async {
      final reqs = <Uri>[];
      final client = MockClient((req) async {
        reqs.add(req.url);
        return jsonResponse({
          'country': 'China',
          'region': 'Beijing',
          'latitude': '39.911',
          'longitude': '116.395',
          'timezone': 'Asia/Shanghai',
        });
      });
      final geo = GeoService(client: client, ipProvider: IpGeoProvider.geojs);
      final city = await geo.ipLocation();
      expect(reqs.single.host, 'get.geojs.io');
      expect(reqs.single.path, '/v1/ip/geo.json');
      expect(city!.name, 'Beijing');
      expect(city.country, 'China');
      expect(city.latitude, closeTo(39.911, 1e-9));
      expect(city.longitude, closeTo(116.395, 1e-9));
      expect(city.timezone, 'Asia/Shanghai');
      expect(city.isCurrentLocation, isTrue);
    });

    test('GeoJS 同时有 city 与 region 时优先 city', () async {
      final client = MockClient((req) async => jsonResponse({
            'city': 'Linfen',
            'region': 'Shanxi',
            'country': 'China',
            'latitude': '36.08',
            'longitude': '111.51',
            'timezone': 'Asia/Shanghai',
          }));
      final city = await GeoService(client: client, ipProvider: IpGeoProvider.geojs).ipLocation();
      expect(city!.name, 'Linfen');
      expect(city.admin1, 'Shanxi');
    });

    test('切换到 ipinfo.io：解析 loc 坐标与两位国家代码', () async {
      final reqs = <Uri>[];
      final client = MockClient((req) async {
        reqs.add(req.url);
        return jsonResponse({
          'city': 'Beijing',
          'region': 'Beijing',
          'country': 'CN',
          'loc': '39.9075,116.3972',
          'timezone': 'Asia/Shanghai',
        });
      });
      final geo = GeoService(client: client, ipProvider: IpGeoProvider.ipinfo);
      final city = await geo.ipLocation();
      expect(reqs.single.host, 'ipinfo.io');
      expect(reqs.single.path, '/json');
      expect(city!.name, 'Beijing');
      expect(city.country, 'CN');
      expect(city.latitude, closeTo(39.9075, 1e-9));
      expect(city.longitude, closeTo(116.3972, 1e-9));
      expect(city.timezone, 'Asia/Shanghai');
    });

    test('ipinfo.io 的 loc 缺失或格式错误时返回 null', () async {
      final client = MockClient((req) async => jsonResponse({'city': 'Beijing', 'loc': 'bad'}));
      expect(await GeoService(client: client, ipProvider: IpGeoProvider.ipinfo).ipLocation(), isNull);
    });

    test('切换到 ipapi.is：解析 lat / lon 字段', () async {
      final reqs = <Uri>[];
      final client = MockClient((req) async {
        reqs.add(req.url);
        return jsonResponse({
          'city': 'Beijing',
          'region': 'Beijing',
          'country': 'China',
          'lat': 39.911,
          'lon': 116.395,
          'timezone': 'Asia/Shanghai',
        });
      });
      final geo = GeoService(client: client, ipProvider: IpGeoProvider.ipapiis);
      final city = await geo.ipLocation();
      expect(reqs.single.host, 'api.ipapi.is');
      expect(city!.name, 'Beijing');
      expect(city.latitude, closeTo(39.911, 1e-9));
      expect(city.longitude, closeTo(116.395, 1e-9));
      expect(city.timezone, 'Asia/Shanghai');
    });

    test('所选定位服务返回非 200 或异常 JSON 时返回 null', () async {
      final client = MockClient((req) async => http.Response('<html>error</html>', 502));
      expect(await GeoService(client: client, ipProvider: IpGeoProvider.ipSb).ipLocation(), isNull);
      expect(await GeoService(client: client, ipProvider: IpGeoProvider.ipinfo).ipLocation(), isNull);
      expect(await GeoService(client: client, ipProvider: IpGeoProvider.ipapiis).ipLocation(), isNull);
    });

    test('AppState 会按设置切换数据源，并把城市时区传给天气服务', () async {
      SharedPreferences.setMockInitialValues({});
      const channel = MethodChannel('com.smartweathertime/native');
      final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async => null);
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final geo = FakeGeoService(location: null);
      final service = FakeWeatherService();
      final state = AppState(storage: await Storage.create(), weatherService: service, geoService: geo, enableAutoRefresh: false);
      addTearDown(state.dispose);
      await state.init();
      expect(geo.lastProvider, IpGeoProvider.ipwhois);
      await state.refreshSelected(force: true);
      expect(service.lastApi, WeatherApi.openMeteo);
      expect(service.lastTimezone, 'Asia/Shanghai', reason: '拉取天气时应把城市时区一并传给服务');

      // 关闭「优先使用系统定位」后，定位走所选的 IP 服务。
      await state.updateSettings(state.settings.copyWith(geoProvider: IpGeoProvider.ipSb, preciseLocation: false));
      await state.addCurrentLocation();
      expect(geo.lastProvider, IpGeoProvider.ipSb);
      expect(geo.deviceCalls, 0);

      // 开启「优先使用系统定位」后，定位走系统 GPS / 网络位置（精确到区县）。
      const huozhou = City(name: '霍州', admin1: '山西', country: '中国', latitude: 36.57556, longitude: 111.71861, timezone: 'Asia/Shanghai', isCurrentLocation: true);
      geo.deviceCity = huozhou;
      await state.updateSettings(state.settings.copyWith(preciseLocation: true));
      final located = await state.addCurrentLocation();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(geo.deviceCalls, 1);
      expect(located?.name, '霍州');
      expect(state.cities.where((c) => c.isCurrentLocation).single.name, '霍州');

      // 系统定位被拒绝时返回 null，并把可读原因留给界面提示。
      geo.deviceError = '未授予定位权限，无法获取当前位置';
      expect(await state.addCurrentLocation(), isNull);
      expect(state.lastLocateError, '未授予定位权限，无法获取当前位置');

      // 切换天气接口后应立刻用新接口重新拉取已添加的城市。
      service.calls = 0;
      await state.updateSettings(state.settings.copyWith(weatherApi: WeatherApi.metNorway));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(service.lastApi, WeatherApi.metNorway);
      expect(service.calls, greaterThanOrEqualTo(1));

      // 切到中国天气网时，需要把城市名与省份一并传给服务（用于解析官方 9 位城市代码）。
      await state.updateSettings(state.settings.copyWith(weatherApi: WeatherApi.weatherCn));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(service.lastApi, WeatherApi.weatherCn);
      expect(service.lastCityName, '霍州');
      expect(service.lastAdmin1, '山西');
    });
  });

  group('wttr.in 数据源', () {
    test('请求地址、请求头与解析结果', () async {
      late http.Request captured;
      final client = MockClient((req) async {
        captured = req;
        return jsonResponse(wttrPayload());
      });
      final service = WeatherService(client: client, api: WeatherApi.wttrIn);
      final data = await service.fetchWeather(39.9075, 116.3972, timezone: 'Asia/Shanghai');

      expect(captured.url.host, 'wttr.in');
      expect(captured.url.path, '/39.9075,116.3972');
      expect(captured.url.queryParameters, {'format': 'j1', 'lang': 'zh'});
      expect(captured.headers['User-Agent'], WeatherService.userAgent);

      expect(data.timezone, 'Asia/Shanghai');
      expect(data.utcOffsetSeconds, 8 * 3600);
      expect(data.air, isNull, reason: 'wttr.in 不提供空气质量');
      expect(data.minutely, isEmpty, reason: 'wttr.in 不提供分钟级降水');

      // 当前天气
      expect(data.current.temp, -5);
      expect(data.current.apparentTemp, -8);
      expect(data.current.humidity, 63);
      expect(data.current.weatherCode, 2, reason: 'WWO 146 未映射时回退为多云');
      expect(data.current.visibility, 2000);
      expect(data.current.pressure, 1027);
      expect(data.current.windSpeed, 4);
      expect(data.current.windDir, 265);
      expect(data.current.dewPoint, isNotNull);
      expect(data.current.dewPoint!, lessThan(-5));

      // 逐小时：两天共 4 个节点
      expect(data.hourly.length, 4);
      final noon = data.hourly[1];
      expect(noon.time, DateTime(2026, 12, 21, 12));
      expect(noon.temp, 1);
      expect(noon.weatherCode, 61);
      expect(noon.precip, 0.2);
      expect(noon.precipProb, 80);
      expect(noon.visibility, 10000);
      expect(noon.windSpeed, 12);
      expect(noon.isDay, isTrue);
      expect(data.hourly[0].isDay, isFalse);

      // 每日
      expect(data.daily.length, 2);
      final d0 = data.daily[0];
      expect(d0.date, DateTime(2026, 12, 21));
      expect(d0.tempMax, 1);
      expect(d0.tempMin, -7);
      expect(d0.weatherCode, 61, reason: '取最接近当地 12:00 的时段');
      expect(d0.sunrise, DateTime(2026, 12, 21, 7, 33));
      expect(d0.sunset, DateTime(2026, 12, 21, 16, 52));
      expect(d0.daylightSeconds, 9 * 3600 + 19 * 60);
      expect(d0.precipSum, closeTo(1.0, 1e-9));
      expect(d0.precipHours, 6);
      expect(d0.precipProbMax, 90);
      expect(d0.windMax, 14);
      expect(d0.gustMax, 27);
      expect(d0.windDirDominant, 220);

      final d1 = data.daily[1];
      expect(d1.date, DateTime(2026, 12, 22));
      expect(d1.weatherCode, 3);
      expect(d1.sunrise, DateTime(2026, 12, 22, 7, 34));
    });

    test('缺少城市时区时用 observation_time 推断偏移', () async {
      final client = MockClient((req) async => jsonResponse(wttrPayload()));
      final data = await WeatherService(client: client, api: WeatherApi.wttrIn).fetchWeather(39.9075, 116.3972);
      // observation_time 为 01:22 PM；若按 UTC 推断则得到 13 小时偏移，按北京时间（+8）则得到 5 或 8 小时附近。
      expect(data.utcOffsetSeconds % 900, 0);
      expect(data.timezone, 'auto');
      expect(data.current.temp, -5);
    });

    test('返回格式异常时抛出可读错误', () async {
      final client = MockClient((req) async => jsonResponse({'current_condition': []}));
      expect(
        () => WeatherService(client: client, api: WeatherApi.wttrIn).fetchWeather(39.9, 116.4),
        throwsA(isA<WeatherException>().having((e) => e.message, 'message', contains('wttr.in'))),
      );
    });

    test('遇到 429 时提示可切换其他数据源', () async {
      final client = MockClient((req) async => http.Response('Too Many Requests', 429));
      expect(
        () => WeatherService(client: client, api: WeatherApi.wttrIn).fetchWeather(39.9, 116.4),
        throwsA(isA<WeatherException>().having((e) => e.message, 'message', contains('429'))),
      );
    });
  });

  group('MET Norway 数据源', () {
    test('请求地址、请求头与解析结果', () async {
      late http.Request captured;
      final client = MockClient((req) async {
        captured = req;
        return jsonResponse(metNoPayload());
      });
      final service = WeatherService(client: client, api: WeatherApi.metNorway);
      final data = await service.fetchWeather(39.9075, 116.3972, timezone: 'Asia/Shanghai');

      expect(captured.url.host, 'api.met.no');
      expect(captured.url.path, '/weatherapi/locationforecast/2.0/compact');
      expect(captured.url.queryParameters, {'lat': '39.9075', 'lon': '116.3972'});
      expect(captured.headers['User-Agent'], WeatherService.userAgent);

      expect(data.utcOffsetSeconds, 8 * 3600);
      expect(data.air, isNull);
      expect(data.minutely, isEmpty);

      // 当前天气来自第一条时间序列（当地 10:00）
      expect(data.current.time, DateTime(2026, 12, 21, 10));
      expect(data.current.temp, -6);
      expect(data.current.apparentTemp, -6);
      expect(data.current.weatherCode, 2);
      expect(data.current.isDay, isTrue);
      expect(data.current.windSpeed, closeTo(2.2 * 3.6, 1e-9));
      expect(data.current.humidity, 60);
      expect(data.current.pressure, 1026.6);
      expect(data.current.dewPoint, -12);

      // 逐小时
      expect(data.hourly.length, 5);
      final noon = data.hourly[2];
      expect(noon.time, DateTime(2026, 12, 21, 12));
      expect(noon.temp, 0.5);
      expect(noon.weatherCode, 63);
      expect(noon.precip, 1.2);
      expect(noon.precipProb, 85);
      expect(noon.windSpeed, closeTo(14.4, 1e-9));
      expect(noon.windDir, 180);
      expect(noon.isDay, isTrue);

      // 无 next_1_hours 时退化到 next_6_hours 的 symbol_code
      final evening = data.hourly[3];
      expect(evening.time, DateTime(2026, 12, 21, 18));
      expect(evening.weatherCode, 3);
      expect(evening.precip, isNull);
      expect(evening.isDay, isFalse, reason: 'cloudy 无 _day/_night 后缀时按当地 18 点判为夜间');

      // 跨当地日期的节点
      expect(data.hourly[4].time, DateTime(2026, 12, 22, 6));
      expect(data.hourly[4].weatherCode, 85);

      // 每日聚合（最多 7 天）
      expect(data.daily.length, 2);
      final d0 = data.daily[0];
      expect(d0.date, DateTime(2026, 12, 21));
      expect(d0.tempMax, 1.5);
      expect(d0.tempMin, -6);
      expect(d0.weatherCode, 63);
      expect(d0.precipSum, closeTo(1.4, 1e-9));
      expect(d0.precipProbMax, 85);
      expect(d0.windMax, closeTo(14.4, 1e-9));
      expect(d0.gustMax, closeTo(25.2, 1e-9));
      expect(d0.windDirDominant, 180);
      expect(d0.sunrise, isNull, reason: 'MET Norway compact 不提供日出日落');

      final d1 = data.daily[1];
      expect(d1.date, DateTime(2026, 12, 22));
      expect(d1.tempMax, -5);
      expect(d1.tempMin, -5);
      expect(d1.weatherCode, 85);
      expect(d1.precipSum, closeTo(1.0, 1e-9));
    });

    test('缺少城市时区时按经度估算偏移', () async {
      final client = MockClient((req) async => jsonResponse(metNoPayload()));
      final data = await WeatherService(client: client, api: WeatherApi.metNorway).fetchWeather(39.9075, 116.3972);
      expect(data.utcOffsetSeconds, 8 * 3600);
      expect(data.timezone, 'auto');
    });

    test('返回格式异常或非 200 时抛出可读错误', () async {
      final bad = MockClient((req) async => jsonResponse({'properties': {'timeseries': []}}));
      expect(
        () => WeatherService(client: bad, api: WeatherApi.metNorway).fetchWeather(39.9, 116.4),
        throwsA(isA<WeatherException>().having((e) => e.message, 'message', contains('MET Norway'))),
      );

      final forbidden = MockClient((req) async => http.Response('Forbidden', 403));
      expect(
        () => WeatherService(client: forbidden, api: WeatherApi.metNorway).fetchWeather(39.9, 116.4),
        throwsA(isA<WeatherException>().having((e) => e.message, 'message', contains('403'))),
      );
    });
  });

  group('中国天气网数据源（weather.com.cn）', () {
    String cnFixture({DateTime? base}) {
      final wall = base ?? DateTime.now().toUtc().add(const Duration(hours: 8));
      final d0 = DateTime(wall.year, wall.month, wall.day);
      String fi(int n) {
        final d = d0.add(Duration(days: n));
        return '${d.month}/${d.day}';
      }

      return 'var cityDZ ={"weatherinfo":{"city":"霍州","cityname":"huozhou","temp":"7","tempn":"-7","weather":"多云","weathercode":"d1","weathercoden":"n1"}};'
          'var alarmDZ ={"w":[]};'
          'var dataSK ={"nameen":"huozhou","cityname":"霍州","city":"101100711","temp":"1.3","tempf":"34.3","WD":"南风","wde":"S","WS":"1级","wse":"4km\\/h","SD":"54%","sd":"54%","qy":"959","njd":"5km","time":"12:05","rain":"0","rain24h":"0","aqi":"104","aqi_pm25":"104","weather":"晴","weathere":"Sunny","weathercode":"d00","date":"12月22日(星期二)"};'
          'var dataZS ={"zs":{"date":"2026122211","uv_name":"紫外线强度指数","uv_hint":"中等","uv_des_s":"涂擦SPF大于15、PA+防晒护肤品。"},"cn":"霍州"};'
          'var fc ={"f":['
          '{"fa":"01","fb":"01","fc":"7","fd":"-7","fe":"东北风","ff":"北风","fg":"<3级","fh":"3-4级","fi":"${fi(0)}","fj":"今天"},'
          '{"fa":"00","fb":"00","fc":"8","fd":"-5","fe":"北风","ff":"北风","fg":"<3级","fh":"<3级","fi":"${fi(1)}","fj":"明天"},'
          '{"fa":"07","fb":"07","fc":"6","fd":"-8","fe":"西北风","ff":"北风","fg":"<3级","fh":"3-4级","fi":"${fi(2)}","fj":"后天"},'
          '{"fa":"04","fb":"04","fc":"0","fd":"-14","fe":"北风","ff":"西北风","fg":"<3级","fh":"<3级","fi":"${fi(3)}","fj":"星期X"},'
          '{"fa":"14","fb":"14","fc":"0","fd":"-13","fe":"北风","ff":"东北风","fg":"<3级","fh":"<3级","fi":"${fi(4)}","fj":"星期Y"}'
          ']};';
    }

    test('城市代码搜索、请求头、实况 / 5 天预报 / 中国标准 AQI 解析', () async {
      final requests = <http.Request>[];
      final client = MockClient((req) async {
        requests.add(req);
        if (req.url.host == 'toy1.weather.com.cn') {
          return http.Response.bytes(
            utf8.encode(
              '([{"ref":"101100711001~shanxi~白龙镇~bailongzhen~霍州~huozhou~0357~31400~shanxi~山西"},'
              '{"ref":"101100711~shanxi~霍州~Huozhou~霍州~Huozhou~357~31400~HZ~山西"},'
              '{"ref":"101010100~beijing~北京~Beijing~北京~Beijing~10~100000~BJ~北京"}])',
            ),
            200,
          );
        }
        return http.Response.bytes(utf8.encode(cnFixture()), 200, headers: {'content-type': 'text/html'});
      });
      final service = WeatherService(client: client, api: WeatherApi.weatherCn);
      final data = await service.fetchWeather(36.57556, 111.71861, timezone: 'Asia/Shanghai', cityName: '霍州', admin1: '山西省');

      // 搜索请求：带缓存击穿参数、Referer 与可识别的 User-Agent
      final search = requests.firstWhere((r) => r.url.host == 'toy1.weather.com.cn');
      expect(search.url.path, '/search');
      expect(search.url.queryParameters['cityname'], '霍州');
      expect(search.url.queryParameters['_'], isNotEmpty);
      expect(search.headers['Referer'], 'https://www.weather.com.cn/');
      expect(search.headers['User-Agent'], WeatherService.userAgent);

      // 省去 12 位乡镇代码，选中 9 位城市代码 101100711
      final indexReq = requests.last;
      expect(indexReq.url.host, 'd1.weather.com.cn');
      expect(indexReq.url.path, '/weather_index/101100711.html');
      expect(indexReq.headers['Referer'], 'https://www.weather.com.cn/');
      expect(indexReq.headers['User-Agent'], WeatherService.userAgent);

      expect(data.utcOffsetSeconds, 8 * 3600);
      expect(data.timezone, 'Asia/Shanghai');
      expect(data.hourly, isEmpty);
      expect(data.minutely, isEmpty);

      // 实况
      final cur = data.current;
      expect(cur.temp, 1.3);
      expect(cur.apparentTemp, 1.3);
      expect(cur.humidity, 54);
      expect(cur.weatherCode, 0);
      expect(cur.label, '晴');
      expect(cur.isDay, isTrue);
      expect(cur.precip, 0);
      expect(cur.pressure, 959);
      expect(cur.windSpeed, 4);
      expect(cur.windDir, 180);
      expect(cur.visibility, 5000);
      expect(cur.uvIndex, 4, reason: '紫外线指数由生活指数「中等」换算而来');

      // 中国标准 AQI 单独存放，不误标为美国标准
      expect(data.air, isNotNull);
      expect(data.air!.cnAqi, 104);
      expect(data.air!.usAqi, isNull);
      expect(data.air!.pm25, 104);
      expect(data.air!.pm10, isNull);
      expect(data.air!.isEmpty, isFalse);

      // 5 天预报
      expect(data.daily, hasLength(5));
      final wall = DateTime.now().toUtc().add(const Duration(hours: 8));
      final today = DateTime(wall.year, wall.month, wall.day);
      final d0 = data.daily[0];
      expect(d0.date, today);
      expect(d0.weatherCode, 2);
      expect(d0.tempMax, 7);
      expect(d0.tempMin, -7);
      expect(d0.windDirDominant, 45);
      expect(d0.windMax, 20, reason: '3-4 级风取最大 4 级 → 约 20 km/h（蒲福风级下限）');
      expect(d0.uvMax, 4);
      expect(d0.sunrise, isNull);
      expect(data.daily[1].date, today.add(const Duration(days: 1)));
      expect(data.daily[1].weatherCode, 0);
      expect(data.daily[1].tempMax, 8);
      expect(data.daily[2].weatherCode, 61, reason: '图标 07 → 小雨');
      expect(data.daily[3].weatherCode, 95, reason: '图标 04 → 雷阵雨');
      expect(data.daily[4].weatherCode, 71, reason: '图标 14 → 小雪');
    });

    test('城市名带「市」后缀时也能匹配，并按省份消歧、缓存搜索结果', () async {
      final searchQueries = <String>[];
      final indexPaths = <String>[];
      final client = MockClient((req) async {
        if (req.url.host == 'toy1.weather.com.cn') {
          searchQueries.add(req.url.queryParameters['cityname'] ?? '');
          return http.Response.bytes(
            utf8.encode(
              '([{"ref":"101010300~beijing~朝阳~Chaoyang~北京~beijing~10~100020~CY~北京"},'
              '{"ref":"101071201~liaoning~朝阳~Chaoyang~朝阳~chaoyang~421~122000~CY~辽宁"},'
              '{"ref":"101071201001~liaoning~北票~beipiao~朝阳~chaoyang~421~122000~BP~辽宁"}])',
            ),
            200,
          );
        }
        indexPaths.add(req.url.path);
        return http.Response.bytes(utf8.encode(cnFixture()), 200);
      });
      final service = WeatherService(client: client, api: WeatherApi.weatherCn)..api = WeatherApi.weatherCn;

      // 第一次：带「市」后缀也能匹配到「朝阳」，并按「辽宁省」选中辽宁朝阳（而非北京朝阳）
      await service.fetchWeather(41.57, 120.45, timezone: 'Asia/Shanghai', cityName: '朝阳市', admin1: '辽宁省');
      expect(searchQueries, ['朝阳市']);
      expect(indexPaths.last, '/weather_index/101071201.html');

      // 第二次：同省同城（即使写法不同，去掉后缀后相同）直接命中缓存，不再请求搜索接口
      await service.fetchWeather(41.57, 120.45, timezone: 'Asia/Shanghai', cityName: '朝阳', admin1: '辽宁省');
      expect(searchQueries, ['朝阳市'], reason: '城市代码应按「去后缀城市名|省份」缓存');
      expect(indexPaths, ['/weather_index/101071201.html', '/weather_index/101071201.html']);
    });

    test('未收录城市、缺少城市名与接口异常时给出可读错误', () async {
      var networkCalls = 0;
      final empty = MockClient((req) async {
        networkCalls++;
        return http.Response('()', 200);
      });
      // 缺少城市名：不发起网络请求
      expect(
        () => WeatherService(client: empty, api: WeatherApi.weatherCn).fetchWeather(39.9, 116.4),
        throwsA(isA<WeatherException>().having((e) => e.message, 'message', contains('需要城市名称'))),
      );
      expect(networkCalls, 0);

      // 搜索无结果
      expect(
        () => WeatherService(client: empty, api: WeatherApi.weatherCn).fetchWeather(39.9, 116.4, cityName: '不存在的地名', admin1: '山西省'),
        throwsA(isA<WeatherException>().having((e) => e.message, 'message', contains('暂未收录'))),
      );

      // 非 200 / 格式异常
      final forbidden = MockClient((req) async {
        if (req.url.host == 'toy1.weather.com.cn') {
          return http.Response.bytes(utf8.encode('([{"ref":"101100711~shanxi~霍州~Huozhou~霍州~Huozhou~357~31400~HZ~山西"}])'), 200);
        }
        return http.Response('Forbidden', 403);
      });
      expect(
        () => WeatherService(client: forbidden, api: WeatherApi.weatherCn).fetchWeather(36.5, 111.7, cityName: '霍州', admin1: '山西'),
        throwsA(isA<WeatherException>().having((e) => e.message, 'message', contains('403'))),
      );

      final badBody = MockClient((req) async {
        if (req.url.host == 'toy1.weather.com.cn') {
          return http.Response.bytes(utf8.encode('([{"ref":"101100711~shanxi~霍州~Huozhou~霍州~Huozhou~357~31400~HZ~山西"}])'), 200);
        }
        return http.Response('var foo = 1;', 200);
      });
      expect(
        () => WeatherService(client: badBody, api: WeatherApi.weatherCn).fetchWeather(36.5, 111.7, cityName: '霍州', admin1: '山西'),
        throwsA(isA<WeatherException>().having((e) => e.message, 'message', contains('数据格式异常'))),
      );
    });

    test('天气现象文字 / 图标代码 / 风向映射', () {
      expect(weatherCnTextToWmo('晴'), 0);
      expect(weatherCnTextToWmo('晴间多云'), 1);
      expect(weatherCnTextToWmo('多云'), 2);
      expect(weatherCnTextToWmo('阴'), 3);
      expect(weatherCnTextToWmo('雾'), 45);
      expect(weatherCnTextToWmo('霾'), 45);
      expect(weatherCnTextToWmo('小雨'), 61);
      expect(weatherCnTextToWmo('中雨'), 63);
      expect(weatherCnTextToWmo('大雨'), 65);
      expect(weatherCnTextToWmo('暴雨'), 65);
      expect(weatherCnTextToWmo('阵雨'), 80);
      expect(weatherCnTextToWmo('雷阵雨'), 95);
      expect(weatherCnTextToWmo('雷阵雨伴有冰雹'), 96);
      expect(weatherCnTextToWmo('雨夹雪'), 66);
      expect(weatherCnTextToWmo('小雪'), 71);
      expect(weatherCnTextToWmo('中雪'), 73);
      expect(weatherCnTextToWmo('大雪'), 75);
      expect(weatherCnTextToWmo(''), 2);
      expect(weatherCnTextToWmo(null), 2);

      expect(weatherCnIconToWmo('00'), 0);
      expect(weatherCnIconToWmo('d00'), 0);
      expect(weatherCnIconToWmo('n01'), 2);
      expect(weatherCnIconToWmo('01'), 2);
      expect(weatherCnIconToWmo('02'), 3);
      expect(weatherCnIconToWmo('03'), 80);
      expect(weatherCnIconToWmo('04'), 95);
      expect(weatherCnIconToWmo('06'), 66);
      expect(weatherCnIconToWmo('07'), 61);
      expect(weatherCnIconToWmo('09'), 65);
      expect(weatherCnIconToWmo('14'), 71);
      expect(weatherCnIconToWmo('16'), 75);
      expect(weatherCnIconToWmo('18'), 45);
      expect(weatherCnIconToWmo('53'), 45);
      expect(weatherCnIconToWmo('xx'), 2);
      expect(weatherCnIconToWmo(null), 2);

      expect(windCnToDegrees('北风'), 0);
      expect(windCnToDegrees('东北风转北风'), 45);
      expect(windCnToDegrees('东风'), 90);
      expect(windCnToDegrees('南风'), 180);
      expect(windCnToDegrees('西南风'), 225);
      expect(windCnToDegrees('西风'), 270);
      expect(windCnToDegrees('西北风'), 315);
      expect(windCnToDegrees(null), isNull);
      expect(windCnToDegrees('未知'), isNull);
    });
  });

  group('天气码映射与数据源枚举', () {
    test('WWO → WMO 常见天气码', () {
      expect(wwoToWmo(113), 0);
      expect(wwoToWmo(116), 2);
      expect(wwoToWmo(119), 3);
      expect(wwoToWmo(122), 3);
      expect(wwoToWmo(143), 45);
      expect(wwoToWmo(260), 48);
      expect(wwoToWmo(200), 95);
      expect(wwoToWmo(296), 61);
      expect(wwoToWmo(302), 63);
      expect(wwoToWmo(308), 65);
      expect(wwoToWmo(311), 66);
      expect(wwoToWmo(371), 86);
      expect(wwoToWmo(392), 95);
      expect(wwoToWmo(353), 80);
      expect(wwoToWmo(359), 82);
      expect(wwoToWmo(179), 85);
      expect(wwoToWmo(999), 2);
      expect(wwoToWmo(null), 2);
    });

    test('MET Norway symbol_code → WMO', () {
      expect(metSymbolToWmo('clearsky_day'), 0);
      expect(metSymbolToWmo('clearsky_night'), 0);
      expect(metSymbolToWmo('fair_day'), 1);
      expect(metSymbolToWmo('partlycloudy_day'), 2);
      expect(metSymbolToWmo('cloudy'), 3);
      expect(metSymbolToWmo('fog'), 45);
      expect(metSymbolToWmo('lightdrizzle'), 53);
      expect(metSymbolToWmo('lightrain'), 61);
      expect(metSymbolToWmo('rain'), 63);
      expect(metSymbolToWmo('heavyrain'), 65);
      expect(metSymbolToWmo('rainshowers_day'), 81);
      expect(metSymbolToWmo('lightrainshowers_day'), 80);
      expect(metSymbolToWmo('heavyrainshowers_night'), 82);
      expect(metSymbolToWmo('lightsnow'), 71);
      expect(metSymbolToWmo('snow'), 73);
      expect(metSymbolToWmo('heavysnow'), 75);
      expect(metSymbolToWmo('snowshowers_day'), 85);
      expect(metSymbolToWmo('heavy snowshowers_night'), 86);
      expect(metSymbolToWmo('sleet'), 66);
      expect(metSymbolToWmo('heavysleet'), 67);
      expect(metSymbolToWmo('rainandthunder'), 95);
      expect(metSymbolToWmo('unknown_code'), 2);
    });

    test('枚举 id 往返与未知值回退默认项', () {
      for (final api in WeatherApi.values) {
        expect(WeatherApi.fromId(api.id), api);
      }
      expect(WeatherApi.fromId(null), WeatherApi.openMeteo);
      expect(WeatherApi.fromId('not-exists'), WeatherApi.openMeteo);
      expect(WeatherApi.values.every((a) => a.host.isNotEmpty && a.attribution.contains('数据来源')), isTrue);
      expect(WeatherApi.openMeteo.hasAirQuality, isTrue);
      expect(WeatherApi.wttrIn.hasAirQuality, isFalse);
      expect(WeatherApi.metNorway.hasMinutely, isFalse);
      expect(WeatherApi.weatherCn.hasAirQuality, isTrue);
      expect(WeatherApi.weatherCn.hasMinutely, isFalse);
      expect(WeatherApi.weatherCn.hasSunrise, isFalse);
      expect(WeatherApi.weatherCn.supportsNativeBackgroundRefresh, isFalse);
      expect(WeatherApi.weatherCn.description.contains('中国气象局'), isTrue);

      for (final p in IpGeoProvider.values) {
        expect(IpGeoProvider.fromId(p.id), p);
        expect(p.endpoint.startsWith('https://'), isTrue);
      }
      expect(IpGeoProvider.fromId(null), IpGeoProvider.ipwhois);
      expect(IpGeoProvider.fromId('nope'), IpGeoProvider.ipwhois);
    });

    test('AppSettings 的 weatherApi / geoProvider 可序列化往返，旧数据回退默认值', () {
      const s = AppSettings(weatherApi: WeatherApi.wttrIn, geoProvider: IpGeoProvider.geojs);
      final restored = AppSettings.fromJson(s.toJson());
      expect(restored.weatherApi, WeatherApi.wttrIn);
      expect(restored.geoProvider, IpGeoProvider.geojs);

      final legacy = AppSettings.fromJson(const {'tempUnit': 'celsius'});
      expect(legacy.weatherApi, WeatherApi.openMeteo);
      expect(legacy.geoProvider, IpGeoProvider.ipwhois);
      expect(legacy.preciseLocation, isTrue, reason: '默认优先使用系统定位');
      expect(AppSettings.fromJson(s.copyWith(preciseLocation: false).toJson()).preciseLocation, isFalse);
    });
  });

  group('系统定位与中文城市搜索（v1.3.0）', () {
    Map<String, dynamic> openMeteoHuozhou() => {
          'results': [
            {
              'id': 1806624,
              'name': 'Huozhou',
              'latitude': 36.57556,
              'longitude': 111.71861,
              'timezone': 'Asia/Shanghai',
              'country': '中国',
              'admin1': '山西',
              'admin2': '临汾市',
            },
            {
              'id': 8368839,
              'name': '获州',
              'latitude': 29.66494,
              'longitude': 119.60724,
              'timezone': 'Asia/Shanghai',
              'country': '中国',
              'admin1': '浙江',
            },
          ],
        };

    test('搜索「霍州」：Open-Meteo 直接搜不到时转拼音重试，并用中文名展示', () async {
      final names = <String>[];
      final client = MockClient((req) async {
        final name = req.url.queryParameters['name'] ?? '';
        names.add(name);
        if (name == '霍州') return jsonResponse({'generationtime_ms': 0.1});
        if (name == 'huozhou') return jsonResponse(openMeteoHuozhou());
        return jsonResponse({});
      });
      final cities = await GeoService(client: client).search('霍州');
      expect(names, ['霍州', 'huozhou']);
      expect(cities, isNotEmpty);
      expect(cities.first.name, '霍州');
      expect(cities.first.admin1, '山西');
      expect(cities.first.country, '中国');
      expect(cities.first.latitude, closeTo(36.57556, 1e-9));
      expect(cities.first.longitude, closeTo(111.71861, 1e-9));
      expect(cities.first.timezone, 'Asia/Shanghai');
      expect(cities.first.isCurrentLocation, isFalse);
    });

    test('搜索「霍州市」：去掉行政后缀再转拼音', () async {
      final names = <String>[];
      final client = MockClient((req) async {
        final name = req.url.queryParameters['name'] ?? '';
        names.add(name);
        return name == 'huozhou' ? jsonResponse(openMeteoHuozhou()) : jsonResponse({});
      });
      final cities = await GeoService(client: client).search('霍州市');
      expect(names, ['霍州市', 'huozhou']);
      expect(cities.first.name, '霍州');
    });

    test('直接搜到结果时不触发拼音兜底；英文查询失败也不兜底', () async {
      var requests = 0;
      final client = MockClient((req) async {
        requests++;
        return jsonResponse({
          'results': [
            {'id': 1, 'name': '临汾', 'latitude': 36.08, 'longitude': 111.51, 'country': '中国', 'admin1': '山西', 'timezone': 'Asia/Shanghai'},
          ],
        });
      });
      final direct = await GeoService(client: client).search('临汾');
      expect(requests, 1);
      expect(direct.first.name, '临汾');

      requests = 0;
      final empty = MockClient((req) async {
        requests++;
        return jsonResponse({});
      });
      expect(await GeoService(client: empty).search('Nowhereville'), isEmpty);
      expect(requests, 1);
    });

    test('逆地理编码：县级市优先用 locality（霍州市 → 霍州 · 山西 · 中国）', () async {
      late Uri captured;
      final client = MockClient((req) async {
        captured = req.url;
        return jsonResponse({
          'latitude': 36.57556,
          'longitude': 111.71861,
          'countryName': '中华人民共和国',
          'countryCode': 'CN',
          'principalSubdivision': '山西省',
          'city': '临汾市',
          'locality': '霍州市',
        });
      });
      final city = await GeoService(client: client).reverseGeocode(36.57556, 111.71861);
      expect(captured.host, 'api.bigdatacloud.net');
      expect(captured.path, '/data/reverse-geocode-client');
      expect(captured.queryParameters['latitude'], '36.57556');
      expect(captured.queryParameters['longitude'], '111.71861');
      expect(captured.queryParameters['localityLanguage'], 'zh');
      expect(city!.name, '霍州');
      expect(city.admin1, '山西');
      expect(city.country, '中国');
      expect(city.timezone, 'Asia/Shanghai');
      expect(city.isCurrentLocation, isTrue);
    });

    test('逆地理编码：直辖市用 city 而非区名（北京 · 不重复省名）', () async {
      final client = MockClient((req) async => jsonResponse({
            'countryName': '中华人民共和国',
            'countryCode': 'CN',
            'principalSubdivision': '北京市',
            'city': '北京市',
            'locality': '朝阳区',
          }));
      final city = await GeoService(client: client).reverseGeocode(39.92, 116.44);
      expect(city!.name, '北京');
      expect(city.admin1, '');
      expect(city.country, '中国');
    });

    test('逆地理编码：县也优先于地级市；境外地址回退 auto 时区', () async {
      final cn = MockClient((req) async => jsonResponse({
            'countryName': '中华人民共和国',
            'countryCode': 'CN',
            'principalSubdivision': '山西省',
            'city': '临汾市',
            'locality': '洪洞县',
          }));
      final city = await GeoService(client: cn).reverseGeocode(36.25, 111.67);
      expect(city!.name, '洪洞');
      expect(city.admin1, '山西');

      final jp = MockClient((req) async => jsonResponse({
            'countryName': '日本',
            'countryCode': 'JP',
            'principalSubdivision': '東京都',
            'city': '東京',
            'locality': '千代田区',
          }));
      final tokyo = await GeoService(client: jp).reverseGeocode(35.68, 139.76);
      expect(tokyo!.name, '東京');
      expect(tokyo.country, '日本');
      expect(tokyo.timezone, 'auto');
    });

    test('deviceLocation：注入的系统坐标 + 逆地理编码得到霍州', () async {
      final hosts = <String>[];
      final client = MockClient((req) async {
        hosts.add(req.url.host);
        return jsonResponse({
          'countryName': '中华人民共和国',
          'countryCode': 'CN',
          'principalSubdivision': '山西省',
          'city': '临汾市',
          'locality': '霍州市',
        });
      });
      final geo = GeoService(
        client: client,
        ipProvider: IpGeoProvider.ipinfo,
        devicePositionFetcher: () async => (latitude: 36.57556, longitude: 111.71861),
      );
      final city = await geo.deviceLocation();
      expect(hosts, ['api.bigdatacloud.net'], reason: '系统定位成功时不应再请求任何 IP 定位服务');
      expect(city!.name, '霍州');
      expect(city.admin1, '山西');
      expect(city.country, '中国');
      expect(city.latitude, closeTo(36.57556, 1e-9));
      expect(city.isCurrentLocation, isTrue);
      expect(geo.lastError, isNull);
    });

    test('deviceLocation：定位失败时返回 null 并保留可读原因', () async {
      final client = MockClient((req) async => jsonResponse({}));
      final denied = GeoService(
        client: client,
        devicePositionFetcher: () async => throw LocateException('未授予定位权限，无法获取当前位置'),
      );
      expect(await denied.deviceLocation(), isNull);
      expect(denied.lastError, '未授予定位权限，无法获取当前位置');

      final nullPos = GeoService(client: client, devicePositionFetcher: () async => null);
      expect(await nullPos.deviceLocation(), isNull);
      expect(nullPos.lastError, isNotNull);

      final outOfRange = GeoService(client: client, devicePositionFetcher: () async => (latitude: 200.0, longitude: 0.0));
      expect(await outOfRange.deviceLocation(), isNull);
      expect(outOfRange.lastError, isNotNull);
    });

    test('deviceLocation：逆地理编码失败时不阻塞定位，退化为通用名称', () async {
      final broken = MockClient((req) async => http.Response('error', 502));
      final geo = GeoService(
        client: broken,
        devicePositionFetcher: () async => (latitude: 36.57556, longitude: 111.71861),
      );
      final city = await geo.deviceLocation();
      expect(city!.name, '当前位置');
      expect(city.latitude, closeTo(36.57556, 1e-9));
      expect(city.longitude, closeTo(111.71861, 1e-9));
      expect(city.timezone, 'auto');
      expect(city.isCurrentLocation, isTrue);
    });
  });

  group('日程提醒与计时器原生协同（v1.4.0）', () {
    test('CalendarEvent 提醒时间计算、标签与 JSON 往返', () {
      const e = CalendarEvent(id: 'e1', title: '接孩子', date: '2026-12-21', minutes: 16 * 60 + 30, remindBefore: 15);
      expect(e.remindAt, DateTime(2026, 12, 21, 16, 15));
      expect(e.remindLabel, '提前 15 分钟');
      expect(e.toJson()['remindBefore'], 15);
      final restored = CalendarEvent.fromJson(Map<String, dynamic>.from(e.toJson()));
      expect(restored.remindBefore, 15);
      expect(restored.remindAt, DateTime(2026, 12, 21, 16, 15));

      expect(eventRemindLabel(null), '不提醒');
      expect(eventRemindLabel(0), '准时提醒');
      expect(eventRemindLabel(5), '提前 5 分钟');
      expect(eventRemindLabel(60), '提前 1 小时');

      // 准时提醒：触发时刻就是日程时间
      const onTime = CalendarEvent(id: 'e2', title: '开会', date: '2026-12-21', minutes: 9 * 60, remindBefore: 0);
      expect(onTime.remindAt, DateTime(2026, 12, 21, 9, 0));

      // 全天事件 / 未设置提醒：不触发
      const allDay = CalendarEvent(id: 'e3', title: '纪念日', date: '2026-12-21', remindBefore: 0);
      expect(allDay.remindAt, isNull);
      const none = CalendarEvent(id: 'e4', title: '无提醒', date: '2026-12-21', minutes: 600);
      expect(none.remindAt, isNull);

      // 旧数据没有 remindBefore 字段时安全回退为不提醒；copyWith 可清除提醒
      final legacy = CalendarEvent.fromJson({'id': 'old', 'title': '旧日程', 'date': '2026-12-21', 'minutes': 600});
      expect(legacy.remindBefore, isNull);
      expect(legacy.remindAt, isNull);
      expect(e.copyWith(title: '改名').remindBefore, 15);
      expect(e.copyWith(clearRemind: true).remindBefore, isNull);
      expect(e.copyWith(clearTime: true).remindAt, isNull);
      expect(kEventRemindOptions, containsAll(<int?>[null, 0, 5, 15, 30, 60]));
    });

    test('AppState 把未来日程提醒同步给原生，删除后同步为空', () async {
      SharedPreferences.setMockInitialValues({});
      const channel = MethodChannel('com.smartweathertime/native');
      final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return true;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final state = AppState(storage: await Storage.create(), weatherService: FakeWeatherService(), geoService: FakeGeoService(), enableAutoRefresh: false);
      addTearDown(state.dispose);
      await state.init();
      calls.clear();

      final future = DateTime.now().add(const Duration(hours: 3));
      final e = CalendarEvent(
        id: 'evt-future',
        title: '取快递',
        date: dateKey(future),
        minutes: future.hour * 60 + future.minute,
        note: '丰巢柜',
        remindBefore: 15,
      );
      await state.addEvent(e);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      final sync = calls.lastWhere((c) => c.method == 'syncEventReminders');
      final list = jsonDecode((sync.arguments as Map)['events'] as String) as List;
      expect(list, hasLength(1));
      final item = Map<String, dynamic>.from(list.first as Map);
      expect(item['id'], 'evt-future');
      expect(item['title'], '取快递');
      expect(item['triggerAt'], e.remindAt!.millisecondsSinceEpoch);
      expect(item['timeLabel'], e.timeLabel);
      expect(item['detail'], contains('丰巢柜'));
      expect(item['remindLabel'], '提前 15 分钟');

      // 改为「不提醒」后，原生侧不再保留该提醒
      await state.updateEvent(e.copyWith(clearRemind: true));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      final sync2 = calls.lastWhere((c) => c.method == 'syncEventReminders');
      expect(jsonDecode((sync2.arguments as Map)['events'] as String), isEmpty);

      // 已过期的提醒不会同步
      final past = DateTime.now().subtract(const Duration(hours: 2));
      await state.updateEvent(e.copyWith(date: dateKey(past), minutes: past.hour * 60 + past.minute, remindBefore: 0));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      final sync3 = calls.lastWhere((c) => c.method == 'syncEventReminders');
      expect(jsonDecode((sync3.arguments as Map)['events'] as String), isEmpty);

      // 删除事件也会重新同步
      await state.addEvent(e);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await state.deleteEvent(e.id);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      final sync4 = calls.lastWhere((c) => c.method == 'syncEventReminders');
      expect(jsonDecode((sync4.arguments as Map)['events'] as String), isEmpty);
    });

    test('NativeBridge：计时器调度 / 取消 / 读取快照与日程提醒同步透传', () async {
      const channel = MethodChannel('com.smartweathertime/native');
      final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        if (call.method == 'getTimer') return '{"id":"smartweathertime-timer","endAt":123}';
        if (call.method == 'getStatus') return <String, dynamic>{'overlayAllowed': true};
        return true;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      NativeBridge.debugOverrideSupported = true;
      addTearDown(() => NativeBridge.debugOverrideSupported = null);

      await NativeBridge.scheduleTimer(id: 'smartweathertime-timer', endAtMs: 1766300000000, totalSeconds: 300, label: '5 分钟');
      final schedule = calls.lastWhere((c) => c.method == 'scheduleTimer');
      expect((schedule.arguments as Map)['id'], 'smartweathertime-timer');
      expect((schedule.arguments as Map)['endAt'], 1766300000000);
      expect((schedule.arguments as Map)['totalSeconds'], 300);
      expect((schedule.arguments as Map)['label'], '5 分钟');

      expect(await NativeBridge.getTimer(), '{"id":"smartweathertime-timer","endAt":123}');
      await NativeBridge.cancelTimer();
      expect(calls.any((c) => c.method == 'cancelTimer'), isTrue);

      await NativeBridge.syncEventReminders('[{"id":"e1"}]');
      final sync = calls.lastWhere((c) => c.method == 'syncEventReminders');
      expect((sync.arguments as Map)['events'], '[{"id":"e1"}]');

      await NativeBridge.openOverlaySettings();
      expect(calls.any((c) => c.method == 'openOverlaySettings'), isTrue);

      final status = await NativeBridge.getStatus();
      expect(status?.overlayAllowed, isTrue);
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