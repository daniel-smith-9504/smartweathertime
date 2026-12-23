import 'dart:math' as math;

import '../models/weather.dart';

/// 气象指标的分级、风向、月相与生活建议等派生逻辑。
class WeatherUtils {
  WeatherUtils._();

  // ---- 蒲福风级 ----

  static const List<String> _beaufortNames = [
    '无风',
    '软风',
    '轻风',
    '微风',
    '和风',
    '清风',
    '强风',
    '疾风',
    '大风',
    '烈风',
    '狂风',
    '暴风',
    '飓风',
  ];

  /// 输入 km/h，返回 (风级, 名称)。
  static (int, String) beaufort(double kmh) {
    final v = kmh.abs();
    final int level;
    if (v < 1) {
      level = 0;
    } else if (v <= 5) {
      level = 1;
    } else if (v <= 11) {
      level = 2;
    } else if (v <= 19) {
      level = 3;
    } else if (v <= 28) {
      level = 4;
    } else if (v <= 38) {
      level = 5;
    } else if (v <= 49) {
      level = 6;
    } else if (v <= 61) {
      level = 7;
    } else if (v <= 74) {
      level = 8;
    } else if (v <= 88) {
      level = 9;
    } else if (v <= 102) {
      level = 10;
    } else if (v <= 117) {
      level = 11;
    } else {
      level = 12;
    }
    return (level, _beaufortNames[level]);
  }

  // ---- 风向 ----

  static const List<String> _dirs = ['北风', '东北风', '东风', '东南风', '南风', '西南风', '西风', '西北风'];

  static String windDirection(double? degrees) {
    if (degrees == null) return '—';
    final idx = (((degrees % 360) + 360) % 360 / 45).round() % 8;
    return _dirs[idx];
  }

  // ---- 紫外线 ----

  static (String, int) uvLevel(double? uv) {
    final v = uv ?? 0;
    if (v < 3) return ('低', 0xFF35A26B);
    if (v < 6) return ('中等', 0xFFE0A100);
    if (v < 8) return ('高', 0xFFF07A1A);
    if (v < 11) return ('很高', 0xFFE5484D);
    return ('极高', 0xFF8E4EC6);
  }

  // ---- 空气质量（US AQI） ----

  static (String, int, String) aqiLevel(double? aqi) {
    final v = aqi ?? 0;
    if (v <= 50) return ('优', 0xFF2BA36B, '空气质量令人满意，适合户外活动。');
    if (v <= 100) return ('良', 0xFFB8A400, '空气质量可接受，极少数敏感人群应减少长时间户外运动。');
    if (v <= 150) return ('轻度污染', 0xFFF08A24, '敏感人群症状可能加重，建议减少户外剧烈运动。');
    if (v <= 200) return ('中度污染', 0xFFE5484D, '建议减少户外活动，外出佩戴口罩。');
    if (v <= 300) return ('重度污染', 0xFF9B4DCA, '尽量留在室内并关闭门窗，外出做好防护。');
    return ('严重污染', 0xFF7E1E2E, '避免户外活动，务必做好健康防护。');
  }

  // ---- 能见度（阈值与 Breezy visibilityScaleThresholds 一致） ----

  static String visibilityDescription(double? meters) {
    if (meters == null) return '无可用数据';
    if (meters < 1000) return '极差';
    if (meters < 4000) return '差';
    if (meters < 10000) return '一般';
    if (meters < 20000) return '好';
    if (meters < 40000) return '清晰';
    return '极佳';
  }

  static List<({double from, double to, String name})> get visibilityScale => const [
        (from: 0, to: 1000, name: '极差'),
        (from: 1000, to: 4000, name: '差'),
        (from: 4000, to: 10000, name: '一般'),
        (from: 10000, to: 20000, name: '好'),
        (from: 20000, to: 40000, name: '清晰'),
        (from: 40000, to: double.infinity, name: '极佳'),
      ];

  // ---- 云量（阈值与 Breezy CLOUD_COVER_* 一致：1/3/5/7 okta） ----

  static String cloudCoverDescription(double? percent) {
    if (percent == null) return '无可用数据';
    if (percent < 12.5) return '晴空';
    if (percent < 37.5) return '大部晴朗';
    if (percent < 62.5) return '局部多云';
    if (percent < 87.5) return '大部多云';
    return '阴天';
  }

  static List<({double from, double to, String name})> get cloudCoverScale => const [
        (from: 0, to: 12.5, name: '晴空'),
        (from: 12.5, to: 37.5, name: '大部晴朗'),
        (from: 37.5, to: 62.5, name: '局部多云'),
        (from: 62.5, to: 87.5, name: '大部多云'),
        (from: 87.5, to: 100, name: '阴天'),
      ];

  // ---- 月相 ----

  static const List<String> moonPhaseNames = ['新月', '蛾眉月', '上弦月', '盈凸月', '满月', '亏凸月', '下弦月', '残月'];

  /// 计算月相：返回 0~1 的月龄比例（0=新月，0.5=满月）以及阶段序号与名称。
  static (double, int, String) moonPhase(DateTime date) {
    // 以 2000-01-06 18:14 UTC 的新月为基准。
    final epoch = DateTime.utc(2000, 1, 6, 18, 14);
    final days = date.toUtc().difference(epoch).inMilliseconds / Duration.millisecondsPerDay;
    const synodic = 29.530588853;
    final fraction = ((days % synodic) + synodic) % synodic / synodic;
    final index = ((fraction * 8) + 0.5).floor() % 8;
    return (fraction, index, moonPhaseNames[index]);
  }

  // ---- 分钟级降水摘要 ----

