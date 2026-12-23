import 'package:material_ui/material_ui.dart';

import '../state/app_scope.dart';
import '../state/app_state.dart';
import 'calendar/calendar_page.dart';
import 'clock/clock_page.dart';
import 'weather/weather_page.dart';

/// 应用主壳：底部导航切换「天气 / 日历 / 时钟」，用 IndexedStack 保留各页状态。
/// 进入应用时若检测到新版本，会在顶部弹出一条小提示，由用户决定是否更新。
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  AppState? _state;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = AppScope.read(context);
    if (!identical(s, _state)) {
      _state?.removeListener(_onAppChanged);
      _state = s;
      s.addListener(_onAppChanged);
    }
  }

  @override
  void dispose() {
    _state?.removeListener(_onAppChanged);
    super.dispose();
  }

  void _onAppChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final state = _state;
    final topInset = MediaQuery.of(context).padding.top;
    return Scaffold(
      body: Stack(
        children: [
          IndexedStack(
            index: _index,
            children: const [
              WeatherPage(),
              CalendarPage(),
              ClockPage(),
            ],
          ),
          // 顶部更新小提示（滑入 + 淡入），只提示，不会自动下载。
          Positioned(
            top: topInset + 8,
            left: 12,
            right: 12,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 320),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) {
                final curved = CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOutBack,
                  reverseCurve: Curves.easeInCubic,
                );
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(begin: const Offset(0, -0.35), end: Offset.zero).animate(curved),
                    child: child,
                  ),
                );
              },
              child: state != null && state.showUpdateBanner
                  ? _UpdateBanner(key: const ValueKey('update-banner'), state: state)
                  : const SizedBox.shrink(key: ValueKey('update-banner-hidden')),
            ),
          ),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surface,
          border: Border(top: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.35), width: 0.8)),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.cloud_outlined),
              selectedIcon: Icon(Icons.cloud_rounded),
              label: '天气',
            ),
            NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined),
              selectedIcon: Icon(Icons.calendar_month_rounded),
              label: '日历',
            ),
            NavigationDestination(
              icon: Icon(Icons.schedule_outlined),
              selectedIcon: Icon(Icons.schedule_rounded),
              label: '时钟',
            ),
          ],
        ),
      ),
    );
  }
}

/// 顶部「发现新版本」小提示条：更新 / 安装按钮由用户主动点击，关闭后本次启动不再打扰。
class _UpdateBanner extends StatelessWidget {
  const _UpdateBanner({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final info = state.availableUpdate;
    final version = info?.versionName.isNotEmpty == true ? info!.versionName : '';
    final downloading = state.updateDownloading;
    final downloaded = state.updateDownloaded;
    final failed = state.updateFailed;

    final String title;
    if (downloading) {
      title = '正在下载 v$version · ${state.updateProgress}%';
    } else if (downloaded) {
      title = 'v$version 已下载完成';
    } else if (failed) {
      title = '新版本下载失败';
    } else {
      title = '发现新版本 v$version';
    }

    return Material(
      elevation: 6,
      shadowColor: Colors.black.withValues(alpha: 0.18),
      color: scheme.surface,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 9, 6, 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: scheme.primary.withValues(alpha: 0.16)),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(Icons.system_update_alt_rounded, size: 19, color: scheme.primary),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: scheme.onSurface),
                  ),
                  if (downloading) ...[
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: state.updateProgress <= 0 ? null : state.updateProgress / 100,
                        minHeight: 4,
                        backgroundColor: scheme.primary.withValues(alpha: 0.14),
                      ),
                    ),
                  ] else if (downloaded || failed) ...[
                    const SizedBox(height: 2),
                    Text(
                      downloaded ? '点击安装即可升级' : (state.updateMessage ?? '请稍后重试'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: scheme.onSurfaceVariant),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 6),
            if (!downloading)
              FilledButton(
                onPressed: () async {
                  if (downloaded) {
                    final st = await state.installUpdate();
                    if (!context.mounted) return;
                    if (st == 'needPermission') {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('请在系统设置里允许「安装未知应用」，返回后再点一次安装')),
                      );
                    } else if (st == 'missing') {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('安装包不存在，请到设置页重新检查更新')),
                      );
                    }
                  } else {
                    await state.startUpdate();
                  }
                },
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
                child: Text(downloaded ? '安装' : (failed ? '重试' : '更新')),
              ),
            IconButton(
              onPressed: state.dismissUpdateBanner,
              icon: Icon(Icons.close_rounded, size: 18, color: scheme.onSurfaceVariant),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
              tooltip: '暂不更新',
            ),
          ],
        ),
      ),
    );
  }
}
