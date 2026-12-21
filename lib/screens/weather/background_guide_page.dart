import 'package:material_ui/material_ui.dart';

import '../../services/native_bridge.dart';
import '../../widgets/common.dart';

/// 打开「后台运行保护」引导页（设置页与闹钟页共用）。
Future<void> openBackgroundGuide(BuildContext context) {
  return Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const BackgroundGuidePage()));
}

/// 某厂商（或通用 Android）的后台保护步骤，参考 https://dontkillmyapp.com 汇总。
class VendorGuide {
  const VendorGuide({required this.title, required this.steps});

  final String title;
  final List<String> steps;
}

/// 根据原生侧返回的厂商标识给出对应的手动设置步骤。
VendorGuide vendorGuideFor(String slug, String vendorName) {
  switch (slug) {
    case 'xiaomi':
      return const VendorGuide(title: '小米 / 红米（MIUI · HyperOS）', steps: [
        '最近任务界面：下拉晴时卡片（或长按卡片）点击「锁定」图标。',
        '设置 → 应用设置 → 应用管理 → 晴时 → 自启动：开启。',
        '同一页的「省电策略」选择「无限制」。',
        '设置 → 隐私保护 → 特殊权限 → 后台弹出界面 / 显示在其他应用上层：允许（锁屏弹出闹钟界面需要）。',
      ]);
    case 'huawei':
      return VendorGuide(title: '${vendorName == 'Android' ? '华为 / 荣耀' : vendorName}（EMUI · HarmonyOS · MagicOS）', steps: const [
        '手机管家 → 应用启动管理 → 找到「晴时」→ 关闭「自动管理」。',
        '在弹出的手动管理中：允许「自启动」「关联启动」「后台活动」三项。',
        '最近任务界面：下滑或长按晴时卡片，点击锁形图标锁定。',
        '设置 → 电池 → 更多电池设置 → 保持「休眠时始终保持网络连接」（可选，有助于及时刷新）。',
      ]);
    case 'oppo':
      return const VendorGuide(title: 'OPPO / realme / 一加（ColorOS）', steps: [
        '设置 → 电池 → 应用耗电管理（或「耗电保护」）→ 晴时。',
        '允许「完全后台行为 / 允许后台运行」，关闭「智能省电」。',
        '设置 → 应用管理 → 晴时 → 自启动：开启。',
        '最近任务界面：长按晴时卡片 → 锁定。',
      ]);
    case 'oneplus':
      return const VendorGuide(title: '一加（ColorOS · OxygenOS）', steps: [
        '设置 → 电池 → 应用耗电管理 → 晴时 → 允许完全后台行为。',
        '设置 → 应用 → 晴时 → 自启动 / 后台运行：允许。',
        '最近任务界面：长按晴时卡片 → 锁定。',
      ]);
    case 'realme':
      return const VendorGuide(title: 'realme（realme UI）', steps: [
        '设置 → 电池 → 应用耗电管理 → 晴时 → 允许后台运行并关闭智能省电。',
        '设置 → 应用管理 → 晴时 → 自启动：开启。',
        '最近任务界面：长按晴时卡片 → 锁定。',
      ]);
    case 'vivo':
      return const VendorGuide(title: 'vivo / iQOO（OriginOS · Funtouch OS）', steps: [
        'i管家 → 应用管理 → 权限管理 → 自启动：开启「晴时」。',
        'i管家 → 电池管理 → 后台高耗电：允许「晴时」。',
        '设置 → 电池 → 更多设置 → 允许后台高耗电（OriginOS 路径略有不同）。',
        '最近任务界面：锁定晴时。',
      ]);
    case 'samsung':
      return const VendorGuide(title: '三星（One UI）', steps: [
        '设置 → 电池 → 后台使用限制 →「从不停机的应用」→ 添加「晴时」。',
        '设置 → 应用 → 晴时 → 电池 → 选择「不受限制」。',
        '设置 → 电池 → 关闭「自适应电池」对晴时的限制（或把晴时加入永不自动禁用列表）。',
        '最近任务界面：点击应用图标 → 保持打开。',
      ]);
    case 'meizu':
      return const VendorGuide(title: '魅族（Flyme）', steps: [
        '手机管家 → 权限管理 → 自启动：开启「晴时」。',
        '手机管家 → 省电模式 → 待机耗电管理 → 允许「晴时」后台运行。',
        '最近任务界面：锁定晴时。',
      ]);
    case 'google':
      return const VendorGuide(title: 'Google Pixel / 原生 Android', steps: [
        '设置 → 应用 → 晴时 → 电池 → 选择「不受限制」。',
        '设置 → 电池 → 电池优化 → 全部应用 → 晴时 → 不优化。',
        '如果开启了「自适应电池」，请把晴时加入不受限制的应用。',
      ]);
    default:
      return VendorGuide(title: '$vendorName 通用步骤', steps: const [
        '设置 → 应用 → 晴时 → 电池 → 允许后台高耗电 / 不受限制。',
        '设置 → 电池 → 电池优化 → 晴时 → 不优化。',
        '在系统设置中搜索「自启动」，找到晴时并允许。',
        '最近任务界面：锁定晴时，避免一键清理时被关闭。',
      ]);
  }
}