  /// 根据未来一小时的 15 分钟降水序列生成一句摘要。
  static String nowcastSummary(List<MinutelyPoint> points) {
    if (points.isEmpty) return '暂无分钟级降水数据';
    final maxP = points.map((e) => e.precip).fold<double>(0, math.max);
    if (maxP < 0.05) return '未来一小时无降水';
    String intensity(double mm) {
      if (mm < 0.5) return '毛毛雨';
      if (mm < 2.5) return '小雨';
      if (mm < 8) return '中雨';
      return '大雨';
    }

    final firstIdx = points.indexWhere((e) => e.precip >= 0.1);
    if (firstIdx <= 0) {
      // 已经开始下：找出何时停。
      var endIdx = -1;
      for (var i = 1; i < points.length; i++) {
        if (points[i].precip < 0.05) {
          endIdx = i;
          break;
        }
      }
      if (endIdx < 0) return '正在下${intensity(maxP)}，未来一小时降水持续';
      return '正在下${intensity(maxP)}，预计约 ${endIdx * 15} 分钟后转弱或停止';
    }
    final startMinutes = firstIdx * 15;
    var endIdx = points.length;
    for (var i = firstIdx; i < points.length; i++) {
      if (points[i].precip < 0.05) {
        endIdx = i;
        break;
      }
    }
    final dur = (endIdx - firstIdx) * 15;
    if (endIdx >= points.length) {
      return '预计约 $startMinutes 分钟后开始下${intensity(maxP)}';
    }
    return '预计约 $startMinutes 分钟后开始下${intensity(maxP)}，持续约 $dur 分钟';
  }

  // ---- 生活建议 ----

  static List<LifeAdvice> lifeAdvice(WeatherData data) {
    final cur = data.current;
    final today = data.today;
    final feels = cur.apparentTemp;
    final advice = <LifeAdvice>[];

    // 穿衣
    String dress;
    if (feels >= 28) {
      dress = '炎热，建议穿短袖、短裤等清凉透气衣物。';
    } else if (feels >= 23) {
      dress = '偏热，短袖或薄衫即可，注意补水。';
    } else if (feels >= 18) {
      dress = '舒适，长袖衬衫或薄外套正合适。';
    } else if (feels >= 12) {
      dress = '微凉，建议穿风衣、夹克或针织衫。';
    } else if (feels >= 5) {
      dress = '较冷，毛衣加外套，早晚注意保暖。';
    } else if (feels >= 0) {
      dress = '冷，建议穿厚外套或棉服。';
    } else {
      dress = '寒冷，羽绒服、围巾和手套都要安排上。';
    }
    advice.add(LifeAdvice(icon: 'checkroom', title: '穿衣', detail: dress, tone: 0));

    // 雨伞
    final prob = today?.precipProbMax ?? 0;
    final raining = const [
      WeatherKind.drizzle,
      WeatherKind.rain,
      WeatherKind.heavyRain,
      WeatherKind.thunder,
      WeatherKind.hail,
      WeatherKind.sleet,
    ].contains(cur.kind);
    String umbrella;
    if (raining || prob >= 60) {
      umbrella = '有降水，出门记得带伞。';
    } else if (prob >= 30) {
      umbrella = '可能有阵性降水，建议备一把折叠伞。';
    } else {
      umbrella = '降水概率低，无需带伞。';
    }
    advice.add(LifeAdvice(icon: 'umbrella', title: '雨伞', detail: umbrella, tone: 1));

    // 运动
    final wind = cur.windSpeed ?? 0;
    final aqi = data.air?.usAqi ?? data.air?.cnAqi ?? 0;
    String sport;
    if (raining || cur.kind == WeatherKind.snow || wind >= 30 || aqi > 150) {
      sport = '天气或空气条件不佳，建议改为室内运动。';
    } else if (feels >= 32) {
      sport = '气温偏高，建议清晨或傍晚进行低强度运动。';
    } else if (feels <= -5) {
      sport = '天气寒冷，户外运动请充分热身并注意保暖。';
    } else {
      sport = '天气条件不错，适合户外跑步、散步或骑行。';
    }
    advice.add(LifeAdvice(icon: 'sports', title: '运动', detail: sport, tone: 2));

    // 晾晒
    final cloud = cur.cloudCover ?? 0;
    String dry;
    if (raining || prob >= 50) {
      dry = '有降水可能，不适合把衣物晾在室外。';
    } else if (cloud >= 80) {
      dry = '云层较厚，晾晒干得慢，建议延长晾晒时间。';
    } else {
      dry = '阳光和通风条件尚可，适宜晾晒衣物和被褥。';
    }
    advice.add(LifeAdvice(icon: 'dry', title: '晾晒', detail: dry, tone: 3));

    // 防晒
    final uv = today?.uvMax ?? cur.uvIndex ?? 0;
    String sun;
    if (uv >= 8) {
      sun = '紫外线很强，尽量避开正午，做好全面防晒。';
    } else if (uv >= 5) {
      sun = '紫外线较强，外出建议涂抹防晒霜、戴遮阳帽。';
    } else if (uv >= 3) {
      sun = '紫外线中等，长时间户外活动建议适当防晒。';
    } else {
      sun = '紫外线较弱，无需特别防晒。';
    }
    advice.add(LifeAdvice(icon: 'sun', title: '防晒', detail: sun, tone: 4));

    // 空气质量提示
    if (aqi > 100) {
      advice.add(LifeAdvice(
        icon: 'mask',
        title: '空气',
        detail: aqiLevel(aqi).$3,
        tone: 5,
      ));
    }
    return advice;
  }
}

class LifeAdvice {
  const LifeAdvice({required this.icon, required this.title, required this.detail, required this.tone});

  final String icon;
  final String title;
  final String detail;
  final int tone;
}