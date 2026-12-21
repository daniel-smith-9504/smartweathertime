import 'dart:async';
import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:lpinyin/lpinyin.dart';

import '../models/city.dart';
import '../models/data_sources.dart';

/// 定位失败时携带可直接展示给用户的中文原因。
class LocateException implements Exception {
  LocateException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// 系统定位坐标来源（纬度、经度）；单元测试可注入假实现。
typedef DevicePositionFetcher = Future<({double latitude, double longitude})?> Function();

/// 城市搜索、IP 定位与系统精确定位服务。
class GeoService {
  GeoService({
    http.Client? client,
    this.timeout = const Duration(seconds: 12),
    this.ipProvider = IpGeoProvider.ipwhois,
    this.devicePositionFetcher,
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final Duration timeout;

  /// 当前选择的 IP 定位服务；由 AppState 根据用户设置写入。
  /// 定位时只会请求所选中的服务，失败就返回 null（不会偷偷改请求其他服务）。
  IpGeoProvider ipProvider;

  /// 可注入的系统定位实现（单元测试用）；为空时通过 geolocator 获取设备真实位置。
  DevicePositionFetcher? devicePositionFetcher;

  /// 最近一次 [deviceLocation] 失败的原因（可直接展示给用户）。
  String? lastError;

  static final RegExp _hanRegex = RegExp(r'[\u4e00-\u9fff]');

  // ===========================================================================
  // 城市搜索（Open-Meteo 地理编码，支持中文 → 拼音兜底）
  // ===========================================================================

  Future<List<City>> search(String query) async {
    final q = query.trim();
    if (q.isEmpty) return const [];
    final direct = await _searchOpenMeteo(q);
    if (direct.isNotEmpty) return direct;
    if (!_hanRegex.hasMatch(q)) return direct;

    // Open-Meteo 地理编码以英文 / 拼音索引为主，县级市的中文名（如「霍州」）常常搜不到：
    // 去掉行政后缀转成拼音再搜一次（霍州 → huozhou → Huozhou，山西 · 临汾市）。
    final base = _stripAdminSuffix(q);
    if (base.length < 2 || !_hanRegex.hasMatch(base)) return direct;
    final pinyin = PinyinHelper.getPinyinE(base, separator: '', defPinyin: '')
        .replaceAll(RegExp(r'\s+'), '')
        .toLowerCase();
    if (pinyin.isEmpty || pinyin == q.toLowerCase()) return direct;
    final fallback = await _searchOpenMeteo(pinyin);
    if (fallback.isEmpty) return direct;
    final first = fallback.first;
    final inChina = first.country == '中国' || first.country == 'China' || first.country == '中华人民共和国';
    if (inChina) {
      // 用用户输入的中文名替换英文标准名（展示「霍州」而不是「Huozhou」）。
      return [first.copyWith(name: base), ...fallback.skip(1)];
    }
    return fallback;
  }

  Future<List<City>> _searchOpenMeteo(String name) async {
    final uri = Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
      'name': name,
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
      final cityName = raw['name']?.toString();
      if (lat == null || lon == null || cityName == null) continue;
      cities.add(City(
        id: (raw['id'] as num?)?.toInt() ?? 0,
        name: cityName,
        admin1: raw['admin1']?.toString() ?? '',
        country: raw['country']?.toString() ?? '',
        latitude: lat,
        longitude: lon,
        timezone: raw['timezone']?.toString() ?? 'auto',
      ));
    }
    return cities;
  }

  /// 去掉中文行政区后缀：霍州市 → 霍州、临汾市 → 临汾、洪洞县 → 洪洞。
  static String _stripAdminSuffix(String s) {
    const suffixes = ['自治县', '自治州', '自治旗', '市', '县', '区', '旗'];
    for (final suffix in suffixes) {
      if (s.endsWith(suffix) && s.length - suffix.length >= 2) {
        return s.substring(0, s.length - suffix.length);
      }
    }
    return s;
  }

  // ===========================================================================
  // IP 粗略定位（无需权限、无需 API Key）
  // ===========================================================================

  /// 通过 IP 粗略定位，返回“我的位置”城市。
  /// 只使用用户选择的 [ipProvider]；失败时返回 null。
  /// 注意：IP 库通常只登记到省会 / 运营商出口城市（例如山西临汾霍州的宽带 IP 可能显示为太原），
  /// 需要精确到区县时请使用 [deviceLocation]。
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

  // ===========================================================================
  // 系统定位（GPS / 网络位置，精确到区县）+ BigDataCloud 免费逆地理编码
  // ===========================================================================

  /// 通过系统定位（GPS / Wi-Fi / 基站）获取当前位置，再用 BigDataCloud 的免费逆地理编码
  /// （客户端接口，无需 API Key）解析成中文区县 / 城市名，例如「霍州 · 山西」。
  /// 失败时返回 null，并把中文原因写入 [lastError]。
  Future<City?> deviceLocation() async {
    lastError = null;
    ({double latitude, double longitude})? pos;
    try {
      final fetcher = devicePositionFetcher ?? _geolocatorFetch;
      pos = await fetcher();
    } on LocateException catch (e) {
      lastError = e.message;
      return null;
    } catch (_) {
      lastError = '系统定位失败，请确认已开启手机的位置信息并授予定位权限';
      return null;
    }
    final lat = pos?.latitude;
    final lon = pos?.longitude;
    if (lat == null || lon == null || lat.isNaN || lon.isNaN || lat.abs() > 90 || lon.abs() > 180) {
      lastError = '无法获取当前位置，请稍后重试';
      return null;
    }
    try {
      final city = await reverseGeocode(lat, lon);
      if (city != null) return city;
    } catch (_) {
      // 逆地理编码失败不阻塞定位：退化为通用名称 + 坐标，天气仍可正常获取。
    }
    return City(
      name: '当前位置',
      latitude: lat,
      longitude: lon,
      timezone: 'auto',
      isCurrentLocation: true,
    );
  }

  Uri reverseGeocodeUri(double latitude, double longitude) => Uri.https(
        'api.bigdatacloud.net',
        '/data/reverse-geocode-client',
        {
          'latitude': latitude.toStringAsFixed(5),
          'longitude': longitude.toStringAsFixed(5),
          'localityLanguage': 'zh',
        },
      );

  /// BigDataCloud 逆地理编码（免费、无需 API Key、支持中文）。
  Future<City?> reverseGeocode(double latitude, double longitude) async {
    final json = await _getJson(reverseGeocodeUri(latitude, longitude));
    String pick(String key) => (json[key]?.toString() ?? '').trim();

    final locality = pick('locality');
    final city = pick('city');
    final countryCode = pick('countryCode').toUpperCase();
    final subdivision = pick('principalSubdivision');

    // 县级市 / 县 / 旗（如「霍州市」）优先作为名称；否则用城市名（地级市或直辖市，避免只显示「朝阳区」）。
    String rawName;
    final isCountyLevel = (locality.endsWith('市') || locality.endsWith('县') || locality.endsWith('旗')) && locality != city;
    if (isCountyLevel) {
      rawName = locality;
    } else if (city.isNotEmpty) {
      rawName = city;
    } else if (locality.isNotEmpty) {
      rawName = locality;
    } else {
      rawName = subdivision;
    }
    if (rawName.isEmpty) return null;

    final name = _stripRegionSuffix(rawName);
    var admin1 = _stripProvinceSuffix(subdivision);
    if (admin1 == name) admin1 = '';
    final countryRaw = pick('countryName');
    final country = (countryRaw == '中华人民共和国' || countryRaw == "People's Republic of China") ? '中国' : countryRaw;

    return City(
      name: name.isEmpty ? rawName : name,
      admin1: admin1,
      country: country,
      latitude: latitude,
      longitude: longitude,
      timezone: countryCode == 'CN' ? 'Asia/Shanghai' : 'auto',
      isCurrentLocation: true,
    );
  }

  static String _stripRegionSuffix(String s) {
    const suffixes = ['自治县', '自治旗', '市', '县', '旗', '区'];
    for (final suffix in suffixes) {
      if (s.endsWith(suffix) && s.length - suffix.length >= 2) {
        return s.substring(0, s.length - suffix.length);
      }
    }
    return s;
  }

  static String _stripProvinceSuffix(String s) {
    const suffixes = ['特别行政区', '自治区', '省', '市'];
    for (final suffix in suffixes) {
      if (s.endsWith(suffix) && s.length - suffix.length >= 2) {
        return s.substring(0, s.length - suffix.length);
      }
    }
    return s;
  }

  Future<({double latitude, double longitude})?> _geolocatorFetch() async {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) {
      throw LocateException('手机的位置信息（GPS）未开启，请先在系统设置中打开定位后重试');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      throw LocateException('定位权限已被拒绝，请到系统设置 → 应用 → 晴时 → 权限中允许「位置信息」，或在设置中关闭「优先使用系统定位」');
    }
    if (permission == LocationPermission.denied) {
      throw LocateException('未授予定位权限，无法获取当前位置；可重试并允许位置权限，或关闭「优先使用系统定位」改用 IP 定位');
    }
    try {
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return (latitude: p.latitude, longitude: p.longitude);
    } on TimeoutException {
      final last = await Geolocator.getLastKnownPosition();
      if (last != null) return (latitude: last.latitude, longitude: last.longitude);
      throw LocateException('系统定位超时，请到开阔处或靠近窗边后重试');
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