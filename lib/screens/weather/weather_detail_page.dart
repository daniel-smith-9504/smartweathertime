import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../core/breezy_levels.dart';
import '../../core/formatters.dart';
import '../../core/lunar_utils.dart';
import '../../core/pollen.dart';
import '../../core/weather_utils.dart';
import '../../models/app_settings.dart';
import '../../models/weather.dart';
import '../../widgets/charts.dart';
import '../../widgets/common.dart';
import '../../widgets/weather_icon.dart';

/// 详情页可切换的图表类型（对应 Breezy Weather 的 DetailScreen 枚举）。
enum DetailChart { conditions, wind, airQuality, pollen, uv, precipitation, humidity, pressure, cloudCover, visibility, sunMoon }

const Color _kBg = Color(0xFF0E1317);
const Color _kCard = Color(0xFF1C2328);
const Color _kCard2 = Color(0xFF232B31);
const Color _kCyan = Color(0xFF4FC3F7);
const Color _kText = Color(0xFFECF2F6);
const Color _kSub = Color(0xFFA8B5BF);

extension DetailChartUi on DetailChart {
  String get title => switch (this) {
        DetailChart.conditions => '天气情况',
        DetailChart.wind => '风况',
        DetailChart.airQuality => '空气质量',
        DetailChart.pollen => '花粉',
        DetailChart.uv => '紫外线指数',
        DetailChart.precipitation => '降水量',
        DetailChart.humidity => '相对湿度',
        DetailChart.pressure => '气压',
        DetailChart.cloudCover => '云量',
        DetailChart.visibility => '能见度',
        DetailChart.sunMoon => '日月升落',
      };

  IconData get icon => switch (this) {
        DetailChart.conditions => Icons.thermostat_rounded,
        DetailChart.wind => Icons.air_rounded,
        DetailChart.airQuality => Icons.grain_rounded,
        DetailChart.pollen => Icons.local_florist_rounded,
        DetailChart.uv => Icons.wb_sunny_outlined,
        DetailChart.precipitation => Icons.water_drop_rounded,
        DetailChart.humidity => Icons.water_drop_outlined,
        DetailChart.pressure => Icons.speed_rounded,
        DetailChart.cloudCover => Icons.cloud_rounded,
        DetailChart.visibility => Icons.visibility_rounded,
        DetailChart.sunMoon => Icons.wb_twilight_rounded,
      };
}

/// 以淡入 + 轻微上滑 + 缩放过渡打开详情页（视频中进入详情页的丝滑转场）。
Future<void> openWeatherDetail(
  BuildContext context, {
  required WeatherData data,
  required AppSettings settings,
  int initialDayIndex = 0,
  DetailChart initialChart = DetailChart.conditions,
}) {
  return Navigator.of(context).push(
    PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 420),
      reverseTransitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (_, animation, secondaryAnimation) => WeatherDetailPage(
        data: data,
        settings: settings,
        initialDayIndex: initialDayIndex,
        initialChart: initialChart,
      ),
      transitionsBuilder: (_, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(begin: const Offset(0, 0.045), end: Offset.zero).animate(curved),
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.975, end: 1.0).animate(curved),
              child: child,
            ),
          ),
        );
      },
    ),
  );
}

/// Breezy Weather 风格详情页：
/// 固定日期条（PrimaryScrollableTabRow 风格）+ 按天左右滑动的 HorizontalPager
/// + 右下角可展开的胶囊 FAB 目录（交错弹性动画）+ 图表切换过渡动画。
class WeatherDetailPage extends StatefulWidget {
  const WeatherDetailPage({
    super.key,
    required this.data,
    required this.settings,
    this.initialDayIndex = 0,
    this.initialChart = DetailChart.conditions,
  });

  final WeatherData data;
  final AppSettings settings;
  final int initialDayIndex;
  final DetailChart initialChart;

  @override
  State<WeatherDetailPage> createState() => _WeatherDetailPageState();
}

class _WeatherDetailPageState extends State<WeatherDetailPage> with TickerProviderStateMixin {
  late final PageController _pager;
  late final AnimationController _menuCtrl;
  late int _dayIndex;
  late DetailChart _chart;
  bool _menuOpen = false;
  bool _feelsLike = false;

  List<DailyPoint> get _days => widget.data.daily;

  @override
  void initState() {
    super.initState();
    final last = _days.isEmpty ? 0 : _days.length - 1;
    _dayIndex = widget.initialDayIndex.clamp(0, last);
    _chart = widget.initialChart;
    _pager = PageController(initialPage: _dayIndex);
    _menuCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 420), reverseDuration: const Duration(milliseconds: 280));
  }

  @override
  void dispose() {
    _pager.dispose();
    _menuCtrl.dispose();
    super.dispose();
  }

  void _setMenu(bool open) {
    if (_menuOpen == open) return;
    setState(() => _menuOpen = open);
    if (open) {
      _menuCtrl.forward();
    } else {
      _menuCtrl.reverse();
    }
  }

  void _selectChart(DetailChart chart) {
    setState(() {
      _chart = chart;
      _menuOpen = false;
    });
    _menuCtrl.reverse();
  }

  void _goToDay(int index) {
    if (_days.isEmpty) return;
    final clamped = index.clamp(0, _days.length - 1);
    if (clamped == _dayIndex) return;
    // 日期条先乐观更新下划线，再让 Pager 平滑滑到目标日期。
    setState(() => _dayIndex = clamped);
    _pager.animateToPage(clamped, duration: const Duration(milliseconds: 440), curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    final days = _days;
    return PopScope(
      canPop: !_menuOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _menuOpen) _setMenu(false);
      },
      child: Scaffold(
        backgroundColor: _kBg,
        body: Stack(
          children: [
            Column(
              children: [
                SafeArea(
                  bottom: false,
                  child: _DetailTopBar(title: _chart.title, onBack: () => Navigator.of(context).maybePop()),
                ),
                if (days.isNotEmpty)
                  _DateStrip(
                    days: days,
                    selected: _dayIndex,
                    onSelected: _goToDay,
                  ),
                Expanded(
                  child: days.isEmpty
                      ? const _EmptyDetail()
                      : PageView.builder(
                          controller: _pager,
                          itemCount: days.length,
                          physics: const PageScrollPhysics(parent: BouncingScrollPhysics()),
                          onPageChanged: (i) => setState(() => _dayIndex = i),
                          itemBuilder: (context, i) {
                            final day = days[i];
                            return AnimatedSwitcher(
                              duration: const Duration(milliseconds: 360),
                              reverseDuration: const Duration(milliseconds: 220),
                              switchInCurve: Curves.easeOutCubic,
                              switchOutCurve: Curves.easeInCubic,
                              layoutBuilder: (currentChild, previousChildren) => Stack(
                                fit: StackFit.expand,
                                children: [...previousChildren, ?currentChild],
                              ),
                              transitionBuilder: (child, animation) {
                                final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
                                return FadeTransition(
                                  opacity: curved,
                                  child: SlideTransition(
                                    position: Tween<Offset>(begin: const Offset(0, 0.035), end: Offset.zero).animate(curved),
                                    child: ScaleTransition(
                                      scale: Tween<double>(begin: 0.975, end: 1).animate(curved),
                                      child: child,
                                    ),
                                  ),
                                );
                              },
                              child: _buildChart(context, day, i),
                            );
                          },
                        ),
                ),
              ],
            ),
            // 菜单遮罩（随展开进度淡入，不阻断未展开时的点击）
            if (_menuOpen || _menuCtrl.value > 0)
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _menuCtrl,
                  builder: (context, _) {
                    final v = Curves.easeOutCubic.transform(_menuCtrl.value.clamp(0.0, 1.0));
                    return IgnorePointer(
                      ignoring: !_menuOpen,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _setMenu(false),
                        child: ColoredBox(color: Colors.black.withValues(alpha: 0.52 * v)),
                      ),
                    );
                  },
                ),
              ),
            Positioned(
              right: 16,
              bottom: 22 + MediaQuery.of(context).padding.bottom * 0.4,
              child: _ExpandableFab(
                controller: _menuCtrl,
                open: _menuOpen,
                selected: _chart,
                items: _availableCharts(),
                onToggle: () => _setMenu(!_menuOpen),
                onSelect: _selectChart,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 按 Breezy DetailScreen.toDetailScreenList 规则，仅展示当前数据源有数据的图表。
  List<DetailChart> _availableCharts() {
    final d = widget.data;
    final charts = <DetailChart>[DetailChart.conditions, DetailChart.wind];
    final hasWind = d.current.windSpeed != null ||
        d.hourly.any((h) => h.windSpeed != null || h.windGusts != null) ||
        d.daily.any((x) => x.windMax != null || x.gustMax != null);
    if (d.air != null || d.airHourly.isNotEmpty) charts.add(DetailChart.airQuality);
    final hasPollen = d.daily.any((x) => d.pollenForDate(x.date) != null);
    if (hasPollen) charts.add(DetailChart.pollen);
    final hasUv = d.hourly.any((h) => (h.uvIndex ?? 0) > 0) || d.daily.any((x) => (x.uvMax ?? 0) > 0);
    if (hasUv) charts.add(DetailChart.uv);
    charts.add(DetailChart.precipitation);
    final hasHumidity = d.hourly.any((h) => h.humidity != null || h.dewPoint != null);
    if (hasHumidity) charts.add(DetailChart.humidity);
    final hasPressure = d.current.pressure != null || d.hourly.any((h) => h.pressure != null);
    if (hasPressure) charts.add(DetailChart.pressure);
    final hasCloud = d.hourly.any((h) => h.cloudCover != null);
    if (hasCloud) charts.add(DetailChart.cloudCover);
    final hasVisibility = d.current.visibility != null || d.hourly.any((h) => h.visibility != null);
    if (hasVisibility) charts.add(DetailChart.visibility);
    charts.add(DetailChart.sunMoon);
    if (!hasWind) charts.remove(DetailChart.wind);
    return charts;
  }

  Widget _buildChart(BuildContext context, DailyPoint day, int index) {
    final key = ValueKey('${_chart.name}-$index');
    return switch (_chart) {
      DetailChart.conditions => _ConditionsView(
          key: key,
          data: widget.data,
          settings: widget.settings,
          day: day,
          dayIndex: index,
          feelsLike: _feelsLike,
          onFeelsLikeChanged: (v) => setState(() => _feelsLike = v),
        ),
      DetailChart.wind => _WindView(key: key, data: widget.data, settings: widget.settings, day: day, dayIndex: index),
      DetailChart.airQuality => _AirQualityView(key: key, data: widget.data, day: day, dayIndex: index),
      DetailChart.pollen => _PollenView(key: key, data: widget.data, day: day, dayIndex: index),
      DetailChart.uv => _UvView(key: key, data: widget.data, day: day, dayIndex: index),
      DetailChart.precipitation => _PrecipitationView(key: key, data: widget.data, settings: widget.settings, day: day, dayIndex: index),
      DetailChart.humidity => _HumidityView(key: key, data: widget.data, settings: widget.settings, day: day, dayIndex: index),
      DetailChart.pressure => _PressureView(key: key, data: widget.data, settings: widget.settings, day: day, dayIndex: index),
      DetailChart.cloudCover => _CloudCoverView(key: key, data: widget.data, day: day, dayIndex: index),
      DetailChart.visibility => _VisibilityView(key: key, data: widget.data, day: day, dayIndex: index),
      DetailChart.sunMoon => _SunMoonView(key: key, data: widget.data, settings: widget.settings, day: day, dayIndex: index),
    };
  }
}

// -----------------------------------------------------------------------------
// 顶栏 + 日期条
// -----------------------------------------------------------------------------

class _DetailTopBar extends StatelessWidget {
  const _DetailTopBar({required this.title, required this.onBack});
  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 58,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back_rounded, color: _kText, size: 26),
              tooltip: '返回',
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 64),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero).animate(anim),
                  child: child,
                ),
              ),
              child: Text(
                title,
                key: ValueKey(title),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: _kText, letterSpacing: 0.3),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DateStrip extends StatefulWidget {
  const _DateStrip({required this.days, required this.selected, required this.onSelected});
  final List<DailyPoint> days;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  State<_DateStrip> createState() => _DateStripState();
}

