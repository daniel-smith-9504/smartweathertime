import 'dart:async';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../widgets/common.dart';

/// 秒表：开始 / 暂停、计次（单圈与总计）、重置，自动标记最快与最慢圈。
class StopwatchView extends StatefulWidget {
  const StopwatchView({super.key});

  @override
  State<StopwatchView> createState() => _StopwatchViewState();
}

class _StopwatchViewState extends State<StopwatchView> {
  final Stopwatch _sw = Stopwatch();
  Timer? _timer;

  /// 每次计次时的累计用时（第 1 圈在最前）。
  final List<Duration> _laps = [];

  bool get _running => _sw.isRunning;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _toggle() {
    if (_running) {
      _sw.stop();
      _timer?.cancel();
      _timer = null;
      setState(() {});
    } else {
      _sw.start();
      _timer = Timer.periodic(const Duration(milliseconds: 33), (_) {
        if (mounted) setState(() {});
      });
      setState(() {});
    }
  }

  void _lap() {
    if (!_running) return;
    setState(() => _laps.add(_sw.elapsed));
  }

  void _reset() {
    _timer?.cancel();
    _timer = null;
    setState(() {
      _sw.stop();
      _sw.reset();
      _laps.clear();
    });
  }

  static String _two(int v) => v.toString().padLeft(2, '0');

  static String formatTime(Duration d) {
    final cs = (d.inMilliseconds % 1000) ~/ 10;
    final s = d.inSeconds % 60;
    final m = d.inMinutes % 60;
    final h = d.inHours;
    if (h > 0) return '$h:${_two(m)}:${_two(s)}.${_two(cs)}';
    return '${_two(d.inMinutes)}:${_two(s)}.${_two(cs)}';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final elapsed = _sw.elapsed;
    final hasElapsed = elapsed > Duration.zero;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      children: [
        const SizedBox(height: 18),
        // 大号数字
        Center(
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _running ? const Color(0xFF22A06B) : scheme.outlineVariant,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Text(
                    _running ? '计时中' : (hasElapsed ? '已暂停' : '准备开始'),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: _running ? const Color(0xFF22A06B) : scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  formatTime(elapsed),
                  style: TextStyle(
                    fontSize: 68,
                    fontWeight: FontWeight.w300,
                    height: 1.05,
                    letterSpacing: 1,
                    color: scheme.onSurface,
                    fontFeatures: const [ui.FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                hasElapsed ? '已用时（分:秒.百分秒）' : '点击下方按钮开始计时',
                style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        // 操作按钮（窄屏自动收紧间距与主按钮宽度）
        LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 320;
            final gap = compact ? 12.0 : 26.0;
            final mainWidth = compact ? 128.0 : 148.0;
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _CircleAction(
                  label: '计次',
                  icon: Icons.flag_outlined,
                  onTap: _running ? _lap : null,
                ),
                SizedBox(width: gap),
                SizedBox(
                  width: mainWidth,
                  height: 56,
                  child: FilledButton.icon(
                onPressed: _toggle,
                icon: Icon(_running ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 24),
                label: Text(_running ? '暂停' : (hasElapsed ? '继续' : '开始'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                style: FilledButton.styleFrom(
                  backgroundColor: _running ? const Color(0xFFE58A2B) : scheme.primary,
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(),
                ),
              ),
                ),
                SizedBox(width: gap),
                _CircleAction(
                  label: '重置',
                  icon: Icons.restart_alt_rounded,
                  onTap: hasElapsed || _running ? _reset : null,
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 28),
        // 计次列表
        BreezyCard(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.flag_rounded, size: 17, color: scheme.primary),
                  const SizedBox(width: 6),
                  Text('计次记录', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: scheme.onSurface)),
                  const Spacer(),
                  Text('单圈', style: TextStyle(fontSize: 11.5, color: scheme.onSurfaceVariant, fontWeight: FontWeight.w600)),
                  SizedBox(width: 92, child: Text('总计', textAlign: TextAlign.right, style: TextStyle(fontSize: 11.5, color: scheme.onSurfaceVariant, fontWeight: FontWeight.w600))),
                ],
              ),
              const SizedBox(height: 6),
              if (_laps.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: Text(
                      _running ? '计时过程中点击「计次」记录单圈用时' : '暂无计次，开始计时后点击「计次」',
                      style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
                    ),
                  ),
                )
              else
                _buildLapList(scheme),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLapList(ColorScheme scheme) {
    // 计算各圈单圈用时，找出最快 / 最慢。
    final splits = <Duration>[];
    for (var i = 0; i < _laps.length; i++) {
      splits.add(i == 0 ? _laps[0] : _laps[i] - _laps[i - 1]);
    }
    int? bestIdx;
    int? worstIdx;
    if (splits.length >= 2) {
      var best = splits.first;
      var worst = splits.first;
      for (var i = 0; i < splits.length; i++) {
        if (splits[i] < best) {
          best = splits[i];
          bestIdx = i;
        }
        if (splits[i] > worst) {
          worst = splits[i];
          worstIdx = i;
        }
      }
    }

    final rows = <Widget>[];
    for (var i = _laps.length - 1; i >= 0; i--) {
      final lapNo = i + 1;
      final isBest = bestIdx == i;
      final isWorst = worstIdx == i;
      final color = isBest
          ? const Color(0xFF22A06B)
          : isWorst
              ? const Color(0xFFE5484D)
              : scheme.onSurface;
      rows.add(Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            SizedBox(
              width: 48,
              child: Text(
                '第 $lapNo 圈',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: scheme.onSurfaceVariant),
              ),
            ),
            Expanded(
              child: Row(
                children: [
                  Text(
                    formatTime(splits[i]),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: color,
                      fontFeatures: const [ui.FontFeature.tabularFigures()],
                    ),
                  ),
                  if (isBest) ...[
                    const SizedBox(width: 6),
                    _tag('最快', const Color(0xFF22A06B)),
                  ] else if (isWorst) ...[
                    const SizedBox(width: 6),
                    _tag('最慢', const Color(0xFFE5484D)),
                  ],
                ],
              ),
            ),
            SizedBox(
              width: 96,
              child: Text(
                formatTime(_laps[i]),
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                  fontFeatures: const [ui.FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ));
      if (i > 0) rows.add(Divider(height: 1, color: scheme.outlineVariant.withValues(alpha: 0.4)));
    }
    return Column(children: rows);
  }

  Widget _tag(String text, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(7)),
        child: Text(text, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: color)),
      );
}

class _CircleAction extends StatelessWidget {
  const _CircleAction({required this.label, required this.icon, this.onTap});

  final String label;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onTap != null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: enabled ? scheme.surfaceContainerLow : scheme.surfaceContainerLow.withValues(alpha: 0.5),
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              width: 56,
              height: 56,
              child: Icon(
                icon,
                size: 24,
                color: enabled ? scheme.onSurface : scheme.onSurface.withValues(alpha: 0.3),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: enabled ? scheme.onSurfaceVariant : scheme.onSurfaceVariant.withValues(alpha: 0.45),
          ),
        ),
      ],
    );
  }
}