import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/city.dart';
import '../models/data_sources.dart';

/// 城市搜索与 IP 定位服务。
class GeoService {
  GeoService({
    http.Client? client,
    this.timeout = const Duration(seconds: 12),
    this.ipProvider = IpGeoProvider.ipwhois,
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final Duration timeout;

  /// 当前选择的 IP 定位服务；由 AppState 根据用户设置写入。
  /// 定位时只会请求所选中的服务，失败就返回 null（不会偷偷改请求其他服务）。
  IpGeoProvider ipProvider;

  /// Open-Meteo 地理编码搜索（城市搜索始终由它提供，与 IP 定位服务无关）。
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

  /// 通过 IP 粗略定位（无需权限、无需 API Key），返回“我的位置”城市。
  /// 只使用用户选择的 [ipProvider]；失败时返回 null。
  Future<City?> ipLocation() async {
    try {
      switch (ipProvider) {
        case IpGeoProvider.ipwhois:
          return await _locateIpWho();
        case IpGeoProvider.ipSb:
          return await _locateIpSb();
        case IpGeoProvider.geojs:
          return await _locateGeoJs();
        case IpGeoProvider.ipinfo:
          return await _locateIpInfo();
        case IpGeoProvider.ipapiis:
          return await _locateIpApiIs();
      }
    } catch (_) {
      return null;
    }
  }

  /// ipwho.is：支持中文城市名、省、国家；timezone 为对象。
  Future<City?> _locateIpWho() async {
    final json = await _getJson(Uri.parse('https://ipwho.is/?lang=zh-CN'));
    if (json['success'] == false) return null;
    final tz = json['timezone'];
    return _buildCity(
      city: json['city'],
      region: json['region'],
      country: json['country'],
      latitude: json['latitude'],
      longitude: json['longitude'],
      timezone: tz is Map ? tz['id'] : tz,
    );
  }

  /// ip.sb：英文城市名，latitude / longitude 为数字。
  Future<City?> _locateIpSb() async {
    final json = await _getJson(Uri.parse('https://api.ip.sb/geoip'));
    return _buildCity(
      city: json['city'],
      region: json['region'],
      country: json['country'],
      latitude: json['latitude'],
      longitude: json['longitude'],
      timezone: json['timezone'],
    );
  }

  /// GeoJS：字段为字符串；部分 IP 没有 city，用 region 兜底。
  Future<City?> _locateGeoJs() async {
    final json = await _getJson(Uri.parse('https://get.geojs.io/v1/ip/geo.json'));
    final city = (json['city']?.toString() ?? '').trim();
    final region = (json['region']?.toString() ?? '').trim();
    return _buildCity(
      city: city.isNotEmpty ? city : region,
      region: region,
      country: json['country'],
      latitude: json['latitude'],
      longitude: json['longitude'],
      timezone: json['timezone'],
    );
  }

  /// ipinfo.io：坐标在 `loc` 字段（"lat,lon"），国家为两位代码。
  Future<City?> _locateIpInfo() async {
    final json = await _getJson(Uri.parse('https://ipinfo.io/json'));
    double? lat;
    double? lon;
    final loc = json['loc']?.toString();
    if (loc != null) {
      final parts = loc.split(',');
      if (parts.length == 2) {
        lat = double.tryParse(parts[0].trim());
        lon = double.tryParse(parts[1].trim());
      }
    }
    return _buildCity(
      city: json['city'],
      region: json['region'],
      country: json['country'],
      latitude: lat,
      longitude: lon,
      timezone: json['timezone'],
    );
  }

  /// ipapi.is：lat / lon 为数字字段。
  Future<City?> _locateIpApiIs() async {
    final json = await _getJson(Uri.parse('https://api.ipapi.is/'));
    return _buildCity(
      city: json['city'],
      region: json['region'],
      country: json['country'],
      latitude: json['lat'] ?? json['latitude'],
      longitude: json['lon'] ?? json['longitude'],
      timezone: json['timezone'],
    );
  }

  static City? _buildCity({
    required dynamic city,
    required dynamic region,
    required dynamic country,
    required dynamic latitude,
    required dynamic longitude,
    required dynamic timezone,
  }) {
    final name = (city?.toString() ?? '').trim();
    final lat = latitude is num ? latitude.toDouble() : double.tryParse('$latitude');
    final lon = longitude is num ? longitude.toDouble() : double.tryParse('$longitude');
    if (name.isEmpty || lat == null || lon == null) return null;
    if (lat.isNaN || lon.isNaN || lat.abs() > 90 || lon.abs() > 180) return null;
    final tz = (timezone?.toString() ?? '').trim();
    return City(
      name: name,
      admin1: (region?.toString() ?? '').trim(),
      country: (country?.toString() ?? '').trim(),
      latitude: lat,
      longitude: lon,
      timezone: tz.isEmpty || tz == 'null' ? 'auto' : tz,
      isCurrentLocation: true,
    );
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