class _DateStripState extends State<_DateStrip> {
  static const double _itemW = 92;
  late final ScrollController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ScrollController();
    WidgetsBinding.instance.addPostFrameCallback((_) => _centerSelected(animate: false));
  }

  double _targetOffset(int index, double viewport) {
    final raw = index * _itemW - viewport / 2 + _itemW / 2;
    final maxScroll = math.max(0.0, widget.days.length * _itemW - viewport);
    return raw.clamp(0.0, maxScroll);
  }

  @override
  void didUpdateWidget(covariant _DateStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected != widget.selected) _centerSelected(animate: true);
  }

  void _centerSelected({required bool animate}) {
    if (!_controller.hasClients) return;
    final target = _targetOffset(widget.selected, _controller.position.viewportDimension);
    if (animate) {
      _controller.animateTo(target, duration: const Duration(milliseconds: 360), curve: Curves.easeOutCubic);
    } else {
      _controller.jumpTo(target);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 82,
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFF1D252B), width: 1)),
      ),
      child: ListView.builder(
        controller: _controller,
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        itemCount: widget.days.length,
        itemExtent: _itemW,
        itemBuilder: (context, i) {
          final day = widget.days[i];
          final selected = i == widget.selected;
          final lunar = LunarCalendar.infoFor(day.date);
          final fg = selected ? _kCyan : _kSub;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => widget.onSelected(i),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 6),
                Text(
                  Fmt.weekdayShort(day.date),
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: fg),
                ),
                const SizedBox(height: 2),
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  style: TextStyle(
                    fontSize: selected ? 24 : 22,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: fg,
                    height: 1.15,
                  ),
                  child: Text('${day.date.day}日'),
                ),
                const SizedBox(height: 3),
                Text(
                  '${lunar.lunarMonth}${lunar.lunarDay}',
                  maxLines: 1,
                  style: TextStyle(fontSize: 12, fontWeight: selected ? FontWeight.w600 : FontWeight.w400, color: fg),
                ),
                const Spacer(),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutCubic,
                  height: 4,
                  width: selected ? 62 : 0,
                  decoration: BoxDecoration(
                    color: _kCyan,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// 右下角可展开的胶囊 FAB 目录（交错弹性动画）
// -----------------------------------------------------------------------------

class _ExpandableFab extends StatelessWidget {
  const _ExpandableFab({
    required this.controller,
    required this.open,
    required this.selected,
    required this.items,
    required this.onToggle,
    required this.onSelect,
  });

  final AnimationController controller;
  final bool open;
  final DetailChart selected;
  final List<DetailChart> items;
  final VoidCallback onToggle;
  final ValueChanged<DetailChart> onSelect;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final raw = controller.value.clamp(0.0, 1.0);
        final fabColor = Color.lerp(const Color(0xFF1F6B75), _kCyan, Curves.easeOutCubic.transform(raw))!;
        final radius = ui.lerpDouble(18, 30, Curves.easeOutCubic.transform(raw))!;
        final menuItems = <Widget>[];
        if (raw > 0.001) {
          // 菜单项：从靠近 FAB 的底部项开始依次弹出（easeOutBack 带轻微回弹）
          for (var rev = 0; rev < items.length; rev++) {
            final item = items[items.length - 1 - rev];
            final start = rev * 0.06;
            final end = (0.58 + rev * 0.06).clamp(0.0, 1.0);
            final curved = CurvedAnimation(
              parent: controller,
              curve: Interval(start, end, curve: Curves.easeOutBack),
            );
            final fade = CurvedAnimation(
              parent: controller,
              curve: Interval(start, math.min(1.0, end - 0.1), curve: Curves.easeOut),
            );
            menuItems.add(Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: FadeTransition(
                opacity: fade,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.55, end: 1.0).animate(curved),
                  alignment: Alignment.bottomRight,
                  child: SlideTransition(
                    position: Tween<Offset>(begin: const Offset(0, 0.55), end: Offset.zero).animate(curved),
                    child: IgnorePointer(
                      ignoring: !open || raw < 0.5,
                      child: Material(
                        color: item == selected ? _kCyan : const Color(0xFF3DA5C9),
                        shape: const StadiumBorder(),
                        elevation: 3,
                        shadowColor: Colors.black54,
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => onSelect(item),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(item.icon, size: 19, color: const Color(0xFF06222D)),
                                const SizedBox(width: 8),
                                Text(
                                  item.title,
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF06222D),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ));
          }
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (menuItems.isNotEmpty)
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.62),
                child: SingleChildScrollView(
                  reverse: true,
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: menuItems,
                  ),
                ),
              ),
            // 主按钮：方形圆角 ↔ 圆形，图标旋转切换为关闭
            GestureDetector(
              onTap: onToggle,
              child: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: fabColor,
                  borderRadius: BorderRadius.circular(radius),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 14, offset: const Offset(0, 5)),
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (raw < 0.55)
                      Opacity(
                        opacity: (1 - raw * 2).clamp(0.0, 1.0),
                        child: Transform.rotate(
                          angle: raw * math.pi / 2,
                          child: Transform.scale(scale: 1 - raw * 0.35, child: Icon(selected.icon, color: const Color(0xFF06222D), size: 28)),
                        ),
                      ),
                    if (open && raw > 0.05)
                      Opacity(
                        opacity: ((raw - 0.45) * 2).clamp(0.0, 1.0),
                        child: Transform.rotate(
                          angle: (1 - raw) * -math.pi / 2,
                          child: Transform.scale(scale: 0.6 + raw * 0.4, child: const Icon(Icons.close_rounded, color: Color(0xFF06222D), size: 30)),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _EmptyDetail extends StatelessWidget {
  const _EmptyDetail();
  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('暂无详细数据', style: TextStyle(color: _kSub, fontSize: 15)));
  }
}

// -----------------------------------------------------------------------------
// 公共小组件
// -----------------------------------------------------------------------------

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.text, this.title});
  final String text;
  final String? title;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(color: _kCard, borderRadius: BorderRadius.circular(24)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Text(title!, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _kText)),
            const SizedBox(height: 8),
          ],
          Text(text, style: const TextStyle(fontSize: 15.5, height: 1.55, color: Color(0xFFD9E2E8), fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 10, left: 4),
      child: Text(text, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: _kText)),
    );
  }
}

class _UnavailableHint extends StatelessWidget {
  const _UnavailableHint({this.text = '无小时数据可用。'});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 14),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, size: 19, color: _kSub),
          const SizedBox(width: 8),
          Text(text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: _kText)),
        ],
      ),
    );
  }
}

class _InfoIconTooltip extends StatelessWidget {
  const _InfoIconTooltip(this.message);
  final String message;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: message,
      triggerMode: TooltipTriggerMode.tap,
      showDuration: const Duration(seconds: 4),
      decoration: BoxDecoration(color: _kCard2, borderRadius: BorderRadius.circular(12)),
      textStyle: const TextStyle(fontSize: 13, color: _kText, height: 1.4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: const Padding(
        padding: EdgeInsets.all(4),
        child: Icon(Icons.info_outline_rounded, size: 19, color: _kSub),
      ),
    );
  }
}

List<HourlyPoint> _hoursOf(WeatherData data, DailyPoint day) {
  return data.hourly.where((h) => Fmt.isSameDay(h.time, day.date)).toList();
}

String _clockText(DateTime t) => Fmt.clock(t, true);

double dataSafeAvg(DailyPoint day, TempUnit unit) => Fmt.convertTemp(day.tempMax ?? day.tempMin ?? 0, unit);

double _avgOf(Iterable<double> values) {
  final list = values.toList();
  if (list.isEmpty) return 0;
  return list.reduce((a, b) => a + b) / list.length;
}

/// 把未来多天平均最高/最低温当作“标准值”的近似基准（与主页“标准值”一致）。
({double high, double low}) _normalHighLow(WeatherData data, TempUnit unit) {
  if (data.daily.isEmpty) return (high: 0, low: 0);
  final highs = <double>[];
  final lows = <double>[];
  for (final d in data.daily) {
    highs.add(Fmt.convertTemp(d.tempMax ?? d.tempMin ?? 0, unit));
    lows.add(Fmt.convertTemp(d.tempMin ?? d.tempMax ?? 0, unit));
  }
  return (high: _avgOf(highs), low: _avgOf(lows));
}

String _signed(double v, int digits) {
  final s = v.toStringAsFixed(digits);
  return v >= 0 ? '+$s' : s;
}

// -----------------------------------------------------------------------------
// 1. 天气情况
// -----------------------------------------------------------------------------

class _ConditionsView extends StatelessWidget {
  const _ConditionsView({
    super.key,
    required this.data,
    required this.settings,
    required this.day,
    required this.dayIndex,
    required this.feelsLike,
    required this.onFeelsLikeChanged,
  });

  final WeatherData data;
  final AppSettings settings;
  final DailyPoint day;
  final int dayIndex;
  final bool feelsLike;
  final ValueChanged<bool> onFeelsLikeChanged;

  @override
  Widget build(BuildContext context) {
    final unit = settings.tempUnit;
    final hours = _hoursOf(data, day);
    final normals = _normalHighLow(data, unit);
    final high = Fmt.convertTemp(day.tempMax ?? day.tempMin ?? 0, unit);
    final deviation = high - normals.high;
    final hourTempsC = hours.where((h) => h.temp != null).map((h) => h.temp!).toList();
    final avgC = hourTempsC.isNotEmpty
        ? hourTempsC.reduce((a, b) => a + b) / hourTempsC.length
        : (((day.tempMax ?? 0) + (day.tempMin ?? day.tempMax ?? 0)) / 2);
    final hdd = math.max(0, (18 - avgC)).round();
    final dayProbs = hours.where((h) => h.isDay).map((h) => h.precipProb ?? 0);
    final nightProbs = hours.where((h) => !h.isDay).map((h) => h.precipProb ?? 0);
    final double? dayProb = dayProbs.isNotEmpty ? dayProbs.reduce(math.max) : day.precipProbMax;
    final double? nightProb = nightProbs.isNotEmpty ? nightProbs.reduce(math.max) : day.precipProbMax;

    return ListView(
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 140),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _DayNightBlock(
                label: '白天',
                kind: day.kind,
                isDay: true,
                condition: day.label,
                tempText: Fmt.temp(day.tempMax ?? day.tempMin ?? 0, unit),
                alignEnd: false,
              ),
            ),
            Container(width: 1, height: 78, color: const Color(0xFF283138), margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 6)),
            Expanded(
              child: _DayNightBlock(
                label: '夜间',
                kind: day.nightKind,
                isDay: false,
                condition: day.nightLabel,
                tempText: Fmt.temp(day.tempMin ?? day.tempMax ?? 0, unit),
                alignEnd: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '偏差: ${_signed(deviation, 1)}°',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: _kText),
            ),
            const SizedBox(width: 2),
            const _InfoIconTooltip('与未来多天平均最高温（近似“标准值”）的偏差；本应用尚未接入常年气候平均值。'),
          ],
        ),
        const SizedBox(height: 4),
        if (hours.isEmpty)
          const _UnavailableHint()
        else
          _HourlyConditionChart(
            hours: hours,
            unit: unit,
            feelsLike: feelsLike,
            normalValue: normals.high,
            today: Fmt.isSameDay(day.date, data.cityNow()),
          ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: ExpressivePillGroup<bool>(
            values: const [false, true],
            labels: const ['实际温度', '体感温度'],
            selected: feelsLike,
            onChanged: onFeelsLikeChanged,
            accent: _kCyan,
            onAccent: const Color(0xFF06212B),
            unselectedBackground: _kCard,
            unselectedForeground: _kText,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            fontSize: 14.5,
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 240),
            child: Column(
              key: ValueKey(feelsLike),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  feelsLike ? '体感温度。' : '实际温度。',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: _kSub),
                ),
                if (feelsLike)
                  const Padding(
                    padding: EdgeInsets.only(top: 3),
                    child: Text(
                      '体感温度依据气温、风速与相对湿度估算。',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: _kSub),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 3),
              child: Text('供热度日', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: _kText)),
            ),
            const Padding(padding: EdgeInsets.only(bottom: 2), child: _InfoIconTooltip('供热度日（HDD）表示室外平均温度低于 18°C 时，为保持室内舒适所需补充的热量，以度·日计。')),
            const SizedBox(width: 4),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: (unit == TempUnit.fahrenheit ? hdd * 9 / 5 : hdd.toDouble())),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (context, v, _) => Text(
                '${v.round()}${unit == TempUnit.fahrenheit ? '°F' : '°C'}',
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: _kText, height: 1.05),
              ),
            ),
          ],
        ),
        const _SectionHeading('降水概率'),
        Row(
          children: [
            Expanded(child: _PrecipProbBlock(title: '白天', percent: dayProb)),
            const SizedBox(width: 14),
            Expanded(child: _PrecipProbBlock(title: '夜间', percent: nightProb)),
          ],
        ),
        const SizedBox(height: 18),
        _InfoCard(
          title: '关于每日预报',
          text: '“标准值”目前以未来 ${data.daily.length} 天的平均高/低温近似，用于对比某一天偏高或偏低；接入常年气候平均后可替换为真正的气候标准值。供热度日以 18°C 为基准估算，降水概率来自所选天气数据源。',
        ),
      ],
    );
  }
}

