import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../models/alarm.dart';
import '../../services/native_bridge.dart';
import '../../state/app_scope.dart';
import '../../widgets/clock_ticker.dart';
import 'alarm_view.dart';
import 'stopwatch_view.dart';
import 'timer_view.dart';
import 'world_clock_view.dart';

/// 时钟页：世界时钟 / 秒表 / 计时器 / 闹钟，四个子模块用胶囊标签切换。
class ClockPage extends StatefulWidget {
  const ClockPage({super.key});

  @override
  State<ClockPage> createState() => _ClockPageState();
}

class _ClockPageState extends State<ClockPage> {
  static const List<String> _tabs = ['世界时钟', '秒表', '计时器', '闹钟'];
  static const List<IconData> _tabIcons = [
    Icons.public_rounded,
    Icons.timer_outlined,
    Icons.hourglass_bottom_rounded,
    Icons.alarm_rounded,
  ];

  int _tab = 0;

  /// 每个闹钟最近一次响铃的分钟（避免同一分钟重复触发）。
  final Map<String, DateTime> _lastRung = {};

  Timer? _alarmTimer;
  bool _ringing = false;

  @override
  void initState() {
    super.initState();
    // Android 上闹钟由原生系统闹钟（AlarmManager）调度并由原生响铃界面提示，退到后台也能准时响；
    // 其他平台保留应用内每秒检查的兜底逻辑。
    if (!NativeBridge.supported) {
      _alarmTimer = Timer.periodic(const Duration(seconds: 1), (_) => _checkAlarms());
    }
  }

  @override
  void dispose() {
    _alarmTimer?.cancel();
    super.dispose();
  }

  void _checkAlarms() {
    if (_ringing || !mounted) return;
    final app = AppScope.read(context);
    if (app.alarms.isEmpty) return;
    final now = DateTime.now();
    final minute = DateTime(now.year, now.month, now.day, now.hour, now.minute);
    for (final alarm in app.alarms) {
      if (alarm.shouldRing(now, lastRung: _lastRung[alarm.id])) {
        _lastRung[alarm.id] = minute;
        _ringing = true;
        _showRingDialog(alarm);
        break;
      }
    }
  }

  Future<void> _showRingDialog(Alarm alarm) async {
    final app = AppScope.read(context);
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      useRootNavigator: true,
      builder: (dialogContext) => _AlarmRingDialog(
        alarm: alarm,
        onStop: () async {
          await app.saveAlarm(alarm.copyWith(
            enabled: alarm.isOnce ? false : alarm.enabled,
            clearSnooze: true,
          ));
          if (dialogContext.mounted) Navigator.of(dialogContext).pop();
        },
        onSnooze: () async {
          await app.saveAlarm(alarm.copyWith(
            // 仅一次的闹钟稍后提醒时不恢复主开关，避免次日同一时间再次响铃。
            enabled: alarm.isOnce ? false : alarm.enabled,
            snoozeUntil: DateTime.now().add(const Duration(minutes: 5)),
          ));
          if (dialogContext.mounted) Navigator.of(dialogContext).pop();
        },
      ),
    );
    _ringing = false;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surface,
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '时钟',
                        style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: scheme.onSurface),
                      ),
                      const Spacer(),
                      ClockBuilder(
                        builder: (context, now) => Text(
                          '${Fmt.monthDayWeek(now)} · ${Fmt.dayPart(now)}',
                          style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant, fontWeight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _ClockTabBar(
                    labels: _tabs,
                    icons: _tabIcons,
                    selected: _tab,
                    onChanged: (i) => setState(() => _tab = i),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: IndexedStack(
              index: _tab,
              children: const [
                WorldClockView(),
                StopwatchView(),
                TimerView(),
                AlarmView(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ClockTabBar extends StatelessWidget {
  const _ClockTabBar({required this.labels, required this.icons, required this.selected, required this.onChanged});

  final List<String> labels;
  final List<IconData> icons;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Material(
                  color: selected == i ? scheme.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => onChanged(i),
                    child: SizedBox(
                      height: 40,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            icons[i],
                            size: 15,
                            color: selected == i ? scheme.onPrimary : scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              labels[i],
                              maxLines: 1,
                              overflow: TextOverflow.clip,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: selected == i ? FontWeight.w800 : FontWeight.w600,
                                color: selected == i ? scheme.onPrimary : scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 闹钟响铃弹窗：停止 / 5 分钟后提醒，期间循环播放提示音并震动。
class _AlarmRingDialog extends StatefulWidget {
  const _AlarmRingDialog({required this.alarm, required this.onStop, required this.onSnooze});

  final Alarm alarm;
  final Future<void> Function() onStop;
  final Future<void> Function() onSnooze;

  @override
  State<_AlarmRingDialog> createState() => _AlarmRingDialogState();
}

class _AlarmRingDialogState extends State<_AlarmRingDialog> {
  Timer? _soundTimer;

  @override
  void initState() {
    super.initState();
    _ping();
    _soundTimer = Timer.periodic(const Duration(milliseconds: 1600), (_) => _ping());
  }

  void _ping() {
    SystemSound.play(SystemSoundType.alert);
    HapticFeedback.heavyImpact();
  }

  @override
  void dispose() {
    _soundTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final alarm = widget.alarm;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 30, vertical: 24),
      backgroundColor: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF18222F) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 600),
              curve: Curves.elasticOut,
              builder: (context, v, child) => Transform.scale(scale: 0.6 + 0.4 * v, child: child),
              child: Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF6DB8F5), Color(0xFF1F6FD0)],
                  ),
                  boxShadow: [
                    BoxShadow(color: const Color(0xFF1F6FD0).withValues(alpha: 0.38), blurRadius: 24, offset: const Offset(0, 10)),
                  ],
                ),
                child: const Icon(Icons.alarm_rounded, color: Colors.white, size: 42),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '闹 钟 响 了',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, letterSpacing: 2.5, color: scheme.primary),
            ),
            const SizedBox(height: 6),
            Text(
              alarm.timeText,
              style: TextStyle(
                fontSize: 62,
                fontWeight: FontWeight.w300,
                height: 1.05,
                color: scheme.onSurface,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            if (alarm.label.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                alarm.label,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: scheme.onSurface),
              ),
            ],
            const SizedBox(height: 6),
            Text(
              alarm.repeatLabel,
              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton.icon(
                onPressed: () => widget.onStop(),
                icon: const Icon(Icons.alarm_off_rounded, size: 20),
                label: const Text('停止', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: OutlinedButton.icon(
                onPressed: () => widget.onSnooze(),
                icon: const Icon(Icons.snooze_rounded, size: 20),
                label: const Text('5 分钟后提醒'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}