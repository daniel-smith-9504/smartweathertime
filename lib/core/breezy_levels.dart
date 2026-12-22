import 'dart:math' as math;

import '../models/weather.dart';
import 'weather_utils.dart';

/// Breezy Weather 使用的 AQI 等级体系（与视频中的“空气质量指数等级”一致）。
class AqiInfo {
  const AqiInfo({
    required this.name,
    required this.color,
    required this.range,
    required this.harm,
    required this.description,
  });

  final String name;
  final int color;
  final String range;
  final String harm;
  final String description;
}

const List<AqiInfo> kAqiLevels = [
  AqiInfo(name: '极好', color: 0xFF2BD67B, range: '0 – 19', harm: '> 1 年', description: '空气质量令人满意，空气清洁，适合各类户外活动。'),
  AqiInfo(name: '一般', color: 0xFFF2C21B, range: '20 – 49', harm: '< 1 年', description: '空气质量可接受，极少数异常敏感人群应减少户外活动。'),
  AqiInfo(name: '差', color: 0xFFF27B2C, range: '50 – 99', harm: '< 1 天', description: '易感人群症状有轻度加剧，健康人群出现刺激症状。'),
  AqiInfo(name: '不健康', color: 0xFFEF2F55, range: '100 – 149', harm: '< 1 小时', description: '心脏病和呼吸系统疾病患者应减少体力消耗和户外活动。'),
  AqiInfo(name: '很不健康', color: 0xFFC42BC4, range: '150 – 249', harm: '< 几分钟', description: '心肺疾病患者和老年人应留在室内，避免体力消耗。'),
  AqiInfo(name: '危险', color: 0xFF8B2BE2, range: '250+', harm: '< 1 分钟', description: '所有人都应避免户外活动，尽量留在室内并关好门窗。'),
];

AqiInfo aqiInfo(double? aqi) {
  final v = aqi ?? 0;
  if (v <= 19) return kAqiLevels[0];
  if (v <= 49) return kAqiLevels[1];
  if (v <= 99) return kAqiLevels[2];
  if (v <= 149) return kAqiLevels[3];
  if (v <= 249) return kAqiLevels[4];
  return kAqiLevels[5];
}

/// 蒲福风级表（用于「风况」详情页）。
class BeaufortInfo {
  const BeaufortInfo(this.level, this.name, this.range, this.color);
  final int level;
  final String name;
  final String range;
  final int color;
}

const List<BeaufortInfo> kBeaufortTable = [
  BeaufortInfo(0, '无风', '0 – 0.2 m/s', 0xFF6E7B85),
  BeaufortInfo(1, '软风', '0.3 – 1.5 m/s', 0xFF2BD67B),
  BeaufortInfo(2, '轻风', '1.6 – 3.3 m/s', 0xFF4CC96B),
  BeaufortInfo(3, '微风', '3.4 – 5.4 m/s', 0xFFB8D432),
  BeaufortInfo(4, '和风', '5.5 – 7.9 m/s', 0xFFF2C21B),
  BeaufortInfo(5, '清风', '8.0 – 10.7 m/s', 0xFFF2A31B),
  BeaufortInfo(6, '强风', '10.8 – 13.8 m/s', 0xFFF27B2C),
  BeaufortInfo(7, '疾风', '13.9 – 17.1 m/s', 0xFFEF5B38),
  BeaufortInfo(8, '大风', '17.2 – 20.7 m/s', 0xFFEF2F55),
  BeaufortInfo(9, '烈风', '20.8 – 24.4 m/s', 0xFFDD2B7B),
  BeaufortInfo(10, '狂风', '24.5 – 28.4 m/s', 0xFFC42BC4),
  BeaufortInfo(11, '暴风', '28.5 – 32.6 m/s', 0xFF9B2BE2),
  BeaufortInfo(12, '飓风', '≥ 32.7 m/s', 0xFF6F33D6),
];

/// 太阳/月亮升落数据（月亮升落与月相基于常用近似公式计算，仅用于界面展示）。
class AstroInfo {
  const AstroInfo({
    required this.sunrise,
    required this.sunset,
    required this.moonrise,
    required this.moonset,
    required this.daylight,
    required this.phaseFraction,
    required this.phaseName,
  });

  final DateTime? sunrise;
  final DateTime? sunset;
  final DateTime? moonrise;
  final DateTime? moonset;
  final Duration? daylight;
  final double phaseFraction;
  final String phaseName;

  String get daylightText {
    final d = daylight;
    if (d == null) return '无可用数据';
    final hours = d.inHours;
    final mins = d.inMinutes % 60;
    if (mins == 0) return '$hours 小时';
    return '$hours 小时 $mins 分';
  }
}

DateTime _wrapDay(DateTime day, DateTime t) {
  var dt = DateTime(day.year, day.month, day.day, t.hour, t.minute);
  if (dt.isAfter(DateTime(day.year, day.month, day.day, 23, 59)) || dt.isBefore(DateTime(day.year, day.month, day.day))) {
    // 归一到当天（跨天时保留时分，日期取 day）
    dt = DateTime(day.year, day.month, day.day, t.hour % 24, t.minute);
  }
  return dt;
}