class _DayNightBlock extends StatelessWidget {
  const _DayNightBlock({
    required this.label,
    required this.kind,
    required this.isDay,
    required this.condition,
    required this.tempText,
    required this.alignEnd,
  });

  final String label;
  final WeatherKind kind;
  final bool isDay;
  final String condition;
  final String tempText;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final cross = alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    return Column(
      crossAxisAlignment: cross,
      children: [
        Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _kSub)),
        const SizedBox(height: 6),
        LayoutBuilder(
          builder: (context, constraints) {
            // 320dp 等超窄屏：缩小温度字号、图标与间距，保证整行不溢出。
            final compact = constraints.maxWidth < 150;
            final tempStyle = TextStyle(
              fontSize: compact ? 24 : 30,
              fontWeight: FontWeight.w700,
              color: _kText,
              height: 1,
            );
            final iconSize = compact ? 32.0 : 42.0;
            final gap = compact ? 4.0 : 8.0;
            return Row(
              mainAxisAlignment: alignEnd ? MainAxisAlignment.end : MainAxisAlignment.start,
              children: [
                if (alignEnd) ...[
                  Text(tempText, style: tempStyle),
                  SizedBox(width: gap),
                ],
                WeatherIllustration(kind: kind, isDay: isDay, size: iconSize, animate: true),
                SizedBox(width: gap),
                Flexible(
                  child: Text(
                    condition,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: compact ? 13.5 : 15,
                      fontWeight: FontWeight.w600,
                      color: _kText,
                    ),
                  ),
                ),
                if (!alignEnd) ...[
                  SizedBox(width: gap),
                  Text(tempText, style: tempStyle),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _PrecipProbBlock extends StatelessWidget {
  const _PrecipProbBlock({required this.title, required this.percent});
  final String title;
  final double? percent;

  @override
  Widget build(BuildContext context) {
    final p = percent;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: BoxDecoration(color: _kCard, borderRadius: BorderRadius.circular(22)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _kSub)),
          const SizedBox(height: 4),
          if (p == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 6),
              child: Text('无可用数据', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: _kText)),
            )
          else
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: p),
              duration: const Duration(milliseconds: 780),
              curve: Curves.easeOutCubic,
              builder: (context, v, _) => Text(
                '${v.round()}%',
                style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: _kText, height: 1.1),
              ),
            ),
        ],
      ),
    );
  }
}

/// 带触摸跟随标记的逐小时温度曲线（天气情况详情）。
class _HourlyConditionChart extends StatefulWidget {
  const _HourlyConditionChart({
    required this.hours,
    required this.unit,
    required this.feelsLike,
    required this.normalValue,
    required this.today,
  });

  final List<HourlyPoint> hours;
  final TempUnit unit;
  final bool feelsLike;
  final double normalValue;
  final bool today;

  @override
  State<_HourlyConditionChart> createState() => _HourlyConditionChartState();
}

class _HourlyConditionChartState extends State<_HourlyConditionChart> {
  static const double _tileW = 62.0;
  late int _marker;
  double? _dragX;

  @override
  void initState() {
    super.initState();
    _marker = _initialMarker();
  }

  int _initialMarker() {
    if (widget.hours.isEmpty) return 0;
    if (widget.today) {
      final now = DateTime.now().hour;
      final idx = widget.hours.indexWhere((h) => h.time.hour >= now);
      if (idx >= 0) return idx;
    }
    // 没有“现在”可用时，取气温最高的时刻作为默认标记。
    var best = 0;
    var bestV = -1e9;
    for (var i = 0; i < widget.hours.length; i++) {
      final v = widget.hours[i].temp ?? -1e9;
      if (v > bestV) {
        bestV = v;
        best = i;
      }
    }
    return best;
  }

  void _updateMarker(Offset local, double totalW) {
    if (widget.hours.isEmpty) return;
    final idx = ((local.dx - _tileW / 2) / _tileW).round().clamp(0, widget.hours.length - 1);
    if (idx != _marker) setState(() => _marker = idx);
  }

