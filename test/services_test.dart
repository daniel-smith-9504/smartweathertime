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
    'wind_gusts_10m': [10.0, 12.0, 14.0],
    'pressure_msl': [1029.5, 1030.0, 1030.4],
    'rain': [0, 0, 0.1],
    'showers': [0, 0, 0.1],
    'snowfall': [0, 0, 0],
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
    'sunshine_duration': [30000, 30600],
    'relative_humidity_2m_mean': [48, 51],
    'relative_humidity_2m_max': [58, 62],
    'relative_humidity_2m_min': [36, 39],
    'dew_point_2m_mean': [-12.5, -11.8],
    'dew_point_2m_max': [-9.0, -8.5],
    'dew_point_2m_min': [-15.0, -14.5],
    'pressure_msl_mean': [1029.8, 1028.4],
    'pressure_msl_max': [1031.6, 1030.0],
    'pressure_msl_min': [1028.2, 1026.8],
    'cloud_cover_mean': [18, 26],
    'cloud_cover_max': [42, 55],
    'cloud_cover_min': [0, 4],
    'visibility_mean': [18500, 17300],
    'visibility_max': [22000, 21000],
    'visibility_min': [15000, 13000],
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
    'olive_pollen': null,
    'ragweed_pollen': null,
  },
  'hourly': {
    'time': ['2026-12-20T20:00', '2026-12-20T21:00'],
    'us_aqi': [230, 238],
    'european_aqi': [105, 110],
    'pm10': [190, 199],
    'pm2_5': [188, 196],
    'carbon_monoxide': [5300, 5397],
    'nitrogen_dioxide': [68, 71],
    'sulphur_dioxide': [45, 47],
    'ozone': [1, 0],
    'alder_pollen': [7, 8],
    'birch_pollen': [null, null],
    'grass_pollen': [null, null],
    'mugwort_pollen': [null, null],
    'olive_pollen': [null, 3],
    'ragweed_pollen': [null, null],
  },
};

http.Response jsonResponse(Object body, {int status = 200}) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

/// 小米天气 `weather/all` 的简化真实样例（2026-12-22 霍州，structure 与字段名同 Breezy ChinaForecastResult）。
Map<String, dynamic> chinaAllPayload() => {
  'current': {
    'feelsLike': {'unit': '℃', 'value': '2'},
    'humidity': {'unit': '%', 'value': '54'},
    'pressure': {'unit': 'hPa', 'value': '959'},
    'pubTime': '2026-12-22T12:54:14+08:00',
    'temperature': {'unit': '℃', 'value': '2'},
    'uvIndex': '2',
    'visibility': {'unit': 'km', 'value': ''},
    'weather': '2',
    'wind': {
      'direction': {'unit': '°', 'value': '54.0'},
      'speed': {'unit': 'km/h', 'value': '3.0'},
    },
  },
  'forecastDaily': {
    'pubTime': '2026-12-22T12:00:00+08:00',
    'weather': {
      'value': [
        {'from': '2', 'to': '1'},
        {'from': '7', 'to': '7'},
        {'from': '0', 'to': '0'},
      ],
    },
    'temperature': {
      'value': [
        {'from': '7', 'to': '-7'},
        {'from': '8', 'to': '-6'},
        {'from': '9', 'to': '-5'},
      ],
    },
    'precipitationProbability': {
      'value': ['0', '20', '5'],
    },
    'wind': {
      'speed': {
        'value': [
          {'from': '12.0', 'to': '5.0'},
          {'from': '10.0', 'to': '4.0'},
          {'from': '8.0', 'to': '3.0'},
        ],
      },
      'direction': {
        'value': [
          {'from': '54.0', 'to': '54.0'},
          {'from': '60.0', 'to': '60.0'},
          {'from': '90.0', 'to': '90.0'},
        ],
      },
    },
    'sunRiseSet': {
      'value': [
        {
          'from': '2026-12-22T07:42:00+08:00',
          'to': '2026-12-22T17:21:00+08:00',
        },
        {
          'from': '2026-12-23T07:43:00+08:00',
          'to': '2026-12-23T17:22:00+08:00',
        },
        {
          'from': '2026-12-24T07:43:00+08:00',
          'to': '2026-12-24T17:22:00+08:00',
        },
      ],
    },
  },
  'forecastHourly': {
    'temperature': {
      'pubTime': '2026-12-22T13:00:00+08:00',
      'value': [2, 4, 5],
    },
    'weather': {
      'value': ['1', '2', '0'],
    },
    'wind': {
      'value': [
        {
          'datetime': '2026-12-22T13:00:00.000+08:00',
          'direction': '242.01',
          'speed': '4.53',
        },
        {
          'datetime': '2026-12-22T14:00:00.000+08:00',
          'direction': '180.0',
          'speed': '6.2',
        },
        {
          'datetime': '2026-12-22T15:00:00.000+08:00',
          'direction': '90.0',
          'speed': '3.1',
        },
      ],
    },
  },
  'aqi': {
    'aqi': '120',
    'co': '1.4',
    'no2': '23',
    'o3': '38',
    'pm10': '110',
    'pm25': '81',
    'so2': '9',
    'src': '中国环境监测总站',
    'status': 0,
  },
  'alerts': [
    {
      'alertId': '101100711202612221100',
      'type': '1006',
      'level': '黄色',
      'title': '霍州市气象台发布大风黄色预警信号',
      'detail': '预计未来 12 小时内霍州市部分乡镇将出现 7 级以上大风，请注意防范。',
      'pubTime': '2026-12-22T11:00:00+08:00',
    },
  ],
};

