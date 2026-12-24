import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../core/lunar_utils.dart';
import '../core/weather_utils.dart';
import '../models/alarm.dart';
import '../models/app_settings.dart';
import '../models/calendar_event.dart';
import '../models/city.dart';
import '../models/christmas_tree.dart';
import '../models/countdown.dart';
import '../models/weather.dart';
import '../models/world_clock_city.dart';
import '../services/geo_service.dart';
import '../services/native_bridge.dart';
import '../services/storage.dart';
import '../services/update_service.dart';
import '../services/weather_service.dart';

/// 全局应用状态：设置、城市与天气缓存、日程、闹钟、世界时钟。
class AppState extends ChangeNotifier {
  AppState({
    required Storage storage,
    WeatherService? weatherService,
    GeoService? geoService,
    UpdateService? updateService,
    this.enableAutoRefresh = true,
    // ignore: prefer_initializing_formals
  }) : _storage = storage,
       _weatherService = weatherService ?? WeatherService(),
       _geoService = geoService ?? GeoService(),
       _updateService = updateService ?? UpdateService();

  final Storage _storage;
  final WeatherService _weatherService;
  final GeoService _geoService;
  final UpdateService _updateService;
  final bool enableAutoRefresh;

  /// 天气数据超过该时长后视为过期。
  static const Duration staleAfter = Duration(minutes: 10);

  AppSettings settings = const AppSettings();
  List<City> cities = [];
  int selectedCityIndex = 0;

  final Map<String, WeatherData> _weather = {};
  final Set<String> _loading = {};
  final Map<String, String> _errors = {};
  final Set<String> _refreshedThisSession = {};

  List<CalendarEvent> events = [];
  List<Alarm> alarms = [];
  List<WorldClockCity> worldClocks = [];
  List<CountdownEvent> countdowns = [];
  ChristmasTreeConfig? christmasTree;

  Timer? _autoRefreshTimer;
  Timer? _updateStartTimer;
  Timer? _updatePollTimer;
  bool initialized = false;

  // ---- 自动更新状态 ----
  AppUpdateInfo? availableUpdate;

  /// idle / checking / available / downloading / downloaded / failed
  /// 进入应用时只检查清单并提示 available，是否下载由用户点击「更新」决定。
  String updateState = 'idle';
  int updateProgress = 0;
  String? updatePath;
  String? updateMessage;
  bool _updateBannerDismissed = false;

  bool get updateChecking => updateState == 'checking';
  bool get updateAvailable => updateState == 'available';
  bool get updateDownloading => updateState == 'downloading';
  bool get updateDownloaded => updateState == 'downloaded';
  bool get updateFailed => updateState == 'failed';

  /// 顶部更新小提示是否显示（用户关闭后本次启动不再打扰；设置页仍可手动检查）。
  bool get showUpdateBanner {
    if (availableUpdate == null || _updateBannerDismissed) return false;
    return updateAvailable ||
        updateDownloading ||
        updateDownloaded ||
        updateFailed;
  }