/// 后台运行保护引导页：把「允许通知 → 忽略电池优化 → 允许自启动 → 允许全屏提醒 → 允许后台弹出界面 → 最近任务加锁」
/// 串成可操作的清单，并给出对应厂商的手动路径与 Don't kill my app 链接。
class BackgroundGuidePage extends StatefulWidget {
  const BackgroundGuidePage({super.key});

  @override
  State<BackgroundGuidePage> createState() => _BackgroundGuidePageState();
}

class _BackgroundGuidePageState extends State<BackgroundGuidePage> with WidgetsBindingObserver {
  NativeStatus? _status;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final s = await NativeBridge.getStatus();
    if (mounted && s != null) setState(() => _status = s);
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final status = _status;
    final supported = NativeBridge.supported;
    final guide = vendorGuideFor(status?.vendorSlug ?? '', status?.vendorName ?? 'Android');
    final sdk = status?.sdkInt ?? 0;
    final needsFullScreenSetting = sdk >= 34;

    return Scaffold(
      appBar: AppBar(
        title: const Text('后台运行保护'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 36),
        children: [
          // ---------------- 头部说明 ----------------
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF2F7AD6), Color(0xFF174C99)],
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), shape: BoxShape.circle),
                      child: const Icon(Icons.shield_moon_rounded, color: Colors.white, size: 24),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        '让闹钟与天气通知不被系统清理',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white, height: 1.3),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  '部分 Android 厂商的省电策略会在锁屏或清理后台时强制结束应用。按下面的步骤给晴时放行后，锁屏、退到后台甚至划掉界面，闹钟依然会准时响，天气常驻通知与桌面小组件也会持续更新。',
                  style: TextStyle(fontSize: 12.5, color: Colors.white.withValues(alpha: 0.92), height: 1.55),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          if (!supported)
            BreezyCard(
              padding: const EdgeInsets.all(16),
              child: Text(
                '当前平台无需额外设置：后台闹钟、天气常驻通知与桌面小组件是 Android 原生能力，在 Android 手机会自动生效并在「设置 → 后台运行与通知」里显示对应开关。',
                style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant, height: 1.5),
              ),
            )
          else ...[
            // ---------------- 步骤 1 ----------------
            _StepCard(
              index: 1,
              icon: Icons.notifications_active_outlined,
              title: '允许通知',
              description: '天气常驻通知、响铃提醒与小组件刷新通知都需要通知权限。',
              ok: status?.notificationsEnabled,
              okText: '已允许通知',
              badText: '尚未允许通知',
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: _busy
                          ? null
                          : () => _run(() async {
                                final granted = await NativeBridge.requestNotificationPermission();
                                if (!granted) await NativeBridge.openNotificationSettings();
                                await _refresh();
                              }),
                      icon: const Icon(Icons.notifications_rounded, size: 18),
                      label: const Text('允许通知'),
                    ),
                    OutlinedButton(
                      onPressed: _busy
                          ? null
                          : () => _run(() async {
                                await NativeBridge.openNotificationSettings();
                                await _refresh();
                              }),
                      child: const Text('通知设置'),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),

            // ---------------- 步骤 2 ----------------
            _StepCard(
              index: 2,
              icon: Icons.battery_saver_outlined,
              title: '忽略电池优化',
              description: '把晴时加入电池优化白名单，系统就不会在息屏后限制它的网络与定时任务。',
              ok: status?.ignoringBatteryOptimizations,
              okText: '已忽略电池优化',
              badText: '仍受电池优化限制',
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: _busy
                          ? null
                          : () => _run(() async {
                                await NativeBridge.requestIgnoreBatteryOptimizations();
                                _snack('请在弹出的系统窗口中选择「允许」');
                              }),
                      icon: const Icon(Icons.battery_charging_full_rounded, size: 18),
                      label: const Text('忽略电池优化'),
                    ),
                    OutlinedButton(
                      onPressed: _busy
                          ? null
                          : () => _run(() async {
                                await NativeBridge.openBatteryOptimizationSettings();
                                _snack('请在电池优化列表中找到「晴时」并设为「不优化」');
                              }),
                      child: const Text('电池优化列表'),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),

            // ---------------- 步骤 3 ----------------
            _StepCard(
              index: 3,
              icon: Icons.rocket_launch_outlined,
              title: '允许自启动与后台运行',
              description: '不同厂商无法自动检测，请对照 ${guide.title} 的路径手动确认：',
              ok: null,
              okText: '',
              badText: '',
              children: [
                for (var i = 0; i < guide.steps.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 20,
                          height: 20,
                          margin: const EdgeInsets.only(top: 1),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: scheme.primary.withValues(alpha: 0.12), shape: BoxShape.circle),
                          child: Text('${i + 1}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: scheme.primary)),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(guide.steps[i], style: TextStyle(fontSize: 12.5, color: scheme.onSurface, height: 1.5)),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: _busy
                          ? null
                          : () => _run(() async {
                                final opened = await NativeBridge.openAutoStartSettings();
                                if (!opened) _snack('已打开应用详情页：请手动找到「自启动 / 后台运行 / 电池」并允许晴时');
                              }),
                      icon: const Icon(Icons.open_in_new_rounded, size: 18),
                      label: const Text('打开自启动设置'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : () => _run(() => NativeBridge.openDontKillMyApp(status?.vendorSlug ?? '')),
                      icon: const Icon(Icons.public_rounded, size: 17),
                      label: const Text("Don't kill my app 查看说明"),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),

            // ---------------- 步骤 4 ----------------
            _StepCard(
              index: 4,
              icon: Icons.fullscreen_rounded,
              title: '允许全屏闹钟提醒',
              description: needsFullScreenSetting
                  ? 'Android 14 及以上需要单独允许「全屏通知」，响铃时才能在锁屏上直接弹出闹钟界面。'
                  : 'Android 14 以下系统默认允许全屏提醒，无需额外设置；如锁屏时不弹窗，可到通知设置中检查权限。',
              ok: needsFullScreenSetting ? (status?.canUseFullScreenIntent) : true,
              okText: needsFullScreenSetting ? '已允许全屏提醒' : '系统无需单独设置',
              badText: '尚未允许全屏提醒（锁屏时可能只显示通知）',
              children: [
                OutlinedButton.icon(
                  onPressed: _busy
                      ? null
                      : () => _run(() async {
                            await NativeBridge.openFullScreenIntentSettings();
                            await _refresh();
                          }),
                  icon: const Icon(Icons.open_in_new_rounded, size: 17),
                  label: const Text('全屏提醒设置'),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // ---------------- 步骤 5 ----------------
            _StepCard(
              index: 5,
              icon: Icons.layers_rounded,
              title: '允许后台弹出界面（显示在其他应用上层）',
              description: 'Android 10 起系统限制应用在后台直接弹出界面：到点的闹钟、计时器与日程提醒如果只弹通知、不自动全屏弹出，大多是缺少这一项。允许后，亮屏状态下也会直接弹出全屏响铃界面，无需再点通知。',
              ok: status?.overlayAllowed,
              okText: '已允许，到点会直接弹出全屏界面',
              badText: '未允许，亮屏时可能只弹出通知',
              children: [
                OutlinedButton.icon(
                  onPressed: _busy
                      ? null
                      : () => _run(() async {
                            await NativeBridge.openOverlaySettings();
                            _snack('请允许晴时「显示在其他应用上层 / 后台弹出界面」，返回后自动检测状态');
                          }),
                  icon: const Icon(Icons.open_in_new_rounded, size: 17),
                  label: const Text('后台弹出界面设置'),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // ---------------- 步骤 6 ----------------
            _StepCard(
              index: 6,
              icon: Icons.lock_clock_rounded,
              title: '在最近任务界面加锁',
              description: '打开多任务界面，下滑或长按晴时卡片点击「锁定 / 加锁」（不同品牌图标位置不同）。加锁后一键清理不会关闭晴时，天气通知与已排程的系统闹钟都会继续保留。',
              ok: null,
              okText: '',
              badText: '',
              children: const [],
            ),
            const SizedBox(height: 20),
          ],

          // ---------------- 工作原理 ----------------
          const _GroupTitle(title: '晴时用了哪些后台机制', subtitle: '参考 Breezy Weather 等天气应用的后台方案'),
          BreezyCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: const [
                _MechanismRow(
                  icon: Icons.alarm_on_rounded,
                  title: '系统级闹钟 AlarmManager',
                  detail: '闹钟、计时器与日程提醒都通过 setAlarmClock 向系统登记：精确到秒、在 Doze 深度省电模式下也会触发，系统重启或应用更新后自动恢复。到点直接拉起原生全屏提醒界面并播放系统闹钟铃声、震动（不会只留一条通知让用户自己点开），不依赖 Flutter 引擎。',
                ),
                SizedBox(height: 12),
                _MechanismRow(
                  icon: Icons.notifications_active_rounded,
                  title: '天气常驻前台服务',
                  detail: '在通知栏常驻显示当前城市天气（低优先级、静默不打扰），同时让进程保持在前台级别，约每 30 分钟在原生层直接请求 Open-Meteo，应用被划掉后通知与小组件仍会更新。可在设置中随时关闭。',
                ),
                SizedBox(height: 12),
                _MechanismRow(
                  icon: Icons.widgets_rounded,
                  title: '桌面小组件（4×2）',
                  detail: '长按桌面空白处 → 小组件 → 晴时，即可添加天气小组件：展示城市、温度、天气现象、高低温与空气质量；轻触打开应用，右上角 ↻ 立即刷新，系统也会约每 30 分钟自动更新。',
                ),
                SizedBox(height: 12),
                _MechanismRow(
                  icon: Icons.battery_alert_rounded,
                  title: '为什么还需要手动放行',
                  detail: '部分厂商的省电策略比 Android 标准更激进，会强行停止后台服务甚至清掉已登记的闹钟。完成上面的步骤后基本可以避免；若仍偶尔不响，请再次打开一次晴时，应用会自动重新登记全部闹钟。',
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: TextButton.icon(
              onPressed: _busy ? null : () => _run(() => NativeBridge.openDontKillMyApp('')),
              icon: const Icon(Icons.public_rounded, size: 17),
              label: const Text('访问 dontkillmyapp.com 查看你机型的完整说明'),
            ),
          ),
        ],
      ),
    );
  }
}

class _GroupTitle extends StatelessWidget {
  const _GroupTitle({required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: scheme.onSurface)),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(subtitle!, style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant, height: 1.4)),
          ],
        ],
      ),
    );
  }
}