AstroInfo astroInfoFor(WeatherData data, DailyPoint? daily) {
  final today = daily?.date ?? data.cityNow();
  final baseDay = DateTime(today.year, today.month, today.day);
  DateTime? sr = daily?.sunrise;
  DateTime? ss = daily?.sunset;
  // 有些数据源的日出日落可能是 UTC，转换为本地时间。
  if (sr != null && sr.isUtc) sr = sr.toLocal();
  if (ss != null && ss.isUtc) ss = ss.toLocal();
  DateTime? sunrise;
  DateTime? sunset;
  Duration? daylight;
  if (sr != null && ss != null) {
    sunrise = _wrapDay(baseDay, sr);
    sunset = _wrapDay(baseDay, ss);
    if (!sunset.isAfter(sunrise)) {
      sunset = sunset.add(const Duration(days: 1));
    }
    daylight = sunset.difference(sunrise);
    if (daylight.inMinutes < 0 || daylight.inMinutes > 24 * 60) daylight = const Duration(hours: 10);
    if (daily?.daylightSeconds != null && daily!.daylightSeconds! > 0) {
      daylight = Duration(seconds: daily.daylightSeconds!.round());
    }
  } else {
    // 数据源缺少日出/日落时不做任何默认值兜底：保持 null，界面显示「无可用数据」。
    if (daily?.daylightSeconds != null && daily!.daylightSeconds! > 0) {
      daylight = Duration(seconds: daily.daylightSeconds!.round());
    }
  }

  final phase = WeatherUtils.moonPhase(baseDay.add(const Duration(hours: 12)));
  final fraction = phase.$1;
  final phaseName = phase.$3;
  DateTime? moonrise;
  DateTime? moonset;
  if (sunrise != null && sunset != null) {
    // 近似：新月与太阳同升同落，之后每天推迟约 50 分钟（月相比例 × 24h）。
    final riseTotalMin = sunrise.hour * 60 + sunrise.minute + (fraction * 24 * 60).round();
    final setTotalMin = sunset.hour * 60 + sunset.minute + (fraction * 24 * 60).round();
    DateTime fromMinutes(int m) {
      final mm = ((m % (24 * 60)) + (24 * 60)) % (24 * 60);
      return DateTime(baseDay.year, baseDay.month, baseDay.day, mm ~/ 60, mm % 60);
    }
    moonrise = fromMinutes(riseTotalMin);
    moonset = fromMinutes(setTotalMin);
  }

  return AstroInfo(
    sunrise: sunrise,
    sunset: sunset,
    moonrise: moonrise,
    moonset: moonset,
    daylight: daylight,
    phaseFraction: fraction,
    phaseName: phaseName,
  );
}

/// 湿度计：露点温度（Magnus 公式近似），数据源缺失时返回 null。
double? dewPointApprox(double? tempC, double? humidity) {
  if (tempC == null || humidity == null || humidity <= 0) return null;
  const a = 17.27;
  const b = 237.7;
  final rh = humidity.clamp(1, 100) / 100.0;
  final gamma = math.log(rh) + a * tempC / (b + tempC);
  return b * gamma / (a - gamma);
}

/// 根据气温、相对湿度与风速估算体感温度（°C）。
/// - 低温有风：采用加拿大 / 美国通用的风寒指数（Wind Chill，风速按 km/h）；
/// - 高温：采用 Rothfusz 热指数（Heat Index）；
/// - 温和区间：采用澳大利亚气象局 Apparent Temperature 公式。
/// 当数据源没有提供逐小时 / 逐日体感温度时，用它来做插补，并在界面注明为估算值。
double apparentTemperature({required double tempC, double? humidity, double? windKmh}) {
  final rh = (humidity ?? 50).clamp(0, 100).toDouble();
  final v = (windKmh ?? 0).abs();
  if (tempC <= 10 && v >= 1.0) {
    final vv = math.pow(v, 0.16).toDouble();
    final wc = 13.12 + 0.6215 * tempC - 11.37 * vv + 0.3965 * tempC * vv;
    return wc < tempC ? wc : tempC;
  }
  if (tempC >= 27) {
    final t = tempC * 9 / 5 + 32;
    final hiF = -42.379 +
        2.04901523 * t +
        10.14333127 * rh -
        0.22475541 * t * rh -
        0.00683783 * t * t -
        0.05481717 * rh * rh +
        0.00122874 * t * t * rh +
        0.00085282 * t * rh * rh -
        0.00000199 * t * t * rh * rh;
    final hiC = (hiF - 32) * 5 / 9;
    return hiC > tempC ? hiC : tempC;
  }
  final e = (rh / 100) * 6.105 * math.exp(17.27 * tempC / (237.7 + tempC));
  final ws = v / 3.6;
  return tempC + 0.33 * e - 0.70 * ws - 4.0;
}

/// 兼容旧调用：返回估算体感温度（缺气温时返回 null）。
double? apparentTempApprox(double? tempC, double? humidity, double? windKmh) {
  if (tempC == null) return null;
  return apparentTemperature(tempC: tempC, humidity: humidity, windKmh: windKmh);
}
