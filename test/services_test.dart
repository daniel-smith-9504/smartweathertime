import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartweathertime/models/app_settings.dart';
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

      await state.updateSettings(state.settings.copyWith(geoProvider: IpGeoProvider.ipSb));
      await state.addCurrentLocation();
      expect(geo.lastProvider, IpGeoProvider.ipSb);

      // 切换天气接口后应立刻用新接口重新拉取已添加的城市。
      service.calls = 0;
      await state.updateSettings(state.settings.copyWith(weatherApi: WeatherApi.metNorway));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(service.lastApi, WeatherApi.metNorway);
      expect(service.calls, greaterThanOrEqualTo(1));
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