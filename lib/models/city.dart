/// 城市（地点）模型。
library;

class City {
  const City({
    this.id = 0,
    required this.name,
    this.admin1 = '',
    this.country = '',
    required this.latitude,
    required this.longitude,
    this.timezone = 'auto',
    this.isCurrentLocation = false,
  });

  /// Open-Meteo 地理编码 ID；IP 定位或自定义地点为 0。
  final int id;
  final String name;

  /// 一级行政区（省/州）。
  final String admin1;
  final String country;
  final double latitude;
  final double longitude;

  /// IANA 时区名，例如 Asia/Shanghai。
  final String timezone;

  /// 是否由“我的位置”自动定位生成。
  final bool isCurrentLocation;

  /// 同一坐标视为同一城市，用于缓存键与去重。
  String get key => '${latitude.toStringAsFixed(3)},${longitude.toStringAsFixed(3)}';

  String get subtitle {
    final parts = [admin1, country].where((e) => e.isNotEmpty).toSet().toList();
    // 当 admin1 与 country 同名（如直辖市）时不重复展示。
    final filtered = parts.where((p) => p != name).toList();
    return filtered.join(' · ');
  }

  City copyWith({String? name, bool? isCurrentLocation, String? timezone}) => City(
        id: id,
        name: name ?? this.name,
        admin1: admin1,
        country: country,
        latitude: latitude,
        longitude: longitude,
        timezone: timezone ?? this.timezone,
        isCurrentLocation: isCurrentLocation ?? this.isCurrentLocation,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'admin1': admin1,
        'country': country,
        'latitude': latitude,
        'longitude': longitude,
        'timezone': timezone,
        'isCurrentLocation': isCurrentLocation,
      };

  factory City.fromJson(Map<String, dynamic> j) => City(
        id: (j['id'] as num?)?.toInt() ?? 0,
        name: j['name'] as String? ?? '',
        admin1: j['admin1'] as String? ?? '',
        country: j['country'] as String? ?? '',
        latitude: (j['latitude'] as num).toDouble(),
        longitude: (j['longitude'] as num).toDouble(),
        timezone: j['timezone'] as String? ?? 'auto',
        isCurrentLocation: j['isCurrentLocation'] as bool? ?? false,
      );

  @override
  bool operator ==(Object other) => other is City && other.key == key && other.name == name;

  @override
  int get hashCode => Object.hash(key, name);
}