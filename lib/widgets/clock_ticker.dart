import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// 周期性重建的时钟构造器：每秒对齐到整秒触发一次重建。
class ClockBuilder extends StatefulWidget {
  const ClockBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, DateTime now) builder;

  @override
  State<ClockBuilder> createState() => _ClockBuilderState();
}

class _ClockBuilderState extends State<ClockBuilder> {
  Timer? _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _scheduleTick();
  }

  void _scheduleTick() {
    final ms = 1000 - DateTime.now().millisecond;
    _timer = Timer(Duration(milliseconds: ms <= 0 ? 1 : ms), () {
      if (!mounted) return;
      setState(() => _now = DateTime.now());
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _now = DateTime.now());
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _now);
}