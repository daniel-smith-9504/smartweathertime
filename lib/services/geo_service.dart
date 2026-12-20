import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/city.dart';

/// 城市搜索与 IP 定位服务。
class GeoService {
  GeoService({http.Client? client, this.timeout = const Duration(seconds: 12)})
      : _client = client ?? http.Client();

  final http.Client _client;
  final Duration timeout;

  /// Open-Meteo 地理编码搜索。
  Future<List<City>> search(String query) async {
    final q = query.trim();
    if (q.isEmpty) return const [];
    final uri = Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
      'name': q,
      'count': '12',
      'language': 'zh',
      'format': 'json',
    });
    final json = await _getJson(uri);
    final results = json['results'];
    if (results is! List) return const [];
    final cities = <City>[];
    for (final raw in results) {
      if (raw is! Map) continue;
      final lat = (raw['latitude'] as num?)?.toDouble();
      final lon = (raw['longitude'] as num?)?.toDouble();
      final name = raw['name']?.toString();
      if (lat == null || lon == null || name == null) continue;
      cities.add(City(
        id: (raw['id'] as num?)?.toInt() ?? 0,
        name: name,
        admin1: raw['admin1']?.toString() ?? '',
        country: raw['country']?.toString() ?? '',
        latitude: lat,
        longitude: lon,
        timezone: raw['timezone']?.toString() ?? 'auto',
      ));
    }
    return cities;
  }

  /// 通过 IP 粗略定位（无需权限），返回“我的位置”城市。
  /// 依次尝试 ipwho.is 与 ipapi.co，均失败时返回 null。
  Future<City?> ipLocation() async {
    final who = await _tryIpWho();
    if (who != null) return who;
    return _tryIpApi();
  }

  Future<City?> _tryIpWho() async {
    try {
      final json = await _getJson(Uri.parse('https://ipwho.is/?lang=zh-CN'));
      if (json['success'] == false) return null;
      final lat = (json['latitude'] as num?)?.toDouble();
      final lon = (json['longitude'] as num?)?.toDouble();
      final city = json['city']?.toString() ?? '';
      if (lat == null || lon == null || city.isEmpty) return null;
      final tz = (json['timezone'] is Map) ? json['timezone']['id']?.toString() : null;
      return City(
        name: city,
        admin1: json['region']?.toString() ?? '',
        country: json['country']?.toString() ?? '',
        latitude: lat,
        longitude: lon,
        timezone: tz ?? 'auto',
        isCurrentLocation: true,
      );
    } catch (_) {
      return null;
    }
  }

  Future<City?> _tryIpApi() async {
    try {
      final json = await _getJson(Uri.parse('https://ipapi.co/json/'));
      final lat = (json['latitude'] as num?)?.toDouble();
      final lon = (json['longitude'] as num?)?.toDouble();
      final city = json['city']?.toString() ?? '';
      if (lat == null || lon == null || city.isEmpty) return null;
      return City(
        name: city,
        admin1: json['region']?.toString() ?? '',
        country: json['country_name']?.toString() ?? '',
        latitude: lat,
        longitude: lon,
        timezone: json['timezone']?.toString() ?? 'auto',
        isCurrentLocation: true,
      );
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    final res = await _client.get(uri, headers: {'Accept': 'application/json'}).timeout(timeout);
    if (res.statusCode != 200) {
      throw StateError('HTTP ${res.statusCode}');
    }
    final decoded = jsonDecode(utf8.decode(res.bodyBytes));
    if (decoded is Map<String, dynamic>) return decoded;
    throw const FormatException('not a map');
  }
}