/// 带编号、状态标识与操作按钮的步骤卡片。
class _StepCard extends StatelessWidget {
  const _StepCard({
    required this.index,
    required this.icon,
    required this.title,
    required this.description,
    required this.ok,
    required this.okText,
    required this.badText,
    required this.children,
  });

  final int index;
  final IconData icon;
  final String title;
  final String description;
  final bool? ok;
  final String okText;
  final String badText;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final okColor = scheme.brightness == Brightness.dark ? const Color(0xFF5AD59A) : const Color(0xFF1E9E63);
    final badColor = scheme.brightness == Brightness.dark ? const Color(0xFFFF9A8A) : const Color(0xFFD2453B);
    final statusText = ok == null ? '' : (ok! ? okText : badText);
    final statusColor = ok == null ? scheme.onSurfaceVariant : (ok! ? okColor : badColor);

    return BreezyCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  SoftIcon(icon: icon, size: 40, color: scheme.primary),
                  Positioned(
                    right: -4,
                    top: -4,
                    child: Container(
                      width: 20,
                      height: 20,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: scheme.primary, shape: BoxShape.circle, border: Border.all(color: scheme.surface, width: 2)),
                      child: Text('$index', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: scheme.onPrimary, height: 1)),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: scheme.onSurface)),
                        ),
                        if (ok != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(999)),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(ok! ? Icons.check_circle_rounded : Icons.error_outline_rounded, size: 13, color: statusColor),
                                const SizedBox(width: 3),
                                Text(ok! ? '已完成' : '待设置', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: statusColor)),
                              ],
                            ),
                          ),
                      ],
                    ),
                    if (statusText.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(statusText, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: statusColor)),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(description, style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant, height: 1.55)),
          if (children.isNotEmpty) ...[
            const SizedBox(height: 12),
            ...children,
          ],
        ],
      ),
    );
  }
}

class _MechanismRow extends StatelessWidget {
  const _MechanismRow({required this.icon, required this.title, required this.detail});

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 19, color: scheme.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: scheme.onSurface)),
              const SizedBox(height: 2),
              Text(detail, style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant, height: 1.5)),
            ],
          ),
        ),
      ],
    );
  }
}