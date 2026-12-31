import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../models/alarm.dart';
import '../../services/native_bridge.dart';
import '../../state/app_scope.dart';
import '../../widgets/common.dart';
import '../weather/background_guide_page.dart';

/// 闹钟列表：添加 / 编辑 / 开关 / 删除；响铃逻辑由 [ClockPage] 统一检查。
class AlarmView extends StatelessWidget {
  const AlarmView({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final alarms = app.alarms;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      children: [
        // 提示条
        Container(
          padding: EdgeInsets.fromLTRB(
            14,
            8,
            NativeBridge.supported ? 6 : 14,
            8,
          ),
          decoration: BoxDecoration(
            color: scheme.primary.withValues(alpha: 0.09),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Icon(Icons.info_outline_rounded, size: 17, color: scheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  NativeBridge.supported
                      ? '已接入系统闹钟：锁屏、退到后台或划掉应用后也会准时响铃。建议完成「后台运行保护」，避免闹钟被系统省电策略清理。'
                      : '闹钟在应用打开期间准时响铃，支持「仅一次」与按星期重复。',
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                    height: 1.4,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (NativeBridge.supported)
                TextButton(
                  onPressed: () => openBackgroundGuide(context),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 32),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    '去设置',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (alarms.isEmpty)
          BreezyCard(
            child: EmptyHint(
              icon: Icons.alarm_off_rounded,
              title: '还没有闹钟',
              subtitle: '添加一个闹钟，设置标签和重复的星期，到点会弹出提醒并响铃。',
            ),
          )
        else
          for (final alarm in alarms) ...[
            _AlarmTile(alarm: alarm),
            const SizedBox(height: 10),
          ],
        const SizedBox(height: 10),
        SizedBox(
          height: 52,
          child: FilledButton.icon(
            onPressed: () => showAlarmEditor(context),
            icon: const Icon(Icons.add_rounded, size: 22),
            label: const Text(
              '添加闹钟',
              style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }
}

class _AlarmTile extends StatelessWidget {
  const _AlarmTile({required this.alarm});

  final Alarm alarm;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final app = AppScope.read(context);
    final activeColor = alarm.enabled
        ? scheme.onSurface
        : scheme.onSurface.withValues(alpha: 0.42);

    return BreezyCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
      color: alarm.enabled
          ? null
          : (Theme.of(context).brightness == Brightness.dark
                ? scheme.surfaceContainerLow.withValues(alpha: 0.6)
                : Colors.white.withValues(alpha: 0.66)),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: () => showAlarmEditor(context, alarm: alarm),
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Flexible(
                          flex: 3,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.bottomLeft,
                            child: Text(
                              alarm.timeText,
                              style: TextStyle(
                                fontSize: 42,
                                fontWeight: FontWeight.w300,
                                height: 1.02,
                                letterSpacing: -0.5,
                                color: activeColor,
                              ),
                            ),
                          ),
                        ),
                        if (alarm.label.isNotEmpty) ...[
                          const SizedBox(width: 9),
                          Flexible(
                            flex: 2,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 7),
                              child: Container(
                                constraints: const BoxConstraints(
                                  maxWidth: 130,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      (alarm.enabled
                                              ? scheme.primary
                                              : scheme.onSurfaceVariant)
                                          .withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                child: Text(
                                  alarm.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: alarm.enabled
                                        ? scheme.primary
                                        : scheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          alarm.isOnce
                              ? Icons.alarm_rounded
                              : Icons.repeat_rounded,
                          size: 13,
                          color: scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '${alarm.repeatLabel}${alarm.hasCustomSound ? ' · ${alarm.soundLabel}' : ''}${alarm.snoozeUntil != null ? ' · 稍后提醒中' : ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: scheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          Switch(
            value: alarm.enabled,
            onChanged: (v) =>
                app.saveAlarm(alarm.copyWith(enabled: v, clearSnooze: !v)),
          ),
        ],
      ),
    );
  }
}

/// 打开闹钟编辑弹层。
Future<void> showAlarmEditor(BuildContext context, {Alarm? alarm}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: isDark ? const Color(0xFF141D29) : const Color(0xFFF7F9FC),
    builder: (_) => _AlarmEditorSheet(alarm: alarm),
  );
}

class _AlarmEditorSheet extends StatefulWidget {
  const _AlarmEditorSheet({this.alarm});

  final Alarm? alarm;

  @override
  State<_AlarmEditorSheet> createState() => _AlarmEditorSheetState();
}

class _AlarmEditorSheetState extends State<_AlarmEditorSheet> {
  late TimeOfDay _time;
  late final TextEditingController _label;
  late Set<int> _days;
  late String _soundPath;
  late String _soundName;
  bool _saving = false;
  bool _recording = false;
  DateTime? _recordStart;
  Timer? _recordTimer;

  static const List<String> _dayNames = ['一', '二', '三', '四', '五', '六', '日'];

  @override
  void initState() {
    super.initState();
    final a = widget.alarm;
    if (a != null) {
      _time = TimeOfDay(hour: a.hour, minute: a.minute);
      _label = TextEditingController(text: a.label);
      _days = Set<int>.from(a.repeatDays);
      _soundPath = a.soundPath;
      _soundName = a.soundName;
    } else {
      final next = DateTime.now().add(const Duration(minutes: 5));
      final roundedMinute = ((next.minute + 4) ~/ 5) * 5;
      var hour = next.hour;
      var minute = roundedMinute;
      if (minute >= 60) {
        minute = 0;
        hour = (hour + 1) % 24;
      }
      _time = TimeOfDay(hour: hour, minute: minute);
      _label = TextEditingController();
      _days = <int>{};
      _soundPath = '';
      _soundName = '';
    }
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    if (_recording) {
      unawaited(NativeBridge.stopAlarmRecording());
    }
    unawaited(NativeBridge.stopAlarmSoundPreview());
    _label.dispose();
    super.dispose();
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _pickAudio() async {
    if (!NativeBridge.supported) {
      _toast('选择音频仅支持 Android 设备');
      return;
    }
    await NativeBridge.stopAlarmSoundPreview();
    final audio = await NativeBridge.pickAlarmAudio();
    if (!mounted) return;
    if (audio == null || audio.path.isEmpty) {
      _toast('没有选择音频文件');
      return;
    }
    setState(() {
      _soundPath = audio.path;
      _soundName = audio.name.isEmpty ? '所选音频' : audio.name;
    });
  }

  Future<void> _toggleRecording() async {
    if (!NativeBridge.supported) {
      _toast('录音仅支持 Android 设备');
      return;
    }
    if (_recording) {
      _recordTimer?.cancel();
      final audio = await NativeBridge.stopAlarmRecording();
      if (!mounted) return;
      setState(() {
        _recording = false;
        _recordStart = null;
        if (audio != null && audio.path.isNotEmpty) {
          _soundPath = audio.path;
          _soundName = audio.name.isEmpty ? '我的录音' : audio.name;
        }
      });
      if (audio == null) _toast('录音时间太短，请重新录制');
      return;
    }
    await NativeBridge.stopAlarmSoundPreview();
    final ok = await NativeBridge.startAlarmRecording();
    if (!mounted) return;
    if (!ok) {
      _toast('无法开始录音，请在系统设置中允许使用麦克风');
      return;
    }
    setState(() {
      _recording = true;
      _recordStart = DateTime.now();
    });
    _recordTimer?.cancel();
    _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _recording) setState(() {});
    });
  }

  Future<void> _previewSound() async {
    if (_soundPath.isEmpty) return;
    if (!NativeBridge.supported) {
      _toast('试听仅支持 Android 设备');
      return;
    }
    final ok = await NativeBridge.previewAlarmSound(_soundPath);
    if (!mounted) return;
    if (!ok) _toast('试听失败，请重新选择音频');
  }

  void _resetSound() {
    unawaited(NativeBridge.stopAlarmSoundPreview());
    setState(() {
      _soundPath = '';
      _soundName = '';
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
      helpText: '设置闹钟时间',
      cancelText: '取消',
      confirmText: '确定',
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked != null && mounted) setState(() => _time = picked);
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final app = AppScope.read(context);
    final existing = widget.alarm;
    final alarm = Alarm(
      id: existing?.id ?? 'alarm-${DateTime.now().microsecondsSinceEpoch}',
      hour: _time.hour,
      minute: _time.minute,
      label: _label.text.trim(),
      enabled: existing?.enabled ?? true,
      repeatDays: _days,
      soundPath: _soundPath,
      soundName: _soundName,
    );
    await app.saveAlarm(alarm);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final existing = widget.alarm;
    if (existing == null) return;
    await AppScope.read(context).deleteAlarm(existing.id);
    if (mounted) Navigator.of(context).pop();
  }

  String _recordElapsed() {
    final s = _recordStart == null
        ? 0
        : DateTime.now().difference(_recordStart!).inSeconds;
    final m = s ~/ 60;
    final sec = s % 60;
    return '${m.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isEditing = widget.alarm != null;
    final timeText =
        '${_time.hour.toString().padLeft(2, '0')}:${_time.minute.toString().padLeft(2, '0')}';

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SheetHeader(
              title: isEditing ? '编辑闹钟' : '添加闹钟',
              subtitle: '支持按星期重复，未选择星期则为仅一次',
            ),
            // 时间选择
            Center(
              child: InkWell(
                onTap: _pickTime,
                borderRadius: BorderRadius.circular(22),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 8,
                  ),
                  child: Column(
                    children: [
                      Text(
                        timeText,
                        style: TextStyle(
                          fontSize: 68,
                          fontWeight: FontWeight.w300,
                          height: 1.05,
                          letterSpacing: 1,
                          color: scheme.onSurface,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.touch_app_outlined,
                            size: 15,
                            color: scheme.primary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '点击修改时间',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: scheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _label,
              maxLength: 20,
              decoration: const InputDecoration(
                hintText: '闹钟标签（可选），如：起床、午休',
                counterText: '',
                prefixIcon: Icon(Icons.label_outline_rounded, size: 20),
              ),
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Text(
                  '重复',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
                const Spacer(),
                _QuickRepeat(
                  label: '仅一次',
                  onTap: () => setState(() => _days = <int>{}),
                ),
                const SizedBox(width: 8),
                _QuickRepeat(
                  label: '工作日',
                  onTap: () => setState(() => _days = {1, 2, 3, 4, 5}),
                ),
                const SizedBox(width: 8),
                _QuickRepeat(
                  label: '每天',
                  onTap: () => setState(() => _days = {1, 2, 3, 4, 5, 6, 7}),
                ),
              ],
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                // 320dp 弹层内宽约 280：按可用宽度收紧星期圆点，避免 7×42 溢出。
                final diameter = ((constraints.maxWidth - 24) / 7).clamp(
                  28.0,
                  42.0,
                );
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (var i = 1; i <= 7; i++)
                      GestureDetector(
                        onTap: () => setState(() {
                          if (!_days.add(i)) _days.remove(i);
                        }),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          width: diameter,
                          height: diameter,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _days.contains(i)
                                ? scheme.primary
                                : scheme.surfaceContainerLowest,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _days.contains(i)
                                  ? scheme.primary
                                  : scheme.outlineVariant.withValues(
                                      alpha: 0.8,
                                    ),
                            ),
                          ),
                          child: Text(
                            _dayNames[i - 1],
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: _days.contains(i)
                                  ? scheme.onPrimary
                                  : scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 20),
            // 自定义闹钟铃声：系统默认 / 选择本地音频 / 应用内录音 / 试听
            Row(
              children: [
                Text(
                  '闹钟铃声',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
                const Spacer(),
                Text(
                  _recording
                      ? '正在录音…'
                      : (_soundPath.isEmpty
                            ? '系统默认铃声'
                            : (_soundName.isEmpty ? '自定义音频' : _soundName)),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _recording ? scheme.error : scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: scheme.outlineVariant.withValues(alpha: 0.8),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: (_recording ? scheme.error : scheme.primary)
                              .withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          _recording
                              ? Icons.fiber_manual_record_rounded
                              : (_soundPath.isEmpty
                                    ? Icons.notifications_active_outlined
                                    : Icons.music_note_rounded),
                          size: 19,
                          color: _recording ? scheme.error : scheme.primary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _recording
                                  ? '正在录音 ${_recordElapsed()}'
                                  : (_soundPath.isEmpty
                                        ? '系统默认铃声'
                                        : (_soundName.isEmpty
                                              ? '自定义音频'
                                              : _soundName)),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: scheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _recording
                                  ? '再次点击「停止录音」保存为闹钟铃声'
                                  : (_soundPath.isEmpty
                                        ? '到点会播放系统闹钟铃声'
                                        : '到点会循环播放这段音频'),
                              style: TextStyle(
                                fontSize: 11,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_soundPath.isNotEmpty && !_recording)
                        IconButton(
                          tooltip: '试听',
                          onPressed: _previewSound,
                          icon: Icon(
                            Icons.play_circle_fill_rounded,
                            color: scheme.primary,
                            size: 28,
                          ),
                        ),
                      if (_soundPath.isNotEmpty && !_recording)
                        IconButton(
                          tooltip: '恢复系统默认铃声',
                          onPressed: _resetSound,
                          icon: Icon(
                            Icons.restart_alt_rounded,
                            size: 20,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _recording || _saving ? null : _pickAudio,
                          icon: const Icon(Icons.folder_open_rounded, size: 17),
                          label: const Text(
                            '选择音频',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: _saving ? null : _toggleRecording,
                          icon: Icon(
                            _recording
                                ? Icons.stop_circle_outlined
                                : Icons.mic_rounded,
                            size: 17,
                          ),
                          label: Text(
                            _recording ? '停止录音' : '自己录音',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: _recording
                                ? scheme.error.withValues(alpha: 0.15)
                                : null,
                            foregroundColor: _recording ? scheme.error : null,
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                if (isEditing)
                  OutlinedButton.icon(
                    onPressed: _saving ? null : _delete,
                    icon: const Icon(Icons.delete_outline_rounded, size: 19),
                    label: const Text('删除'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: scheme.error,
                    ),
                  ),
                const Spacer(),
                FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: const Icon(Icons.check_rounded, size: 19),
                  label: Text(isEditing ? '保存修改' : '保存闹钟'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickRepeat extends StatelessWidget {
  const _QuickRepeat({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: scheme.primary.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: scheme.primary,
          ),
        ),
      ),
    );
  }
}
