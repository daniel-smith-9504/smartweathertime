import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../core/lunar_utils.dart';
import '../../core/weather_utils.dart';
import '../../models/app_settings.dart';
import '../../models/weather.dart';
import '../../widgets/charts.dart';
import '../../widgets/weather_icon.dart';

/// Breezy Weather 风格的「天气情况」详情页：
/// 顶部横向日期条（含农历）→ 昼/夜温度与偏差 → 逐小时天气图标与温度曲线（实际 / 体感）
/// → 供热度日 → 降水概率 → 风况 / 空气质量 / 日月升落；右下角可展开浮动目录快速跳转。
class WeatherDetailPage extends StatefulWidget {
  const WeatherDetailPage({
    super.key,
    required this.data,
    required this.settings,
    this.initialDayIndex = 0,
  });

  final WeatherData data;
  final AppSettings settings;
  final int initialDayIndex;

  @override
  State<WeatherDetailPage> createState() => _WeatherDetailPageState();
}

class _WeatherDetailPageState extends State<WeatherDetailPage> {
  static const _sections = ['weather', 'wind', 'air', 'precip', 'sunmoon'];

  late int _selected;
  late final ScrollController _scroll;
  late final ScrollController _dateScroll;
  final Map<String, GlobalKey> _keys = {for (final id in _sections) id: GlobalKey()};
  bool _feelsLike = false;
  bool _menuOpen = false;

  @override
  void initState() {
    super.initState();
    final last = widget.data.daily.isEmpty ? 0 : widget.data.daily.length - 1;
    _selected = widget.initialDayIndex.clamp(0, last);
    _scroll = ScrollController();
    _dateScroll = ScrollController(initialScrollOffset: math.max(0.0, _selected * 90.0 - 120.0));
  }

  @override
  void dispose() {
    _scroll.dispose();
    _dateScroll.dispose();
    super.dispose();
  }

  void _selectDay(int index) {
    setState(() {
      _selected = index;
    });
  }

  void _jumpTo(String id) {
    setState(() => _menuOpen = false);
    final ctx = _keys[id]?.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeOutCubic,
        alignment: 0.04,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF0E141B) : const Color(0xFFF3F7FB);
    final card = isDark ? const Color(0xFF17212B) : Colors.white;
    final border = isDark ? Colors.white.withValues(alpha: 0.06) : scheme.outlineVariant.withValues(alpha: 0.45);
    final text = isDark ? const Color(0xFFE8EEF4) : scheme.onSurface;
    final muted = isDark ? const Color(0xFF9BAAB8) : scheme.onSurfaceVariant;
    final accent = isDark ? const Color(0xFF4FC3F7) : const Color(0xFF1F8FD6);
    final menuBg = isDark ? const Color(0xFF155469) : const Color(0xFF0F5E75);

    if (widget.data.daily.isEmpty) {
      return Scaffold(
        backgroundColor: bg,
        appBar: AppBar(backgroundColor: bg, foregroundColor: text, title: const Text('天气情况')),
        body: Center(child: Text('暂无逐日预报数据', style: TextStyle(color: muted))),
      );
    }

    final data = widget.data;
    final settings = widget.settings;
    final day = data.daily[_selected];
    final today = data.cityNow();
    final isToday = Fmt.isSameDay(day.date, today);

    // 逐小时（仅返回落在所选日期内的点；中国天气只提供约 24 小时，部分日期会为空）。
    final hourly = data.hourly.where((p) => Fmt.isSameDay(p.time, day.date)).toList();

    // 偏差基准：用未来多日（最多 15 天）的平均高/低温作为“标准值”。
    final maxes = data.daily.map((d) => d.tempMax).whereType<double>().toList();
    final mins = data.daily.map((d) => d.tempMin).whereType<double>().toList();
    final avgHigh = maxes.isEmpty ? null : maxes.reduce((a, b) => a + b) / maxes.length;
    final avgLow = mins.isEmpty ? null : mins.reduce((a, b) => a + b) / mins.length;

    double? devHigh;
    if (day.tempMax != null && avgHigh != null) {
      devHigh = Fmt.convertTemp(day.tempMax!, settings.tempUnit) - Fmt.convertTemp(avgHigh, settings.tempUnit);
    }
    double? devLow;
    if (day.tempMin != null && avgLow != null) {
      devLow = Fmt.convertTemp(day.tempMin!, settings.tempUnit) - Fmt.convertTemp(avgLow, settings.tempUnit);
    }
    final spanDays = data.daily.length;