  @override
  Widget build(BuildContext context) {
    final hours = widget.hours;
    if (hours.isEmpty) return const SizedBox.shrink();
    final tileW = _tileW;
    final minW = MediaQuery.of(context).size.width - 32;
    final totalW = math.max(minW, tileW * hours.length);
    final actual = hours.map((h) => Fmt.convertTemp(h.temp ?? 0, widget.unit)).toList();
    final feels = hours.map((h) => Fmt.convertTemp(h.apparentTemp ?? h.temp ?? 0, widget.unit)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          clipBehavior: Clip.hardEdge,
          child: SizedBox(
            width: totalW,
            child: Column(
              children: [
                Row(
                  children: [
                    for (var i = 0; i < hours.length; i++)
                      SizedBox(
                        width: tileW,
                        child: Column(
                          children: [
                            Text(
                              _clockText(hours[i].time),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: i == _marker ? FontWeight.w700 : FontWeight.w500,
                                color: i == _marker ? _kText : _kSub,
                              ),
                            ),
                            const SizedBox(height: 5),
                            WeatherIllustration(kind: hours[i].kind, isDay: hours[i].isDay, size: 32, animate: false),
                            const SizedBox(height: 2),
                            Text(
                              '${(hours[i].precipProb ?? 0).round()}%',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: (hours[i].precipProb ?? 0) >= 10 ? const Color(0xFF7DC8FF) : _kSub.withValues(alpha: 0.55),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) {
                    setState(() => _dragX = d.localPosition.dx);
                    _updateMarker(d.localPosition, totalW);
                  },
                  onPanStart: (d) {
                    setState(() => _dragX = d.localPosition.dx);
                    _updateMarker(d.localPosition, totalW);
                  },
                  onPanUpdate: (d) {
                    setState(() => _dragX = d.localPosition.dx);
                    _updateMarker(d.localPosition, totalW);
                  },
                  onPanEnd: (_) => setState(() => _dragX = null),
                  onPanCancel: () => setState(() => _dragX = null),
                  child: SizedBox(
                    width: totalW,
                    height: 196,
                    child: CustomPaint(
                      painter: _HourlyConditionPainter(
                        hours: hours,
                        actual: actual,
                        feels: feels,
                        feelsLike: widget.feelsLike,
                        normalValue: widget.normalValue,
                        marker: _marker,
                        dragX: _dragX,
                        tileW: tileW,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _HourlyConditionPainter extends CustomPainter {
  _HourlyConditionPainter({
    required this.hours,
    required this.actual,
    required this.feels,
    required this.feelsLike,
    required this.normalValue,
    required this.marker,
    required this.dragX,
    required this.tileW,
  });

  final List<HourlyPoint> hours;
  final List<double> actual;
  final List<double> feels;
  final bool feelsLike;
  final double normalValue;
  final int marker;
  final double? dragX;
  final double tileW;

  Path _smooth(List<Offset> pts) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    if (pts.length == 1) return path;
    for (var i = 0; i < pts.length - 1; i++) {
      final p0 = pts[i];
      final p1 = pts[i + 1];
      final midX = (p0.dx + p1.dx) / 2;
      path.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
    }
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (hours.isEmpty) return;
    const top = 46.0;
    const bottom = 22.0;
    final plotH = size.height - top - bottom;
    final selected = feelsLike ? feels : actual;
    var maxV = [...selected, ...actual, ...feels, normalValue].reduce(math.max);
    var minV = [...selected, ...actual, ...feels, normalValue].reduce(math.min);
    if ((maxV - minV).abs() < 3) {
      maxV += 1.5;
      minV -= 1.5;
    }
    final pad = (maxV - minV) * 0.14;
    maxV += pad;
    minV -= pad;
    double yFor(double v) => top + (1 - (v - minV) / (maxV - minV)) * plotH;

    // 竖直网格线
    final grid = Paint()
      ..color = Colors.white.withValues(alpha: 0.055)
      ..strokeWidth = 1;
    for (var i = 0; i < hours.length; i++) {
      final x = tileW * i + tileW / 2;
      canvas.drawLine(Offset(x, top - 4), Offset(x, size.height - bottom), grid);
      if (i == marker) {
        canvas.drawLine(
          Offset(x, top - 4),
          Offset(x, size.height - bottom),
          Paint()
            ..color = _kCyan.withValues(alpha: 0.16)
            ..strokeWidth = 2,
        );
      }
    }

    // 标准值参考虚线
    final yNorm = yFor(normalValue);
    final dashPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.24)
      ..strokeWidth = 1.2;
    for (double x = 6; x < size.width - 42; x += 9) {
      canvas.drawLine(Offset(x, yNorm), Offset(x + 4.5, yNorm), dashPaint);
    }
    _paintText(canvas, '标准值', Offset(size.width - 6, yNorm), const TextStyle(fontSize: 11, color: _kSub), alignRight: true);

    final actualPts = <Offset>[];
    final feelsPts = <Offset>[];
    for (var i = 0; i < hours.length; i++) {
      final x = tileW * i + tileW / 2;
      actualPts.add(Offset(x, yFor(actual[i])));
      feelsPts.add(Offset(x, yFor(feels[i])));
    }

    // 次要曲线（另一条温度线，半透明虚线感）
    final secondary = feelsLike ? actualPts : feelsPts;
    final primary = feelsLike ? feelsPts : actualPts;
    final secPath = _smooth(secondary);
    canvas.drawPath(
      secPath,
      Paint()
        ..color = const Color(0xFFC0B3F0).withValues(alpha: 0.42)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );

    final line = _smooth(primary);
    // 渐变填充
    final fill = Path.from(line)
      ..lineTo(primary.last.dx, size.height - bottom + 8)
      ..lineTo(primary.first.dx, size.height - bottom + 8)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [const Color(0xFF4FC3F7).withValues(alpha: 0.18), const Color(0xFF4FC3F7).withValues(alpha: 0.01)],
        ).createShader(Rect.fromLTWH(0, top, size.width, plotH + 8)),
    );
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..shader = const LinearGradient(
          colors: [Color(0xFF77D98E), Color(0xFF5BC7C9), Color(0xFF58A8F5)],
        ).createShader(Rect.fromLTWH(0, top, size.width, plotH)),
    );

    for (final p in primary) {
      canvas.drawCircle(p, 4.6, Paint()..color = const Color(0xFF10171C));
      canvas.drawCircle(p, 3.2, Paint()..color = const Color(0xFFE6F3F8));
    }

    // 触摸/选中标记
    final m = marker.clamp(0, hours.length - 1);
    final mx = dragX?.clamp(tileW / 2, size.width - tileW / 2) ?? primary[m].dx;
    final idxF = ((mx - tileW / 2) / tileW).clamp(0.0, (hours.length - 1).toDouble());
    final i0 = idxF.floor();
    final i1 = math.min(hours.length - 1, i0 + 1);
    final t = idxF - i0;
    final my = ui.lerpDouble(primary[i0].dy, primary[i1].dy, t)!;
    canvas.drawLine(
      Offset(mx, top - 14),
      Offset(mx, size.height - bottom + 6),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.92)
        ..strokeWidth = 1.8,
    );
    canvas.drawCircle(Offset(mx, my), 8.5, Paint()..color = Colors.white.withValues(alpha: 0.22));
    canvas.drawCircle(Offset(mx, my), 5.8, Paint()..color = const Color(0xFFF4FAFD));
    canvas.drawCircle(Offset(mx, my), 3.0, Paint()..color = const Color(0xFF4FC3F7));

    // 顶部气泡：时间 + 温度
    final val = ui.lerpDouble(selected[i0], selected[i1], t) ?? selected[i0];
    final text = '${_clockText(hours[i0].time)}  ${val.round()}°';
    final tp = TextPainter(
      text: TextSpan(text: text, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Color(0xFF0C1419))),
      textDirection: TextDirection.ltr,
    )..layout();
    final bubbleW = tp.width + 22;
    final bubbleH = tp.height + 10;
    final bx = (mx - bubbleW / 2).clamp(4.0, math.max(4.0, size.width - bubbleW - 4)).toDouble();
    final rect = RRect.fromRectAndRadius(Rect.fromLTWH(bx, 6, bubbleW, bubbleH), const Radius.circular(12));
    canvas.drawRRect(rect, Paint()..color = const Color(0xFFEAF2F7));
    tp.paint(canvas, Offset(bx + 11, 6 + (bubbleH - tp.height) / 2));
  }

  void _paintText(Canvas canvas, String text, Offset anchor, TextStyle style, {bool alignRight = false}) {
    final tp = TextPainter(text: TextSpan(text: text, style: style), textDirection: TextDirection.ltr)..layout();
    tp.paint(canvas, Offset(alignRight ? anchor.dx - tp.width : anchor.dx, anchor.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _HourlyConditionPainter oldDelegate) =>
      oldDelegate.feelsLike != feelsLike ||
      oldDelegate.marker != marker ||
      oldDelegate.dragX != dragX ||
      oldDelegate.normalValue != normalValue ||
      oldDelegate.hours != hours;
}

// -----------------------------------------------------------------------------
// 2. 风况
// -----------------------------------------------------------------------------

class _WindView extends StatelessWidget {
  const _WindView({super.key, required this.data, required this.settings, required this.day, required this.dayIndex});
  final WeatherData data;
  final AppSettings settings;
  final DailyPoint day;
  final int dayIndex;

  @override
  Widget build(BuildContext context) {
    final hours = _hoursOf(data, day);
    final cur = data.current;
    final double? daySpeed = day.windMax ?? (dayIndex == 0 ? cur.windSpeed : null);
    if (daySpeed == null) {
      return const _NoDataList(title: '风况', message: '所选日期没有可用的风况数据。');
    }
    final nightSpeed = day.windMax ?? (dayIndex == 0 ? cur.windSpeed : null) ?? daySpeed;
    final dirDeg = day.windDirDominant ?? (dayIndex == 0 ? cur.windDir : null) ?? 0;
    final dayGust = day.gustMax ?? (dayIndex == 0 ? cur.windGusts : null) ?? daySpeed;
    final unit = settings.windUnit;
    final ms = Fmt.convertWind(daySpeed, WindUnit.ms);
    var level = 0;
    for (final b in kBeaufortTable) {
      final max = switch (b.level) {
        0 => 0.2,
        1 => 1.5,
        2 => 3.3,
        3 => 5.4,
        4 => 7.9,
        5 => 10.7,
        6 => 13.8,
        7 => 17.1,
        8 => 20.7,
        9 => 24.4,
        10 => 28.4,
        11 => 32.6,
        _ => 999,
      };
      if (ms <= max) {
        level = b.level;
        break;
      }
    }

    final windVals = hours.map((h) => Fmt.convertWind(h.windSpeed ?? 0, unit)).toList();
    return ListView(
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 140),
      children: [
        Row(
          children: [
            Expanded(
              child: _MetricStat(
                label: '白天',
                value: '${Fmt.convertWind(daySpeed, unit).toStringAsFixed(unit == WindUnit.kmh ? 0 : 1)} ${Fmt.windUnitLabel(unit)}',
                arrowDeg: dirDeg,
                caption: '最大风速',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MetricStat(
                label: '夜间',
                value: '${Fmt.convertWind(nightSpeed, unit).toStringAsFixed(unit == WindUnit.kmh ? 0 : 1)} ${Fmt.windUnitLabel(unit)}',
                arrowDeg: dirDeg,
                caption: '最大风速',
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            '阵风 ${Fmt.wind(dayGust, unit)} · 风向 来自${WeatherUtils.windDirection(dirDeg)} · 当前蒲福风级 $level 级（${kBeaufortTable[level].name}）',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: _kSub),
          ),
        ),
        if (hours.isEmpty)
          const _UnavailableHint()
        else ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.fromLTRB(10, 14, 10, 8),
            decoration: BoxDecoration(color: _kCard, borderRadius: BorderRadius.circular(24)),
            child: _MiniLineChart(
              values: windVals,
              labels: hours.map((h) => _clockText(h.time)).toList(),
              color: const Color(0xFF57C7A0),
              normal: _avgOf(windVals),
            ),
          ),
        ],
        const _SectionHeading('关于风速和阵风'),
        const _InfoCard(text: '风速是指空气相对于地面某一固定地点的运动速率，常用单位是米/秒（m/s）或千米/小时（km/h）。\n\n阵风是指在特定时段内风速的短暂峰值，通常持续时间不到 20 秒。最大风速和阵风数据来自天气数据源的逐日预报。'),
        const _SectionHeading('蒲福风级'),
        Container(
          decoration: BoxDecoration(color: _kCard, borderRadius: BorderRadius.circular(24)),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            children: [
              for (var i = 0; i < kBeaufortTable.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                  decoration: BoxDecoration(
                    color: i == level ? _kCyan.withValues(alpha: 0.12) : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(color: Color(kBeaufortTable[i].color), shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          '${kBeaufortTable[i].level} 级 · ${kBeaufortTable[i].name}',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: i == level ? FontWeight.w800 : FontWeight.w600,
                            color: _kText,
                          ),
                        ),
                      ),
                      Text(kBeaufortTable[i].range, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500, color: _kSub)),
                      if (i == level) ...[
                        const SizedBox(width: 8),
                        const Icon(Icons.my_location_rounded, size: 15, color: _kCyan),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MetricStat extends StatelessWidget {
  const _MetricStat({required this.label, required this.value, this.arrowDeg, this.caption});
  final String label;
  final String value;
  final double? arrowDeg;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(color: _kCard, borderRadius: BorderRadius.circular(24)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _kSub)),
          const SizedBox(height: 6),
          Row(
            children: [
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: _kText, height: 1.1),
                ),
              ),
              if (arrowDeg != null) ...[
                const SizedBox(width: 8),
                Transform.rotate(
                  angle: arrowDeg! * math.pi / 180,
                  child: const Icon(Icons.arrow_downward_rounded, size: 24, color: _kCyan),
                ),
              ],
            ],
          ),
          if (caption != null) ...[
            const SizedBox(height: 4),
            Text(caption!, style: const TextStyle(fontSize: 12.5, color: _kSub)),
          ],
        ],
      ),
    );
  }
}

class _MiniLineChart extends StatelessWidget {
  const _MiniLineChart({required this.values, required this.labels, required this.color, this.normal});
  final List<double> values;
  final List<String> labels;
  final Color color;
  final double? normal;

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) return const SizedBox(height: 160);
    return SizedBox(
      height: 176,
      width: double.infinity,
      child: CustomPaint(painter: _MiniLinePainter(values: values, labels: labels, color: color, normal: normal)),
    );
  }
}

class _MiniLinePainter extends CustomPainter {
  _MiniLinePainter({required this.values, required this.labels, required this.color, this.normal});
  final List<double> values;
  final List<String> labels;
  final Color color;
  final double? normal;

  Path _smooth(List<Offset> pts) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 0; i < pts.length - 1; i++) {
      final p0 = pts[i];
      final p1 = pts[i + 1];
      final midX = (p0.dx + p1.dx) / 2;
      path.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
    }
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    const top = 26.0;
    const bottom = 30.0;
    const left = 8.0;
    const right = 40.0;
    final plotW = size.width - left - right;
    final plotH = size.height - top - bottom;
    var maxV = [...values, ?normal].reduce(math.max);
    var minV = [...values, ?normal].reduce(math.min);
    if ((maxV - minV).abs() < 1) {
      maxV += 1;
      minV -= 1;
    }
    final pad = (maxV - minV) * 0.12;
    maxV += pad;
    minV -= pad;
    double yFor(double v) => top + (1 - (v - minV) / (maxV - minV)) * plotH;
    final step = values.length > 1 ? plotW / (values.length - 1) : 0.0;
    final pts = <Offset>[for (var i = 0; i < values.length; i++) Offset(left + step * i, yFor(values[i]))];

    final grid = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..strokeWidth = 1;
    for (var i = 0; i < 3; i++) {
      final y = top + plotH * i / 2;
      canvas.drawLine(Offset(left, y), Offset(size.width - right, y), grid);
    }
    if (normal != null) {
      final yN = yFor(normal!);
      final p = Paint()
        ..color = Colors.white.withValues(alpha: 0.26)
        ..strokeWidth = 1.2;
      for (double x = left; x < size.width - right - 4; x += 9) {
        canvas.drawLine(Offset(x, yN), Offset(x + 4.5, yN), p);
      }
      final tp = TextPainter(
        text: const TextSpan(text: '标准值', style: TextStyle(fontSize: 11, color: _kSub)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(size.width - right + 4, yN - tp.height / 2));
    }
    final path = _smooth(pts);
    final fill = Path.from(path)
      ..lineTo(pts.last.dx, size.height - bottom + 4)
      ..lineTo(pts.first.dx, size.height - bottom + 4)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.22), color.withValues(alpha: 0.01)],
        ).createShader(Rect.fromLTWH(0, top, size.width, plotH)),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
    for (var i = 0; i < pts.length; i++) {
      canvas.drawCircle(pts[i], 4.2, Paint()..color = const Color(0xFF12191E));
      canvas.drawCircle(pts[i], 3.0, Paint()..color = color);
      if (labels.isNotEmpty && (i % math.max(1, (values.length / 6).ceil()) == 0)) {
        final tp = TextPainter(
          text: TextSpan(text: labels[i], style: const TextStyle(fontSize: 11, color: _kSub)),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset((pts[i].dx - tp.width / 2).clamp(left, size.width - tp.width), size.height - 20));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MiniLinePainter oldDelegate) => true;
}

// -----------------------------------------------------------------------------
// 3. 空气质量
// -----------------------------------------------------------------------------

class _AirQualityView extends StatefulWidget {
  const _AirQualityView({super.key, required this.data, required this.day, required this.dayIndex});
  final WeatherData data;
  final DailyPoint day;
  final int dayIndex;

  @override
  State<_AirQualityView> createState() => _AirQualityViewState();
}

class _AirQualityViewState extends State<_AirQualityView> {
  String _selected = 'AQI';

  static const _keys = ['AQI', 'PM2.5', 'PM10', 'O₃', 'NO₂', 'SO₂', 'CO'];

  double? _valueFor(String key, AirQuality air) => switch (key) {
        'AQI' => air.usAqi ?? air.cnAqi ?? air.europeanAqi,
        'PM2.5' => air.pm25,
        'PM10' => air.pm10,
        'O₃' => air.o3,
        'NO₂' => air.no2,
        'SO₂' => air.so2,
        _ => air.co,
      };

  ({double? value, String unit, String name, String desc}) _infoFor(String key, AirQuality air) {
    switch (key) {
      case 'AQI':
        final v = air.usAqi ?? air.cnAqi ?? air.europeanAqi;
        final info = aqiInfo(v ?? 0);
        return (value: v, unit: '', name: '空气质量指数（AQI）', desc: info.description);
      case 'PM2.5':
        return (value: air.pm25, unit: 'µg/m³', name: '细颗粒物（PM2.5）', desc: '直径小于等于 2.5 微米的颗粒物，能较长时间悬浮在空气中，对呼吸系统和心血管系统影响较大。');
      case 'PM10':
        return (value: air.pm10, unit: 'µg/m³', name: '可吸入颗粒物（PM10）', desc: '直径小于等于 10 微米的颗粒物，可进入鼻腔和咽喉，长期暴露会影响呼吸健康。');
      case 'O₃':
        return (value: air.o3, unit: 'µg/m³', name: '臭氧（O₃）', desc: '近地面的臭氧是一种二次污染物，强氧化性会刺激眼睛和呼吸道，午后光照强时浓度往往更高。');
      case 'NO₂':
        return (value: air.no2, unit: 'µg/m³', name: '二氧化氮（NO₂）', desc: '主要来自机动车尾气和燃烧过程，会刺激呼吸道并参与细颗粒物和臭氧的生成。');
      case 'SO₂':
        return (value: air.so2, unit: 'µg/m³', name: '二氧化硫（SO₂）', desc: '主要来自含硫燃料燃烧，高浓度时会刺激呼吸道和眼睛。');
      default:
        return (value: air.co, unit: 'µg/m³', name: '一氧化碳（CO）', desc: '含碳燃料不完全燃烧产生的无色无味气体，会降低血液携氧能力。');
    }
  }

