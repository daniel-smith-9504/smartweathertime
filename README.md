# 晴时 · SmartWeatherTime

**天气 · 日历 · 时钟，三合一的 Flutter 应用。** 天气模块参考 [Breezy Weather](https://github.com/breezy-weather/breezy-weather) 的 Material 3 Expressive 设计语言：随天气与昼夜变化的天空渐变主视觉、自绘天气图标与图表、可自由开关的主页卡片流；日历内置农历 / 节气 / 节日与日程管理；时钟提供世界时钟、秒表、计时器和闹钟。

应用基于 **Flutter 3.50（Dart 3.14）** 开发，一套代码同时面向 Android、iOS、Web 与桌面端。

---

## ✨ 功能亮点

### 🌤 天气（Breezy 风格）

- **天空渐变主视觉**：背景随天气现象、昼夜与空气质量动态变化；展示当前城市、更新时间、大号温度、天气文案、高低温与体感温度。
- **玻璃胶囊速览**：体感温度、风速、湿度、紫外线四项关键指标一眼可得。
- **分钟级降水**：逐 15 分钟降水柱状图，自动生成「约 XX 分钟后开始下…／转弱或停止」摘要。
- **24 小时预报**：温度、降水概率、风速三项指标可切换的平滑折线图，逐小时天气图标。
- **7 天预报**：高低温范围曲线图，点击任意一天打开详情面板（天气、温度范围、降水、风速、紫外线、日出日落）。
- **空气质量**：US AQI 仪表与等级，以及 PM2.5 / PM10 / O₃ / NO₂ / SO₂ / CO 六项污染物。
- **日出日落与月相**：自绘弧形轨迹与当前太阳位置，附带月相名称与月面照亮比例。
- **详细指标与生活建议**：体感、气压、能见度、露点、阵风、云量、降水、紫外线等 8 项指标；穿衣、雨伞、运动、晾晒、防晒、空气 6 类生活建议。
- **多城市管理**：搜索防抖 + 热门城市快捷添加；支持定位当前城市、删除、长按拖拽排序。
- **可定制设置**：主题（跟随系统 / 浅色 / 深色）、温度（°C / °F）、风速（km/h、m/s、mph）、气压（hPa、mmHg、inHg）、时间格式（24 / 12 小时）、主页 7 个卡片的显示开关。

### 📅 日历

- 月视图（周一开头），左右切换月份、横向滑动翻月、点击年月快速选择、一键回到今天。
- 每个日期格子内置 **农历、二十四节气、公历/农历节日** 标签（冬至、平安夜、圣诞节、元旦……）与日程圆点。
- 选中日期详情：农历、干支生肖、星座、距下一个节气的倒计时、传统**宜忌**。
- 当日日程增删改：标题、全天开关、时间选择、8 种颜色标签、备注；删除后提供**撤销**。
- 「X 月日程」一览，本月安排一目了然。

### 🕰 时钟

- **世界时钟**：本地大表盘 + 已添加城市卡片（日期、时刻、时差、昼夜），默认预置东京 / 伦敦 / 纽约，可搜索全球主要城市添加、移除。
- **秒表**：开始 / 暂停 / 继续、计次（单圈与总计自动标注最快 / 最慢圈）、重置。
- **计时器**：1 / 3 / 5 / 10 / 15 / 25 / 45 分钟与 1 小时预设，自定义 ±1 分钟，圆环进度，暂停 / 继续 / 加 1 分钟 / 取消。
- **闹钟**：仅一次、工作日、每天、周末或自选星期；时间选择对话框、备注标签、开关；支持稍后提醒（5 分钟）。

### 🎨 设计

- Material 3 Expressive：大圆角卡片、胶囊分段按钮（`PillTabs`）、大字号温度层级、自绘 `CustomPainter` 图表。
- 玻璃拟态（`GlassPill` / `GlassIconButton`）叠加在天空渐变之上。
- 完整深色模式：天空渐变、卡片、图表与图标均有夜间与暗色配色。
- 宽屏适配：窗口宽度大于 620 时以 520 宽的居中手机画框呈现，保证桌面 / Web 上的观感一致。

---

## 📸 界面预览

> 截图来自 Web Release 构建（Chromium，430×932 @2x），完整原图见 [`docs/screenshots/`](docs/screenshots/)。

### 天气 · 日间

| 主页（日间晴） | 向下滚动 · 24 小时与 7 天 | 24 小时 · 温度 |
| --- | --- | --- |
| <img src="docs/screenshots/weather-day.png" width="240" /> | <img src="docs/screenshots/weather-day-hourly.png" width="240" /> | <img src="docs/screenshots/weather-hourly.png" width="240" /> |
| **24 小时 · 降水概率** | **24 小时 · 风速** | **7 天预报** |
| <img src="docs/screenshots/weather-hourly-rain.png" width="240" /> | <img src="docs/screenshots/weather-hourly-wind.png" width="240" /> | <img src="docs/screenshots/weather-day-week.png" width="240" /> |
| **7 天与空气质量** | **日出日落与月相** | **详细指标** |
| <img src="docs/screenshots/weather-week-air.png" width="240" /> | <img src="docs/screenshots/weather-sunrise.png" width="240" /> | <img src="docs/screenshots/weather-details.png" width="240" /> |
| **生活建议** | **夜间主页** | **夜间 · 卡片** |
| <img src="docs/screenshots/weather-advice.png" width="240" /> | <img src="docs/screenshots/weather-night.png" width="240" /> | <img src="docs/screenshots/weather-cards-dark.png" width="240" /> |

### 天气 · 城市与设置

| 城市管理 | 搜索城市 | 设置 |
| --- | --- | --- |
| <img src="docs/screenshots/cities.png" width="240" /> | <img src="docs/screenshots/cities-search.png" width="240" /> | <img src="docs/screenshots/settings.png" width="240" /> |
| **夜间 · 主页** | **设置 · 深色** | **夜间 · 世界时钟** |
| <img src="docs/screenshots/weather-night-dark.png" width="240" /> | <img src="docs/screenshots/settings-dark.png" width="240" /> | <img src="docs/screenshots/clock-world-dark.png" width="240" /> |

### 日历

| 月视图与选中日详情 | 本月日程一览 | 添加 / 编辑日程 |
| --- | --- | --- |
| <img src="docs/screenshots/calendar.png" width="240" /> | <img src="docs/screenshots/calendar-events.png" width="240" /> | <img src="docs/screenshots/calendar-event-editor.png" width="240" /> |
| **年月选择** | **日历 · 深色** | |
| <img src="docs/screenshots/calendar-month-picker.png" width="240" /> | <img src="docs/screenshots/calendar-dark.png" width="240" /> | |

### 时钟

| 世界时钟 | 添加城市后 | 添加世界时钟 |
| --- | --- | --- |
| <img src="docs/screenshots/clock-world.png" width="240" /> | <img src="docs/screenshots/clock-world-4.png" width="240" /> | <img src="docs/screenshots/clock-world-add.png" width="240" /> |
| **秒表（计次 / 最快最慢圈）** | **计时器 · 待机预设** | **计时器 · 运行中** |
| <img src="docs/screenshots/clock-stopwatch.png" width="240" /> | <img src="docs/screenshots/clock-timer-idle.png" width="240" /> | <img src="docs/screenshots/clock-timer.png" width="240" /> |
| **闹钟 · 空状态** | **闹钟 · 编辑弹层** | **时间选择对话框** |
| <img src="docs/screenshots/clock-alarm-empty.png" width="240" /> | <img src="docs/screenshots/clock-alarm-editor.png" width="240" /> | <img src="docs/screenshots/clock-time-picker.png" width="240" /> |
| **闹钟 · 已保存** | | |
| <img src="docs/screenshots/clock-alarm.png" width="240" /> | | |

---

## 🚀 快速开始

环境要求：Flutter **3.50+**（Dart 3.14+）。本项目使用 Flutter 3.50 的 Material 库（`material_ui` 包）。

```bash
git clone https://github.com/daniel-smith-9504/smartweathertime.git
cd smartweathertime
flutter pub get

# 在浏览器中运行（推荐，无需 Android SDK / Xcode）
flutter run -d chrome

# 在已连接的 Android / iOS 设备或模拟器上运行
flutter run

# 在桌面端（Linux 需 GTK 开发库，macOS / Windows 同理）
flutter run -d linux
```

### 构建发布版

```bash
# Web（<base href="/"> 方便部署到任意静态服务器子路径根）
flutter build web --release --base-href /

# Android APK（需要 Android SDK）
flutter build apk --release

# iOS（需要 macOS + Xcode）
flutter build ios --release
```

Web 构建产物位于 `build/web/`，可直接用任意静态服务器托管：

```bash
python3 -m http.server 8765 --directory build/web
# 打开 http://127.0.0.1:8765/
```

### 静态检查与测试

```bash
flutter analyze   # 0 issues
flutter test      # 99 个单元测试与组件冒烟测试
```

---

## 🗂 项目结构

```
lib/
├── main.dart                 # 入口：时区数据初始化、绑定 AppScope 与根组件
├── app.dart                  # MaterialApp、亮/暗主题、宽屏手机画框适配
├── core/
│   ├── theme.dart            # 天空配色（按天气/昼夜/空气质量取色）与 ThemeData
│   ├── formatters.dart       # 温度、风速、气压、时间、日期的本地化格式化
│   ├── weather_utils.dart    # WMO 天气码、蒲福风级、AQI/UV 分级、月相、分钟级降水摘要、生活建议
│   └── lunar_utils.dart      # 农历、节气、节日、干支生肖、星座、宜忌
├── models/
│   ├── weather.dart          # WeatherData / CurrentWeather / HourlyPoint / DailyPoint / MinutelyPoint / AirQuality
│   ├── city.dart             # 城市（缓存键按坐标三位小数）
│   ├── app_settings.dart     # 单位、主题、隐藏卡片等设置
│   ├── calendar_event.dart   # 日程
│   ├── alarm.dart            # 闹钟（重复规则、稍后提醒、shouldRing 判定）
│   └── world_clock_city.dart # 预置全球城市表
├── services/
│   ├── weather_service.dart  # Open-Meteo 预报 + 空气质量（并行请求、错误文案归一）
│   ├── geo_service.dart      # 城市搜索（地理编码）与 IP 定位
│   └── storage.dart          # SharedPreferences 持久化封装（JSON 读写容错）
├── state/
│   ├── app_state.dart        # ChangeNotifier：城市/天气缓存/设置/日程/闹钟/世界时钟
│   └── app_scope.dart        # InheritedNotifier，向整棵树暴露 AppState
├── widgets/
│   ├── sky_background.dart   # 天空渐变背景与配色
│   ├── weather_icon.dart     # 自绘天气图标（日/夜/云/雨/雪/雷/雾…）与插画
│   ├── charts.dart           # 分钟级降水柱图、小时折线图、7 天范围图、AQI 仪表、日出弧线
│   ├── common.dart           # BreezyCard、PillTabs、GlassPill、SectionTitle 等通用组件
│   ├── analog_clock.dart     # 自绘模拟表盘
│   └── clock_ticker.dart     # 按整秒对齐的 ClockBuilder
└── screens/
    ├── home_shell.dart       # 底部导航：天气 / 日历 / 时钟（IndexedStack 保持各页状态）
    ├── weather/              # weather_page、weather_cards、cities_page、settings_page
    ├── calendar/             # calendar_page、event_editor_sheet
    └── clock/                # clock_page、world_clock_view、stopwatch_view、timer_view、alarm_view
test/
├── helpers.dart              # 示例天气数据、离线 http 客户端、FakeWeatherService / FakeGeoService
├── models_test.dart          # 模型序列化、缓存键、闹钟响铃判定
├── formatters_test.dart      # 各类单位与日期格式化
├── weather_utils_test.dart   # 风级、AQI、月相、降水摘要、生活建议
├── lunar_utils_test.dart     # 农历、节气、节日、宜忌
├── services_test.dart        # MockClient 驱动的接口解析与容错
├── app_state_test.dart       # 状态管理：初始化、城市增删排序、刷新失败回退、日程/闹钟/世界时钟
└── widget_test.dart          # 组件冒烟：三页渲染、错误态重试、深色主题、新建日程与闹钟
```

### 状态与数据流

- 单一 `AppState`（`ChangeNotifier`）持有全部业务状态，通过 `AppScope.of(context)` 读取；UI 只调用其方法，不直接触网。
- 启动时从 `SharedPreferences` 恢复设置、城市、天气缓存、日程、闹钟与世界时钟；无城市时先尝试 IP 定位，失败回退默认城市**北京**。
- 天气数据优先展示本地缓存（10 分钟内视为新鲜），后台静默刷新，成功后写回缓存；刷新失败保留旧数据并记录错误文案。应用在前台时每 5 分钟自动刷新当前城市。
- 切换单位 / 主题等设置即时生效并持久化。

---

## 🌐 数据来源

| 用途 | 服务 | 说明 |
| --- | --- | --- |
| 天气预报 | [Open-Meteo Forecast API](https://open-meteo.com/en/docs) | 当前、逐小时（48h）、逐日（7d）、分钟级降水（15 分钟 × 12），无需 API Key |
| 空气质量 | [Open-Meteo Air Quality API](https://open-meteo.com/en/docs/air-quality-api) | US AQI 与六项污染物，无需 API Key；失败时不阻塞天气预报展示 |
| 城市搜索 | [Open-Meteo Geocoding API](https://open-meteo.com/en/docs/geocoding-api) | 中文城市名搜索；热门城市列表内置于应用 |
| IP 定位 | [ipwho.is](https://ipwho.is/) → [ipapi.co](https://ipapi.co/) 回退 | 仅用于获取大致城市与坐标 |
| 农历 / 节气 | [`lunar`](https://pub.dev/packages/lunar)（Dart 包） | 本地计算，无网络请求 |
| 时区 | [`timezone`](https://pub.dev/packages/timezone)（IANA 时区库） | 本地计算世界时钟 |

Open-Meteo 数据采用 [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) 许可，使用本应用时请保留对 Open-Meteo 的署名。

---

## 🔒 隐私说明

- **天气、空气质量、城市搜索**请求只发送所选城市的经纬度或搜索关键词至 Open-Meteo，不含任何账号或设备标识。
- **IP 定位**仅在首次启动或用户主动点击「使用我的位置」时请求一次，用于获取粗略城市；不采集 GPS 精确位置。
- 设置、城市列表、日程、闹钟、世界时钟与最近的天气缓存**全部保存在本机**（Web 为浏览器 `localStorage`，移动端为应用私有存储），不经过任何自有服务器，卸载或清除站点数据即全部删除。
- 应用**没有**埋点、广告、统计或第三方 SDK；网络请求仅限上表所列服务。

---

## ⚠️ 已知限制

- **闹钟仅在应用处于打开状态时生效**：受限于纯 Flutter 跨平台能力与 Web 平台限制，应用退到后台或被关闭后不会响铃（界面内已有提示）。来电/消息等系统级闹钟能力需要接入原生插件（如 Android `AlarmManager`、iOS `UNUserNotificationCenter`）。
- **IP 定位为粗略定位**：依赖第三方服务可用性；在部分网络环境（如跨域受限的浏览器或服务限流）下会失败并自动回退到北京，同时以 SnackBar 提示，不会影响其他功能。
- **逐小时预报最多请求 48 小时、未来 7 天**，缓存 10 分钟后视为过期。
- 月相采用平均朔望月推算，月龄与真实值存在 ±0.5 天左右的偏差，用于展示名称与照明比例足够。
- 分钟级降水为 15 分钟粒度的短临预报，与所有短临预报一样存在不确定性，仅供参考。
- 部分中文城市名由 Open-Meteo 地理编码返回，个别境外城市可能为繁体译名（如「倫敦」）。
- 当前仓库仅在 Web（Chromium）与自动化测试上完成了完整验证；Android / iOS / 桌面端工程已配置应用名与图标，但未在真机或对应 SDK 上实际打包验证。
- 天气与空气质量数据仅供参考，不构成出行或健康决策的唯一依据。

---

## 📄 许可

应用源码以 MIT 许可开源。第三方数据与依赖遵循各自许可：Open-Meteo（CC BY 4.0）、`lunar`、`timezone`、`http`、`shared_preferences`、`intl`、`material_ui`、`cupertino_icons`。