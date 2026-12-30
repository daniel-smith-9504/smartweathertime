import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../models/calendar_event.dart';
import '../../state/app_scope.dart';
import '../../widgets/common.dart';

/// 日程配色板。
const List<Color> kEventColors = [
  Color(0xFF3B82F6),
  Color(0xFF22A06B),
  Color(0xFFF08A24),
  Color(0xFFE5484D),
  Color(0xFF9B4DCA),
  Color(0xFF0EA5E9),
  Color(0xFFE0A100),
  Color(0xFFEC4899),
];

Color eventColor(int index) => kEventColors[index % kEventColors.length];

/// 打开日程编辑弹层（新建或编辑）。
Future<void> showEventEditor(BuildContext context, {required DateTime date, CalendarEvent? event}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: isDark ? const Color(0xFF141D29) : const Color(0xFFF7F9FC),
    builder: (_) => _EventEditorSheet(date: date, event: event),
  );
}

class _EventEditorSheet extends StatefulWidget {
  const _EventEditorSheet({required this.date, this.event});

  final DateTime date;
  final CalendarEvent? event;

  @override
  State<_EventEditorSheet> createState() => _EventEditorSheetState();
}

class _EventEditorSheetState extends State<_EventEditorSheet> {
  late final TextEditingController _title;
  late final TextEditingController _note;
  late bool _allDay;
  TimeOfDay? _time;
  late int _colorIndex;
  int? _remindBefore;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.event;
    _title = TextEditingController(text: e?.title ?? '');
    _note = TextEditingController(text: e?.note ?? '');
    _allDay = e?.isAllDay ?? false;
    if (e != null && e.minutes != null) {
      _time = TimeOfDay(hour: e.minutes! ~/ 60, minute: e.minutes! % 60);
    } else if (e == null) {
      final now = DateTime.now();
      // 默认取下一个整点/半点，方便快速创建。
      final roundedMinute = now.minute < 30 ? 30 : 0;
      final hour = now.minute < 30 ? now.hour : (now.hour + 1) % 24;
      _time = TimeOfDay(hour: hour, minute: roundedMinute);
    }
    _colorIndex = e?.colorIndex ?? 0;
    // 新日程默认「准时提醒」；编辑已有日程时沿用其设置（全天事件或旧数据为不提醒）。
    _remindBefore = e != null ? e.remindBefore : 0;
  }

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time ?? const TimeOfDay(hour: 9, minute: 0),
      helpText: '选择日程时间',
      cancelText: '取消',
      confirmText: '确定',
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked != null && mounted) {
      setState(() => _time = picked);
    }
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty || _saving) return;
    setState(() => _saving = true);
    final app = AppScope.read(context);
    final existing = widget.event;
    final minutes = _allDay ? null : ((_time?.hour ?? 9) * 60 + (_time?.minute ?? 0));
    final event = CalendarEvent(
      id: existing?.id ?? 'evt-${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      date: dateKey(widget.date),
      minutes: minutes,
      note: _note.text.trim(),
      colorIndex: _colorIndex,
      createdAt: existing?.createdAt ?? DateTime.now(),
      remindBefore: minutes == null ? null : _remindBefore,
    );
    if (existing == null) {
      await app.addEvent(event);
    } else {
      await app.updateEvent(event);
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final existing = widget.event;
    if (existing == null) return;
    await AppScope.read(context).deleteEvent(existing.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isEditing = widget.event != null;
    final subtitle = Fmt.fullDate(widget.date);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SheetHeader(
              title: isEditing ? '编辑日程' : '添加日程',
              subtitle: subtitle,
            ),
            TextField(
              controller: _title,
              autofocus: !isEditing,
              maxLength: 40,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                hintText: '日程标题，如：项目周会',
                counterText: '',
                prefixIcon: Icon(Icons.edit_outlined, size: 20),
              ),
              style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 14),
            // 时间设置
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6)),
              ),
              child: Row(
                children: [
                  SoftIcon(icon: Icons.schedule_rounded, size: 36, color: scheme.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('时间', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: scheme.onSurface)),
                        const SizedBox(height: 1),
                        Text(
                          _allDay ? '全天事件' : (_time == null ? '未设置时间' : '${Fmt.two(_time!.hour)}:${Fmt.two(_time!.minute)}'),
                          style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  if (!_allDay)
                    OutlinedButton.icon(
                      onPressed: _pickTime,
                      icon: const Icon(Icons.access_time_rounded, size: 17),
                      label: const Text('选择时间'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                    ),
                  Switch(
                    value: _allDay,
                    onChanged: (v) => setState(() => _allDay = v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            // 到点提醒
            if (!_allDay) ...[
              Text('到点提醒', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: scheme.onSurface)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final v in kEventRemindOptions)
                    _RemindChip(
                      label: eventRemindLabel(v),
                      selected: _remindBefore == v,
                      onTap: () => setState(() => _remindBefore = v),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                _remindBefore == null
                    ? '到点不会提醒。'
                    : '到点后在锁屏 / 后台会直接弹出全屏提醒并响铃（Android 生效，需允许通知与「显示在其他应用上层 / 后台弹出界面」）。',
                style: TextStyle(fontSize: 11.5, height: 1.45, color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 14),
            ] else ...[
              Text('全天事件不提供到点提醒', style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
              const SizedBox(height: 14),
            ],
            // 颜色
            Text('颜色标签', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: scheme.onSurface)),
            const SizedBox(height: 10),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < kEventColors.length; i++)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: GestureDetector(
                        onTap: () => setState(() => _colorIndex = i),
                        behavior: HitTestBehavior.opaque,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: kEventColors[i],
                            shape: BoxShape.circle,
                            border: _colorIndex == i ? Border.all(color: scheme.onSurface, width: 2.5) : null,
                            boxShadow: _colorIndex == i
                                ? [BoxShadow(color: kEventColors[i].withValues(alpha: 0.45), blurRadius: 10, spreadRadius: 1)]
                                : null,
                          ),
                          child: _colorIndex == i ? const Icon(Icons.check_rounded, color: Colors.white, size: 20) : null,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _note,
              maxLines: 2,
              minLines: 1,
              maxLength: 120,
              decoration: const InputDecoration(
                hintText: '备注（可选）',
                counterText: '',
                prefixIcon: Icon(Icons.notes_rounded, size: 20),
              ),
              style: const TextStyle(fontSize: 14, height: 1.4),
            ),
            const SizedBox(height: 18),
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
                  label: Text(isEditing ? '保存修改' : '保存日程'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  }

/// 提醒提前量选择胶囊。
class _RemindChip extends StatelessWidget {
  const _RemindChip({required this.label, required this.selected, required this.onTap});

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
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}
