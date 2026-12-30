import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../models/city.dart';
import '../../services/geo_service.dart';
import '../../state/app_scope.dart';
import '../../widgets/common.dart';

/// 城市管理：已保存城市（可切换、删除、排序）、定位（系统定位 / IP 定位）、搜索添加。
class CitiesPage extends StatefulWidget {
  const CitiesPage({super.key});

  @override
  State<CitiesPage> createState() => _CitiesPageState();
}

class _CitiesPageState extends State<CitiesPage> {
  final TextEditingController _controller = TextEditingController();
  final GeoService _geo = GeoService();
  Timer? _debounce;

  List<City> _results = const [];
  bool _searching = false;
  bool _hasSearched = false;
  String? _searchError;
  bool _locating = false;
  int _requestSeq = 0;

  static const List<String> _hotCities = ['北京', '上海', '广州', '深圳', '成都', '杭州', '西安', '重庆', '东京', '伦敦', '纽约', '巴黎'];

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    // 只要输入变化，就让之前尚未返回的搜索请求失效，避免旧结果覆盖新关键词。
    _requestSeq++;
    final q = value.trim();
    if (q.isEmpty) {
      setState(() {
        _results = const [];
        _hasSearched = false;
        _searchError = null;
        _searching = false;
      });
      return;
    }
    setState(() => _searching = true);
    _debounce = Timer(const Duration(milliseconds: 420), () => _search(q));
  }

  Future<void> _search(String q) async {
    final seq = ++_requestSeq;
    setState(() {
      _searching = true;
      _searchError = null;
    });
    try {
      final list = await _geo.search(q);
      if (!mounted || seq != _requestSeq) return;
      setState(() {
        _results = list;
        _hasSearched = true;
        _searching = false;
      });
    } catch (_) {
      if (!mounted || seq != _requestSeq) return;
      setState(() {
        _searchError = '搜索失败，请检查网络后重试';
        _hasSearched = true;
        _searching = false;
      });
    }
  }

  Future<void> _addCity(City city) async {
    final app = AppScope.read(context);
    await app.addCity(city);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _selectCity(int index) async {
    final app = AppScope.read(context);
    await app.selectCity(index);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _locate() async {
    if (_locating) return;
    setState(() => _locating = true);
    final app = AppScope.read(context);
    final city = await app.addCurrentLocation();
    if (!mounted) return;
    setState(() => _locating = false);
    if (city == null) {
      final message = app.lastLocateError ??
          (app.settings.preciseLocation
              ? '定位失败，请确认已开启手机位置信息并允许晴时使用位置，或在设置中关闭「优先使用系统定位」改用 IP 定位'
              : 'IP 定位失败，请通过搜索手动添加城市，或在设置中开启「优先使用系统定位」');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 5)),
      );
    } else {
      Navigator.of(context).pop();
    }
  }

  void _useHotCity(String name) {
    _controller.text = name;
    _controller.selection = TextSelection.collapsed(offset: name.length);
    _debounce?.cancel();
    _search(name);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('城市管理'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
        children: [
          // ---------------- 搜索 ----------------
          TextField(
            controller: _controller,
            onChanged: _onQueryChanged,
            textInputAction: TextInputAction.search,
            onSubmitted: (v) {
              _debounce?.cancel();
              if (v.trim().isNotEmpty) _search(v.trim());
            },
            decoration: InputDecoration(
              hintText: '搜索城市，如：上海、东京、Paris',
              prefixIcon: Icon(Icons.search_rounded, color: scheme.onSurfaceVariant),
              suffixIcon: _searching
                  ? const Padding(
                      padding: EdgeInsets.all(14),
                      child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.2)),
                    )
                  : (_controller.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close_rounded, size: 20),
                          onPressed: () {
                            _controller.clear();
                            _onQueryChanged('');
                          },
                        )),
            ),
          ),
          const SizedBox(height: 12),

          // 搜索态：结果 / 热门 / 提示
          if (_controller.text.trim().isNotEmpty) ..._buildSearchSection(context),
          if (_controller.text.trim().isEmpty) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final name in _hotCities)
                  ActionChip(
                    label: Text(name),
                    onPressed: () => _useHotCity(name),
                    shape: const StadiumBorder(),
                    side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.7)),
                    backgroundColor: scheme.surfaceContainerLowest,
                    labelStyle: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: scheme.onSurface),
                  ),
              ],
            ),
            const SizedBox(height: 22),
          ],

          // ---------------- 我的城市 ----------------
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Row(
              children: [
                Text(
                  '我的城市',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: scheme.onSurface),
                ),
                const SizedBox(width: 6),
                Text('${app.cities.length}', style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant)),
              ],
            ),
          ),
          if (app.cities.length > 1)
            ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              itemCount: app.cities.length,
              onReorderItem: (oldIndex, newIndex) => AppScope.read(context).reorderCities(oldIndex, newIndex),
              proxyDecorator: (child, index, animation) => Material(color: Colors.transparent, child: child),
              itemBuilder: (context, i) {
                final city = app.cities[i];
                return Padding(
                  key: ValueKey('city-${city.key}'),
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _SavedCityTile(
                    city: city,
                    selected: i == app.selectedCityIndex,
                    loading: app.isLoading(city),
                    dragHandle: ReorderableDragStartListener(
                      index: i,
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Icon(Icons.drag_indicator_rounded, size: 20, color: scheme.onSurfaceVariant.withValues(alpha: 0.7)),
                      ),
                    ),
                    onTap: () => _selectCity(i),
                    onDelete: () => AppScope.read(context).removeCityAt(i),
                  ),
                );
              },
            )
          else
            for (final city in app.cities)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _SavedCityTile(
                  city: city,
                  selected: app.cities.indexOf(city) == app.selectedCityIndex,
                  loading: app.isLoading(city),
                  onTap: () => _selectCity(app.cities.indexOf(city)),
                  onDelete: () => AppScope.read(context).removeCityAt(app.cities.indexOf(city)),
                ),
              ),
          const SizedBox(height: 4),
          BreezyCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            onTap: _locating ? null : _locate,
            child: Row(
              children: [
                SoftIcon(
                  icon: Icons.my_location_rounded,
                  color: scheme.primary,
                  size: 40,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('使用我的位置', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: scheme.onSurface)),
                      const SizedBox(height: 2),
                      Text(
                        app.settings.preciseLocation
                            ? '系统定位（GPS / 网络），精确到区县，首次需允许位置权限'
                            : 'IP 粗略定位（只能到城市级，可能显示为运营商出口所在省会）',
                        style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                if (_locating)
                  const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.2))
                else
                  Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildSearchSection(BuildContext context) {
    final app = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;

    if (_searchError != null) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 18),
          child: EmptyHint(
            icon: Icons.wifi_off_rounded,
            title: _searchError!,
            action: FilledButton.tonal(
              onPressed: () => _search(_controller.text.trim()),
              child: const Text('重试'),
            ),
          ),
        ),
      ];
    }
    if (_searching && _results.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 22),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.2)),
              const SizedBox(width: 10),
              Text('正在搜索…', style: TextStyle(fontSize: 13.5, color: scheme.onSurfaceVariant)),
            ],
          ),
        ),
      ];
    }
    if (_hasSearched && _results.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: EmptyHint(
            icon: Icons.travel_explore_rounded,
            title: '没有找到「${_controller.text.trim()}」',
            subtitle: '试试更完整的城市名，或换一种语言拼写（如 Beijing）',
          ),
        ),
      ];
    }
    return [
      const SizedBox(height: 2),
      for (final city in _results)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: BreezyCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            onTap: () => _addCity(city),
            child: Row(
              children: [
                SoftIcon(icon: Icons.location_city_rounded, size: 38, color: scheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        city.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: scheme.onSurface),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [city.subtitle, if (city.timezone.isNotEmpty && city.timezone != 'auto') city.timezone].where((e) => e.isNotEmpty).join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (app.cities.any((c) => c.key == city.key))
                  Icon(Icons.check_circle_rounded, size: 22, color: scheme.primary)
                else
                  Icon(Icons.add_circle_outline_rounded, size: 23, color: scheme.primary),
              ],
            ),
          ),
        ),
      const SizedBox(height: 12),
    ];
  }
}

