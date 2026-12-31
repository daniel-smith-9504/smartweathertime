import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/native_bridge.dart';
import '../../widgets/common.dart';

enum _TimerPhase { idle, running, paused, finished }

/// 倒计时器：预设时长 / 自定义分秒、圆环进度、暂停继续、+1 分钟、结束提醒。
class TimerView extends StatefulWidget {
  const TimerView({super.key});

  @override
  State<TimerView> createState() => _TimerViewState();
}

class _TimerViewState extends State<TimerView> {
  static const List<Duration> _presets = [
    Duration(seconds: 30),
    Duration(minutes: 1),
    Duration(minutes: 3),
    Duration(minutes: 5),
    Duration(minutes: 10),
    Duration(minutes: 15),
    Duration(minutes: 25),
    Duration(minutes: 45),
    Duration(hours: 1),
  ];

  /// 原生侧计时器快照使用的固定 id。
  static const String _nativeTimerId = 'smartweathertime-timer';

  static const Duration _minDuration = Duration(seconds: 1);
  static const Duration _maxDuration = Duration(hours: 3);

  Duration _duration = const Duration(minutes: 5);
  Duration _remaining = const Duration(minutes: 5);
  DateTime? _endAt;
  Timer? _ticker;
  _TimerPhase _phase = _TimerPhase.idle;

  @override
  void initState() {
    super.initState();
    _restoreNativeTimer();
  }

  @override
  void dispose() {
    // 只停止界面刷新，不取消原生提醒：退出应用 / 划掉界面后计时器仍会到点弹出全屏提醒。
    _ticker?.cancel();
    super.dispose();
  }