  @override
  Widget build(BuildContext context) {
    // 今天用实况；其他日期用 Open-Meteo 逐小时空气质量求日均（与 Breezy 的逐日空气质量一致）。
    // 中国天气源只提供当前实况 AQI，因此非今天没有数据时如实显示「无可用数据」。
    AirQuality? air = widget.dayIndex == 0 ? widget.data.air : null;
    final airHours = widget.data.airHoursForDate(widget.day.date);
    if (air == null && airHours.isNotEmpty) {
      double? avg(double? Function(AirQuality) pick) {
        final vals = airHours.map((p) => pick(p.air)).whereType<double>().toList();
        if (vals.isEmpty) return null;
        return vals.reduce((a, b) => a + b) / vals.length;
      }
      final daily = AirQuality(
        usAqi: avg((a) => a.usAqi),
        cnAqi: avg((a) => a.cnAqi),
        europeanAqi: avg((a) => a.europeanAqi),
        pm10: avg((a) => a.pm10),
        pm25: avg((a) => a.pm25),
        co: avg((a) => a.co),
        no2: avg((a) => a.no2),
        so2: avg((a) => a.so2),
        o3: avg((a) => a.o3),
        pollen: airHours.first.air.pollen,
      );
      if (!daily.isEmpty) air = daily;
    }
    if (air == null || air.isEmpty) {
      return _NoDataList(
        title: '空气质量',
        message: widget.dayIndex == 0
            ? '当前没有可用的空气质量数据。'
            : '所选日期没有可用的空气质量数据。中国天气源只提供当前实况 AQI，不提供逐日空气质量预报。',
      );
    }
    final aqi = air.usAqi ?? air.cnAqi ?? air.europeanAqi;
    if (aqi == null) {
      return const _NoDataList(title: '空气质量', message: '当前没有可用的空气质量数据。');
    }
    final info = aqiInfo(aqi);
    final sel = _infoFor(_selected, air);
    final bool selHasValue = sel.value != null;
    final String selValueText = selHasValue
        ? (_selected == 'AQI' ? sel.value!.round().toString() : sel.value!.toStringAsFixed(sel.value! < 10 ? 1 : 0))
        : '无可用数据';

    return ListView(
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 140),
      children: [
        // 顶部 AQI 仪表
        Container(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
          decoration: BoxDecoration(color: _kCard, borderRadius: BorderRadius.circular(28)),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('空气质量指数', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _kSub)),
                        const SizedBox(height: 4),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          transitionBuilder: (child, anim) => FadeTransition(
                            opacity: anim,
                            child: SlideTransition(position: Tween<Offset>(begin: const Offset(0, 0.25), end: Offset.zero).animate(anim), child: child),
                          ),
                          child: Text(
                            selValueText,
                            key: ValueKey('$_selected-${sel.value}'),
                            style: TextStyle(
                              fontSize: selHasValue ? 54 : 26,
                              fontWeight: FontWeight.w800,
                              color: _kText,
                              height: 1.02,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _selected == 'AQI' ? info.name : sel.name,
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Color(info.color)),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 104,
                    height: 104,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: _selected == 'AQI' ? (aqi / 300).clamp(0.0, 1.0) : ((sel.value ?? 0) / 200).clamp(0.0, 1.0)),
                      duration: const Duration(milliseconds: 650),
                      curve: Curves.easeOutCubic,
                      builder: (context, t, _) => CustomPaint(
                        painter: _GaugeArcPainter(progress: t, color: Color(info.color)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerLeft,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: [
                      for (final k in _keys)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: _PollutantChip(
                            label: k,
                            selected: _selected == k,
                            onTap: () => setState(() => _selected = k),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  child: Text(
                    selHasValue ? '${sel.name}：${sel.value!.toStringAsFixed(sel.value! < 10 && _selected != 'AQI' ? 1 : 0)} ${sel.unit}\n${sel.desc}' : '${sel.name}：无可用数据\n${sel.desc}',
                    key: ValueKey('desc-$_selected'),
                    style: const TextStyle(fontSize: 14.5, height: 1.5, color: _kSub, fontWeight: FontWeight.w500),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (airHours.isNotEmpty) ...[
          const _SectionHeading('逐小时空气质量'),
          Builder(builder: (_) {
            final vals = <double>[];
            final labels = <String>[];
            for (final p in airHours) {
              final v = _valueFor(_selected, p.air);
              if (v != null) {
                vals.add(v);
                labels.add(_clockText(p.time));
              }
            }
            if (vals.isEmpty) {
              return const _UnavailableHint(text: '无可用的小时空气质量数据。');
            }
            return Container(
              padding: const EdgeInsets.fromLTRB(10, 14, 10, 8),
              decoration: BoxDecoration(color: _kCard, borderRadius: BorderRadius.circular(24)),
              child: _MiniLineChart(values: vals, labels: labels, color: Color(info.color)),
            );
          }),
        ],
        const SizedBox(height: 16),
        const _InfoCard(
          text: 'AQI 等级体系旨在帮助你理解特定区域中空气污染程度，及其对你健康的潜在风险。\n\n本应用采用的等级体系基于世界卫生组织建议，而非本地监管机构，这么做是为了拥有有意义的分类，便于比较不同国家/地区间的污染等级。',
        ),
        const _SectionHeading('空气质量指数等级'),
        Container(
          decoration: BoxDecoration(color: _kCard, borderRadius: BorderRadius.circular(24)),
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(8, 0, 8, 8),
                child: Row(
                  children: [
                    Expanded(flex: 3, child: Text('描述', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _kSub))),
                    Expanded(flex: 3, child: Text('无害暴露', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _kSub))),
                    Expanded(flex: 2, child: Text('AQI', textAlign: TextAlign.right, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _kSub))),
                  ],
                ),
              ),
              for (final row in kAqiLevels)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 11),
                  decoration: BoxDecoration(
                    color: row.name == info.name ? Color(row.color).withValues(alpha: 0.13) : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Row(
                          children: [
                            Container(
                              width: 18,
                              height: 18,
                              decoration: BoxDecoration(color: Color(row.color), shape: BoxShape.circle),
                            ),
                            const SizedBox(width: 10),
                            Text(row.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: _kText)),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(row.harm, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500, color: Color(0xFFD3DEE6))),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          row.range,
                          textAlign: TextAlign.right,
                          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: _kText),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}


/// 花粉详情（对应 Breezy DetailsPollen：主要花粉 + 各花粉浓度与等级网格）。
class _PollenView extends StatelessWidget {
  const _PollenView({super.key, required this.data, required this.day, required this.dayIndex});
  final WeatherData data;
  final DailyPoint day;
  final int dayIndex;

  String _concentration(double v) {
    final text = v >= 100 ? v.round().toString() : (v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1));
    return '$text 粒/m³';
  }

  @override
  Widget build(BuildContext context) {
    final pollen = data.pollenForDate(day.date);
    if (pollen == null || !pollen.isValid) {
      return _NoDataList(
        title: '花粉',
        message: '所选日期没有可用的花粉数据。花粉预报由 Open-Meteo 空气质量接口提供（覆盖欧洲等地区），中国天气源暂不提供花粉数据。',
      );
    }
    final valid = kPollenKinds.where((k) => pollen[k.key] != null).toList()
      ..sort((a, b) => pollenIndexFor(b, pollen[b.key]).compareTo(pollenIndexFor(a, pollen[a.key])));
    final primary = valid.first;
    final primaryValue = pollen[primary.key]!;
    final primaryColor = Color(pollenColorFor(primary, primaryValue));

    return ListView(
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 140),
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          decoration: BoxDecoration(color: _kCard, borderRadius: BorderRadius.circular(28)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('主要花粉', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: _kSub)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(color: primaryColor, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      primary.name,
                      style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: _kText),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${pollenLevelNameFor(primary, primaryValue)} · ${_concentration(primaryValue)}',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: primaryColor),
              ),
              const SizedBox(height: 8),
              const Text(
                '当日花粉浓度为当天逐小时浓度的最大值，等级按 Breezy Weather 的花粉指数阈值换算。',
                style: TextStyle(fontSize: 13, height: 1.45, color: _kSub),
              ),
            ],
          ),
        ),
        const _SectionHeading('花粉详情'),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          decoration: BoxDecoration(color: _kCard, borderRadius: BorderRadius.circular(24)),
          child: Column(
            children: [
              for (var i = 0; i < valid.length; i++) ...[
                if (i > 0) Divider(height: 1, color: Colors.white.withValues(alpha: 0.06)),
                Builder(builder: (_) {
                  final kind = valid[i];
                  final v = pollen[kind.key]!;
                  final color = Color(pollenColorFor(kind, v));
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      children: [
                        Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(kind.name, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: _kText)),
                              const SizedBox(height: 2),
                              Text(
                                '${_concentration(v)} – ${pollenLevelNameFor(kind, v)}',
                                style: const TextStyle(fontSize: 13.5, color: _kSub),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(color: color.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(10)),
                          child: Text(
                            pollenLevelNameFor(kind, v),
                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: color),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ],
          ),
        ),
        const _SectionHeading('花粉指数等级'),
        Container(
          decoration: BoxDecoration(color: _kCard, borderRadius: BorderRadius.circular(24)),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            children: [
              for (var i = 0; i < kPollenLevelNames.length; i++) ...[
                if (i > 0) Divider(height: 1, color: Colors.white.withValues(alpha: 0.05)),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  child: Row(
                    children: [
                      Container(width: 14, height: 14, decoration: BoxDecoration(color: Color(kPollenLevelColors[i]), shape: BoxShape.circle)),
                      const SizedBox(width: 10),
                      Text(kPollenLevelNames[i], style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: _kText)),
                      const Spacer(),
                      Text(
                        i == 0 ? '指数 0' : (i == 1 ? '指数 1 – 24' : (i == 2 ? '25 – 49' : (i == 3 ? '50 – 74' : (i == 4 ? '75 – 99' : '100+')))) ,
                        style: const TextStyle(fontSize: 14, color: _kSub),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// 云量详情（对应 Breezy DetailsCloudCover：当日平均 / 最高 / 最低、逐小时曲线、日照时长、说明与等级）。
class _CloudCoverView extends StatelessWidget {
  const _CloudCoverView({super.key, required this.data, required this.day, required this.dayIndex});
  final WeatherData data;
  final DailyPoint day;
  final int dayIndex;

  @override
  Widget build(BuildContext context) {
    final hours = _hoursOf(data, day).where((h) => h.cloudCover != null).toList();
    final values = hours.map((h) => h.cloudCover!.clamp(0, 100).toDouble()).toList();
    double? avg = day.cloudCoverAvg;
    double? maxV = day.cloudCoverMax;
    double? minV = day.cloudCoverMin;
    if (values.isNotEmpty) {
      avg ??= _avgOf(values);
      maxV ??= values.reduce(math.max);
      minV ??= values.reduce(math.min);
    } else if (dayIndex == 0 && data.current.cloudCover != null) {
      avg ??= data.current.cloudCover;
      maxV ??= data.current.cloudCover;
      minV ??= data.current.cloudCover;
    }
    if (avg == null && values.isEmpty) {
      return const _NoDataList(title: '云量', message: '所选日期没有可用的云量数据。');
    }
    final currentAvg = (avg ?? _avgOf(values)).clamp(0, 100).toDouble();
    final desc = WeatherUtils.cloudCoverDescription(currentAvg);
    return ListView(
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 140),
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF23313D), Color(0xFF2D4152), Color(0xFF3E5568)],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.cloud_rounded, size: 22, color: _kText),
                  SizedBox(width: 8),
                  Text('云量', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: _kText)),
                ],
              ),
              const SizedBox(height: 10),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: currentAvg),
                duration: const Duration(milliseconds: 850),
                curve: Curves.easeOutCubic,
                builder: (context, v, _) => Text(
                  '${v.round()}%',
                  style: const TextStyle(fontSize: 68, fontWeight: FontWeight.w300, color: Colors.white, height: 1.0),
                ),
              ),
              const SizedBox(height: 8),
              Text(desc, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: Color(0xFFD3E4EF))),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(child: _MetricStat(label: '最高', value: maxV == null ? '无可用数据' : '${maxV.round()}%', caption: '当日云量峰值')),
            const SizedBox(width: 12),
            Expanded(child: _MetricStat(label: '最低', value: minV == null ? '无可用数据' : '${minV.round()}%', caption: '当日云量谷值')),
          ],
        ),
        if (day.sunshineSeconds != null) ...[
          const SizedBox(height: 12),
          _MetricStat(label: '日照时长', value: Fmt.daylight(day.sunshineSeconds!), caption: '当日阳光直射累计时长'),
        ],
        const _SectionHeading('逐小时云量'),
        if (values.isEmpty)
          const _UnavailableHint(text: '无可用的小时云量数据。')
        else
          Container(
            padding: const EdgeInsets.fromLTRB(10, 14, 10, 8),
            decoration: BoxDecoration(color: _kCard, borderRadius: BorderRadius.circular(24)),
            child: _MiniLineChart(
              values: values,
              labels: hours.map((h) => _clockText(h.time)).toList(),
              color: const Color(0xFF8FB7D9),
            ),
          ),
        const _SectionHeading('关于云量'),
        const _InfoCard(text: '云量是指天空被云遮挡的平均百分比，与日照时数密切相关。云量越多，到达地面的阳光越少，白天气温通常也越低。'),
        const _SectionHeading('云量等级'),
        Container(
          decoration: BoxDecoration(color: _kCard, borderRadius: BorderRadius.circular(24)),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            children: [
              for (var i = 0; i < WeatherUtils.cloudCoverScale.length; i++) ...[
                if (i > 0) Divider(height: 1, color: Colors.white.withValues(alpha: 0.05)),
                Builder(builder: (_) {
                  final row = WeatherUtils.cloudCoverScale[i];
                  final active = desc == row.name;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    child: Row(
                      children: [
                        Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            color: active ? _kCyan : const Color(0xFF8FB7D9).withValues(alpha: 0.55),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: Text(
                            row.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 15, fontWeight: active ? FontWeight.w800 : FontWeight.w600, color: _kText),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          flex: 3,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(_cloudRange(row.from, row.to), style: const TextStyle(fontSize: 14, color: _kSub)),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ],
          ),
        ),
      ],
    );
  }

  String _cloudRange(double from, double to) {
    String f(double v) => v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1);
    if (to >= 100) return '${f(from)}% – 100%';
    return '${f(from)}% – ${f(to)}%';
  }
}