  void dismissUpdateBanner() {
    _updateBannerDismissed = true;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // 初始化
  // ---------------------------------------------------------------------------

  Future<void> init() async {
    final rawSettings = _storage.readJson(Storage.kSettings);
    if (rawSettings is Map<String, dynamic>) {
      settings = AppSettings.fromJson(rawSettings);
    }
    // 把用户选择的数据源应用到天气与定位服务（先于首次定位与天气拉取）。
    _weatherService.api = settings.weatherApi;
    _geoService.ipProvider = settings.geoProvider;

    final rawCities = _storage.readJson(Storage.kCities);
    if (rawCities is List) {
      cities = rawCities
          .whereType<Map>()
          .map((e) => City.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    final savedIndex = _storage.readJson(Storage.kSelectedCity);
    if (savedIndex is int && savedIndex >= 0 && savedIndex < cities.length) {
      selectedCityIndex = savedIndex;
    }

    final rawCache = _storage.readJson(Storage.kWeatherCache);
    if (rawCache is Map) {
      rawCache.forEach((key, value) {
        if (value is Map && value['weather'] is Map) {
          try {
            _weather[key.toString()] = WeatherData.fromJson(
              Map<String, dynamic>.from(value['weather'] as Map),
            );
          } catch (_) {
            // 忽略损坏的缓存条目
          }
        }
      });
    }

    final rawEvents = _storage.readJson(Storage.kEvents);
    if (rawEvents is List) {
      events =
          rawEvents
              .whereType<Map>()
              .map((e) => CalendarEvent.fromJson(Map<String, dynamic>.from(e)))
              .toList()
            ..sort(_compareEvents);
    }
    final rawAlarms = _storage.readJson(Storage.kAlarms);
    if (rawAlarms is List) {
      alarms =
          rawAlarms
              .whereType<Map>()
              .map((e) => Alarm.fromJson(Map<String, dynamic>.from(e)))
              .toList()
            ..sort(
              (a, b) =>
                  (a.hour * 60 + a.minute).compareTo(b.hour * 60 + b.minute),
            );
    }
    final rawClocks = _storage.readJson(Storage.kWorldClocks);
    if (rawClocks is List) {
      worldClocks = rawClocks
          .whereType<Map>()
          .map((e) => WorldClockCity.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } else if (rawClocks == null) {
      // 首次启动：预置三座城市，世界时钟页开箱即用。
      worldClocks = kWorldCities
          .where((c) => ['london', 'nyc', 'tokyo'].contains(c.id))
          .toList();
    }
    final rawTree = _storage.readJson(Storage.kChristmasTree);
    if (rawTree is Map) {
      christmasTree = ChristmasTreeConfig.fromJson(
        Map<String, dynamic>.from(rawTree),
      );
    }
    final rawCountdowns = _storage.readJson(Storage.kCountdowns);
    if (rawCountdowns is List) {
      countdowns = rawCountdowns
          .whereType<Map>()
          .map((e) => CountdownEvent.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } else if (rawCountdowns == null) {
      // 首次启动：预置圣诞树与跨年摩天轮两个节日倒计时。
      countdowns = defaultCountdowns();
      await _storage.writeJson(
        Storage.kCountdowns,
        countdowns.map((e) => e.toJson()).toList(),
      );
    }

    if (cities.isEmpty) {
      City? located;
      try {
        located = await _geoService.ipLocation();
      } catch (_) {
        located = null;
      }
      cities = [located ?? kDefaultCity];
      selectedCityIndex = 0;
      await _saveCities();
      await _storage.writeJson(Storage.kSelectedCity, selectedCityIndex);
    }
    if (!_storage.initialized) {
      await _storage.markInitialized();
    }

    initialized = true;
    notifyListeners();

    _startAutoRefresh();
    // 启动后立即刷新当前城市（有缓存则先展示缓存）。
    refreshSelected(silent: true);
    // 把已保存的闹钟、常驻服务开关与缓存天气同步给 Android 原生层（系统闹钟 / 常驻通知 / 小组件）。
    unawaited(pushNativeState());
    // 自动检查更新：稍后读取仓库 version.json，发现新版本仅在顶部提示，由用户决定是否下载。
    if (enableAutoRefresh) {
      _updateStartTimer = Timer(const Duration(seconds: 2), () {
        unawaited(checkForUpdate(silent: true));
      });
    }
  }

  // ---------------------------------------------------------------------------
  // 应用自动更新
  // ---------------------------------------------------------------------------

  /// 读取仓库里的 version.json；只提示有新版本，不自动下载（由用户点击「更新」决定）。
  Future<void> checkForUpdate({bool silent = false}) async {
    if (updateState == 'checking' || updateState == 'downloading') return;
    updateState = 'checking';
    if (!silent) updateMessage = null;
    notifyListeners();
    try {
      final info = await _updateService.checkForUpdate();
      if (info == null) {
        availableUpdate = null;
        updateState = 'idle';
        updateMessage = '已是最新版本';
        notifyListeners();
        return;
      }
      availableUpdate = info;
      _updateBannerDismissed = false;
      updateProgress = 0;
      updatePath = null;
      updateMessage = '发现新版本 v${info.versionName}';
      // 若之前已经下载 / 正在下载同一版本，直接恢复对应状态；否则只提示不下载。
      if (NativeBridge.supported) {
        final st = await NativeBridge.getUpdateDownloadStatus();
        if (st.versionName == info.versionName &&
            (st.downloaded || st.downloading)) {
          updateState = st.downloaded ? 'downloaded' : 'downloading';
          updateProgress = st.progress.clamp(0, 100);
          updatePath = st.path;
          if (st.downloaded) {
            updateMessage = '新版本 v${info.versionName} 已下载完成，可立即安装';
          } else {
            updateMessage = '新版本 v${info.versionName} 正在后台下载 $updateProgress%';
            _startUpdatePolling();
          }
          notifyListeners();
          return;
        }
      }
      updateState = 'available';
      notifyListeners();
    } catch (_) {
      if (updateState == 'checking') updateState = 'idle';
      if (!silent) updateMessage = '检查更新失败，请稍后重试';
      notifyListeners();
    }
  }

  /// 用户点击「更新」后才开始后台下载 APK（优先 GH-Proxy 镜像，失败自动回退 GitHub 直连）。
  Future<void> startUpdate() async {
    final info = availableUpdate;
    if (info == null || updateState == 'downloading') return;
    _updateBannerDismissed = false;
    updateProgress = 0;
    updateState = 'downloading';
    updateMessage = '新版本 v${info.versionName} 正在后台下载…';
    notifyListeners();
    if (!NativeBridge.supported) {
      updateState = 'failed';
      updateMessage = '当前平台暂不支持应用内更新';
      notifyListeners();
      return;
    }
    final st = await NativeBridge.startUpdateDownload(
      url: info.mirrorUrl,
      fallbackUrl: info.apkUrl,
      fileName: info.fileName,
      versionName: info.versionName,
    );
    _applyUpdateState(st, started: true);
    if (updateState == 'downloading') _startUpdatePolling();
  }

  /// 主动查询一次后台下载进度（App 回到前台时也会调用）。
  Future<void> refreshUpdateStatus() async {
    if (!NativeBridge.supported) return;
    if (availableUpdate == null && updateState == 'idle') return;
    final st = await NativeBridge.getUpdateDownloadStatus();
    _applyUpdateState(st);
  }

  void _applyUpdateState(NativeUpdateState st, {bool started = false}) {
    if (st.downloading) {
      updateState = 'downloading';
      updateProgress = st.progress.clamp(0, 100);
      updateMessage =
          '新版本 v${availableUpdate?.versionName ?? st.versionName ?? ''} 正在后台下载 $updateProgress%';
      notifyListeners();
    } else if (st.downloaded) {
      updateState = 'downloaded';
      updateProgress = 100;
      updatePath = st.path;
      if (availableUpdate == null &&
          st.versionName != null &&
          st.versionName!.isNotEmpty) {
        availableUpdate = AppUpdateInfo(
          versionName: st.versionName!,
          versionCode: 0,
          apkUrl: '',
          notes: '',
        );
      }
      updateMessage =
          '新版本 v${availableUpdate?.versionName ?? st.versionName ?? ''} 已下载完成，可立即安装';
      _updatePollTimer?.cancel();
      _updatePollTimer = null;
      notifyListeners();
    } else if (st.failed || (started && st.status == 'idle')) {
      updateState = 'failed';
      updateMessage = '新版本下载失败，点击重试';
      _updatePollTimer?.cancel();
      _updatePollTimer = null;
      notifyListeners();
    }
  }

  void _startUpdatePolling() {
    _updatePollTimer?.cancel();
    _updatePollTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (!enableAutoRefresh || updateState != 'downloading') return;
      refreshUpdateStatus();
    });
  }

  /// 调起系统安装器安装已下载的新版本。
  Future<String> installUpdate() async {
    if (!NativeBridge.supported) return 'unsupported';
    final status = await NativeBridge.installUpdate();
    if (status == 'needPermission') {
      updateMessage = '请允许「安装未知应用」后返回，再点一次立即安装';
      notifyListeners();
    }
    return status;
  }

  void _startAutoRefresh() {
    if (!enableAutoRefresh || _autoRefreshTimer != null) return;
    _autoRefreshTimer = Timer.periodic(const Duration(minutes: 5), (_) {
      final city = selectedCity;
      if (city != null) refreshCity(city, silent: true);
    });
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    _updateStartTimer?.cancel();
    _updatePollTimer?.cancel();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // 城市与天气
  // ---------------------------------------------------------------------------

  City? get selectedCity =>
      (selectedCityIndex >= 0 && selectedCityIndex < cities.length)
      ? cities[selectedCityIndex]
      : null;

  WeatherData? weatherFor(City city) => _weather[city.key];
  WeatherData? get selectedWeather =>
      selectedCity == null ? null : weatherFor(selectedCity!);
  bool isLoading(City city) => _loading.contains(city.key);
  String? errorFor(City city) => _errors[city.key];

  DateTime? fetchedAtFor(City city) => _weather[city.key]?.fetchedAt;

  /// 是否需要（重新）拉取：无数据、已过期或强制刷新。
  bool needsRefresh(City city, {bool force = false}) {
    if (force) return true;
    final data = _weather[city.key];
    if (data == null) return true;
    return DateTime.now().difference(data.fetchedAt) > staleAfter;
  }

  Future<void> refreshCity(
    City city, {
    bool force = false,
    bool silent = false,
  }) async {
    final key = city.key;
    if (_loading.contains(key)) return;
    if (!force && !needsRefresh(city)) return;
    // 静默刷新时若本会话已经成功拉取过且数据新鲜，则跳过。
    if (silent && _refreshedThisSession.contains(key) && !needsRefresh(city))
      return;

    _loading.add(key);
    _errors.remove(key);
    if (!silent) notifyListeners();
    try {
      final data = await _weatherService.fetchWeather(
        city.latitude,
        city.longitude,
        timezone: city.timezone,
        cityName: city.name,
        admin1: city.admin1,
        isCurrentLocation: city.isCurrentLocation,
      );
      _weather[key] = data;
      _refreshedThisSession.add(key);
      _errors.remove(key);
      await _saveWeatherCache();
      if (selectedCity?.key == key) unawaited(_pushNativeWeather(city));
    } on WeatherException catch (e) {
      _errors[key] = e.message;
    } catch (_) {
      _errors[key] = '获取天气失败，请稍后重试';
    } finally {
      _loading.remove(key);
      notifyListeners();
    }
  }

  Future<void> refreshSelected({
    bool force = false,
    bool silent = false,
  }) async {
    final city = selectedCity;
    if (city != null) await refreshCity(city, force: force, silent: silent);
  }

  Future<void> selectCity(int index) async {
    if (index < 0 || index >= cities.length) return;
    selectedCityIndex = index;
    notifyListeners();
    await _storage.writeJson(Storage.kSelectedCity, selectedCityIndex);
    await refreshCity(cities[index], silent: true);
    unawaited(_pushNativeWeather(cities[index]));
  }

  Future<void> addCity(City city, {bool select = true}) async {
    final existing = cities.indexWhere((c) => c.key == city.key);
    if (existing >= 0) {
      if (select) await selectCity(existing);
      return;
    }
    cities.add(city);
    await _saveCities();
    if (select) {
      selectedCityIndex = cities.length - 1;
      await _storage.writeJson(Storage.kSelectedCity, selectedCityIndex);
    }
    notifyListeners();
    // 不阻塞界面：后台拉取新城市天气。
    unawaited(refreshCity(city, force: true));
  }

  /// 添加或更新“我的位置”（IP 定位）。
  /// 最近一次「使用我的位置」失败的原因（可直接展示给用户，例如未授予定位权限）。
  String? lastLocateError;

  Future<City?> addCurrentLocation() async {
    lastLocateError = null;
    City? located;
    if (settings.preciseLocation) {
      // 系统定位（GPS / 网络位置）：精确到区县，首次会弹出系统定位授权。
      try {
        located = await _geoService.deviceLocation();
      } catch (_) {
        located = null;
      }
      if (located == null) {
        lastLocateError = _geoService.lastError;
        return null;
      }
    } else {
      // IP 粗略定位：只请求用户选中的那个服务，失败直接提示、不回退其他服务。
      try {
        located = await _geoService.ipLocation();
      } catch (_) {
        located = null;
      }
      if (located == null) return null;
    }
    final existingIndex = cities.indexWhere((c) => c.isCurrentLocation);
    if (existingIndex >= 0) {
      final old = cities[existingIndex];
      if (old.key == located.key) {
        // 坐标没变，仅更新名称信息。
        cities[existingIndex] = located;
        await _saveCities();
        notifyListeners();
        return cities[existingIndex];
      }
      // 位置变化：替换旧“我的位置”，并清理旧缓存键。
      _weather.remove(old.key);
      cities[existingIndex] = located;
      if (selectedCityIndex == existingIndex) {
        await _saveCities();
        notifyListeners();
        await refreshCity(located, force: true);
      } else {
        await _saveCities();
        notifyListeners();
        unawaited(refreshCity(located, force: true));
      }
      return located;
    }
    await addCity(located);
    return located;
  }

  Future<void> removeCityAt(int index) async {
    if (index < 0 || index >= cities.length) return;
    final removed = cities.removeAt(index);
    _errors.remove(removed.key);
    if (cities.isEmpty) {
      cities.add(kDefaultCity);
      selectedCityIndex = 0;
    } else if (selectedCityIndex >= cities.length) {
      selectedCityIndex = cities.length - 1;
    } else if (index < selectedCityIndex) {
      selectedCityIndex--;
    } else if (index == selectedCityIndex) {
      selectedCityIndex = selectedCityIndex.clamp(0, cities.length - 1);
    }
    await _saveCities();
    await _storage.writeJson(Storage.kSelectedCity, selectedCityIndex);
    notifyListeners();
    final city = selectedCity;
    if (city != null) await refreshCity(city, silent: true);
    unawaited(_pushNativeWeather());
  }

  Future<void> reorderCities(int oldIndex, int newIndex) async {
    if (oldIndex < 0 || oldIndex >= cities.length) return;
    final target = newIndex.clamp(0, cities.length - 1);
    if (target == oldIndex) return;
    final selected = selectedCity;
    final moved = cities.removeAt(oldIndex);
    cities.insert(target, moved);
    if (selected != null) {
      selectedCityIndex = cities.indexWhere((c) => c.key == selected.key);
    }
    await _saveCities();
    await _storage.writeJson(Storage.kSelectedCity, selectedCityIndex);
    notifyListeners();
  }

  Future<void> _saveCities() async {
    await _storage.writeJson(
      Storage.kCities,
      cities.map((e) => e.toJson()).toList(),
    );
  }

  Future<void> _saveWeatherCache() async {
    final payload = <String, dynamic>{};
    _weather.forEach((key, value) {
      payload[key] = {
        'weather': value.toJson(),
        'fetchedAt': value.fetchedAt.toIso8601String(),
      };
    });
    await _storage.writeJson(Storage.kWeatherCache, payload);
  }

  // ---------------------------------------------------------------------------
  // 设置
  // ---------------------------------------------------------------------------

  Future<void> updateSettings(AppSettings next) async {
    final prev = settings;
    final apiChanged = next.weatherApi != prev.weatherApi;
    settings = next;
    _weatherService.api = next.weatherApi;
    _geoService.ipProvider = next.geoProvider;
    notifyListeners();
    await _storage.writeJson(Storage.kSettings, settings.toJson());
    if (apiChanged) {
      // 切换天气接口后，用新接口重新拉取所有城市（先保留旧数据展示，拉取成功后替换）。
      _refreshedThisSession.clear();
      for (final c in List<City>.from(cities)) {
        unawaited(refreshCity(c, force: true, silent: true));
      }
    }
    // 单位变化会影响通知 / 小组件里的温度展示；常驻服务开关同步启停前台服务。
    // 原生同步不阻塞界面：即使系统暂时无响应，设置本身也已保存并生效。
    unawaited(_pushNativeWeather());
    unawaited(NativeBridge.setBackgroundService(next.backgroundService));
  }

  Future<void> toggleSection(String id) async {
    final hidden = Set<String>.from(settings.hiddenSections);
    if (!hidden.add(id)) hidden.remove(id);
    await updateSettings(settings.copyWith(hiddenSections: hidden));
  }

  // ---------------------------------------------------------------------------
  // 日程
  // ---------------------------------------------------------------------------

  static int _compareEvents(CalendarEvent a, CalendarEvent b) {
    final byDate = a.date.compareTo(b.date);
    if (byDate != 0) return byDate;
    return (a.minutes ?? -1).compareTo(b.minutes ?? -1);
  }

  List<CalendarEvent> eventsOn(DateTime day) {
    final key = dateKey(day);
    final list = events.where((e) => e.date == key).toList()
      ..sort(_compareEvents);
    return list;
  }

  /// 从 [from] 当天起 [days] 天内的日程（按时间升序）。
  List<CalendarEvent> upcomingEvents(DateTime from, {int days = 30}) {
    final start = DateTime(from.year, from.month, from.day);
    final end = start.add(Duration(days: days));
    final list = events.where((e) {
      final d = parseDateKey(e.date);
      return !d.isBefore(start) && d.isBefore(end);
    }).toList()..sort(_compareEvents);
    return list;
  }

  Future<void> addEvent(CalendarEvent event) async {
    events.add(event);
    events.sort(_compareEvents);
    notifyListeners();
    await _saveEvents();
  }

  Future<void> updateEvent(CalendarEvent event) async {
    final i = events.indexWhere((e) => e.id == event.id);
    if (i < 0) return;
    events[i] = event;
    events.sort(_compareEvents);
    notifyListeners();
    await _saveEvents();
  }

  Future<void> deleteEvent(String id) async {
    events.removeWhere((e) => e.id == id);
    notifyListeners();
    await _saveEvents();
  }

  Future<void> _saveEvents() async {
    await _storage.writeJson(
      Storage.kEvents,
      events.map((e) => e.toJson()).toList(),
    );
    // 日程提醒与变更同步：新增 / 修改 / 删除后立即重新登记原生全屏提醒。
    unawaited(_pushEventReminders());
  }

  /// 把「带提醒且尚未到点」的日程同步给 Android 原生调度：到点直接弹出全屏提醒并响铃。
  Future<void> _pushEventReminders() async {
    if (!NativeBridge.supported) return;
    try {
      final now = DateTime.now();
      final payload = <Map<String, dynamic>>[];
      for (final e in events) {
        final at = e.remindAt;
        if (at == null || !at.isAfter(now)) continue;
        final detail = [e.timeLabel, if (e.note.isNotEmpty) e.note].join(' · ');
        payload.add({
          'id': e.id,
          'title': e.title,
          'date': e.date,
          'timeLabel': e.timeLabel,
          'triggerAt': at.millisecondsSinceEpoch,
          'detail': detail,
          'remindLabel': eventRemindLabel(e.remindBefore),
        });
      }
      await NativeBridge.syncEventReminders(jsonEncode(payload));
    } catch (_) {
      // 原生同步失败不影响本地日程数据
    }
  }

  // ---------------------------------------------------------------------------
  // 闹钟
  // ---------------------------------------------------------------------------

  Future<void> saveAlarm(Alarm alarm) async {
    final i = alarms.indexWhere((a) => a.id == alarm.id);
    if (i >= 0) {
      alarms[i] = alarm;
    } else {
      alarms.add(alarm);
    }
    alarms.sort(
      (a, b) => (a.hour * 60 + a.minute).compareTo(b.hour * 60 + b.minute),
    );
    notifyListeners();
    await _saveAlarms();
  }

  Future<void> deleteAlarm(String id) async {
    alarms.removeWhere((a) => a.id == id);
    notifyListeners();
    await _saveAlarms();
  }

  Future<void> _saveAlarms() async {
    await _storage.writeJson(
      Storage.kAlarms,
      alarms.map((e) => e.toJson()).toList(),
    );
    unawaited(_pushNativeAlarms());
  }

  // ---------------------------------------------------------------------------
  // 我的圣诞树
  // ---------------------------------------------------------------------------

  Future<void> saveChristmasTree(ChristmasTreeConfig tree) async {
    christmasTree = tree;
    notifyListeners();
    await _storage.writeJson(Storage.kChristmasTree, tree.toJson());
  }

  Future<void> addChristmasWish(String text) async {
    final tree = christmasTree;
    final t = text.trim();
    if (tree == null || t.isEmpty) return;
    final wish = ChristmasTreeWish(
      id: 'wish-${DateTime.now().microsecondsSinceEpoch}',
      text: t,
      createdAt: DateTime.now(),
    );
    await saveChristmasTree(tree.addWish(wish));
  }

  Future<void> deleteChristmasTree() async {
    christmasTree = null;
    notifyListeners();
    await _storage.writeJson(Storage.kChristmasTree, null);
  }

  // ---------------------------------------------------------------------------
  // 纪念日倒计时
  // ---------------------------------------------------------------------------

  Future<void> saveCountdown(CountdownEvent event) async {
    final i = countdowns.indexWhere((e) => e.id == event.id);
    if (i >= 0) {
      countdowns[i] = event;
    } else {
      countdowns.add(event);
    }
    notifyListeners();
    await _storage.writeJson(
      Storage.kCountdowns,
      countdowns.map((e) => e.toJson()).toList(),
    );
  }

  Future<void> deleteCountdown(String id) async {
    countdowns.removeWhere((e) => e.id == id);
    notifyListeners();
    await _storage.writeJson(
      Storage.kCountdowns,
      countdowns.map((e) => e.toJson()).toList(),
    );
  }

  /// 按距离今天由近到远排序的倒计时副本（不修改原始存储顺序）。
  List<CountdownEvent> sortedCountdowns([DateTime? today]) {
    final t = today ?? DateTime.now();
    return List<CountdownEvent>.from(countdowns)
      ..sort((a, b) => compareCountdowns(a, b, t));
  }

  // ---------------------------------------------------------------------------
  // 世界时钟
  // ---------------------------------------------------------------------------

  bool hasWorldClock(WorldClockCity city) =>
      worldClocks.any((c) => c.id == city.id);

  Future<void> addWorldClock(WorldClockCity city) async {
    if (hasWorldClock(city)) return;
    worldClocks.add(city);
    notifyListeners();
    await _saveWorldClocks();
  }

  Future<void> removeWorldClock(String id) async {
    worldClocks.removeWhere((c) => c.id == id);
    notifyListeners();
    await _saveWorldClocks();
  }

  Future<void> _saveWorldClocks() async {
    await _storage.writeJson(
      Storage.kWorldClocks,
      worldClocks.map((e) => e.toJson()).toList(),
    );
  }

  // ---------------------------------------------------------------------------
  // Android 原生协同：系统闹钟、天气常驻通知与桌面小组件
  // ---------------------------------------------------------------------------

  /// 把当前状态完整推送给原生层：闹钟调度、常驻服务开关、当前城市天气。
  Future<void> pushNativeState() async {
    if (!NativeBridge.supported) return;
    await _pushNativeAlarms();
    await _pushEventReminders();
    await NativeBridge.setBackgroundService(settings.backgroundService);
    await _pushNativeWeather();
  }

  /// 应用回到前台时调用：合并原生响铃界面里的「停止 / 稍后提醒」操作，再重新同步。
  Future<void> syncWithNativeOnResume() async {
    if (!NativeBridge.supported) return;
    if (availableUpdate != null) unawaited(refreshUpdateStatus());
    final ops = await NativeBridge.consumeAlarmChanges();
    if (ops.isNotEmpty) {
      var changed = false;
      for (final op in ops) {
        final id = op['id']?.toString();
        if (id == null) continue;
        final i = alarms.indexWhere((a) => a.id == id);
        if (i < 0) continue;
        final a = alarms[i];
        final kind = op['op']?.toString();
        if (kind == 'snooze') {
          final ms = (op['until'] as num?)?.toInt();
          if (ms == null) continue;
          alarms[i] = a.copyWith(
            enabled: a.isOnce ? false : a.enabled,
            snoozeUntil: DateTime.fromMillisecondsSinceEpoch(ms),
          );
          changed = true;
        } else if (kind == 'stop') {
          alarms[i] = a.copyWith(
            enabled: a.isOnce ? false : a.enabled,
            clearSnooze: true,
          );
          changed = true;
        }
      }
      if (changed) {
        notifyListeners();
        await _storage.writeJson(
          Storage.kAlarms,
          alarms.map((e) => e.toJson()).toList(),
        );
      }
    }
    await pushNativeState();
  }

  Future<void> _pushNativeAlarms() async {
    if (!NativeBridge.supported) return;
    try {
      final payload = alarms
          .map(
            (a) => {
              'id': a.id,
              'hour': a.hour,
              'minute': a.minute,
              'label': a.label,
              'enabled': a.enabled,
              'repeatDays': a.repeatDays.toList()..sort(),
              'snoozeUntil': a.snoozeUntil?.millisecondsSinceEpoch,
              'isOnce': a.isOnce,
            },
          )
          .toList();
      await NativeBridge.syncAlarms(jsonEncode(payload));
    } catch (_) {
      // 原生同步失败不影响本地闹钟数据。
    }
  }

  Future<void> _pushNativeWeather([City? city]) async {
    if (!NativeBridge.supported) return;
    try {
      await _sendNativeWeather(city);
    } catch (_) {
      // 原生同步失败不影响本地天气展示。
    }
  }

  Future<void> _sendNativeWeather(City? city) async {
    final c = city ?? selectedCity;
    if (c == null) return;
    final w = _weather[c.key];
    if (w == null) return;
    final cur = w.current;
    final today = w.today;
    final aqi = w.air?.usAqi;
    final minutely = w.upcomingMinutely();
    final now = w.cityNow();
    final todayDate = DateTime(now.year, now.month, now.day);
    var days = w.daily
        .where(
          (d) => !DateTime(
            d.date.year,
            d.date.month,
            d.date.day,
          ).isBefore(todayDate),
        )
        .take(5)
        .toList();
    if (days.isEmpty) days = w.daily.take(5).toList();
    const weekdays = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
    final dailyPayload = <Map<String, dynamic>>[];
    for (var i = 0; i < days.length; i++) {
      final d = days[i];
      dailyPayload.add({
        'label': i == 0 ? '今天' : weekdays[d.date.weekday - 1],
        'hi': d.tempMax,
        'lo': d.tempMin,
        // 桌面组件与参考图一致，未来几天使用夜间天气图标（月亮）。
        'weatherCode': d.nightCode,
        'isDay': false,
      });
    }
    final hourlyPayload = w.upcomingHours(5).map((h) {
      return <String, dynamic>{
        'label': '${h.time.hour.toString().padLeft(2, '0')}:00',
        'temp': h.temp,
        'weatherCode': h.weatherCode,
        'isDay': h.isDay,
      };
    }).toList();
    final lunarInfo = LunarCalendar.infoFor(now);
    final lunarMonth = lunarInfo.lunarMonth
        .replaceAll('正月', '一月')
        .replaceAll('冬月', '十一月')
        .replaceAll('腊月', '十二月');
    final payload = <String, dynamic>{
      'cityName': c.name,
      'latitude': c.latitude,
      'longitude': c.longitude,
      'temp': cur.temp,
      'apparent': cur.apparentTemp,
      'weatherCode': cur.weatherCode,
      'isDay': cur.isDay,
      'label': weatherCodeLabel(cur.weatherCode),
      'hi': today?.tempMax,
      'lo': today?.tempMin,
      'aqi': aqi,
      'summary': w.minutely.isEmpty
          ? ''
          : WeatherUtils.nowcastSummary(minutely),
      'tempUnit': settings.tempUnit.name,
      'windUnit': settings.windUnit.name,
      'api': settings.weatherApi.id,
      'sourceLabel': settings.weatherApi.label,
      'updatedAt': w.fetchedAt.millisecondsSinceEpoch,
      'timeZone': c.timezone,
      'lunarText': '$lunarMonth${lunarInfo.lunarDay}',
      'daily': dailyPayload,
      'hourly': hourlyPayload,
    };
    await NativeBridge.setWeather(jsonEncode(payload));
  }
}

/// 首次启动、无法 IP 定位时的兜底城市。
const City kDefaultCity = City(
  id: 1816670,
  name: '北京',
  admin1: '北京市',
  country: '中国',
  latitude: 39.9075,
  longitude: 116.39723,
  timezone: 'Asia/Shanghai',
);