    double? meanC;
    if (day.tempMax != null && day.tempMin != null) {
      meanC = (day.tempMax! + day.tempMin!) / 2;
    } else {
      meanC = day.tempMax ?? day.tempMin;
    }

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                _buildTopBar(context, text),
                Expanded(
                  child: SingleChildScrollView(
                    controller: _scroll,
                    padding: const EdgeInsets.only(bottom: 108),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _DateStrip(
                          days: data.daily,
                          today: today,
                          selected: _selected,
                          controller: _dateScroll,
                          accent: accent,
                          text: text,
                          muted: muted,
                          onSelected: _selectDay,
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // ---------------- 天气情况 ----------------
                              Column(
                                key: _keys['weather'],
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: _DayNightBlock(
                                          title: '白天',
                                          tempC: day.tempMax,
                                          tempUnit: settings.tempUnit,
                                          deviation: devHigh,
                                          kind: day.kind,
                                          label: day.label,
                                          isDay: true,
                                          text: text,
                                          muted: muted,
                                        ),
                                      ),
                                      Expanded(
                                        child: _DayNightBlock(
                                          title: '夜间',
                                          tempC: day.tempMin,
                                          tempUnit: settings.tempUnit,
                                          deviation: devLow,
                                          kind: day.nightKind,
                                          label: day.nightLabel,
                                          isDay: false,
                                          text: text,
                                          muted: muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    spanDays > 1
                                        ? '偏差 = 当天最高 / 最低温 − 未来 $spanDays 天平均高 / 低温'
                                        : '偏差 = 当天最高 / 最低温 − 平均高 / 低温',
                                    style: TextStyle(fontSize: 11.5, color: muted.withValues(alpha: 0.85)),
                                  ),
                                  const SizedBox(height: 14),
                                  _HourlyDetailChart(
                                    key: ValueKey('hourly-${day.date.month}-${day.date.day}'),
                                    points: hourly,
                                    feelsLike: _feelsLike,
                                    tempUnit: settings.tempUnit,
                                    baselineC: meanC ?? day.tempMax ?? day.tempMin ?? 0,
                                    accent: accent,
                                    text: text,
                                    muted: muted,
                                    card: card,
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _TogglePill(
                                          label: '实际温度',
                                          selected: !_feelsLike,
                                          accent: accent,
                                          card: card,
                                          text: text,
                                          onTap: () => setState(() => _feelsLike = false),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: _TogglePill(
                                          label: '体感温度',
                                          selected: _feelsLike,
                                          accent: accent,
                                          card: card,
                                          text: text,
                                          onTap: () => setState(() => _feelsLike = true),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _feelsLike
                                        ? (hourly.any((p) => p.apparentTemp != null)
                                            ? '体感温度。'
                                            : '体感温度（当前数据源未提供逐小时体感，暂无时按实际温度显示）。')
                                        : '实际温度。',
                                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: text),
                                  ),
                                  const SizedBox(height: 14),
                                  _HddRow(meanC: meanC, tempUnit: settings.tempUnit, text: text, muted: muted),
                                  const SizedBox(height: 6),
                                ],
                              ),

                              // ---------------- 降水概率 ----------------
                              _PrecipSection(
                                key: _keys['precip'],
                                day: day,
                                hourly: hourly,
                                text: text,
                                muted: muted,
                                accent: accent,
                                card: card,
                              ),
                              const SizedBox(height: 22),

                              // ---------------- 风况 ----------------
                              _DetailCard(
                                key: _keys['wind'],
                                title: '风况',
                                card: card,
                                border: border,
                                text: text,
                                muted: muted,
                                child: _WindContent(
                                  day: day,
                                  settings: settings,
                                  text: text,
                                  muted: muted,
                                  card: card,
                                ),
                              ),
                              const SizedBox(height: 14),

                              // ---------------- 空气质量 ----------------
                              _DetailCard(
                                key: _keys['air'],
                                title: '空气质量',
                                card: card,
                                border: border,
                                text: text,
                                muted: muted,
                                child: _AirContent(data: data, text: text, muted: muted, card: card),
                              ),
                              const SizedBox(height: 14),

                              // ---------------- 日月升落 ----------------
                              _DetailCard(
                                key: _keys['sunmoon'],
                                title: '日月升落',
                                card: card,
                                border: border,
                                text: text,
                                muted: muted,
                                child: _SunMoonContent(
                                  day: day,
                                  date: day.date,
                                  isToday: isToday,
                                  cityNow: today,
                                  text: text,
                                  muted: muted,
                                  accent: accent,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            if (_menuOpen)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _menuOpen = false),
                  child: ColoredBox(color: Colors.black.withValues(alpha: 0.18)),
                ),
              ),
            Positioned(
              right: 16,
              bottom: 18,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (_menuOpen) ...[
                    _MenuPill(icon: Icons.thermostat_rounded, label: '天气情况', color: menuBg, onTap: () => _jumpTo('weather')),
                    const SizedBox(height: 10),
                    _MenuPill(icon: Icons.air_rounded, label: '风况', color: menuBg, onTap: () => _jumpTo('wind')),
                    const SizedBox(height: 10),
                    _MenuPill(icon: Icons.blur_on_rounded, label: '空气质量', color: menuBg, onTap: () => _jumpTo('air')),
                    const SizedBox(height: 10),
                    _MenuPill(icon: Icons.water_drop_outlined, label: '降水量', color: menuBg, onTap: () => _jumpTo('precip')),
                    const SizedBox(height: 10),
                    _MenuPill(icon: Icons.nightlight_round, label: '日月升落', color: menuBg, onTap: () => _jumpTo('sunmoon')),
                    const SizedBox(height: 10),
                  ],
                  Material(
                    color: _menuOpen ? accent : const Color(0xFF1D6C80),
                    borderRadius: BorderRadius.circular(_menuOpen ? 28 : 20),
                    elevation: 6,
                    shadowColor: Colors.black.withValues(alpha: 0.35),
                    child: InkWell(
                      onTap: () => setState(() => _menuOpen = !_menuOpen),
                      borderRadius: BorderRadius.circular(_menuOpen ? 28 : 20),
                      child: SizedBox(
                        width: 56,
                        height: 56,
                        child: Icon(
                          _menuOpen ? Icons.close_rounded : Icons.thermostat_rounded,
                          color: _menuOpen ? const Color(0xFF0B1D26) : Colors.white,
                          size: 27,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context, Color text) {
    return SizedBox(
      height: 56,
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: Icon(Icons.arrow_back_rounded, color: text),
            tooltip: '返回',
          ),
          Expanded(
            child: Center(
              child: Text(
                '天气情况',
                style: TextStyle(fontSize: 23, fontWeight: FontWeight.w500, color: text),
              ),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}

// =============================================================================
// 顶部日期条（含农历）
// =============================================================================

class _DateStrip extends StatelessWidget {
  const _DateStrip({
    required this.days,
    required this.today,
    required this.selected,
    required this.controller,
    required this.accent,
    required this.text,
    required this.muted,
    required this.onSelected,
  });

  final List<DailyPoint> days;
  final DateTime today;
  final int selected;
  final ScrollController controller;
  final Color accent;
  final Color text;
  final Color muted;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 106,
      child: ListView.separated(
        controller: controller,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        itemCount: days.length,
        separatorBuilder: (_, _) => const SizedBox(width: 4),
        itemBuilder: (context, i) {
          final d = days[i].date;
          final isSelected = i == selected;
          final lunar = LunarCalendar.infoFor(d);
          final color = isSelected ? accent : text;
          return SizedBox(
            width: 86,
            child: InkWell(
              onTap: () => onSelected(i),
              borderRadius: BorderRadius.circular(10),
              child: Column(
                children: [
                  const SizedBox(height: 6),
                  Text(
                    Fmt.dayLabel(d, today),
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: color.withValues(alpha: isSelected ? 1 : 0.85)),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${d.day}日',
                    style: TextStyle(fontSize: 25, fontWeight: FontWeight.w500, color: color, height: 1.15),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${lunar.lunarMonth}${lunar.lunarDay}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: isSelected ? accent.withValues(alpha: 0.92) : muted,
                    ),
                  ),
                  const Spacer(),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    height: 3,
                    width: isSelected ? 72 : 0,
                    decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(3)),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// =============================================================================
// 昼 / 夜温度块
// =============================================================================

class _DayNightBlock extends StatelessWidget {
  const _DayNightBlock({
    required this.title,
    required this.tempC,
    required this.tempUnit,
    required this.deviation,
    required this.kind,
    required this.label,
    required this.isDay,
    required this.text,
    required this.muted,
  });

  final String title;
  final double? tempC;
  final TempUnit tempUnit;
  final double? deviation;
  final WeatherKind kind;
  final String label;
  final bool isDay;
  final Color text;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    final dev = deviation;
    final devText = dev == null ? '偏差 —' : '偏差 ${dev >= 0 ? '+' : ''}${dev.toStringAsFixed(1)}°';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: text)),
            if (!isDay) ...[
              const SizedBox(width: 6),
              Icon(Icons.info_outline_rounded, size: 17, color: muted),
            ],
          ],
        ),
        const SizedBox(height: 4),
        Text(
          tempC == null ? '—' : Fmt.temp(tempC!, tempUnit),
          style: TextStyle(fontSize: 40, fontWeight: FontWeight.w500, color: text, height: 1.05),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Flexible(
              child: Text(
                devText,
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: text),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 5),
            Icon(Icons.info_outline_rounded, size: 18, color: text.withValues(alpha: 0.85)),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            WeatherIllustration(kind: kind, isDay: isDay, size: 54, animate: false),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: text, height: 1.15),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// =============================================================================
// 逐小时天气图标 + 温度曲线（实际 / 体感），带日均基准线
// =============================================================================

class _HourlyDetailChart extends StatefulWidget {
  const _HourlyDetailChart({
    super.key,
    required this.points,
    required this.feelsLike,
    required this.tempUnit,
    required this.baselineC,
    required this.accent,
    required this.text,
    required this.muted,
    required this.card,
  });

  final List<HourlyPoint> points;
  final bool feelsLike;
  final TempUnit tempUnit;
  final double baselineC;
  final Color accent;
  final Color text;
  final Color muted;
  final Color card;

  @override
  State<_HourlyDetailChart> createState() => _HourlyDetailChartState();
}

class _HourlyDetailChartState extends State<_HourlyDetailChart> {
  static const double _stepW = 52.0;
  late final ScrollController _controller;

  @override
  void initState() {
    super.initState();
    // 今天：默认滚动到当前小时附近。
    var offset = 0.0;
    final now = DateTime.now();
    final idx = widget.points.indexWhere((p) => !p.time.isBefore(DateTime(now.year, now.month, now.day, now.hour)));
    if (idx > 0) offset = math.max(0.0, (idx - 2) * _stepW);
    _controller = ScrollController(initialScrollOffset: offset);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pts = widget.points;
    if (pts.isEmpty) {
      return Container(
        height: 132,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: widget.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
        ),
        child: Text(
          '该日暂无逐小时预报（中国天气仅提供未来约 24 小时逐小时数据）',
          style: TextStyle(fontSize: 12.5, color: widget.muted),
          textAlign: TextAlign.center,
        ),
      );
    }

    final valuesC = <double>[];
    for (final p in pts) {
      final v = widget.feelsLike ? (p.apparentTemp ?? p.temp) : p.temp;
      valuesC.add(v ?? widget.baselineC);
    }
    var lo = valuesC.reduce(math.min);
    var hi = valuesC.reduce(math.max);
    lo = math.min(lo, widget.baselineC);
    hi = math.max(hi, widget.baselineC);
    if ((hi - lo).abs() < 4) {
      final mid = (hi + lo) / 2;
      lo = mid - 2;
      hi = mid + 2;
    } else {
      lo -= 1;
      hi += 1;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final chartW = math.max(constraints.maxWidth, pts.length * _stepW);
        const height = 252.0;
        final iconStep = pts.length <= 10 ? 2 : 3;
        return SizedBox(
          height: height,
          child: SingleChildScrollView(
            controller: _controller,
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: chartW,
              height: height,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _HourlyDetailPainter(
                        points: pts,
                        valuesC: valuesC,
                        baselineC: widget.baselineC,
                        lo: lo,
                        hi: hi,
                        stepW: _stepW,
                        tempUnit: widget.tempUnit,
                        text: widget.text,
                        muted: widget.muted,
                      ),
                    ),
                  ),
                  for (var i = 0; i < pts.length; i += iconStep)
                    Positioned(
                      left: _stepW * i + _stepW / 2 - 16,
                      top: 2,
                      child: WeatherIllustration(
                        kind: pts[i].kind,
                        isDay: pts[i].isDay,
                        size: 32,
                        animate: false,
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _HourlyDetailPainter extends CustomPainter {
  _HourlyDetailPainter({
    required this.points,
    required this.valuesC,
    required this.baselineC,
    required this.lo,
    required this.hi,
    required this.stepW,
    required this.tempUnit,
    required this.text,
    required this.muted,
  });

  final List<HourlyPoint> points;
  final List<double> valuesC;
  final double baselineC;
  final double lo;
  final double hi;
  final double stepW;
  final TempUnit tempUnit;
  final Color text;
  final Color muted;

  static const double _top = 54;
  static const double _bottom = 34;
  static const double _left = 10;
  static const double _right = 38;

  @override
  void paint(Canvas canvas, Size size) {
    if (valuesC.isEmpty) return;
    final plotH = size.height - _top - _bottom;
    final plotBottom = _top + plotH;
    final range = hi - lo;
    double yFor(double c) => _top + (1 - (Fmt.convertTemp(c, tempUnit) - Fmt.convertTemp(lo, tempUnit)) /
        (Fmt.convertTemp(hi, tempUnit) - Fmt.convertTemp(lo, tempUnit))) * plotH;
    // 避免单位换算后 range 为 0 的极端情况。
    if (range.abs() < 0.001) return;

    // 横向网格 + 右侧刻度
    final gridPaint = Paint()
      ..color = muted.withValues(alpha: 0.16)
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final v = lo + (hi - lo) * i / 3;
      final y = yFor(v);
      canvas.drawLine(Offset(_left, y), Offset(size.width - _right, y), gridPaint);
      _paintText(
        canvas,
        Fmt.temp(v, tempUnit),
        Offset(size.width - _right + 6, y - 8),
        TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: muted),
        width: 32,
        align: TextAlign.left,
      );
    }

    // 日均基准线（虚线）
    final baseY = yFor(baselineC);
    final dashPaint = Paint()
      ..color = muted.withValues(alpha: 0.65)
      ..strokeWidth = 1.2;
    const dashW = 5.0;
    const gapW = 4.0;
    for (var x = _left; x < size.width - _right; x += dashW + gapW) {
      canvas.drawLine(Offset(x, baseY), Offset(math.min(x + dashW, size.width - _right), baseY), dashPaint);
    }

    // 温度曲线点：按时间等间距
    final pts = <Offset>[];
    for (var i = 0; i < valuesC.length; i++) {
      pts.add(Offset(_left + stepW * i + stepW / 2, yFor(valuesC[i])));
    }
    if (pts.isEmpty) return;

    final curve = _smoothPath(pts);
    if (pts.length > 1) {
      final area = Path.from(curve)
        ..lineTo(pts.last.dx, plotBottom)
        ..lineTo(pts.first.dx, plotBottom)
        ..close();
      final fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFF43C5A0).withValues(alpha: 0.30),
            const Color(0xFF3B8FE8).withValues(alpha: 0.16),
            const Color(0xFF3B8FE8).withValues(alpha: 0.02),
          ],
        ).createShader(Rect.fromLTWH(0, _top, size.width, plotH));
      canvas.drawPath(area, fillPaint);

      final linePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: const [Color(0xFF3B8FE8), Color(0xFF43C5A0), Color(0xFF8BC34A)],
        ).createShader(Rect.fromLTWH(0, _top, size.width, plotH));
      canvas.drawPath(curve, linePaint);
    }

    // 每 3 小时一个小圆点
    final dotPaint = Paint()..color = const Color(0xFFE8F5E9).withValues(alpha: 0.9);
    final dotBorder = Paint()
      ..color = const Color(0xFF3B8FE8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    for (var i = 0; i < pts.length; i += 3) {
      canvas.drawCircle(pts[i], 3.4, dotBorder);
      canvas.drawCircle(pts[i], 2.2, dotPaint);
    }

    // 底部时间标签（每 6 小时）
    final labelStep = points.length <= 10 ? 2 : 6;
    for (var i = 0; i < points.length; i += labelStep) {
      final t = points[i].time;
      final label = '${t.hour.toString().padLeft(2, '0')}:00';
      final x = _left + stepW * i + stepW / 2;
      _paintText(
        canvas,
        label,
        Offset(x - 22, plotBottom + 8),
        TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: muted),
        width: 44,
        align: TextAlign.center,
      );
    }
  }

  Path _smoothPath(List<Offset> pts) {
    final path = Path();
    if (pts.isEmpty) return path;
    path.moveTo(pts.first.dx, pts.first.dy);
    if (pts.length == 1) return path;
    for (var i = 0; i < pts.length - 1; i++) {
      final p0 = i == 0 ? pts[i] : pts[i - 1];
      final p1 = pts[i];
      final p2 = pts[i + 1];
      final p3 = i + 2 < pts.length ? pts[i + 2] : pts[i + 1];
      final c1 = p1 + (p2 - p0) / 6;
      final c2 = p2 - (p3 - p1) / 6;
      path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
    }
    return path;
  }

  void _paintText(Canvas canvas, String message, Offset offset, TextStyle style,
      {double width = 80, TextAlign align = TextAlign.left}) {
    final tp = TextPainter(
      text: TextSpan(text: message, style: style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      textAlign: align,
    )..layout(minWidth: width, maxWidth: width);
    tp.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _HourlyDetailPainter old) =>
      old.valuesC != valuesC ||
      old.baselineC != baselineC ||
      old.lo != lo ||
      old.hi != hi ||
      old.tempUnit != tempUnit ||
      old.text != text ||
      old.muted != muted;
}

// =============================================================================
// 实际温度 / 体感温度切换胶囊
// =============================================================================

class _TogglePill extends StatelessWidget {
  const _TogglePill({
    required this.label,
    required this.selected,
    required this.accent,
    required this.card,
    required this.text,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color accent;
  final Color card;
  final Color text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? accent : card,
      borderRadius: BorderRadius.circular(30),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(30),
        child: SizedBox(
          height: 58,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (selected) ...[
                Icon(Icons.check_rounded, size: 22, color: const Color(0xFF0B1D26)),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: selected ? const Color(0xFF0B1D26) : text.withValues(alpha: 0.9),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// 供热度日
// =============================================================================

class _HddRow extends StatelessWidget {
  const _HddRow({required this.meanC, required this.tempUnit, required this.text, required this.muted});

  final double? meanC;
  final TempUnit tempUnit;
  final Color text;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    final hdd = meanC == null ? null : math.max(0.0, 18.0 - meanC!);
    final hddText = hdd == null
        ? '—'
        : '${hdd == hdd.roundToDouble() ? hdd.round().toString() : hdd.toStringAsFixed(1)}°C';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(Icons.local_fire_department_rounded, size: 30, color: text.withValues(alpha: 0.92)),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('供热度日', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: text)),
                const SizedBox(width: 6),
                Icon(Icons.info_outline_rounded, size: 17, color: text.withValues(alpha: 0.85)),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              hddText,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: text),
            ),
          ],
        ),
        const Spacer(),
        if (meanC != null)
          Text(
            '日均 ${Fmt.temp(meanC!, tempUnit)}',
            style: TextStyle(fontSize: 12.5, color: muted, fontWeight: FontWeight.w500),
          ),
      ],
    );
  }
}

// =============================================================================
// 降水概率（白天 / 夜间）
// =============================================================================

class _PrecipSection extends StatelessWidget {
  const _PrecipSection({
    super.key,
    required this.day,
    required this.hourly,
    required this.text,
    required this.muted,
    required this.accent,
    required this.card,
  });

  final DailyPoint day;
  final List<HourlyPoint> hourly;
  final Color text;
  final Color muted;
  final Color accent;
  final Color card;

  @override
  Widget build(BuildContext context) {
    final fallback = day.precipProbMax ?? 0.0;
    var dayProb = fallback;
    var nightProb = fallback;
    final dayVals = hourly
        .where((p) => p.isDay)
        .map((p) => p.precipProb)
        .whereType<double>()
        .toList();
    final nightVals = hourly
        .where((p) => !p.isDay)
        .map((p) => p.precipProb)
        .whereType<double>()
        .toList();
    if (dayVals.isNotEmpty) dayProb = dayVals.reduce(math.max);
    if (nightVals.isNotEmpty) nightProb = nightVals.reduce(math.max);

    Widget col(String title, double p) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: text)),
          const SizedBox(height: 4),
          Text(
            '${p.round()}%',
            style: TextStyle(fontSize: 46, fontWeight: FontWeight.w500, color: text, height: 1.05),
          ),
        ],
      );
    }

    final extras = <String>[];
    if (day.precipSum != null) extras.add('降水量 ${day.precipSum!.toStringAsFixed(1)} mm');
    if (day.precipHours != null && day.precipHours! > 0) extras.add('降水时长 ${day.precipHours!.round()} 小时');

    return Container(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('降水概率', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w700, color: text)),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: col('白天', dayProb)),
              Expanded(child: col('夜间', nightProb)),
            ],
          ),
          if (extras.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(extras.join(' · '), style: TextStyle(fontSize: 13, color: muted, fontWeight: FontWeight.w500)),
          ],
        ],
      ),
    );
  }
}