/// 能见度详情（对应 Breezy DetailsVisibility：当日均值 / 最高 / 最低、逐小时曲线、说明与等级）。
class _VisibilityView extends StatelessWidget {
  const _VisibilityView({super.key, required this.data, required this.day, required this.dayIndex});
  final WeatherData data;
  final DailyPoint day;
  final int dayIndex;

  @override
  Widget build(BuildContext context) {
    final hours = _hoursOf(data, day).where((h) => h.visibility != null).toList();
    final values = hours.map((h) => h.visibility!).toList();
    double? avg = day.visibilityAvg;
    double? maxV = day.visibilityMax;
    double? minV = day.visibilityMin;
    if (values.isNotEmpty) {
      avg ??= _avgOf(values);
      maxV ??= values.reduce(math.max);
      minV ??= values.reduce(math.min);
    } else if (dayIndex == 0 && data.current.visibility != null) {
      avg ??= data.current.visibility;
      maxV ??= data.current.visibility;
      minV ??= data.current.visibility;
    }
    if (avg == null && values.isEmpty) {
      return const _NoDataList(title: '能见度', message: '所选日期没有可用的能见度数据。');
    }
    final currentAvg = avg ?? _avgOf(values);
    final desc = WeatherUtils.visibilityDescription(currentAvg);
    return ListView(
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 140),
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1D2C38), Color(0xFF284451), Color(0xFF3A6470)],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.visibility_rounded, size: 22, color: _kText),
                  SizedBox(width: 8),
                  Text('能见度', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: _kText)),
                ],
              ),
              const SizedBox(height: 10),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: currentAvg),
                duration: const Duration(milliseconds: 850),
                curve: Curves.easeOutCubic,
                builder: (context, v, _) => Text(
                  Fmt.visibility(v),
                  style: const TextStyle(fontSize: 56, fontWeight: FontWeight.w300, color: Colors.white, height: 1.05),
                ),
              ),
              const SizedBox(height: 8),
              Text(desc, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: Color(0xFFD3E4EF))),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(child: _MetricStat(label: '最高', value: maxV == null ? '无可用数据' : Fmt.visibility(maxV), caption: '当日能见度峰值')),
            const SizedBox(width: 12),
            Expanded(child: _MetricStat(label: '最低', value: minV == null ? '无可用数据' : Fmt.visibility(minV), caption: '当日能见度谷值')),
          ],
        ),
        const _SectionHeading('逐小时能见度'),
        if (values.isEmpty)
          const _UnavailableHint(text: '无可用的小时能见度数据。')
        else
          Container(
            padding: const EdgeInsets.fromLTRB(10, 14, 10, 8),
            decoration: BoxDecoration(color: _kCard, borderRadius: BorderRadius.circular(24)),
            child: _MiniLineChart(
              values: values.map((v) => v / 1000).toList(),
              labels: hours.map((h) => _clockText(h.time)).toList(),
              color: const Color(0xFF6FBFD8),
            ),
          ),
        const _SectionHeading('关于能见度'),
        const _InfoCard(text: '能见度表示你可以清楚看到建筑物、山丘等物体的最远距离。能见度会受到降水、雾、灰尘、烟或霾的影响。'),
        const _SectionHeading('能见度等级'),
        Container(
          decoration: BoxDecoration(color: _kCard, borderRadius: BorderRadius.circular(24)),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            children: [
              for (var i = 0; i < WeatherUtils.visibilityScale.length; i++) ...[
                if (i > 0) Divider(height: 1, color: Colors.white.withValues(alpha: 0.05)),
                Builder(builder: (_) {
                  final row = WeatherUtils.visibilityScale[i];
                  final active = desc == row.name;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    child: Row(
                      children: [
                        Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            color: active ? _kCyan : const Color(0xFF6FBFD8).withValues(alpha: 0.55),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(row.name, style: TextStyle(fontSize: 15, fontWeight: active ? FontWeight.w800 : FontWeight.w600, color: _kText)),
                        const Spacer(),
                        Text(_visibilityRange(row.from, row.to), style: const TextStyle(fontSize: 14, color: _kSub)),
                      ],
                    ),
                  );
                }),
              ],
            ],
          ),
        ),
      ],
    );
  }

  String _visibilityRange(double from, double to) {
    String km(double m) {
      final v = m / 1000;
      return v == v.roundToDouble() ? '${v.round()} km' : '${v.toStringAsFixed(1)} km';
    }
    if (to == double.infinity) return '${km(from)} 以上';
    if (from == 0) return '${km(to)} 以下';
    return '${km(from)} – ${km(to)}';
  }
}

/// 详情页统一「无可用数据」占位：不显示任何编造的 0 / 默认值。
class _NoDataList extends StatelessWidget {
  const _NoDataList({required this.title, required this.message});
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 140),
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 44),
          decoration: BoxDecoration(color: _kCard, borderRadius: BorderRadius.circular(28)),
          child: Column(
            children: [
              const Icon(Icons.cloud_off_rounded, size: 40, color: _kSub),
              const SizedBox(height: 14),
              const Text('无可用数据', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: _kText)),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, height: 1.55, color: _kSub, fontWeight: FontWeight.w500),
              ),
              if (title.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(title, style: const TextStyle(fontSize: 13, color: _kSub)),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _PollutantChip extends StatelessWidget {
  const _PollutantChip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? _kCyan : _kCard2,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: selected ? const Color(0xFF06212B) : _kText,
          ),
        ),
      ),
    );
  }
}

class _GaugeArcPainter extends CustomPainter {
  _GaugeArcPainter({required this.progress, required this.color});
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide / 2 - 9;
    final rect = Rect.fromCircle(center: c, radius: r);
    const start = -math.pi * 1.18;
    const sweep = math.pi * 1.36;
    canvas.drawArc(
      rect,
      start,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF2A333A),
    );
    if (progress > 0.001) {
      canvas.drawArc(
        rect,
        start,
        sweep * progress.clamp(0.0, 1.0),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10
          ..strokeCap = StrokeCap.round
          ..color = color,
      );
    }
    // 刻度小点
    final dot = Paint()..color = Colors.white.withValues(alpha: 0.28);
    for (var i = 0; i <= 10; i++) {
      final a = start + sweep * i / 10;
      canvas.drawCircle(c + Offset(math.cos(a), math.sin(a)) * (r - 12), 1.4, dot);
    }
  }

  @override
  bool shouldRepaint(covariant _GaugeArcPainter oldDelegate) => oldDelegate.progress != progress || oldDelegate.color != color;
}

// -----------------------------------------------------------------------------
// 4. 降水量
// -----------------------------------------------------------------------------

class _PrecipitationView extends StatelessWidget {
  const _PrecipitationView({super.key, required this.data, required this.settings, required this.day, required this.dayIndex});
  final WeatherData data;
  final AppSettings settings;
  final DailyPoint day;
  final int dayIndex;

  @override
  Widget build(BuildContext context) {
    final hours = _hoursOf(data, day);
    final dayHours = hours.where((h) => h.isDay).toList();
    final nightHours = hours.where((h) => !h.isDay).toList();
    final dayProbs = dayHours.where((h) => h.precipProb != null).map((h) => h.precipProb!).toList();
    final nightProbs = nightHours.where((h) => h.precipProb != null).map((h) => h.precipProb!).toList();
    final double? dayProb = dayProbs.isNotEmpty ? dayProbs.reduce(math.max) : day.precipProbMax;
    final double? nightProb = nightProbs.isNotEmpty ? nightProbs.reduce(math.max) : day.precipProbMax;
    final hoursWithPrecip = hours.where((h) => h.precip != null).toList();
    final double? total = day.precipSum ??
        (hoursWithPrecip.isNotEmpty
            ? hoursWithPrecip.fold<double>(0, (a, h) => a + h.precip!)
            : null);
    final double? rain = day.rainSum ?? total;
    final double? snow = day.snowfallSum;
    final double? precipHours = day.precipHours ??
        (hoursWithPrecip.isNotEmpty
            ? hoursWithPrecip.where((h) => h.precip! > 0.05).length.toDouble()
            : null);

    return ListView(
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 140),
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
          decoration: BoxDecoration(color: _kCard, borderRadius: BorderRadius.circular(28)),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('总降水量', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _kSub)),
                    const SizedBox(height: 4),
                    if (total == null)
                      const Text(
                        '无可用数据',
                        style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: _kText, height: 1.35),
                      )
                    else
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: total),
                        duration: const Duration(milliseconds: 800),
                        curve: Curves.easeOutCubic,
                        builder: (context, v, _) => Text(
                          '${v.toStringAsFixed(v < 10 ? 1 : 0)} mm',
                          style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w800, color: _kText, height: 1.05),
                        ),
                      ),
                    const SizedBox(height: 4),
                    Text(
                      total == null
                          ? '所选日期没有可用的降水量数据。'
                          : (total <= 0.01 ? '预计无明显降水' : '预计有降水，出门记得带伞'),
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: _kSub),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.umbrella_rounded, size: 54, color: Color(0xFF6EC6F5)),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (hoursWithPrecip.isEmpty)
          const _UnavailableHint(text: '无可用的小时降水量数据。')
        else
          Container(
            padding: const EdgeInsets.fromLTRB(10, 18, 10, 8),
            decoration: BoxDecoration(color: _kCard, borderRadius: BorderRadius.circular(24)),
            child: SizedBox(
              height: 150,
              width: double.infinity,
              child: CustomPaint(
                painter: _PrecipBarsPainter(
                  values: hoursWithPrecip.map((h) => h.precip!).toList(),
                  probs: hoursWithPrecip.map((h) => h.precipProb ?? 0).toList(),
                  labels: hoursWithPrecip.map((h) => Fmt.hourLabel(h.time, true)).toList(),
                ),
              ),
            ),
          ),
        const _SectionHeading('降水概率'),
        Row(
          children: [
            Expanded(child: _PrecipProbBlock(title: '白天', percent: dayProb)),
            const SizedBox(width: 14),
            Expanded(child: _PrecipProbBlock(title: '夜间', percent: nightProb)),
          ],
        ),
        const _SectionHeading('降水详情'),
        Container(
          decoration: BoxDecoration(color: _kCard, borderRadius: BorderRadius.circular(24)),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
          child: Column(
            children: [
              _DetailRow(label: '降雨量', value: rain == null ? '无可用数据' : '${rain.toStringAsFixed(1)} mm'),
              _DetailRow(label: '降雪量', value: snow == null ? '无可用数据' : '${snow.toStringAsFixed(1)} cm'),
              _DetailRow(label: '降水时长', value: precipHours == null ? '无可用数据' : '${precipHours.toStringAsFixed(precipHours % 1 == 0 ? 0 : 1)} 小时'),
              _DetailRow(
                label: '最大概率',
                value: (dayProb == null && nightProb == null)
                    ? '无可用数据'
                    : '${math.max(dayProb ?? 0, nightProb ?? 0).round()}%',
                last: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const _InfoCard(
          title: '关于降水量',
          text: '降水量是指某一段时间内降落到地面的水（包括雨、雪、冰雹等）未经蒸发、渗透、流失而积聚的深度，通常以毫米（mm）为单位。降雪量以厘米表示时，不同气温下与降雨量的换算比例会有所差异。\n\n降水概率表示在预报时段内出现可测量降水的可能性，而不是降水持续时间或强度的直接指标。',
        ),
      ],
    );
  }
}