class _SavedCityTile extends StatelessWidget {
  const _SavedCityTile({
    required this.city,
    required this.selected,
    required this.loading,
    required this.onTap,
    required this.onDelete,
    this.dragHandle,
  });

  final City city;
  final bool selected;
  final bool loading;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final Widget? dragHandle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return BreezyCard(
      onTap: onTap,
      borderColor: selected ? scheme.primary.withValues(alpha: 0.65) : null,
      color: selected
          ? scheme.primaryContainer.withValues(alpha: Theme.of(context).brightness == Brightness.dark ? 0.45 : 0.55)
          : null,
      padding: const EdgeInsets.fromLTRB(14, 11, 6, 11),
      child: Row(
        children: [
          SoftIcon(
            icon: city.isCurrentLocation ? Icons.my_location_rounded : Icons.location_on_rounded,
            size: 38,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        city.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: scheme.onSurface),
                      ),
                    ),
                    if (city.isCurrentLocation) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: scheme.primary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '我的位置',
                          style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: scheme.primary),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  city.subtitle.isEmpty ? '${city.latitude.toStringAsFixed(2)}°, ${city.longitude.toStringAsFixed(2)}°' : city.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          if (loading)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else if (selected)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Icon(Icons.check_circle_rounded, size: 20, color: scheme.primary),
            ),
          ?dragHandle,
          IconButton(
            tooltip: '删除',
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.delete_outline_rounded, size: 21, color: scheme.onSurfaceVariant),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}