// =============================================================================
// 通用详情卡片与各分区内容
// =============================================================================

class _DetailCard extends StatelessWidget {
  const _DetailCard({
    super.key,
    required this.title,
    required this.card,
    required this.border,
    required this.text,
    required this.muted,
    required this.child,
  });

  final String title;
  final Color card;
  final Color border;
  final Color text;
  final Color muted;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 16),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: text)),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.sub,
    required this.card,
    required this.text,
    required this.muted,
  });

  final String label;
  final String value;
  final String sub;
  final Color card;
  final Color text;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: muted.withValues(alpha: 0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: muted)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: text, height: 1.15)),
          ),
          const SizedBox(height: 2),
          Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: muted)),
        ],
      ),
    );
  }
}

class _WindContent extends StatelessWidget {
  const _WindContent({
    required this.day,
    required this.settings,
    required this.text,
    required this.muted,
    required this.card,
  });

  final DailyPoint day;
  final AppSettings settings;
  final Color text;
  final Color muted;
  final Color card;

  @override
  Widget build(BuildContext context) {
    final wind = day.windMax;
    final gust = day.gustMax;
    final beaufort = WeatherUtils.beaufort(wind ?? 0);
    final gustBeaufort = gust == null ? null : WeatherUtils.beaufort(gust);
    final dir = day.windDirDominant == null ? '—' : WeatherUtils.windDirection(day.windDirDominant);
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 8.0;
        final w = (constraints.maxWidth - gap) / 2;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            SizedBox(
              width: w,
              child: _MetricTile(
                label: '最大风速',
                value: wind == null ? '—' : Fmt.wind(wind, settings.windUnit),
                sub: '${beaufort.$1} 级 · ${beaufort.$2}',
                card: card,
                text: text,
                muted: muted,
              ),
            ),
            SizedBox(
              width: w,
              child: _MetricTile(
                label: '阵风',
                value: gust == null ? '—' : Fmt.wind(gust, settings.windUnit),
                sub: gustBeaufort == null ? '—' : '${gustBeaufort.$1} 级 · ${gustBeaufort.$2}',
                card: card,
                text: text,
                muted: muted,
              ),
            ),
            SizedBox(
              width: w,
              child: _MetricTile(
                label: '风向',
                value: dir,
                sub: day.windDirDominant == null ? '—' : '${day.windDirDominant!.round()}°',
                card: card,
                text: text,
                muted: muted,
              ),
            ),
            SizedBox(
              width: w,
              child: _MetricTile(
                label: '体感范围',
                value: day.apparentMax == null
                    ? '—'
                    : '${Fmt.temp(day.apparentMin ?? day.apparentMax!, settings.tempUnit)} ~ ${Fmt.temp(day.apparentMax!, settings.tempUnit)}',
                sub: '早晚与午后体感',
                card: card,
                text: text,
                muted: muted,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _AirContent extends StatelessWidget {
  const _AirContent({required this.data, required this.text, required this.muted, required this.card});

  final WeatherData data;
  final Color text;
  final Color muted;
  final Color card;

  @override
  Widget build(BuildContext context) {
    final air = data.air;
    if (air == null || air.isEmpty) {
      return Text('当前地区暂无空气质量数据', style: TextStyle(fontSize: 13.5, color: muted));
    }
    final isCn = air.usAqi == null && air.cnAqi != null;
    final aqi = air.usAqi ?? air.cnAqi ?? air.europeanAqi ?? 0;
    final level = WeatherUtils.aqiLevel(aqi);
    final levelColor = Color(level.$2);

    String val(double? v) {
      if (v == null) return '—';
      return v >= 100 ? v.round().toString() : v.toStringAsFixed(v < 10 ? 1 : 0);
    }

    final pollutants = <(String, double?)>[
      ('PM2.5', air.pm25),
      ('PM10', air.pm10),
      ('O₃', air.o3),
      ('NO₂', air.no2),
      ('SO₂', air.so2),
      ('CO', air.co),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(aqi.round().toString(),
                style: TextStyle(fontSize: 38, fontWeight: FontWeight.w700, color: text, height: 0.95)),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: levelColor.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(20)),
              child: Text(level.$1, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: levelColor)),
            ),
            const SizedBox(width: 8),
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(isCn ? 'AQI · 中国标准' : 'AQI · 美国标准',
                  style: TextStyle(fontSize: 11.5, color: muted)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(level.$3, style: TextStyle(fontSize: 13, color: muted, height: 1.45)),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            const gap = 8.0;
            final w = (constraints.maxWidth - gap * 2) / 3;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final p in pollutants)
                  SizedBox(
                    width: w,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                      decoration: BoxDecoration(
                        color: card,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: muted.withValues(alpha: 0.12)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.$1, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: muted)),
                          const SizedBox(height: 2),
                          Text(val(p.$2), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: text)),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _SunMoonContent extends StatelessWidget {
  const _SunMoonContent({
    required this.day,
    required this.date,
    required this.isToday,
    required this.cityNow,
    required this.text,
    required this.muted,
    required this.accent,
  });

  final DailyPoint day;
  final DateTime date;
  final bool isToday;
  final DateTime cityNow;
  final Color text;
  final Color muted;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    double? progress;
    if (isToday && day.sunrise != null && day.sunset != null) {
      final total = day.sunset!.difference(day.sunrise!).inSeconds;
      final elapsed = cityNow.difference(day.sunrise!).inSeconds;
      if (total > 0 && elapsed >= 0 && elapsed <= total) progress = elapsed / total;
    }
    final moon = WeatherUtils.moonPhase(DateTime(date.year, date.month, date.day, 20, 0));

    Widget stat(String label, String value) {
      return Expanded(
        child: Column(
          children: [
            Text(label, style: TextStyle(fontSize: 12, color: muted, fontWeight: FontWeight.w600)),
            const SizedBox(height: 3),
            Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: text)),
          ],
        ),
      );
    }

    return Column(
      children: [
        SunArc(
          progress: progress,
          lineColor: const Color(0xFFFFB74D),
          sunColor: const Color(0xFFFF9A3D),
          horizonColor: muted.withValues(alpha: 0.45),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            stat('日出', day.sunrise == null ? '—' : Fmt.clock(day.sunrise!, true)),
            stat('日落', day.sunset == null ? '—' : Fmt.clock(day.sunset!, true)),
            stat('白昼', day.daylightSeconds == null ? '—' : Fmt.daylight(day.daylightSeconds!)),
          ],
        ),
        const SizedBox(height: 12),
        Divider(height: 1, color: muted.withValues(alpha: 0.18)),
        const SizedBox(height: 12),
        Row(
          children: [
            MoonPhaseIcon(fraction: moon.$1, size: 40, litColor: const Color(0xFFFFE39A)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${moon.$3} · 月龄 ${(moon.$1 * 29.53).toStringAsFixed(1)} 天',
                      style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: text)),
                  const SizedBox(height: 2),
                  Text('月面照亮比例 ${((1 - math.cos(moon.$1 * 2 * math.pi)) / 2 * 100).round()}%',
                      style: TextStyle(fontSize: 12.5, color: muted)),
                ],
              ),
            ),
            Icon(Icons.nights_stay_rounded, size: 18, color: accent),
          ],
        ),
      ],
    );
  }
}

// =============================================================================
// 右下角浮动目录
// =============================================================================

class _MenuPill extends StatelessWidget {
  const _MenuPill({required this.icon, required this.label, required this.color, required this.onTap});

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(30),
      elevation: 3,
      shadowColor: Colors.black.withValues(alpha: 0.3),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(30),
        child: SizedBox(
          width: 190,
          height: 54,
          child: Row(
            children: [
              const SizedBox(width: 18),
              Icon(icon, color: Colors.white, size: 22),
              const SizedBox(width: 12),
              Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: Colors.white)),
            ],
          ),
        ),
      ),
    );
  }
}