class _PrecipBarsPainter extends CustomPainter {
  _PrecipBarsPainter({required this.values, required this.probs, required this.labels});
  final List<double> values;
  final List<double> probs;
  final List<String> labels;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    const top = 18.0;
    const bottom = 28.0;
    final plotH = size.height - top - bottom;
    final maxV = math.max(0.2, values.reduce(math.max));
    final step = size.width / values.length;
    final barW = math.min(12.0, step * 0.42);
    for (var i = 0; i < values.length; i++) {
      final cx = step * i + step / 2;
      final h = math.max(2.0, plotH * (values[i] / maxV));
      final rect = RRect.fromRectAndRadius(Rect.fromLTWH(cx - barW / 2, size.height - bottom - h, barW, h), const Radius.circular(4));
      canvas.drawRRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFF7DD3FC).withValues(alpha: values[i] > 0.05 ? 0.95 : 0.25),
              const Color(0xFF3B82C4).withValues(alpha: values[i] > 0.05 ? 0.65 : 0.12),
            ],
          ).createShader(rect.outerRect),
      );
      if (i % math.max(1, (values.length / 6).ceil()) == 0) {
        final tp = TextPainter(
          text: TextSpan(text: labels[i], style: const TextStyle(fontSize: 11, color: _kSub)),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(cx - tp.width / 2, size.height - 20));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PrecipBarsPainter oldDelegate) => true;
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value, this.last = false});
  final String label;
  final String value;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 13),
      decoration: BoxDecoration(
        border: last ? null : const Border(bottom: BorderSide(color: Color(0xFF2A333A), width: 1)),
      ),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: _kSub))),
          Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _kText)),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// 5. 日月升落
// -----------------------------------------------------------------------------

class _SunMoonView extends StatelessWidget {
  const _SunMoonView({super.key, required this.data, required this.settings, required this.day, required this.dayIndex});
  final WeatherData data;
  final AppSettings settings;
  final DailyPoint day;
  final int dayIndex;

  @override
  Widget build(BuildContext context) {
    final astro = astroInfoFor(data, day);
    if (astro.sunrise == null || astro.sunset == null) {
      return const _NoDataList(title: '太阳与月亮', message: '所选日期没有可用的日出日落数据。');
    }
    final now = DateTime.now();
    final sr = astro.sunrise!;
    final ss = astro.sunset!;
    double sunProgress;
    if (now.isBefore(sr)) {
      sunProgress = 0.03;
    } else if (now.isAfter(ss)) {
      sunProgress = 0.97;
    } else {
      sunProgress = now.difference(sr).inSeconds / math.max(1, ss.difference(sr).inSeconds);
    }
    final moonProgress = ((astro.phaseFraction * 24 + sr.hour + sr.minute / 60 - now.hour - now.minute / 60) / 12).clamp(0.05, 0.95);

    return ListView(
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 140),
      children: [
        Container(
          height: 244,
          decoration: BoxDecoration(color: _kCard, borderRadius: BorderRadius.circular(28)),
          padding: const EdgeInsets.fromLTRB(8, 14, 8, 8),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 800),
            curve: Curves.easeOutCubic,
            builder: (context, t, _) => CustomPaint(
              painter: _EphemerisPainter(
                sunProgress: sunProgress.clamp(0.0, 1.0) * t,
                moonProgress: moonProgress * t,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Container(
          decoration: BoxDecoration(color: _kCard, borderRadius: BorderRadius.circular(24)),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
          child: Column(
            children: [
              _AstroRow(
                icon: Icons.wb_sunny_rounded,
                iconColor: const Color(0xFFFFC95C),
                title: '太阳',
                subtitle: '${_clockText(sr)} ↑   ${_clockText(ss)} ↓',
                trailing: astro.daylightText,
              ),
              _AstroRow(
                icon: Icons.dark_mode_rounded,
                iconColor: const Color(0xFFB7C9DC),
                title: '月亮',
                subtitle: astro.moonrise == null || astro.moonset == null
                    ? '无可用数据'
                    : '${_clockText(astro.moonrise!)} ↑   ${_clockText(astro.moonset!)} ↓',
                trailing: astro.phaseName,
                trailingWidget: Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: MoonPhaseIcon(fraction: astro.phaseFraction, size: 28, litColor: const Color(0xFFDDE8F3)),
                ),
              ),
              _AstroRow(
                icon: Icons.nightlight_round,
                iconColor: const Color(0xFFB7C9DC),
                title: '月升月落',
                subtitle: astro.moonrise == null || astro.moonset == null
                    ? '无可用数据'
                    : '${_clockText(astro.moonrise!)} ↑   ${_clockText(astro.moonset!)} ↓',
                trailing: '近似值',
              ),
              _AstroRow(
                icon: Icons.brightness_3_rounded,
                iconColor: const Color(0xFFD5E1EE),
                title: '月相',
                subtitle: astro.phaseName,
                trailing: '${(astro.phaseFraction * 100).round()}%',
                last: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const _InfoCard(
          title: '关于日月升落时间',
          text: '日出和日落时间是指太阳圆面的上缘出现在地平线（或消失于地平线）的时刻。实际观测会受到大气折射、观测地点海拔和地形遮挡的影响，因此可能与计算值存在几分钟的差异。\n\n月出和月落时间与月相密切相关：新月时月亮大致与太阳同升同落，此后每天平均推迟约 50 分钟，满月时则在日落前后升起。受月球轨道倾角和观测地点纬度影响，不同地区差异较大，此处月升月落为近似估算，仅供参考。',
        ),
      ],
    );
  }
}

class _AstroRow extends StatelessWidget {
  const _AstroRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.trailing,
    this.trailingWidget,
    this.last = false,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String trailing;
  final Widget? trailingWidget;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        border: last ? null : const Border(bottom: BorderSide(color: Color(0xFF2A333A), width: 1)),
      ),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: _kText)),
                const SizedBox(height: 3),
                Text(subtitle, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: _kSub)),
              ],
            ),
          ),
          Text(trailing, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _kText)),
          ?trailingWidget,
        ],
      ),
    );
  }
}

class _EphemerisPainter extends CustomPainter {
  _EphemerisPainter({required this.sunProgress, required this.moonProgress});
  final double sunProgress;
  final double moonProgress;

  @override
  void paint(Canvas canvas, Size size) {
    final left = 14.0;
    final right = 48.0;
    final horizonY = size.height - 44;
    final w = size.width - left - right;
    final h = horizonY - 34;

    // 地平线与网格
    final grid = Paint()
      ..color = Colors.white.withValues(alpha: 0.10)
      ..strokeWidth = 1;
    canvas.drawLine(Offset(left, horizonY), Offset(size.width - right + 14, horizonY), grid);
    for (var i = 1; i <= 2; i++) {
      canvas.drawLine(Offset(left, horizonY - h * i / 2), Offset(size.width - right + 14, horizonY - h * i / 2), grid);
    }
    // 角度标签
    void label(String text, Offset center, {Color color = _kSub, double fontSize = 12, FontWeight weight = FontWeight.w500}) {
      final tp = TextPainter(
        text: TextSpan(text: text, style: TextStyle(fontSize: fontSize, color: color, fontWeight: weight)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
    }

    label('90°', Offset(size.width - 20, 22));
    label('0°', Offset(size.width - 20, horizonY));

    Rect arcRect(double radius) => Rect.fromLTRB(left + w / 2 - radius, horizonY - radius, left + w / 2 + radius, horizonY + radius);

    Offset pointOnArc(double radius, double progress) {
      final angle = math.pi - progress * math.pi;
      return Offset(left + w / 2 + math.cos(angle) * radius, horizonY - math.sin(angle) * radius);
    }

    // 月亮弧（外圈，蓝灰）
    final moonR = math.min(w / 2, h / 0.72);
    final sunR = moonR * 0.84;
    canvas.drawArc(
      arcRect(moonR),
      math.pi,
      math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..shader = const LinearGradient(
          colors: [Color(0xFF3A4C60), Color(0xFF9FB6CD), Color(0xFF50647A)],
        ).createShader(arcRect(moonR)),
    );
    canvas.drawArc(
      arcRect(sunR),
      math.pi,
      math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round
        ..shader = const LinearGradient(
          colors: [Color(0xFF8D5B14), Color(0xFFF8C55A), Color(0xFFE9A83A)],
        ).createShader(arcRect(sunR)),
    );
    // 填充弧下微光
    final sunPath = Path()..arcTo(arcRect(sunR), math.pi, math.pi, false)..close();
    canvas.drawPath(
      sunPath,
      Paint()
        ..shader = RadialGradient(
          colors: [const Color(0xFFFFC95C).withValues(alpha: 0.10), Colors.transparent],
        ).createShader(arcRect(sunR)),
    );

    // 太阳标记
    final sp = pointOnArc(sunR, sunProgress.clamp(0.0, 1.0));
    canvas.drawCircle(sp, 15, Paint()..color = const Color(0xFFF8B93C).withValues(alpha: 0.24));
    canvas.drawCircle(sp, 10, Paint()..color = const Color(0xFFF8BE44));
    canvas.drawCircle(sp, 6, Paint()..color = const Color(0xFFFFE28A));
    // 太阳光芒
    final ray = Paint()
      ..color = const Color(0xFFFFD56B)
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      canvas.drawLine(sp + Offset(math.cos(a), math.sin(a)) * 12, sp + Offset(math.cos(a), math.sin(a)) * 15, ray);
    }
    // 月亮标记
    final mp = pointOnArc(moonR, moonProgress.clamp(0.0, 1.0));
    canvas.drawCircle(mp, 13, Paint()..color = const Color(0xFFB7C9DC).withValues(alpha: 0.18));
    canvas.drawCircle(mp, 8.5, Paint()..color = const Color(0xFFD9E6F2));
    canvas.drawCircle(mp + const Offset(3.2, -1.6), 6.8, Paint()..color = _kCard);

    // 底部时间刻度
    label('06:00', Offset(left + w * 0.04, horizonY + 22));
    label('12:00', Offset(left + w / 2, horizonY + 22));
    label('18:00', Offset(left + w * 0.96, horizonY + 22));
  }

  @override
  bool shouldRepaint(covariant _EphemerisPainter oldDelegate) =>
      oldDelegate.sunProgress != sunProgress || oldDelegate.moonProgress != moonProgress;
}

// -----------------------------------------------------------------------------
// 6. 相对湿度 / 7. 气压 / 8. 紫外线指数（从主页指标卡片进入）
// -----------------------------------------------------------------------------

class _HumidityView extends StatelessWidget {
  const _HumidityView({super.key, required this.data, required this.settings, required this.day, required this.dayIndex});
  final WeatherData data;
  final AppSettings settings;
  final DailyPoint day;
  final int dayIndex;

