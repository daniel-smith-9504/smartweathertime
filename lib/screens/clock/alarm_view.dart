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
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      children: [
        // 提示条
        Container(
          padding: EdgeInsets.fromLTRB(14, 8, NativeBridge.supported ? 6 : 14, 8),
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
                  style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant, height: 1.4, fontWeight: FontWeight.w500),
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
                  child: const Text('去设置', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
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
            label: const Text('添加闹钟', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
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
    final activeColor = alarm.enabled ? scheme.onSurface : scheme.onSurface.withValues(alpha: 0.42);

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
                        Text(
                          alarm.timeText,
                          style: TextStyle(
                            fontSize: 42,
                            fontWeight: FontWeight.w300,
                            height: 1.02,
                            letterSpacing: -0.5,
                            color: activeColor,
                          ),
                        ),
                        if (alarm.label.isNotEmpty) ...[
                          const SizedBox(width: 9),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 7),
                            child: Container(
                              constraints: const BoxConstraints(maxWidth: 130),
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                              decoration: BoxDecoration(
                                color: (alarm.enabled ? scheme.primary : scheme.onSurfaceVariant).withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: Text(
                                alarm.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: alarm.enabled ? scheme.primary : scheme.onSurfaceVariant,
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
                          alarm.isOnce ? Icons.alarm_rounded : Icons.repeat_rounded,
                          size: 13,
                          color: scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${alarm.repeatLabel}${alarm.snoozeUntil != null ? ' · 稍后提醒中' : ''}',
                          style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant, fontWeight: FontWeight.w600),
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
            onChanged: (v) => app.saveAlarm(alarm.copyWith(enabled: v, clearSnooze: !v)),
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
  bool _saving = false;

  static const List<String> _dayNames = ['一', '二', '三', '四', '五', '六', '日'];

  @override
  void initState() {
    super.initState();
    final a = widget.alarm;
    if (a != null) {
      _time = TimeOfDay(hour: a.hour, minute: a.minute);
      _label = TextEditingController(text: a.label);
      _days = Set<int>.from(a.repeatDays);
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
    }
  }

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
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

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isEditing = widget.alarm != null;
    final timeText = '${_time.hour.toString().padLeft(2, '0')}:${_time.minute.toString().padLeft(2, '0')}';

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SheetHeader(title: isEditing ? '编辑闹钟' : '添加闹钟', subtitle: '支持按星期重复，未选择星期则为仅一次'),
            // 时间选择
            Center(
              child: InkWell(
                onTap: _pickTime,
                borderRadius: BorderRadius.circular(22),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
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
                          Icon(Icons.touch_app_outlined, size: 15, color: scheme.primary),
                          const SizedBox(width: 4),
                          Text('点击修改时间', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: scheme.primary)),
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
                Text('重复', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: scheme.onSurface)),
                const Spacer(),
                _QuickRepeat(label: '仅一次', onTap: () => setState(() => _days = <int>{})),
                const SizedBox(width: 8),
                _QuickRepeat(label: '工作日', onTap: () => setState(() => _days = {1, 2, 3, 4, 5})),
                const SizedBox(width: 8),
                _QuickRepeat(label: '每天', onTap: () => setState(() => _days = {1, 2, 3, 4, 5, 6, 7})),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var i = 1; i <= 7; i++)
                  GestureDetector(
                    onTap: () => setState(() {
                      if (!_days.add(i)) _days.remove(i);
                    }),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      width: 42,
                      height: 42,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _days.contains(i) ? scheme.primary : scheme.surfaceContainerLowest,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _days.contains(i) ? scheme.primary : scheme.outlineVariant.withValues(alpha: 0.8),
                        ),
                      ),
                      child: Text(
                        _dayNames[i - 1],
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _days.contains(i) ? scheme.onPrimary : scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                if (isEditing)
                  OutlinedButton.icon(
                    onPressed: _saving ? null : _delete,
                    icon: const Icon(Icons.delete_outline_rounded, size: 19),
                    label: const Text('删除'),
                    style: OutlinedButton.styleFrom(foregroundColor: scheme.error),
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
        child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: scheme.primary)),
      ),
    );
  }
}