/// 小米天气未来 2 小时逐分钟降水样例（120 个值，单位 mm/min）。
Map<String, dynamic> chinaMinutelyPayload() => {
  'precipitation': {
    'pubTime': '2026-12-22T12:58:06+08:00',
    'value': List<num>.generate(
      120,
      (i) => i >= 15 && i < 30 ? 0.1 : (i >= 30 && i < 45 ? 0.2 : 0),
    ),
  },
  'status': 0,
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
      expect(q['forecast_days'], '16');
      expect(q['current'], contains('temperature_2m'));
      expect(q['current'], contains('apparent_temperature'));
      expect(q['current'], contains('wind_speed_10m'));
      expect(q['current'], contains('uv_index'));
      expect(q['current'], contains('visibility'));
      expect(q['hourly'], contains('precipitation_probability'));
      expect(q['hourly'], contains('wind_speed_10m'));
      expect(q['hourly'], contains('wind_gusts_10m'));
      expect(q['hourly'], contains('pressure_msl'));
      expect(q['hourly'], contains('rain'));
      expect(q['daily'], contains('temperature_2m_max'));
      expect(q['daily'], contains('sunrise'));
      expect(q['daily'], contains('sunshine_duration'));
      expect(q['daily'], contains('cloud_cover_mean'));
      expect(q['daily'], contains('visibility_mean'));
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
      expect(uri.queryParameters['hourly'], contains('alder_pollen'));
      expect(uri.queryParameters['hourly'], contains('olive_pollen'));
      expect(uri.queryParameters['forecast_days'], '7');
      expect(uri.queryParameters['past_days'], '1');
      expect(uri.queryParameters['timezone'], 'auto');
    });
  });

  group('WeatherService.fetchWeather', () {
    test('合并预报与空气质量并正确解析字段', () async {
      final requested = <Uri>[];
      final client = MockClient((req) async {
        requested.add(req.url);
        if (req.url.host == 'air-quality-api.open-meteo.com') {
          return jsonResponse(airPayload());
        }
        return jsonResponse(forecastPayload());
      });
      final before = DateTime.now();
      final data = await WeatherService(client: client)
          .fetchWeather(39.9075, 116.39723);
      expect(requested.length, 2);
      expect(requested.map((u) => u.host).toSet(), {
        'api.open-meteo.com',
        'air-quality-api.open-meteo.com',
      });

      expect(data.timezone, 'Asia/Shanghai');
      expect(data.utcOffsetSeconds, 28800);
      expect(
        data.fetchedAt.isAfter(before.subtract(const Duration(seconds: 1))),
        isTrue,
      );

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
      expect(data.hourly[0].windGusts, 10.0);
      expect(data.hourly[0].pressure, 1029.5);
      expect(data.hourly[2].rain, 0.1);
      expect(data.hourly[2].showers, 0.1);
      expect(data.hourly[2].snowfall, 0);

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
      expect(data.daily[0].sunshineSeconds, 30000);
      expect(data.daily[0].humidityAvg, 48);
      expect(data.daily[0].humidityMax, 58);
      expect(data.daily[0].humidityMin, 36);
      expect(data.daily[0].dewPointAvg, -12.5);
      expect(data.daily[0].pressureAvg, 1029.8);
      expect(data.daily[0].pressureMax, 1031.6);
      expect(data.daily[0].pressureMin, 1028.2);
      expect(data.daily[0].cloudCoverAvg, 18);
      expect(data.daily[0].cloudCoverMax, 42);
      expect(data.daily[0].cloudCoverMin, 0);
      expect(data.daily[0].visibilityAvg, 18500);
      expect(data.daily[0].visibilityMax, 22000);
      expect(data.daily[0].visibilityMin, 15000);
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
      expect(air.pollen!['olive'], 3, reason: '当前花粉缺失时用最近逐小时点补齐，与 Breezy 一致');
      expect(data.airHourly.length, 2);
      expect(data.airHourly[0].time, DateTime(2026, 12, 20, 20));
      expect(data.airHourly[0].air.pm25, 188);
      expect(data.airHourly[0].air.pollen!['alder'], 7);
      expect(data.airHourly[1].air.pollen!['olive'], 3);
    });

    test('空气质量接口失败不影响主预报', () async {
      final client = MockClient((req) async {
        if (req.url.host == 'air-quality-api.open-meteo.com') {
          return http.Response('oops', 500);
        }
        return jsonResponse(forecastPayload());
      });
      final data = await WeatherService(client: client)
          .fetchWeather(39.9, 116.4);
      expect(data.air, isNull);
      expect(data.current.temp, -5.0);
      expect(data.daily.length, 2);
    });

    test('空气质量为空对象时 air 为 null', () async {
      final client = MockClient((req) async {
        if (req.url.host == 'air-quality-api.open-meteo.com') {
          return jsonResponse({'current': <String, dynamic>{}});
        }
        return jsonResponse(forecastPayload());
      });
      final data = await WeatherService(client: client)
          .fetchWeather(39.9, 116.4);
      expect(data.air, isNull);
    });

    test('current 缺字段时用最近的逐小时数据补齐', () async {
      final payload = forecastPayload();
      payload['current'] = {'time': '2026-12-20T21:30'};
      final client = MockClient((req) async {
        if (req.url.host == 'air-quality-api.open-meteo.com') {
          return jsonResponse(airPayload());
        }
        return jsonResponse(payload);
      });
      final data = await WeatherService(client: client)
          .fetchWeather(39.9, 116.4);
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
        if (req.url.host == 'air-quality-api.open-meteo.com') {
          return jsonResponse(airPayload());
        }
        return http.Response('unavailable', 503);
      });
      await expectLater(
        WeatherService(client: client).fetchWeather(39.9, 116.4),
        throwsA(
          isA<WeatherException>().having(
            (e) => e.message,
            'message',
            '天气服务暂时不可用（503）',
          ),
        ),
      );
    });

    test('接口返回 error 对象时透传原因', () async {
      final client = MockClient((req) async {
        if (req.url.host == 'air-quality-api.open-meteo.com') {
          return jsonResponse(airPayload());
        }
        return jsonResponse({
          'error': true,
          'reason': 'Latitude must be in range',
        });
      });
      await expectLater(
        WeatherService(client: client).fetchWeather(999, 116.4),
        throwsA(
          isA<WeatherException>().having(
            (e) => e.message,
            'message',
            contains('Latitude must be in range'),
          ),
        ),
      );
    });

    test('缺少必要字段时抛出格式异常', () async {
      final client = MockClient((req) async {
        if (req.url.host == 'air-quality-api.open-meteo.com') {
          return jsonResponse(airPayload());
        }
        return jsonResponse({'timezone': 'Asia/Shanghai'});
      });
      await expectLater(
        WeatherService(client: client).fetchWeather(39.9, 116.4),
        throwsA(
          isA<WeatherException>().having(
            (e) => e.message,
            'message',
            '天气数据格式异常，请稍后重试',
          ),
        ),
      );
    });

    test('响应不是合法 JSON 时抛出解析失败', () async {
      final client = MockClient((req) async {
        if (req.url.host == 'air-quality-api.open-meteo.com') {
          return jsonResponse(airPayload());
        }
        return http.Response('<html>not json</html>', 200);
      });
      await expectLater(
        WeatherService(client: client).fetchWeather(39.9, 116.4),
        throwsA(
          isA<WeatherException>().having(
            (e) => e.message,
            'message',
            '天气数据解析失败',
          ),
        ),
      );
    });

    test('网络异常时抛出连接失败', () async {
      final client = MockClient(
        (req) async => throw Exception('socket closed'),
      );
      await expectLater(
        WeatherService(client: client).fetchWeather(39.9, 116.4),
        throwsA(
          isA<WeatherException>().having(
            (e) => e.message,
            'message',
            '网络连接失败，请检查网络后重试',
          ),
        ),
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
      final client = MockClient(
        (req) async => jsonResponse({'generationtime_ms': 0.3}),
      );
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
      final client = MockClient(
        (req) async =>
            jsonResponse({'success': false, 'message': 'Reserved range'}),
      );
      expect(await GeoService(client: client).ipLocation(), isNull);
    });

    test('定位结果缺城市名时视为失败', () async {
      final client = MockClient(
        (req) async =>
            jsonResponse({'success': true, 'latitude': 1.0, 'longitude': 2.0}),
      );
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

    test('所选定位服务返回非 200 或异常 JSON 时返回 null', () async {
      final client = MockClient(
        (req) async => http.Response('<html>error</html>', 502),
      );
      expect(
        await GeoService(
          client: client,
          ipProvider: IpGeoProvider.ipwhois,
        ).ipLocation(),
        isNull,
      );
      expect(
        await GeoService(
          client: client,
          ipProvider: IpGeoProvider.ipSb,
        ).ipLocation(),
        isNull,
      );
    });

    test('AppState 会按设置切换数据源，并把城市时区传给天气服务', () async {
      SharedPreferences.setMockInitialValues({});
      const channel = MethodChannel('com.smartweathertime/native');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async => null);
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final geo = FakeGeoService(location: null);
      final service = FakeWeatherService();
      final state = AppState(
        storage: await Storage.create(),
        weatherService: service,
        geoService: geo,
        enableAutoRefresh: false,
      );
      addTearDown(state.dispose);
      await state.init();
      expect(geo.lastProvider, IpGeoProvider.ipwhois);
      await state.refreshSelected(force: true);
      expect(service.lastApi, WeatherApi.openMeteo);
      expect(
        service.lastTimezone,
        'Asia/Shanghai',
        reason: '拉取天气时应把城市时区一并传给服务',
      );

      // 关闭「优先使用系统定位」后，定位走所选的 IP 服务。
      await state.updateSettings(
        state.settings.copyWith(
          geoProvider: IpGeoProvider.ipSb,
          preciseLocation: false,
        ),
      );
      await state.addCurrentLocation();
      expect(geo.lastProvider, IpGeoProvider.ipSb);
      expect(geo.deviceCalls, 0);

      // 开启「优先使用系统定位」后，定位走系统 GPS / 网络位置（精确到区县）。
      const huozhou = City(
        name: '霍州',
        admin1: '山西',
        country: '中国',
        latitude: 36.57556,
        longitude: 111.71861,
        timezone: 'Asia/Shanghai',
        isCurrentLocation: true,
      );
      geo.deviceCity = huozhou;
      await state.updateSettings(
        state.settings.copyWith(preciseLocation: true),
      );
      final located = await state.addCurrentLocation();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(geo.deviceCalls, 1);
      expect(located?.name, '霍州');
      expect(state.cities.where((c) => c.isCurrentLocation).single.name, '霍州');

      // 系统定位被拒绝时返回 null，并把可读原因留给界面提示。
      geo.deviceError = '未授予定位权限，无法获取当前位置';
      expect(await state.addCurrentLocation(), isNull);
      expect(state.lastLocateError, '未授予定位权限，无法获取当前位置');

      // 默认使用 Open-Meteo；手动切换天气接口后应立刻用新接口重新拉取已添加的城市。
      service.calls = 0;
      await state.updateSettings(
        state.settings.copyWith(weatherApi: WeatherApi.china),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(service.lastApi, WeatherApi.china);
      expect(service.calls, greaterThanOrEqualTo(1));
      expect(service.lastCityName, isNotNull);
      expect(service.lastTimezone, 'Asia/Shanghai');
      expect(
        service.lastIsCurrentLocation,
        isTrue,
        reason: '当前定位城市应把 isLocated=true 传给天气服务',
      );
      expect(state.weatherFor(state.selectedCity!), isNotNull);
    });
  });

  group('中国天气数据源（参考 Breezy Weather / 小米天气接口）', () {
    test('城市代码解析、请求参数与实况 / 逐小时 / 15 天 / AQI / 分钟降水解析', () async {
      final reqs = <http.Request>[];
      final client = MockClient((req) async {
        reqs.add(req);
        switch (req.url.path) {
          case '/wtr-v3/location/city/geo':
            return jsonResponse([
              {
                'locationKey': 'weathercn:101999999',
                'status': 1,
                'latitude': '36.5',
                'longitude': '111.7',
              },
              {
                'locationKey': 'other:123',
                'status': 0,
                'latitude': '36.5',
                'longitude': '111.7',
              },
              {
                'locationKey': 'weathercn:101100711',
                'status': 0,
                'latitude': '36.58',
                'longitude': '111.832',
                'name': '霍州',
              },
            ]);
          case '/wtr-v3/weather/all':
            return jsonResponse(chinaAllPayload());
          case '/wtr-v3/weather/xm/forecast/minutely':
            return jsonResponse(chinaMinutelyPayload());
        }
        return http.Response('not found', 404);
      });
      final service = WeatherService(client: client, api: WeatherApi.china);
      final data = await service.fetchWeather(
        36.57556,
        111.71861,
        timezone: 'Asia/Shanghai',
        cityName: '霍州',
        isCurrentLocation: true,
      );

      expect(reqs.map((r) => r.url.path).toList(), [
        '/wtr-v3/location/city/geo',
        '/wtr-v3/weather/all',
        '/wtr-v3/weather/xm/forecast/minutely',
      ]);
      final geo = reqs[0].url;
      expect(geo.host, 'weatherapi.market.xiaomi.com');
      expect(geo.scheme, 'https');
      expect(geo.queryParameters['locale'], 'zh_CN');
      expect(geo.queryParameters['latitude'], '36.57556');

      final all = reqs[1].url;
      expect(all.queryParameters['locationKey'], 'weathercn:101100711');
      expect(all.queryParameters['isLocated'], 'true');
      expect(all.queryParameters['days'], '15');
      expect(all.queryParameters['appKey'], 'weather20151024');
      expect(all.queryParameters['sign'], 'zUFJoAR2ZVrDy1vF3D07');
      expect(all.queryParameters['isGlobal'], 'false');
      expect(all.queryParameters['locale'], 'zh_cn');
      expect(
        reqs[1].headers.entries.any(
          (e) =>
              e.key.toLowerCase() == 'user-agent' &&
              e.value.contains('SmartWeatherTime/1.6'),
        ),
        isTrue,
      );

      final min = reqs[2].url;
      expect(min.queryParameters['locationKey'], 'weathercn:101100711');
      expect(min.queryParameters['locale'], 'zh_cn');
      expect(min.queryParameters['isGlobal'], 'false');
      expect(min.queryParameters['appKey'], 'weather20151024');
      expect(min.queryParameters['sign'], 'zUFJoAR2ZVrDy1vF3D07');

      final cur = data.current;
      expect(cur.time, DateTime(2026, 12, 22, 12, 54));
      expect(cur.temp, 2);
      // 实况 feelsLike 与气温完全相同时视为数据源未提供有效体感值，改用气温/湿度/风速估算。
      expect(cur.apparentTemp, isNot(cur.temp));
      expect(cur.apparentTemp, closeTo(1.75, 0.05));
      expect(cur.humidity, 54);
      expect(cur.pressure, 959);
      expect(cur.windSpeed, 3.0);
      expect(cur.windDir, 54.0);
      expect(cur.uvIndex, 2);
      expect(cur.visibility, isNull, reason: '小米接口 visibility 为空串时不应解析成 0');
      expect(cur.weatherCode, 3, reason: '图标 2（阴）→ WMO 3');
      expect(cur.label, '阴');
      expect(cur.isDay, isTrue, reason: '12:54 在当天 07:42–17:21 日出日落之间');

      expect(data.timezone, 'Asia/Shanghai');
      expect(data.utcOffsetSeconds, 28800);
      expect(data.daily.length, 3);
      expect(data.daily[0].date, DateTime(2026, 12, 22));
      expect(data.daily[0].weatherCode, 3);
      expect(data.daily[0].tempMax, 7);
      expect(data.daily[0].tempMin, -7);
      expect(data.daily[0].precipProbMax, 0);
      expect(data.daily[0].sunrise, DateTime(2026, 12, 22, 7, 42));
      expect(data.daily[0].sunset, DateTime(2026, 12, 22, 17, 21));
      expect(data.daily[0].daylightSeconds, 34740);
      // 中国天气源无逐日/逐小时体感字段：应自动估算，不再与实测气温完全相同。
      expect(data.daily[0].apparentMax, isNotNull);
      expect(data.daily[0].apparentMin, isNotNull);
      expect(data.daily[0].apparentMax, isNot(data.daily[0].tempMax));
      expect(
        data.hourly.where((h) => h.apparentTemp != null).length,
        data.hourly.length,
      );
      expect(
        data.hourly.any((h) => h.temp != null && h.apparentTemp != h.temp),
        isTrue,
      );
      expect(data.daily[0].windMax, 12.0);
      expect(data.daily[0].windDirDominant, 54.0);
      expect(data.daily[1].date, DateTime(2026, 12, 23));
      expect(data.daily[1].precipProbMax, 20);
      expect(data.daily[2].date, DateTime(2026, 12, 24));
      expect(data.daily[2].weatherCode, 0);

      expect(data.hourly.length, 3);
      expect(data.hourly[0].time, DateTime(2026, 12, 22, 13));
      expect(data.hourly[0].temp, 2);
      expect(data.hourly[0].weatherCode, 2, reason: '图标 1（多云）→ WMO 2');
      expect(data.hourly[0].windSpeed, 4.53);
      expect(data.hourly[0].windDir, 242.01);
      expect(data.hourly[0].isDay, isTrue);
      expect(data.hourly[2].time, DateTime(2026, 12, 22, 15));
      expect(data.hourly[2].weatherCode, 0);

      expect(data.minutely.length, 8);
      expect(data.minutely[0].time, DateTime(2026, 12, 22, 12, 45));
      expect(data.minutely[0].precip, 0);
      expect(data.minutely[1].precip, closeTo(1.5, 1e-9));
      expect(data.minutely[2].precip, closeTo(3.0, 1e-9));
      expect(data.minutely[3].precip, 0);

      final air = data.air!;
      expect(air.cnAqi, 120);
      expect(air.usAqi, isNull);
      expect(air.pm25, 81);
      expect(air.pm10, 110);
      expect(air.o3, 38);
      expect(air.so2, 9);
      expect(air.no2, 23);
      expect(air.co, 1400, reason: '小米接口 CO 单位为 mg/m³，展示统一换算为 μg/m³');

      expect(data.alerts.length, 1);
      final alert = data.alerts.first;
      expect(alert.alertId, '101100711202612221100');
      expect(alert.headline, '霍州市气象台发布大风黄色预警信号');
      expect(alert.description, contains('7 级以上大风'));
      expect(alert.severity, 'moderate');
      expect(alert.color, 0xFFF4CF00);
      expect(alert.startDate, DateTime(2026, 12, 22, 11));
    });

    test('坐标查不到城市代码时按城市名搜索兜底、去掉行政后缀并缓存；收藏城市 isLocated=false', () async {
      final geoReqs = <Uri>[];
      final searchNames = <String>[];
      final weatherReqs = <Uri>[];
      final client = MockClient((req) async {
        switch (req.url.path) {
          case '/wtr-v3/location/city/geo':
            geoReqs.add(req.url);
            return jsonResponse(<Map<String, dynamic>>[]);
          case '/wtr-v3/location/city/search':
            final name = req.url.queryParameters['name'] ?? '';
            searchNames.add(name);
            return jsonResponse(
              name == '霍州'
                  ? [
                      {
                        'locationKey': 'weathercn:101100711',
                        'status': 0,
                        'latitude': '36.58',
                        'longitude': '111.832',
                      },
                    ]
                  : <Map<String, dynamic>>[],
            );
          case '/wtr-v3/weather/all':
            weatherReqs.add(req.url);
            return jsonResponse(chinaAllPayload());
          case '/wtr-v3/weather/xm/forecast/minutely':
            return jsonResponse(chinaMinutelyPayload());
        }
        return http.Response('not found', 404);
      });
      final service = WeatherService(client: client, api: WeatherApi.china);
      final first = await service.fetchWeather(
        36.57556,
        111.71861,
        timezone: 'Asia/Shanghai',
        cityName: '霍州市',
      );
      expect(searchNames, ['霍州市', '霍州']);
      expect(geoReqs.length, 1);
      expect(weatherReqs.single.queryParameters['isLocated'], 'false');
      expect(
        weatherReqs.single.queryParameters['locationKey'],
        'weathercn:101100711',
      );
      expect(first.current.temp, 2);

      // 同一坐标再次获取：命中城市代码缓存，不再请求 geo / search。
      final second = await service.fetchWeather(
        36.57556,
        111.71861,
        timezone: 'Asia/Shanghai',
        cityName: '霍州市',
        isCurrentLocation: true,
      );
      expect(geoReqs.length, 1);
      expect(searchNames, ['霍州市', '霍州']);
      expect(weatherReqs.length, 2);
      expect(weatherReqs.last.queryParameters['isLocated'], 'true');
      expect(second.current.temp, 2);
    });

    test('非中国大陆坐标（无 weathercn 城市）给出可读错误', () async {
      final client = MockClient((req) async {
        if (req.url.path == '/wtr-v3/location/city/geo') {
          return jsonResponse([
            {
              'locationKey': 'other:1',
              'status': 0,
              'latitude': '35.68',
              'longitude': '139.76',
            },
          ]);
        }
        if (req.url.path == '/wtr-v3/location/city/search') {
          return jsonResponse(<Map<String, dynamic>>[]);
        }
        return http.Response('not found', 404);
      });
      final service = WeatherService(client: client, api: WeatherApi.china);
      await expectLater(
        service.fetchWeather(
          35.68,
          139.76,
          timezone: 'Asia/Tokyo',
          cityName: 'Tokyo',
        ),
        throwsA(
          isA<WeatherException>().having(
            (e) => e.message,
            'message',
            allOf(contains('中国天气暂不支持该地区'), contains('Open-Meteo')),
          ),
        ),
      );
    });

    test('主接口缺少 current 或温度时抛出格式异常', () async {
      var payload = <String, dynamic>{'status': 0};
      final client = MockClient((req) async {
        if (req.url.path == '/wtr-v3/location/city/geo') {
          return jsonResponse([
            {
              'locationKey': 'weathercn:101100711',
              'status': 0,
              'latitude': '36.58',
              'longitude': '111.832',
            },
          ]);
        }
        if (req.url.path == '/wtr-v3/weather/all') return jsonResponse(payload);
        return jsonResponse(chinaMinutelyPayload());
      });
      final service = WeatherService(client: client, api: WeatherApi.china);
      await expectLater(
        service.fetchWeather(36.57556, 111.71861, timezone: 'Asia/Shanghai'),
        throwsA(
          isA<WeatherException>().having(
            (e) => e.message,
            'message',
            '中国天气返回的数据格式异常，请稍后重试',
          ),
        ),
      );

      payload = chinaAllPayload();
      ((payload['current'] as Map)['temperature'] as Map)['value'] = '';
      await expectLater(
        service.fetchWeather(36.57556, 111.71861, timezone: 'Asia/Shanghai'),
        throwsA(
          isA<WeatherException>().having(
            (e) => e.message,
            'message',
            '中国天气返回的数据格式异常，请稍后重试',
          ),
        ),
      );
    });

    test('分钟级降水失败或 status=-1 时只丢弃 minutely，不影响主预报', () async {
      final geo = [
        {
          'locationKey': 'weathercn:101100711',
          'status': 0,
          'latitude': '36.58',
          'longitude': '111.832',
        },
      ];
      MockClient build(http.Response Function() minutely) =>
          MockClient((req) async {
            if (req.url.path == '/wtr-v3/location/city/geo') {
              return jsonResponse(geo);
            }
            if (req.url.path == '/wtr-v3/weather/all') {
              return jsonResponse(chinaAllPayload());
            }
            return minutely();
          });
      final service = WeatherService(
        client: build(() => http.Response('oops', 500)),
        api: WeatherApi.china,
      );
      final failed = await service.fetchWeather(
        36.57556,
        111.71861,
        timezone: 'Asia/Shanghai',
      );
      expect(failed.minutely, isEmpty);
      expect(failed.current.temp, 2);
      expect(failed.daily.length, 3);
      expect(failed.air!.cnAqi, 120);

      final minusOne = chinaMinutelyPayload();
      minusOne['status'] = -1;
      final service2 = WeatherService(
        client: build(() => jsonResponse(minusOne)),
        api: WeatherApi.china,
      );
      final dropped = await service2.fetchWeather(
        36.57556,
        111.71861,
        timezone: 'Asia/Shanghai',
      );
      expect(dropped.minutely, isEmpty);
      expect(dropped.current.temp, 2);
    });

    test('中国天气图标代码 → WMO 天气码映射', () {
      expect(chinaWeatherIconToWmo('0'), 0);
      expect(chinaWeatherIconToWmo('00'), 0);
      expect(chinaWeatherIconToWmo('1'), 2);
      expect(chinaWeatherIconToWmo('2'), 3);
      expect(chinaWeatherIconToWmo('3'), 80);
      expect(chinaWeatherIconToWmo('4'), 95);
      expect(chinaWeatherIconToWmo('5'), 96);
      expect(chinaWeatherIconToWmo('6'), 66);
      expect(chinaWeatherIconToWmo('7'), 61);
      expect(chinaWeatherIconToWmo('8'), 63);
      expect(chinaWeatherIconToWmo('9'), 65);
      expect(chinaWeatherIconToWmo('12'), 65);
      expect(chinaWeatherIconToWmo('13'), 85);
      expect(chinaWeatherIconToWmo('14'), 71);
      expect(chinaWeatherIconToWmo('15'), 73);
      expect(chinaWeatherIconToWmo('16'), 75);
      expect(chinaWeatherIconToWmo('17'), 75);
      expect(chinaWeatherIconToWmo('18'), 45);
      expect(chinaWeatherIconToWmo('19'), 67);
      expect(chinaWeatherIconToWmo('20'), 45);
      expect(chinaWeatherIconToWmo('21'), 63);
      expect(chinaWeatherIconToWmo('23'), 65);
      expect(chinaWeatherIconToWmo('26'), 73);
      expect(chinaWeatherIconToWmo('27'), 75);
      expect(chinaWeatherIconToWmo('30'), 45);
      expect(chinaWeatherIconToWmo('32'), 45);
      expect(chinaWeatherIconToWmo('49'), 45);
      expect(chinaWeatherIconToWmo('53'), 45);
      expect(chinaWeatherIconToWmo('57'), 45);
      expect(chinaWeatherIconToWmo(null), 2);
      expect(chinaWeatherIconToWmo(''), 2);
      expect(chinaWeatherIconToWmo('unknown'), 2);
    });
  });

  group('天气码映射与数据源枚举', () {
    test('枚举 id 往返与未知值回退默认项', () {
      for (final api in WeatherApi.values) {
        expect(WeatherApi.fromId(api.id), api);
      }
      expect(WeatherApi.fromId(null), WeatherApi.openMeteo);
      expect(WeatherApi.fromId('not-exists'), WeatherApi.openMeteo);
      // 旧版数据源 id 迁移：中国天气网 → 中国天气（Breezy 实现），已下线的旧源回退默认 Open-Meteo。
      expect(WeatherApi.fromId('weatherCn'), WeatherApi.china);
      expect(WeatherApi.fromId('wttrIn'), WeatherApi.openMeteo);
      expect(WeatherApi.fromId('metNorway'), WeatherApi.openMeteo);
      expect(WeatherApi.values.map((a) => a.label).toList(), [
        'Open-Meteo',
        '中国天气',
      ]);
      expect(
        WeatherApi.values.every(
          (a) => a.host.isNotEmpty && a.attribution.contains('数据来源'),
        ),
        isTrue,
      );
      expect(
        WeatherApi.values.every(
          (a) => a.hasAirQuality && a.hasMinutely && a.hasSunrise,
        ),
        isTrue,
      );
      expect(WeatherApi.openMeteo.supportsNativeBackgroundRefresh, isTrue);
      expect(WeatherApi.china.supportsNativeBackgroundRefresh, isFalse);
      expect(WeatherApi.china.host, 'weatherapi.market.xiaomi.com');
      expect(WeatherApi.china.description.contains('Breezy Weather'), isTrue);
      expect(WeatherApi.china.attribution.contains('彩云天气'), isTrue);
      expect(WeatherApi.china.attribution.contains('中国环境监测总站'), isTrue);

      expect(IpGeoProvider.values.map((p) => p.label).toList(), [
        'ipwho.is',
        'ip.sb',
      ]);
      for (final p in IpGeoProvider.values) {
        expect(IpGeoProvider.fromId(p.id), p);
        expect(p.endpoint.startsWith('https://'), isTrue);
      }
      expect(IpGeoProvider.fromId(null), IpGeoProvider.ipwhois);
      expect(IpGeoProvider.fromId('nope'), IpGeoProvider.ipwhois);
      expect(IpGeoProvider.fromId('geojs'), IpGeoProvider.ipwhois);
      expect(IpGeoProvider.fromId('ipinfo'), IpGeoProvider.ipwhois);
      expect(IpGeoProvider.fromId('ipapiis'), IpGeoProvider.ipwhois);
    });

    test('AppSettings 的 weatherApi / geoProvider 可序列化往返，旧数据迁移/回退默认值', () {
      const s = AppSettings(
        weatherApi: WeatherApi.china,
        geoProvider: IpGeoProvider.ipSb,
      );
      final restored = AppSettings.fromJson(s.toJson());
      expect(restored.weatherApi, WeatherApi.china);
      expect(restored.geoProvider, IpGeoProvider.ipSb);

      // 默认天气源为 Open-Meteo；旧版本没有 weatherApiExplicit 标记，统一回到 Open-Meteo。
      final legacy = AppSettings.fromJson(const {'tempUnit': 'celsius'});
      expect(legacy.weatherApi, WeatherApi.openMeteo);
      expect(AppSettings().weatherApi, WeatherApi.openMeteo);
      expect(legacy.geoProvider, IpGeoProvider.ipwhois);
      expect(legacy.preciseLocation, isTrue, reason: '默认优先使用系统定位');
      expect(
        AppSettings.fromJson(s.copyWith(preciseLocation: false).toJson())
            .preciseLocation,
        isFalse,
      );
      // 用户主动选择过（写入 weatherApiExplicit）后，旧 id weatherCn 仍迁移为「中国天气」。
      expect(
        AppSettings.fromJson(const {
          'weatherApi': 'weatherCn',
          'weatherApiExplicit': true,
          'geoProvider': 'geojs',
        }).weatherApi,
        WeatherApi.china,
      );
      expect(
        AppSettings.fromJson(const {
          'weatherApi': 'weatherCn',
          'weatherApiExplicit': true,
          'geoProvider': 'geojs',
        }).geoProvider,
        IpGeoProvider.ipwhois,
      );
      // 没有主动选择标记的旧 weatherCn 设置回到新默认 Open-Meteo。
      expect(
        AppSettings.fromJson(const {'weatherApi': 'weatherCn'}).weatherApi,
        WeatherApi.openMeteo,
      );
      // 主动切到 Open-Meteo 后也会保留该选择。
      final openSaved = AppSettings.fromJson(const {
        'weatherApi': 'openMeteo',
        'weatherApiExplicit': true,
      });
      expect(openSaved.weatherApi, WeatherApi.openMeteo);
      expect(openSaved.toJson()['weatherApiExplicit'], isTrue);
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
        return name == 'huozhou'
            ? jsonResponse(openMeteoHuozhou())
            : jsonResponse({});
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
            {
              'id': 1,
              'name': '临汾',
              'latitude': 36.08,
              'longitude': 111.51,
              'country': '中国',
              'admin1': '山西',
              'timezone': 'Asia/Shanghai',
            },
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
      final city = await GeoService(client: client)
          .reverseGeocode(36.57556, 111.71861);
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
      final client = MockClient(
        (req) async => jsonResponse({
          'countryName': '中华人民共和国',
          'countryCode': 'CN',
          'principalSubdivision': '北京市',
          'city': '北京市',
          'locality': '朝阳区',
        }),
      );
      final city = await GeoService(client: client)
          .reverseGeocode(39.92, 116.44);
      expect(city!.name, '北京');
      expect(city.admin1, '');
      expect(city.country, '中国');
    });

    test('逆地理编码：县也优先于地级市；境外地址回退 auto 时区', () async {
      final cn = MockClient(
        (req) async => jsonResponse({
          'countryName': '中华人民共和国',
          'countryCode': 'CN',
          'principalSubdivision': '山西省',
          'city': '临汾市',
          'locality': '洪洞县',
        }),
      );
      final city = await GeoService(client: cn).reverseGeocode(36.25, 111.67);
      expect(city!.name, '洪洞');
      expect(city.admin1, '山西');

      final jp = MockClient(
        (req) async => jsonResponse({
          'countryName': '日本',
          'countryCode': 'JP',
          'principalSubdivision': '東京都',
          'city': '東京',
          'locality': '千代田区',
        }),
      );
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
        ipProvider: IpGeoProvider.ipSb,
        devicePositionFetcher: () async =>
            (latitude: 36.57556, longitude: 111.71861),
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
        devicePositionFetcher: () async =>
            throw LocateException('未授予定位权限，无法获取当前位置'),
      );
      expect(await denied.deviceLocation(), isNull);
      expect(denied.lastError, '未授予定位权限，无法获取当前位置');

      final nullPos = GeoService(
        client: client,
        devicePositionFetcher: () async => null,
      );
      expect(await nullPos.deviceLocation(), isNull);
      expect(nullPos.lastError, isNotNull);

      final outOfRange = GeoService(
        client: client,
        devicePositionFetcher: () async => (latitude: 200.0, longitude: 0.0),
      );
      expect(await outOfRange.deviceLocation(), isNull);
      expect(outOfRange.lastError, isNotNull);
    });

    test('deviceLocation：逆地理编码失败时不阻塞定位，退化为通用名称', () async {
      final broken = MockClient((req) async => http.Response('error', 502));
      final geo = GeoService(
        client: broken,
        devicePositionFetcher: () async =>
            (latitude: 36.57556, longitude: 111.71861),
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
      const e = CalendarEvent(
        id: 'e1',
        title: '接孩子',
        date: '2026-12-21',
        minutes: 16 * 60 + 30,
        remindBefore: 15,
      );
      expect(e.remindAt, DateTime(2026, 12, 21, 16, 15));
      expect(e.remindLabel, '提前 15 分钟');
      expect(e.toJson()['remindBefore'], 15);
      final restored = CalendarEvent.fromJson(
        Map<String, dynamic>.from(e.toJson()),
      );
      expect(restored.remindBefore, 15);
      expect(restored.remindAt, DateTime(2026, 12, 21, 16, 15));

      expect(eventRemindLabel(null), '不提醒');
      expect(eventRemindLabel(0), '准时提醒');
      expect(eventRemindLabel(5), '提前 5 分钟');
      expect(eventRemindLabel(60), '提前 1 小时');

      // 准时提醒：触发时刻就是日程时间
      const onTime = CalendarEvent(
        id: 'e2',
        title: '开会',
        date: '2026-12-21',
        minutes: 9 * 60,
        remindBefore: 0,
      );
      expect(onTime.remindAt, DateTime(2026, 12, 21, 9, 0));

      // 全天事件 / 未设置提醒：不触发
      const allDay = CalendarEvent(
        id: 'e3',
        title: '纪念日',
        date: '2026-12-21',
        remindBefore: 0,
      );
      expect(allDay.remindAt, isNull);
      const none = CalendarEvent(
        id: 'e4',
        title: '无提醒',
        date: '2026-12-21',
        minutes: 600,
      );
      expect(none.remindAt, isNull);

      // 旧数据没有 remindBefore 字段时安全回退为不提醒；copyWith 可清除提醒
      final legacy = CalendarEvent.fromJson({
        'id': 'old',
        'title': '旧日程',
        'date': '2026-12-21',
        'minutes': 600,
      });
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
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return true;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final state = AppState(
        storage: await Storage.create(),
        weatherService: FakeWeatherService(),
        geoService: FakeGeoService(),
        enableAutoRefresh: false,
      );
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
      final list =
          jsonDecode((sync.arguments as Map)['events'] as String) as List;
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
      await state.updateEvent(
        e.copyWith(
          date: dateKey(past),
          minutes: past.hour * 60 + past.minute,
          remindBefore: 0,
        ),
      );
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
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        if (call.method == 'getTimer') {
          return '{"id":"smartweathertime-timer","endAt":123}';
        }
        if (call.method == 'getStatus') {
          return <String, dynamic>{'overlayAllowed': true};
        }
        return true;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      NativeBridge.debugOverrideSupported = true;
      addTearDown(() => NativeBridge.debugOverrideSupported = null);

      await NativeBridge.scheduleTimer(
        id: 'smartweathertime-timer',
        endAtMs: 1766300000000,
        totalSeconds: 300,
        label: '5 分钟',
      );
      final schedule = calls.lastWhere((c) => c.method == 'scheduleTimer');
      expect((schedule.arguments as Map)['id'], 'smartweathertime-timer');
      expect((schedule.arguments as Map)['endAt'], 1766300000000);
      expect((schedule.arguments as Map)['totalSeconds'], 300);
      expect((schedule.arguments as Map)['label'], '5 分钟');

      expect(
        await NativeBridge.getTimer(),
        '{"id":"smartweathertime-timer","endAt":123}',
      );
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

      await storage.writeJson(Storage.kSettings, {
        'tempUnit': 'fahrenheit',
        'n': 3,
      });
      expect(storage.readJson(Storage.kSettings), {
        'tempUnit': 'fahrenheit',
        'n': 3,
      });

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