  @override
  Widget build(BuildContext context) {
    final cur = data.current;
    final hours = _hoursOf(data, day);
    final humVals = hours.where((h) => h.humidity != null).map((h) => h.humidity!).toList();
    final dewVals = hours
        .where((h) => h.dewPoint != null || dewPointApprox(h.temp, h.humidity) != null)
        .map((h) => h.dewPoint ?? dewPointApprox(h.temp, h.humidity)!)
        .toList();
    final rawHum = dayIndex == 0
        ? cur.humidity
        : (day.humidityAvg ?? (humVals.isNotEmpty ? _avgOf(humVals) : cur.humidity));
    final hum = rawHum.clamp(0, 100).toDouble();
    final dewC = dayIndex == 0
        ? (cur.dewPoint ?? dewPointApprox(cur.temp, cur.humidity))
        : (day.dewPointAvg ?? (dewVals.isNotEmpty ? _avgOf(dewVals) : null));
    final tempForDay = dayIndex == 0 ? cur.temp : (hours.isNotEmpty ? (hours.first.temp ?? cur.temp) : cur.temp);

    return ListView(
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 140),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Stack(
            children: [
              Container(
                height: 200,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF1E2833), Color(0xFF273249), Color(0xFF3A3C66)],
                  ),
                ),
              ),
              Positioned(
                right: -30,
                bottom: -60,
                child: Container(
                  width: 220,
                  height: 220,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(colors: [_kCyan.withValues(alpha: 0.25), Colors.transparent]),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.water_drop_outlined, size: 22, color: _kText),
                        SizedBox(width: 8),
                        Text('相对湿度', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: _kText)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: hum),
                      duration: const Duration(milliseconds: 850),
                      curve: Curves.easeOutCubic,
                      builder: (context, v, _) => Text(
                        '${v.round()}%',
                        style: const TextStyle(fontSize: 72, fontWeight: FontWeight.w300, color: Colors.white, height: 1.0),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      hum < 30
                          ? '空气干燥，记得多补充水分'
                          : (hum > 75 ? '空气潮湿，体感可能较闷' : '湿度适中，体感较舒适'),
                      style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500, color: Color(0xFFD3E4EF)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _MetricStat(
                label: '露点',
                value: dewC == null ? '—' : Fmt.temp(dewC, settings.tempUnit),
                caption: '空气中水汽凝结的温度',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MetricStat(
                label: dayIndex == 0 ? '当前气温' : '当日气温',
                value: Fmt.temp(tempForDay, settings.tempUnit),
                caption: dayIndex == 0 ? '体感 ${Fmt.temp(cur.apparentTemp, settings.tempUnit)}' : '取当日首个小时气温',
              ),
            ),
          ],
        ),
        const _SectionHeading('逐小时湿度'),
        if (humVals.isEmpty)
          const _UnavailableHint(text: '无可用的小时湿度数据。')
        else
          Container(
            padding: const EdgeInsets.fromLTRB(10, 14, 10, 8),
            decoration: BoxDecoration(color: _kCard, borderRadius: BorderRadius.circular(24)),
            child: _MiniLineChart(
              values: humVals,
              labels: hours.where((h) => h.humidity != null).map((h) => _clockText(h.time)).toList(),
              color: const Color(0xFF8B82E0),
            ),
          ),
        if (dewVals.isNotEmpty) ...[
          const _SectionHeading('逐小时露点'),
          Container(
            padding: const EdgeInsets.fromLTRB(10, 14, 10, 8),
            decoration: BoxDecoration(color: _kCard, borderRadius: BorderRadius.circular(24)),
            child: _MiniLineChart(
              values: dewVals.map((v) => Fmt.convertTemp(v, settings.tempUnit)).toList(),
              labels: hours
                  .where((h) => h.dewPoint != null || dewPointApprox(h.temp, h.humidity) != null)
                  .map((h) => _clockText(h.time))
                  .toList(),
              color: const Color(0xFF6FBFD8),
            ),
          ),
        ],
        const _SectionHeading('关于相对湿度'),
        const _InfoCard(text: '相对湿度表示空气中实际水汽含量与同温度下饱和水汽含量之比，以百分比表示。相对湿度越低，汗液蒸发越快；湿度过高时，人体散热会变慢，体感会更闷热。\n\n室内比较舒适的相对湿度通常在 40% – 60% 之间。'),
        const _SectionHeading('关于露点'),
        _InfoCard(text: '露点是指在空气中水汽含量不变、气压一定的条件下，降温使水汽达到饱和时的温度。露点越接近气温，空气越潮湿；露点明显低于气温时，空气较干燥。露点低于 10°C 时通常感觉干爽，高于 20°C 时体感偏闷。'),
      ],
    );
  }
}

class _PressureView extends StatelessWidget {
  const _PressureView({super.key, required this.data, required this.settings, required this.day, required this.dayIndex});
  final WeatherData data;
  final AppSettings settings;
  final DailyPoint day;
  final int dayIndex;

  @override
  Widget build(BuildContext context) {
    final hours = _hoursOf(data, day);
    final pHours = hours.where((h) => h.pressure != null).toList();
    final hourVals = pHours.map((h) => h.pressure!).toList();
    final double? p = (dayIndex == 0 ? data.current.pressure : null) ??
        day.pressureAvg ??
        (hourVals.isNotEmpty ? _avgOf(hourVals) : null);
    if (p == null) {
      return _NoDataList(
        title: '气压',
        message: dayIndex == 0 ? '当前没有可用的气压数据。' : '所选日期没有可用的气压数据。中国天气源只提供当前实况气压，不提供逐日气压预报。',
      );
    }
    final converted = Fmt.pressure(p, settings.pressureUnit).split(' ');
    final frac = ((p - 950) / 100).clamp(0.0, 1.0);
    final vals = hourVals.map((v) => Fmt.convertPressure(v, settings.pressureUnit)).toList();

    return ListView(
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 140),
      children: [
        Container(
          padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
          decoration: BoxDecoration(color: _kCard, borderRadius: BorderRadius.circular(28)),
          child: Column(
            children: [
              SizedBox(
                width: 214,
                height: 214,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: frac),
                  duration: const Duration(milliseconds: 950),
                  curve: Curves.easeOutCubic,
                  builder: (context, t, _) {
                    return CustomPaint(
                      painter: _GaugeArcPainter(progress: t, color: const Color(0xFF4D9BA8)),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.speed_rounded, size: 20, color: _kSub),
                                SizedBox(width: 5),
                                Text('气压', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: _kText)),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              converted.first,
                              style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w800, color: _kText, height: 1.02),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              converted.length > 1 ? converted.sublist(1).join(' ') : Fmt.pressureUnitLabel(settings.pressureUnit),
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: _kText),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              Text(
                p >= 1013 ? '高于标准大气压（1013.25 hPa）' : '低于标准大气压（1013.25 hPa）',
                style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500, color: _kSub),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (vals.isNotEmpty) ...[
          const _SectionHeading('逐小时气压'),
          Container(
            padding: const EdgeInsets.fromLTRB(10, 14, 10, 8),
            decoration: BoxDecoration(color: _kCard, borderRadius: BorderRadius.circular(24)),
            child: _MiniLineChart(
              values: vals,
              labels: pHours.map((h) => _clockText(h.time)).toList(),
              color: const Color(0xFF4D9BA8),
            ),
          ),
        ],
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _MetricStat(
                label: '参考气压',
                value: '1013 hPa',
                caption: '标准大气压',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MetricStat(
                label: '海拔估算',
                value: '${((1 - math.pow(p / 1013.25, 0.190284)) * 44330).round()} m',
                caption: '按国际气压高度公式',
              ),
            ),
          ],
        ),
        const _SectionHeading('关于气压'),
        const _InfoCard(text: '气压是指单位面积上承受的大气柱重量，常用百帕（hPa）表示。标准大气压约为 1013.25 hPa（海平面）。\n\n气压随海拔升高而降低，也受天气系统影响：高气压通常对应晴朗稳定的天气，低气压则常伴随云雨和大风。气压在短时间内快速下降，往往预示天气将转坏。'),
      ],
    );
  }
}

class _UvView extends StatelessWidget {
  const _UvView({super.key, required this.data, required this.day, required this.dayIndex});
  final WeatherData data;
  final DailyPoint day;
  final int dayIndex;

  static const _levels = [
    ('低', '0 – 2', 0xFF43D67B, '无需特别防护，可正常进行户外活动。'),
    ('中等', '3 – 5', 0xFFF2D21B, '外出时建议佩戴太阳镜并使用防晒霜。'),
    ('高', '6 – 7', 0xFFF2A31B, '中午前后应减少户外暴晒，做好防晒措施。'),
    ('很高', '8 – 10', 0xFFEF5B38, '尽量避免在上午 10 点至下午 4 点之间外出。'),
    ('极高', '11+', 0xFFB52BC4, '务必避免长时间户外活动，做好全面防护。'),
  ];

  @override
  Widget build(BuildContext context) {
    final hasCurrent = dayIndex == 0 && data.current.uvIndex != null;
    final double? uv = hasCurrent ? data.current.uvIndex : day.uvMax;
    if (uv == null) {
      return _NoDataList(
        title: '紫外线指数',
        message: dayIndex == 0 ? '当前没有可用的紫外线指数数据。' : '所选日期没有可用的紫外线数据。中国天气源只提供当前实况紫外线指数，不提供逐日预报。',
      );
    }
    final lvl = WeatherUtils.uvLevel(uv);
    final idx = uv < 3 ? 0 : (uv < 6 ? 1 : (uv < 8 ? 2 : (uv < 11 ? 3 : 4)));
    final hours = _hoursOf(data, day);
    final uvVals = hours.where((h) => h.uvIndex != null).map((h) => h.uvIndex!).toList();

    return ListView(
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 140),
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
          decoration: BoxDecoration(color: _kCard, borderRadius: BorderRadius.circular(28)),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.wb_sunny_outlined, size: 21, color: _kText),
                  const SizedBox(width: 7),
                  Text(hasCurrent ? '当前紫外线指数' : '当日紫外线最高', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: _kText)),
                ],
              ),
              const SizedBox(height: 10),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: uv),
                duration: const Duration(milliseconds: 850),
                curve: Curves.easeOutCubic,
                builder: (context, v, _) => Text(
                  v.toStringAsFixed(uv < 10 && uv % 1 != 0 ? 1 : 0),
                  style: const TextStyle(fontSize: 78, fontWeight: FontWeight.w800, color: _kText, height: 1.0),
                ),
              ),
              const SizedBox(height: 4),
              Text(lvl.$1, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Color(lvl.$2))),
              const SizedBox(height: 8),
              Text(
                _levels[idx].$4,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14.5, height: 1.5, color: _kSub, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 14),
              CustomPaint(
                size: const Size(double.infinity, 22),
                painter: _UvScaleDotsPainter(active: idx),
              ),
            ],
          ),
        ),
        if (hasCurrent && day.uvMax != null) ...[
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _MetricStat(label: '今日最高', value: day.uvMax!.toStringAsFixed(1), caption: WeatherUtils.uvLevel(day.uvMax!).$1)),
              const SizedBox(width: 12),
              Expanded(child: _MetricStat(label: '当前', value: uv.toStringAsFixed(1), caption: '紫外线指数 UVI')),
            ],
          ),
        ],
        const SizedBox(height: 14),
        if (uvVals.isEmpty)
          const _UnavailableHint(text: '无可用的小时紫外线数据。')
        else
          Container(
            padding: const EdgeInsets.fromLTRB(10, 14, 10, 8),
            decoration: BoxDecoration(color: _kCard, borderRadius: BorderRadius.circular(24)),
            child: _MiniLineChart(
              values: uvVals,
              labels: hours.where((h) => h.uvIndex != null).map((h) => _clockText(h.time)).toList(),
              color: const Color(0xFFF2A31B),
            ),
          ),
        const _SectionHeading('紫外线指数等级'),
        Container(
          decoration: BoxDecoration(color: _kCard, borderRadius: BorderRadius.circular(24)),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            children: [
              for (var i = 0; i < _levels.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 280),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
                  decoration: BoxDecoration(
                    color: i == idx ? Color(_levels[i].$3).withValues(alpha: 0.12) : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 13,
                        height: 13,
                        decoration: BoxDecoration(color: Color(_levels[i].$3), shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _levels[i].$1,
                          style: TextStyle(fontSize: 15.5, fontWeight: i == idx ? FontWeight.w800 : FontWeight.w600, color: _kText),
                        ),
                      ),
                      Text(_levels[i].$2, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: _kText)),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const _SectionHeading('关于紫外线指数'),
        const _InfoCard(text: '紫外线指数（UVI）是衡量太阳紫外线辐射强度的国际标准指标，数值越大表示对皮肤的潜在伤害越强。紫外线强度受太阳高度角、海拔、云量和臭氧层厚度等因素影响，通常在上午 10 点到下午 4 点之间最强。\n\n外出时可通过遮阳帽、太阳镜、防晒衣和防晒霜减少紫外线暴露；即使是多云天气，紫外线仍可能较强。'),
      ],
    );
  }
}

class _UvScaleDotsPainter extends CustomPainter {
  _UvScaleDotsPainter({required this.active});
  final int active;
  static const _colors = [
    Color(0xFF43D67B),
    Color(0xFFF2D21B),
    Color(0xFFF2A31B),
    Color(0xFFEF5B38),
    Color(0xFFB52BC4),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final n = _colors.length;
    final step = size.width / (n + 1);
    for (var i = 0; i < n; i++) {
      final c = Offset(step * (i + 1), size.height / 2);
      final isActive = i == active;
      if (isActive) canvas.drawCircle(c, 10, Paint()..color = _colors[i].withValues(alpha: 0.28));
      canvas.drawCircle(c, isActive ? 7 : 5.5, Paint()..color = _colors[i].withValues(alpha: isActive ? 1 : 0.55));
    }
    // 连接线
    canvas.drawLine(
      Offset(step, size.height / 2),
      Offset(step * n, size.height / 2),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.12)
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant _UvScaleDotsPainter oldDelegate) => oldDelegate.active != active;
}