  /// 应用被系统回收后重新打开时，从原生快照恢复仍在运行的计时器。
  Future<void> _restoreNativeTimer() async {
    if (!NativeBridge.supported) return;
    final raw = await NativeBridge.getTimer();
    if (raw == null || raw.isEmpty || !mounted) return;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      final endAtMs = (m['endAt'] as num?)?.toInt();
      if (endAtMs == null) return;
      final endAt = DateTime.fromMillisecondsSinceEpoch(endAtMs);
      final left = endAt.difference(DateTime.now());
      if (left <= Duration.zero) return;
      final totalSeconds = (m['totalSeconds'] as num?)?.toInt() ?? 0;
      setState(() {
        _phase = _TimerPhase.running;
        _endAt = endAt;
        _remaining = left;
        _duration = totalSeconds > 0 ? Duration(seconds: totalSeconds) : left;
      });
      _runTicker();
    } catch (_) {
      // 快照损坏时忽略，保持待机界面。
    }
  }

  /// 把当前计时器结束时刻登记到 Android 原生调度（到点直接弹出全屏「计时结束」并响铃）。
  void _syncNative() {
    final end = _endAt;
    if (end == null) return;
    unawaited(NativeBridge.scheduleTimer(
      id: _nativeTimerId,
      endAtMs: end.millisecondsSinceEpoch,
      totalSeconds: _duration.inSeconds,
      label: formatPreset(_duration),
    ));
  }

  void _cancelNative() {
    unawaited(NativeBridge.cancelTimer());
  }

  void _setPreset(Duration d) {
    setState(() {
      _duration = d;
      _remaining = d;
    });
  }

  void _adjustDuration(Duration delta) {
    var next = _duration + delta;
    if (next < _minDuration) next = _minDuration;
    if (next > _maxDuration) next = _maxDuration;
    if (next != _duration) _setPreset(next);
  }

  void _start() {
    _ticker?.cancel();
    setState(() {
      _remaining = _duration;
      _endAt = DateTime.now().add(_duration);
      _phase = _TimerPhase.running;
    });
    _syncNative();
    _runTicker();
  }

  void _runTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 100), (_) {
      final end = _endAt;
      if (end == null) return;
      final left = end.difference(DateTime.now());
      if (left <= Duration.zero) {
        _finish();
      } else if (mounted) {
        setState(() => _remaining = left);
      }
    });
  }

  void _pause() {
    _ticker?.cancel();
    _ticker = null;
    _cancelNative();
    final end = _endAt;
    setState(() {
      var left = end == null ? _remaining : end.difference(DateTime.now());
      if (left.isNegative) left = Duration.zero;
      _remaining = left;
      _phase = _TimerPhase.paused;
    });
  }

  void _resume() {
    setState(() {
      _endAt = DateTime.now().add(_remaining);
      _phase = _TimerPhase.running;
    });
    _syncNative();
    _runTicker();
  }

  void _reset() {
    _ticker?.cancel();
    _ticker = null;
    _cancelNative();
    setState(() {
      _phase = _TimerPhase.idle;
      _remaining = _duration;
      _endAt = null;
    });
  }

  void _addMinute() {
    // 最长 3 小时：已经到上限时不再继续加时，保证与自定义时长的上限一致。
    if (_duration >= _maxDuration) return;
    var add = const Duration(minutes: 1);
    if (_duration + add > _maxDuration) add = _maxDuration - _duration;
    setState(() {
      _duration = _duration + add;
      _remaining = _remaining + add;
      if (_endAt != null) _endAt = _endAt!.add(add);
    });
    if (_phase == _TimerPhase.running) _syncNative();
  }

  void _finish() {
    _ticker?.cancel();
    _ticker = null;
    setState(() {
      _phase = _TimerPhase.finished;
      _remaining = Duration.zero;
      _endAt = null;
    });
    if (NativeBridge.supported) {
      // Android：到点由原生 ReminderReceiver 直接拉起全屏「计时结束」界面并循环响铃（前台、后台一致），
      // 这里只更新界面状态，不再重复播放提示音或弹底部提示条。
      return;
    }
    SystemSound.play(SystemSoundType.alert);
    HapticFeedback.heavyImpact();
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            content: Text('⏰ 计时结束！'),
            duration: Duration(seconds: 4),
          ),
        );
    }
  }

  static String _two(int v) => v.toString().padLeft(2, '0');

  static String formatRemaining(Duration d) {
    final total = ((d.inMilliseconds + 999) ~/ 1000).clamp(0, 359999);
    final h = total ~/ 3600;
    final m = (total % 3600) ~/ 60;
    final s = total % 60;
    if (h > 0) return '$h:${_two(m)}:${_two(s)}';
    return '${_two(m)}:${_two(s)}';
  }

  static String formatPreset(Duration d) {
    final total = d.inSeconds;
    if (total <= 0) return '0 秒';
    final h = total ~/ 3600;
    final m = (total % 3600) ~/ 60;
    final s = total % 60;
    final parts = <String>[];
    if (h > 0) parts.add('$h 小时');
    if (m > 0) parts.add('$m 分钟');
    if (s > 0) parts.add('$s 秒');
    return parts.join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final active = _phase == _TimerPhase.running || _phase == _TimerPhase.paused;

    double progress;
    Color ringColor;
    switch (_phase) {
      case _TimerPhase.idle:
        progress = 0;
        ringColor = scheme.primary;
      case _TimerPhase.running:
      case _TimerPhase.paused:
        progress = _duration.inMilliseconds == 0 ? 0 : 1 - (_remaining.inMilliseconds / _duration.inMilliseconds).clamp(0.0, 1.0);
        ringColor = scheme.primary;
      case _TimerPhase.finished:
        progress = 1;
        ringColor = const Color(0xFF22A06B);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      children: [
        const SizedBox(height: 8),
        Center(
          child: _TimerRing(
            progress: progress,
            color: ringColor,
            trackColor: scheme.surfaceContainerHigh,
            size: 246,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _phase == _TimerPhase.finished ? '00:00' : formatRemaining(active ? _remaining : _duration),
                  style: TextStyle(
                    fontSize: 58,
                    fontWeight: FontWeight.w300,
                    height: 1.05,
                    letterSpacing: 0.5,
                    color: _phase == _TimerPhase.running ? scheme.onSurface : scheme.onSurface.withValues(alpha: 0.9),
                    fontFeatures: const [ui.FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  switch (_phase) {
                    _TimerPhase.idle => '选择时长后开始计时',
                    _TimerPhase.running => '倒计时中…',
                    _TimerPhase.paused => '已暂停',
                    _TimerPhase.finished => '时间到！',
                  },
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: _phase == _TimerPhase.finished ? const Color(0xFF22A06B) : scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 26),
        if (_phase == _TimerPhase.idle) ..._buildIdleControls(scheme),
        if (active) ..._buildActiveControls(scheme),
        if (_phase == _TimerPhase.finished) ..._buildFinishedControls(),
      ],
    );
  }

  List<Widget> _buildIdleControls(ColorScheme scheme) {
    return [
      Center(
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final p in _presets)
              _PresetPill(
                label: formatPreset(p),
                selected: p == _duration,
                onTap: () => _setPreset(p),
              ),
          ],
        ),
      ),
      const SizedBox(height: 20),
      BreezyCard(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
        child: Column(
          children: [
            Row(
              children: [
                SoftIcon(icon: Icons.tune_rounded, size: 36, color: scheme.primary),
                const SizedBox(width: 12),
                Text('自定义时长', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: scheme.onSurface)),
                const Spacer(),
                Text(
                  formatPreset(_duration),
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: scheme.primary),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _DurationStepper(
                    unit: '分',
                    value: '${_duration.inMinutes}',
                    minusTooltip: '减少 1 分钟',
                    plusTooltip: '增加 1 分钟',
                    onMinus: _duration > const Duration(minutes: 1)
                        ? () => _adjustDuration(const Duration(minutes: -1))
                        : null,
                    onPlus: _duration < _maxDuration
                        ? () => _adjustDuration(const Duration(minutes: 1))
                        : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _DurationStepper(
                    unit: '秒',
                    value: _two(_duration.inSeconds % 60),
                    minusTooltip: '减少 1 秒',
                    plusTooltip: '增加 1 秒',
                    onMinus: _duration.inSeconds % 60 > 0
                        ? () => _adjustDuration(const Duration(seconds: -1))
                        : null,
                    onPlus: _duration < _maxDuration
                        ? () => _adjustDuration(const Duration(seconds: 1))
                        : null,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 22),
      SizedBox(
        height: 54,
        child: FilledButton.icon(
          onPressed: _start,
          icon: const Icon(Icons.play_arrow_rounded, size: 24),
          label: const Text('开始计时', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ),
      ),
    ];
  }

  List<Widget> _buildActiveControls(ColorScheme scheme) {
    final running = _phase == _TimerPhase.running;
    return [
      Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 52,
              child: OutlinedButton.icon(
                onPressed: _reset,
                icon: const Icon(Icons.close_rounded, size: 20),
                label: const Text('取消'),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: running ? _pause : _resume,
                icon: Icon(running ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 23),
                label: Text(running ? '暂停' : '继续', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                style: FilledButton.styleFrom(
                  backgroundColor: running ? const Color(0xFFE58A2B) : scheme.primary,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      Center(
        child: TextButton.icon(
          onPressed: _addMinute,
          icon: const Icon(Icons.add_rounded, size: 18),
          label: const Text('加 1 分钟'),
        ),
      ),
    ];
  }

  List<Widget> _buildFinishedControls() {
    return [
      Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 52,
              child: OutlinedButton.icon(
                onPressed: _reset,
                icon: const Icon(Icons.restart_alt_rounded, size: 20),
                label: const Text('返回设置'),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: _start,
                icon: const Icon(Icons.replay_rounded, size: 20),
                label: const Text('再来一次'),
              ),
            ),
          ),
        ],
      ),
    ];
  }
}

class _DurationStepper extends StatelessWidget {
  const _DurationStepper({
    required this.unit,
    required this.value,
    required this.onMinus,
    required this.onPlus,
    required this.minusTooltip,
    required this.plusTooltip,
  });

  final String unit;
  final String value;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;
  final String minusTooltip;
  final String plusTooltip;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: Row(
        children: [
          IconButton.filledTonal(
            tooltip: minusTooltip,
            onPressed: onMinus,
            icon: const Icon(Icons.remove_rounded, size: 18),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 32, height: 32),
            visualDensity: VisualDensity.compact,
          ),
          Expanded(
            child: Text(
              '$value $unit',
              textAlign: TextAlign.center,
              maxLines: 1,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
                fontFeatures: const [ui.FontFeature.tabularFigures()],
              ),
            ),
          ),
          IconButton.filledTonal(
            tooltip: plusTooltip,
            onPressed: onPlus,
            icon: const Icon(Icons.add_rounded, size: 18),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 32, height: 32),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

class _PresetPill extends StatelessWidget {
  const _PresetPill({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: selected ? scheme.primary : scheme.surfaceContainerLow,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class _TimerRing extends StatelessWidget {
  const _TimerRing({
    required this.progress,
    required this.color,
    required this.trackColor,
    required this.size,
    required this.child,
  });

  final double progress;
  final Color color;
  final Color trackColor;
  final double size;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RingPainter(progress: progress, color: color, trackColor: trackColor),
        child: Center(child: child),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.progress, required this.color, required this.trackColor});

  final double progress;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide / 2 - 9;
    final rect = Rect.fromCircle(center: c, radius: r);
    const stroke = 11.0;

    // 外圈分钟刻度（60 格）
    for (var i = 0; i < 60; i++) {
      final a = i * math.pi / 30 - math.pi / 2;
      final major = i % 5 == 0;
      canvas.drawLine(
        c + Offset(math.cos(a), math.sin(a)) * (r + 14),
        c + Offset(math.cos(a), math.sin(a)) * (r + (major ? 21 : 17)),
        Paint()
          ..color = trackColor
          ..strokeWidth = major ? 2.2 : 1.2
          ..strokeCap = StrokeCap.round,
      );
    }

    // 轨道
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );

    final p = progress.clamp(0.0, 1.0);
    if (p > 0.001) {
      // 进度弧
      canvas.drawArc(
        rect,
        -math.pi / 2,
        2 * math.pi * p,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round,
      );
      // 进度端点的小圆点
      final angle = -math.pi / 2 + 2 * math.pi * p;
      final tip = c + Offset(math.cos(angle), math.sin(angle)) * r;
      canvas.drawCircle(
        tip,
        8,
        Paint()
          ..color = color.withValues(alpha: 0.25)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.drawCircle(tip, 4.2, Paint()..color = Colors.white);
      canvas.drawCircle(
        tip,
        4.2,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4,
      );
    } else {
      // 起点标记
      final start = c + const Offset(0, -1) * r;
      canvas.drawCircle(start, 4.2, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.progress != progress || old.color != color || old.trackColor != trackColor;
}