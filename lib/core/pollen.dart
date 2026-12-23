import 'dart:math' as math;

/// 花粉种类与浓度分级（阈值与 Breezy Weather 的 PollenIndex 完全一致）。
class PollenKind {
  const PollenKind(this.key, this.name, this.shortName, this.thresholds);
  final String key;
  final String name;
  final String shortName;

  /// 浓度分级断点（粒/m³），与 Breezy PollenIndex 对齐；用线性插值换算成 0~100 的花粉指数。
  final List<int> thresholds;
}

const List<PollenKind> kPollenKinds = [
  PollenKind('alder', '桤木花粉', '桤木', [0, 10, 60, 100, 500]),
  PollenKind('birch', '桦树花粉', '桦树', [0, 10, 60, 100, 500]),
  PollenKind('grass', '禾本科花粉', '禾本科', [0, 3, 30, 50, 250]),
  PollenKind('mugwort', '蒿属花粉', '蒿属', [0, 3, 30, 50, 250]),
  PollenKind('olive', '橄榄花粉', '橄榄', [0, 20, 100, 200, 500]),
  PollenKind('ragweed', '豚草花粉', '豚草', [0, 3, 30, 50, 250]),
];

/// 与 Breezy `PollenIndex.pollenIndexThresholds` 一致。
const List<int> kPollenIndexThresholds = [0, 25, 50, 75, 100];

const List<String> kPollenLevelNames = ['无', '很低', '低', '中等', '高', '很高'];
const List<int> kPollenLevelColors = [
  0xFFBFBFBF,
  0xFF08C286,
  0xFF6AD555,
  0xFFFFD741,
  0xFFFFAB40,
  0xFFFF3B30,
];

int _lerpIndex(double cp, int bpLo, int bpHi, int inLo, int inHi) {
  return ((inHi - inLo) / (bpHi - bpLo) * (cp - bpLo) + inLo).round();
}

/// 浓度 → 0~100 花粉指数（Breezy `PollenIndex.getIndex` 同款分段线性插值）。
int pollenIndexFor(PollenKind kind, double? concentration) {
  if (concentration == null) return 0;
  final t = kind.thresholds;
  var level = -1;
  for (var i = 0; i < t.length; i++) {
    if (concentration >= t[i]) level = i;
  }
  if (level < 0) return 0;
  if (level < t.length - 1) {
    return _lerpIndex(
      concentration,
      t[level],
      t[level + 1],
      kPollenIndexThresholds[level],
      kPollenIndexThresholds[level + 1],
    );
  }
  return (concentration * kPollenIndexThresholds.last / t.last).round();
}

/// 花粉指数 → 等级 0~4（无/很低/低/中等/高/很高用 0~5 表示，其中 0 为无）。
int pollenLevelNumber(int index) {
  if (index <= 0) return 0;
  if (index < 25) return 1;
  if (index < 50) return 2;
  if (index < 75) return 3;
  if (index < 100) return 4;
  return 5;
}

int pollenColorFor(PollenKind kind, double? concentration) {
  if (concentration == null) return 0xFFBFBFBF;
  return kPollenLevelColors[pollenLevelNumber(pollenIndexFor(kind, concentration))];
}

String pollenLevelNameFor(PollenKind kind, double? concentration) {
  if (concentration == null) return '无可用数据';
  return kPollenLevelNames[pollenLevelNumber(pollenIndexFor(kind, concentration))];
}

/// 当前浓度最高的花粉种类；没有有效浓度时返回 null。
({PollenKind kind, double concentration, int index})? primaryPollen(Map<String, double?>? values) {
  if (values == null) return null;
  PollenKind? bestKind;
  double? bestValue;
  var bestIndex = -1;
  for (final kind in kPollenKinds) {
    final v = values[kind.key];
    if (v == null) continue;
    final idx = pollenIndexFor(kind, v);
    if (idx > bestIndex || (idx == bestIndex && bestValue != null && v > bestValue)) {
      bestKind = kind;
      bestValue = v;
      bestIndex = idx;
    }
  }
  if (bestKind == null || bestValue == null) return null;
  return (kind: bestKind, concentration: bestValue, index: math.max(0, bestIndex));
}
