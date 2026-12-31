# 晴时 · SmartWeatherTime

**天气 · 日历 · 时钟，三合一的 Flutter 应用。** 天气模块参考 [Breezy Weather](https://github.com/breezy-weather/breezy-weather) 的 Material 3 Expressive 设计语言：随天气与昼夜变化的天空渐变主视觉、自绘天气图标与图表、可自由开关的主页卡片流；日历内置农历 / 节气 / 节日与日程管理；时钟提供世界时钟、秒表、计时器和闹钟。

在 Android 上（v1.1.0 新增），晴时进一步接入了系统级后台能力：**锁屏 / 后台也能响的系统闹钟**、参考 Breezy Weather 的**天气常驻通知**与 **4×2 桌面小组件**，并内置一套类似 [Don't kill my app!](https://dontkillmyapp.com) 的**后台运行保护引导页**，帮助用户在小米、华为、OPPO、vivo、三星等厂商系统里给应用放行。

**v1.15.2：细节修复与更稳的边界处理。** 修复闹钟卡片在长标签、长铃声名和 320dp 小屏下文字挤压溢出；闹钟本地数据增加时间范围校验与非法重复日过滤；删除城市时同步清理对应天气缓存与在途请求结果；日期差与未来日程计算改为按日历日相减，避免夏令时切换日少算一天；计时器「加 1 分钟」不再突破 3 小时上限；世界时钟添加城市弹层中的时间改为实时走时；新增天气详情 11 个分类在 320×568 的布局冒烟测试。

**v1.15.1：320dp 超窄屏适配。** 进一步收紧小屏布局：修复湿度卡片与月亮卡片在 320dp 宽下的溢出，天气详情页今日 / 夜间温度块自动缩小字号与图标，日历月份标题、日程编辑颜色标签、秒表操作按钮行与闹钟编辑星期圆点按可用宽度自适应；小屏全页面冒烟测试同时覆盖 320×568 与 360×640 两种尺寸。

**v1.15.0：稳定性与体验打磨。** 修复手动「检查更新」在断网 / 代理异常时误报「已是最新版本」，现在会明确提示检查失败，代理返回错误页时自动回退 GitHub 直连；日历页在跨过午夜或从后台回到前台时自动校准“今天”与今日诗句；修复城市搜索旧请求覆盖新关键词、拖拽排序列表 key 不稳定；本地日程 / 闹钟 / 世界时钟出现损坏条目时只跳过该条，不再影响启动；修复 360dp 小屏上紫外线与太阳卡片文字溢出；清理全部 40 条静态分析告警并新增 360×640 小屏全页面冒烟测试。

**v1.14.0：移除圣诞树、跨年与生日 / 纪念日倒计时模块。** 日历页不再显示「纪念日倒计时」入口，圣诞树、跨年摩天轮、生日 / 纪念日倒计时相关页面、模型、预置项与云端接入全部删除；保留默认 **Open-Meteo** 天气源、日历「今日诗句 / 今日宜」、闹钟自定义铃音、Breezy Weather 风格天气常驻通知与桌面小组件等其余功能。

**v1.11.0：天气模块按 Breezy Weather 全面对齐。** 新增**天气预警**（中国天气源解析 `alerts`，主页预警卡片 + 可滚动预警详情）、**花粉**（Open-Meteo 逐小时 6 种花粉预报、Breezy 同款浓度阈值与 0–100 指数、主页花粉卡片 + 花粉详情）、**能见度**与**云量**详情图表（逐小时曲线、当日最高 / 最低 / 均值、日照时长与 Breezy 同款等级阈值）；空气质量新增逐小时污染物趋势与所选日期日均，气压详情改用逐小时曲线，湿度详情跟随所选日期；主页指标卡片扩展为 Breezy 默认 10 项（降水、风况、空气质量、花粉、湿度、紫外线、能见度、气压、太阳、月亮），并独立出分钟级降水卡片；Open-Meteo 请求扩展为 16 天并补齐 Breezy 同款逐小时（阵风、气压、降雨 / 阵雨 / 降雪）与逐日指标（湿度、露点、气压、云量、能见度的均值 / 最高 / 最低及日照时长）；详情页右下角目录扩展为 11 项：天气情况、风况、空气质量、花粉、紫外线、降水量、相对湿度、气压、云量、能见度、日月升落（自动按数据源能力隐藏无数据图表）。

**v1.10.0：日历补全节日与纪念日；计时器支持按秒设置；桌面 4×2 小组件按 Breezy `ClockDayWeek` 卡片一比一重做。** 日历接入 `lunar` 包内置的百余个公历 / 农历非正式节日与纪念日，并补充 **12 月 18 日改革开放纪念日**、国家宪法日、南京大屠杀死难者国家公祭日、烈士纪念日、抗战胜利纪念日、澳门回归纪念日等；月历格子显示短标签，选中日期卡片列出完整名称。小组件改为白色大圆角卡片：左侧大时钟、右上当前天气图标、第二行「日期周几 + 农历 · 城市 当前温度」，下方 5 列展示今天起未来 5 天的周几、Breezy 夜间天气图标与高低温，点击卡片打开应用。计时器预设加入 30 秒，自定义时长可分别增减分与秒（精确到 1 秒，最长 3 小时）。

**v1.9.0：新增应用内自动检查更新。** APK 不再存进 Git 仓库，统一发布到 [GitHub Releases](https://github.com/daniel-smith-9504/smartweathertime/releases)；仓库根目录的 [`version.json`](version.json) 记录最新版本号、安装包地址与更新说明。应用每次进入时只通过 [GH-Proxy.com](https://gh-proxy.com) 镜像读取一次版本清单，发现新版本仅在顶部弹出一条小提示；是否更新由用户决定，点击「更新」后才在后台经镜像下载 Releases 里的 APK，下载完成后点「安装」即可升级，关闭提示后本次启动不再打扰。设置页也可手动检查更新。

**v1.8.3：去掉 IP 定位服务与系统通知里的说明小字，默认天气接口改为中国天气。**

**v1.8.2：设置页去掉数据源说明小字与接口地址，修复切换华氏度后主页大温度单位仍显示 °C 的问题。**

**v1.8.1：修正验收问题——无数据一律显示「无可用数据」、修复太阳 / 月亮 / 紫外线卡片显示、补齐体感温度与实测温度的区分。**

**v1.8.0：按 Breezy Weather 录屏重做视觉与动效，全程丝滑动画。** 主页对齐录屏：汉堡菜单 + 定位城市 + 编辑/更多顶栏、居中大温度与「体感温度 / 晚间 · 白天」、Breezy 深色「每日预报」横向日期条（5 列可见、15 天可横滑，高低温双曲线 + 标准值虚线 + 夜间图标，天气情况 / 体感温度胶囊切换）、带两小时降水提示的「逐小时预报」（天气情况 / 风况 / 体感温度）、2 列 Material 3 Expressive 指标卡片（风况罗盘、AQI 圆环、湿度波浪液体、气压环形、紫外线花瓣、太阳/月亮弧线，均带按压回弹与入场数值/弧线动画）。详情页改为视频同款交互：固定日期条（农历 + 青色滑动下划线）+ 按天左右滑动的 Pager、右下角方形 FAB 展开交错回弹的 5 项胶囊目录（点击即切换单图表并带淡入上滑过渡）、逐小时曲线可按住拖动白色竖线圆点查看时刻温度；新增风况（蒲福风级表）、空气质量（AQI 六级表 + 污染物切换）、降水量、日月升落（双弧星历图）、相对湿度 / 露点、气压、紫外线指数等详情图表，均可从主页指标卡片点入；页面进入/返回使用淡入 + 上滑 + 缩放转场。

**v1.6.1：完整展示 15 天预报。** 修复「接口返回 15 天、界面却只显示 7 天」的问题：多日预报不再写死截断为 7 天，超过 7 天时自动改为纵向列表（日期、天气、降水概率、高低温区间条，点击查看单日详情），15 天全部可滚动查看；Open-Meteo 的 `forecast_days` 同步从 7 天提高到 15 天，两源均展示完整 15 天预报。

**v1.6.0：中国天气按 Breezy Weather 实现。** 「中国天气」参考开源项目 [Breezy Weather](https://github.com/breezy-weather/breezy-weather) 的 China 数据源（小米天气接口 `weatherapi.market.xiaomi.com/wtr-v3/`，数据来自北京天气 / 彩云天气 / 中国环境监测总站）：按经纬度解析 `weathercn` 城市代码（搜索兜底并缓存），提供实况、逐小时、15 天预报、2 小时分钟级降水、中国标准 AQI 与日出日落，内置公开 appKey 无需自行申请。天气源精简为 **Open-Meteo / 中国天气** 两个，定位精简为 **系统定位 + ipwho.is / ip.sb**；旧版选择的 wttr.in、MET Norway、GeoJS、ipinfo.io、ipapi.is 自动回退默认值，旧「中国天气网」自动迁移为「中国天气」。

**v1.3.0：定位更准、中文城市更好搜。** 「使用我的位置」默认优先调用系统 GPS / 网络定位（精确到区县），再用 BigDataCloud 逆地理编码转成中文地名（如山西 → 临汾 → 霍州）；中文搜索无结果时自动转拼音重试（搜「霍州」也能命中），仍可一键切回 IP 定位。

**v1.4.0：到点直接全屏弹出。** 闹钟、计时器、日程提醒统一交给系统 `AlarmManager` 调度：即使应用在后台或已划掉，到点也会**直接弹出全屏界面并响铃**，不再只是发一条通知等用户点开；新增「到点提醒」（准时 / 提前 5 / 15 / 30 分钟 / 提前 1 小时 / 不提醒）与「后台弹出界面（显示在其他应用上层）」放行引导。

应用基于 **Flutter 3.50（Dart 3.14）** 开发，一套代码同时面向 Android、iOS、Web 与桌面端（原生后台能力仅 Android 生效，其他平台自动降级为纯 Flutter 实现）。

---

## ✨ 功能亮点

### 🌤 天气（Breezy 风格）

- **天空渐变主视觉（v1.8.0）**：背景随天气现象、昼夜与空气质量动态变化，并叠放超大半透明动态天气图标；顶栏为汉堡菜单、定位靶心 + 城市名、编辑与更多按钮，下方是「x 分钟前」更新时间；居中显示天气文案、超大温度 + °C、体感温度与「晚间 / 白天」温度。
- **每日预报横向日期条（v1.8.0）**：Breezy 深色圆角卡片，胶囊切换「天气情况 / 体感温度」；默认 5 列可见、最多 16 天（中国天气 15 天）可惯性横滑；白天 / 夜间天气图标、高低温双曲线与数值标签、固定右侧的「标准值」虚线与标签；点击任意一天进入详情页。
- **逐小时预报（v1.8.0）**：胶囊切换「天气情况 / 风况 / 体感温度」，逐小时图标 + 平滑曲线，支持弹性横滑；分钟级降水独立为单独的卡片（v1.11.0）。
- **天气预警（v1.11.0）**：中国天气源解析 `alerts`，主页顶部显示 Breezy 风格预警卡片（蓝 / 黄 / 橙 / 红四级配色），点击查看预警发布单位、标题、时间与完整详情。
- **Material 3 Expressive 指标卡片（v1.11.0）**：2 列布局、顺序对齐 Breezy 默认卡片——降水量、风况罗盘（扇形渐变 + 来风方向）、空气质量圆环（AQI 弧线 + 等级）、花粉圆环（主要花粉 + 等级，数据源支持时显示）、相对湿度波浪液体卡片（露点）、紫外线花瓣卡片（弧排彩色圆点）、能见度（进度条 + 等级）、气压环形、太阳 / 月亮弧线卡片；全部带按压缩放回弹与数值 / 弧线入场动画，点击进入对应详情图表。
- **「天气情况」详情页（v1.8.0 重做）**：视频同款交互——顶部返回 + 居中标题、固定横向日期条（周几 / 日期 / 农历 + 青色滑动下划线）、按天左右滑动的 Pager；昼 / 夜天气与温度、偏差、逐小时图标与可按住拖动查看的白色竖线 + 圆点 + 时间温度气泡、实际温度 / 体感温度胶囊、供热度日、降水概率；右下角方形 FAB 展开 11 项可滚动胶囊目录（天气情况 / 风况 / 空气质量 / 花粉 / 紫外线 / 降水量 / 相对湿度 / 气压 / 云量 / 能见度 / 日月升落，交错回弹动画，按数据源能力自动隐藏无数据项），点击直接切换单图表（淡入 + 上滑 + 缩放过渡）。
- **更多详情图表（v1.11.0 对齐 Breezy）**：风况（昼 / 夜最大风速、阵风曲线、「关于风速和阵风」、蒲福风级彩色点等级表并高亮当前风级）；空气质量（AQI 仪表、7 项污染物胶囊切换、**逐小时污染物趋势图**、AQI 说明与六级等级表并高亮当前等级；非今天用逐小时日均）；**花粉**（主要花粉、6 种花粉浓度 / 等级网格、花粉指数等级表，分级阈值与 Breezy `PollenIndex` 一致）；降水量（总降水量、逐小时柱状图、昼 / 夜降水概率与详情）；日月升落（太阳 / 月亮双弧星历图、太阳与月亮升落时间、月相与说明）；相对湿度（露点、逐小时湿度 / 露点曲线，跟随所选日期）；气压（环形仪表、**逐小时气压曲线**、海拔估算）；**云量**（当日均值 / 最高 / 最低、逐小时曲线、日照时长、说明与五级云量等级表）；**能见度**（当日均值 / 最高 / 最低、逐小时曲线、说明与六级能见度等级表）；紫外线指数（UV 弧排等级点、五级等级表）。
- **分钟级降水卡片（v1.11.0 独立）**：可开关，带 Breezy 风格柱状趋势与「未来两小时不会下雪…」「约 XX 分钟后开始下…」等提示。
- **多日预报（最多 16 天）**：Open-Meteo 请求 16 天（v1.11.0，对齐 Breezy 默认天数），中国天气请求 15 天，全部在「每日预报」横向日期条中滑动查看。
- **空气质量与花粉（v1.11.0）**：US AQI 仪表与 Breezy 六级 AQI 体系（极好 / 一般 / 差 / 不健康 / 很不健康 / 危险），PM2.5 / PM10 / O₃ / NO₂ / SO₂ / CO 六项污染物及逐小时趋势；Open-Meteo 额外请求逐小时空气质量与 6 种花粉（桤木、桦树、禾本科、蒿属、橄榄、豚草），每日取逐小时最大值并按 Breezy 阈值换算 0–100 指数。
- **日出日落与月相**：自绘弧形轨迹与太阳 / 月亮标记，附带月相名称、月出月落近似时间与照亮比例。
- **详细指标与生活建议**：湿度、露点、气压、紫外线、能见度、阵风、云量、降水等指标；穿衣、雨伞、运动、晾晒、防晒、空气 6 类生活建议。
- **多城市管理**：搜索防抖 + 热门城市快捷添加；支持定位当前城市、删除、长按拖拽排序。
- **可定制设置**：主题（跟随系统 / 浅色 / 深色）、温度（°C / °F）、风速（km/h、m/s、mph）、气压（hPa、mmHg、inHg）、时间格式（24 / 12 小时）、主页各类卡片的显示开关。
- **可自选数据源（v1.6.0）**：天气接口只保留 **Open-Meteo**（默认，全球覆盖，v1.11.0 起 16 天预报，含逐小时空气质量、花粉与分钟级降水）与 **中国天气**（参考 Breezy Weather 的 China 数据源，国内首选，15 天预报）；切换后立即用新接口重新拉取全部城市，主页顶部与底部的数据来源标注同步更新。
- **中国天气（v1.6.0，Breezy China 实现 · 小米天气接口）**：与 Breezy Weather 的 `ChinaService` 同流程——先用经纬度请求 `location/city/geo` 解析 `weathercn:xxxxxxxxx` 城市代码（查不到时用城市名 `location/city/search` 兜底、自动去掉「市 / 省」等行政后缀并缓存）；再请求 `weather/all`（`days=15`、`isLocated` 区分定位城市 / 收藏城市、内置公开 `appKey` 与 `sign`）解析实况、逐小时（约 24 小时）、15 天预报、日出日落、紫外线、风速风向、中国标准 AQI 与 PM2.5 / PM10 / O₃ / NO₂ / SO₂ / CO（CO 由 mg/m³ 换算为 μg/m³）；同时解析 `alerts` 天气预警（v1.11.0）并在主页展示；另外单独请求 `weather/xm/forecast/minutely` 获取未来 2 小时逐分钟降水并聚合为 15 分钟一档（失败只隐藏分钟级卡片，不影响主预报）。覆盖中国大陆城市，全球其他地区请选 Open-Meteo。
- **按所选服务定位**：默认优先系统定位（GPS / 网络 + BigDataCloud 逆地理中文化）；关闭或不可用时使用所选的 IP 定位服务，仅保留 **ipwho.is**（默认，中文城市名）与 **ip.sb** 两个选项，只请求所选服务、失败直接提示，不会偷偷回退到其他接口。
- **精确到区县的定位（v1.3.0）**：默认开启「优先使用系统定位」，通过系统定位（GPS / 网络）拿到经纬度后交给 BigDataCloud 免费逆地理编码，输出中文省 / 市 / 县级地名（县级市、县、旗优先显示，如「霍州」；直辖市等无县级单位的显示为「北京」）。关闭开关则退回所选 IP 定位服务。
- **中文城市搜索（v1.3.0）**：Open-Meteo 地理编码对部分中文县级市无结果，此时自动用拼音重试（「霍州」→ `huozhou`），命中后仍以中文名展示，并保留省 / 市 / 国家信息。

### 📅 日历

- 月视图（周一开头），左右切换月份、横向滑动翻月、点击年月快速选择、一键回到今天。
- 每个日期格子内置 **农历、二十四节气、公历/农历节日与纪念日** 标签（v1.10.0 补全：改革开放纪念日、国家宪法日、国家公祭日、烈士纪念日、抗战胜利纪念日、国际博物馆日、全国生态日、世界读书日、母亲节 / 父亲节、感恩节等百余个条目）与日程圆点；长名称在格子中显示短标签。
- **今日诗句与今日宜（v1.12.0）**：根据当天节气（24 节气）、传统节日（春节 / 元宵 / 端午 / 七夕 / 中秋 / 重阳 / 除夕 / 腊八等）或当季时令自动展示诗句、作者与出处，并结合传统宜忌给出「今日宜」事项。
- 选中日期详情：农历、干支生肖、星座、距下一个节气的倒计时、完整的节日与纪念日标签、传统**宜忌**。
- 当日日程增删改：标题、全天开关、时间选择、8 种颜色标签、备注；删除后提供**撤销**。
- 「X 月日程」一览，本月安排一目了然。

### 🕰 时钟

- **世界时钟**：本地大表盘 + 已添加城市卡片（日期、时刻、时差、昼夜），默认预置东京 / 伦敦 / 纽约，可搜索全球主要城市添加、移除。
- **秒表**：开始 / 暂停 / 继续、计次（单圈与总计自动标注最快 / 最慢圈）、重置。
- **计时器**：30 秒、1 / 3 / 5 / 10 / 15 / 25 / 45 分钟与 1 小时预设；自定义时长（v1.10.0）可分别增减分与秒，精确到 1 秒，最长 3 小时；圆环进度，暂停 / 继续 / 加 1 分钟 / 取消。
- **闹钟**：仅一次、工作日、每天、周末或自选星期；时间选择对话框、备注标签、开关；支持稍后提醒（5 分钟）。
- **自定义闹钟铃音（v1.12.0）**：编辑闹钟时可选「系统默认铃声」、通过系统文件选择器选择本地音频，或直接点击「自己录音」录制一段铃声；支持试听、恢复默认铃声。音频保存在应用私有目录，到点响铃时循环播放所选音频。
- **Android 系统闹钟（v1.1.0）**：闹钟交给系统 `AlarmManager`（`setAlarmClock`）调度，锁屏、退到后台、划掉界面后都会准时响铃；响铃时点亮屏幕并弹出全屏闹钟界面（Android 14+ 需允许全屏通知），播放自定义铃音或系统闹钟铃声并震动，支持「稍后提醒 5 分钟 / 停止」。
- **计时器后台到点全屏弹出（v1.4.0）**：开始计时即把结束时刻登记到原生 `AlarmManager`，退出应用或划掉界面后仍准时触发；到点直接弹出全屏「⏳ 晴时计时器」并响铃，支持「稍后提醒 5 分钟 / 停止」；重新打开应用会从原生快照恢复仍在运行的计时器。
- **日程提醒到点全屏弹出（v1.4.0）**：新建 / 编辑日程可选「到点提醒」（准时、提前 5 / 15 / 30 分钟、提前 1 小时或不提醒，新日程默认准时），应用将所有未来提醒批量同步到原生调度；到点直接弹出全屏「📅 晴时日程提醒」卡片（显示标题、时间、备注与提醒时机）并响铃，可稍后 5 分钟再提醒；全天事件不提醒。

### 🔔 Android 原生后台能力（v1.1.0 新增，参考 Breezy Weather）

- **天气常驻通知（v1.12.0 按 Breezy Weather 重做）**：前台服务维持一条低打扰的常驻通知；展开后为白色圆角卡片——左侧当前天气图标、大号温度、天气状况、空气质量等级与「城市，农历」，下方 5 列展示未来 5 小时的时间、天气图标与温度；顶部一行显示当前温度、晴时与「X 分钟前」更新时间，点按可刷新。约每 30 分钟（服务内每 10 分钟检查，数据超过 25 分钟视为过期）自动向 Open-Meteo 拉取最新数据。可在「设置 → 后台运行与通知 → 天气常驻通知」随时关闭。若在应用内选择了「中国天气」，通知与小组件仍会同步应用内刷新后的数据，但后台定时自动刷新目前仅支持 Open-Meteo。
- **桌面小组件（4×2，v1.10.0 重做）**：对齐 Breezy Weather `ClockDayWeek` 白色圆角卡片——大时钟（跟随城市时区自动走时）、右上当前天气图标、日期周几 + 农历 + 城市与当前温度，下方 5 列未来 5 天（今天 / 周几、夜间天气图标、高低温，天气图标取自 Breezy Weather 资源）；点击打开应用。支持在「设置 → 后台运行与通知 → 桌面小组件」一键请求固定到桌面（不支持的桌面会提示长按桌面手动添加）。
- **后台运行保护引导页（Don't kill my app）**：按「允许通知 → 忽略电池优化 → 允许全屏闹钟提醒 → 允许自启动与后台运行 → 允许后台弹出界面（显示在其他应用上层） → 最近任务界面加锁」六步给出可操作清单，实时检测每一项的授权状态；其中「允许后台弹出界面」对应 Android 的「显示在其他应用上层」特殊权限（`SYSTEM_ALERT_WINDOW`），授权后应用在后台也能直接拉起全屏提醒界面（亮屏时无需用户再点通知）；根据机型自动匹配小米 / 红米（MIUI · HyperOS）、华为 / 荣耀、OPPO / 一加 / realme、vivo / iQOO、三星、魅族、原生 Android 的厂商设置路径，并可一键跳转到系统对应页或 dontkillmyapp.com 对应厂商说明页。
- **开机自恢复**：开机、时间 / 时区变更、应用更新或精确闹钟权限变化后自动重新调度闹钟并恢复常驻服务。
- **设置页状态面板**：「设置 → 后台运行与通知」集中展示通知权限、电池优化、系统闹钟与全屏提醒、后台弹出界面、自启动 / 后台运行、桌面小组件、常驻服务七项状态，并提供天气常驻通知总开关。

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

# Android APK（需要 Android SDK，建议 JDK 17）
flutter build apk --release

# iOS（需要 macOS + Xcode）
flutter build ios --release
```

APK 产物位于 `build/app/outputs/flutter-apk/app-release.apk`。**APK 等大文件不提交到 Git 仓库**（`.gitignore` 已忽略 `*.apk` 与 `release/`），统一发布到 [GitHub Releases](https://github.com/daniel-smith-9504/smartweathertime/releases)。

发布新版本时：
1. 构建 APK，并用 `gh release create vX.Y.Z qingshi-vX.Y.Z.apk -R daniel-smith-9504/smartweathertime -t "vX.Y.Z" -n "更新说明"` 上传到 Releases；
2. 把仓库根目录的 `version.json` 更新为新版本的 `versionName`、`versionCode`、Releases 的 `apkUrl` 与 `notes`，提交并推送 `main`；
3. 应用进入时会优先通过 `https://gh-proxy.com/` 镜像读取 `version.json`（失败时回退 GitHub 原始地址），发现更高的 `versionCode` 后提示用户，用户点击更新后再经 `https://gh-proxy.com/` 下载 Releases 中的 APK，镜像下载失败会自动改用 GitHub 直连重试一次。

Web 构建产物位于 `build/web/`，可直接用任意静态服务器托管：

```bash
python3 -m http.server 8765 --directory build/web
# 打开 http://127.0.0.1:8765/
```

### 静态检查与测试

```bash
flutter analyze   # 0 issues
flutter test      # 165 个单元测试与组件测试
```

---

## 📱 Android 后台能力说明（v1.1.0）

> 本节对应「闹钟退到后台 / 锁屏也要响」「天气参考 Breezy Weather 的桌面小组件和常驻通知」「类似 Don't kill my app 的授权引导」。

### 安装 APK

1. 从 [GitHub Releases](https://github.com/daniel-smith-9504/smartweathertime/releases/latest) 下载最新版 APK（或自行构建 `build/app/outputs/flutter-apk/app-release.apk`）传到 Android 手机（Android 7.0 / API 24 及以上）。
2. 点击安装；首次安装需在系统弹窗里允许「安装未知来源应用」。
3. 首次启动会请求**通知权限**，请选择允许；随后在「设置 → 后台运行与通知」或闹钟页顶部的提示条进入**后台运行保护**引导页，按清单逐项放行。
4. **想让闹钟 / 计时器 / 日程提醒到点直接全屏弹出**：请务必在引导页第 5 步点「后台弹出界面设置」，在系统列表里允许晴时「显示在其他应用上层」（部分厂商叫「后台弹出界面」「悬浮窗」）；并到系统电池设置里允许自启动、关闭省电限制。定位方面首次点「使用我的位置」时请允许定位权限。

> 当前 APK 使用 Flutter 模板默认的 **debug 签名**（便于直接安装体验），上架应用商店前请替换为自己的 release 签名。

### 原生层做了什么

| 能力 | 实现 | 位置 |
| --- | --- | --- |
| 后台 / 锁屏闹钟 | `AlarmManager.setAlarmClock()` 精确定时并显示系统闹钟图标；`AlarmReceiver` 触发 → `AlarmRingActivity` 全屏响铃（点亮屏幕、系统闹钟铃声循环、震动），同时发高优先级全屏通知兜底 | `AlarmScheduler.kt`、`AlarmReceiver.kt`、`AlarmRing.kt`、`AlarmRingActivity.kt` |
| 计时器后台提醒（v1.4.0） | `ReminderScheduler.scheduleTimer()` 用 `setAlarmClock()` 登记结束时刻；`ReminderReceiver` 到点调 `AlarmRing.show(kind=timer)` 直接拉起全屏界面；`NativeStore` 持久化快照供重新打开时恢复 | `ReminderScheduler.kt`、`ReminderReceiver.kt`、`NativeStore.kt` |
| 日程提醒后台弹出（v1.4.0） | `NativeBridge.syncEventReminders()` 接收 Dart 侧全部未来提醒；`ReminderScheduler` 批量登记 / 取消；到点 `AlarmRing.show(kind=event)` 全屏展示标题、时间与备注，可稍后 5 分钟；开机自动 restore | `ReminderScheduler.kt`、`ReminderReceiver.kt`、`AlarmRing.kt` |
| 后台直启全屏界面（v1.4.0） | `AlarmRing.launchDirect()`：Android 14+ 用 `ActivityOptions.setPendingIntentBackgroundActivityStartMode(ALLOWED)`，配合 `SYSTEM_ALERT_WINDOW`「显示在其他应用上层」权限与高优先级全屏通知，在亮屏 / 锁屏时直接弹出提醒界面 | `AlarmRing.kt`、`AlarmRingActivity.kt` |
| 稍后提醒 / 停止 | 响铃界面的操作写入 `NativeStore` 待办队列并立即重排下一次闹钟；应用回到前台时 `AppState.syncWithNativeOnResume()` 合并回 Dart 状态并持久化 | `AlarmRingActivity.kt`、`NativeStore.kt`、`lib/state/app_state.dart` |
| 天气常驻通知 | 前台服务（`foregroundServiceType="specialUse"`）持有低打扰常驻通知，每 10 分钟检查一次、数据超过 25 分钟用 Open-Meteo 刷新并更新通知；通知文案读取应用同步的 `api` / `sourceLabel`，选择「中国天气」时不覆盖应用内数据 | `WeatherKeepAliveService.kt`、`WeatherNative.kt`、`WeatherUi.kt` |
| 桌面小组件 4×2 | `AppWidgetProvider` + `RemoteViews`，Breezy `ClockDayWeek` 同款布局：`TextClock` 自动走时（城市时区）、日期/农历、当前温度、未来 5 天预报与 Breezy 天气图标；30 分钟系统心跳 + 过期自动拉取；点击卡片打开应用 | `WeatherWidgetProvider.kt`、`WeatherUi.kt`、`ActionReceiver.kt`、`res/layout/widget_weather.xml`、`res/drawable-nodpi/weather_*.png` |
| Don't kill my app 引导 | 引导页六步清单（新增「允许后台弹出界面」）+ 厂商自带管理页的 Intent 跳转 + dontkillmyapp.com 说明页 | `lib/screens/weather/background_guide_page.dart`、`NativeBridge.kt` |
| 开机自恢复 | 监听 `BOOT_COMPLETED`、`TIME_SET`、`TIMEZONE_CHANGED`、`MY_PACKAGE_REPLACED`、`SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED` 重新排程 | `BootReceiver.kt` |
| Dart ↔ 原生桥接 | `MethodChannel("com.smartweathertime/native")`：状态查询、权限/设置页跳转（含 `openOverlaySettings`）、闹钟同步、天气载荷同步、常驻服务开关、待办操作消费、计时器调度 / 取消 / 快照（`scheduleTimer` / `cancelTimer` / `getTimer`）、日程提醒同步（`syncEventReminders`） | `lib/services/native_bridge.dart`、`NativeBridge.kt` |
| 精确定位与中文搜索（v1.3.0） | `geolocator` 取系统定位 → BigDataCloud 免 Key 逆地理编码中文化；城市搜索失败时 `lpinyin` 转拼音重试 | `lib/services/geo_service.dart` |

### 申请的权限（`android/app/src/main/AndroidManifest.xml`）

| 权限 | 用途 |
| --- | --- |
| `INTERNET` | 获取天气与空气质量 |
| `POST_NOTIFICATIONS` | Android 13+ 通知权限：闹钟 / 计时器 / 日程提醒响铃通知、天气常驻通知 |
| `FOREGROUND_SERVICE`、`FOREGROUND_SERVICE_SPECIAL_USE` | 天气常驻前台服务（子类型说明：weather persistent notification and home screen widget updates） |
| `RECEIVE_BOOT_COMPLETED` | 开机后恢复闹钟与常驻服务 |
| `WAKE_LOCK`、`VIBRATE` | 闹钟响铃时唤醒设备与震动 |
| `USE_FULL_SCREEN_INTENT` | 锁屏全屏提醒界面（闹钟 / 计时器 / 日程提醒） |
| `SYSTEM_ALERT_WINDOW`（v1.4.0） | 「显示在其他应用上层 / 后台弹出界面」：授权后后台到点可直接拉起全屏提醒界面 |
| `ACCESS_COARSE_LOCATION`、`ACCESS_FINE_LOCATION`（v1.3.0） | 「优先使用系统定位」时获取区县级精确位置；用户可拒绝并改用 IP 定位 |
| `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` | 引导用户将晴时加入电池优化白名单 |

> 说明：`SCHEDULE_EXACT_ALARM` 属于特殊权限，普通应用无法直接申请；本应用使用 `setAlarmClock()`（闹钟类应用场景，系统默认允许且会显示闹钟图标），若个别 ROM 仍限制精确闹钟，引导页会给出跳转入口并自动回退为 `setExactAndAllowWhileIdle()` / 普通定时。

### 各厂商后台设置速查（详见应用内引导页）

| 厂商 | 关键步骤 |
| --- | --- |
| 小米 / 红米（MIUI · HyperOS） | 设置 → 应用设置 → 应用管理 → 晴时：开启自启动、省电策略选「无限制」；最近任务界面下拉锁定晴时 |
| 华为 / 荣耀（EMUI · HarmonyOS · MagicOS） | 设置 → 应用和服务 → 应用启动管理 → 晴时：关闭自动管理，允许自启动 / 关联启动 / 后台活动 |
| OPPO / 一加 / realme（ColorOS） | 设置 → 电池 → 更多设置 / 耗电管理 → 晴时：允许完全后台行为、允许自启动 |
| vivo / iQOO（OriginOS · Funtouch OS） | i 管家 → 应用管理 → 权限管理 → 自启动 / 后台启动：允许晴时；电池 → 后台高耗电 |
| 三星（One UI） | 设置 → 电池 → 后台使用限制 → 从不停机的应用：添加晴时 |
| 魅族（Flyme） | 手机管家 → 权限管理 → 自启动；省电模式 → 待机耗电管理 |
| 原生 Android / Pixel | 设置 → 应用 → 晴时 → 电池 → 不受限制；关闭自适应电池对该应用的优化 |

> 厂商路径可能随系统版本略有差异；应用内引导页提供「打开自启动设置」「Don't kill my app 查看说明」等按钮，会优先直达对应系统页，找不到时退回应用详情页或浏览器说明页。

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
│   ├── app_settings.dart     # 单位、主题、隐藏卡片、天气接口与定位服务选择等设置
│   ├── data_sources.dart     # WeatherApi（Open-Meteo / 中国天气）与 IpGeoProvider（ipwho.is / ip.sb）枚举、旧设置迁移
│   ├── calendar_event.dart   # 日程
│   ├── alarm.dart            # 闹钟（重复规则、稍后提醒、shouldRing 判定）
│   └── world_clock_city.dart # 预置全球城市表
├── services/
│   ├── weather_service.dart  # 多数据源天气服务：Open-Meteo（预报+空气质量）/ 中国天气（参考 Breezy ChinaService：weathercn 城市解析 + weather/all + minutely），统一为 WeatherData 并归一错误文案
│   ├── geo_service.dart      # 城市搜索（Open-Meteo 地理编码 + 拼音兜底）与定位（系统定位 + BigDataCloud 逆地理优先，可切回 ipwho.is / ip.sb）
│   ├── native_bridge.dart    # Android 原生能力桥接（MethodChannel：闹钟、计时器、日程提醒、常驻通知、小组件、权限与厂商设置）
│   └── storage.dart          # SharedPreferences 持久化封装（JSON 读写容错）
├── state/
│   ├── app_state.dart        # ChangeNotifier：城市/天气缓存/设置/日程/闹钟/世界时钟
│   └── app_scope.dart        # InheritedNotifier，向整棵树暴露 AppState
├── widgets/
│   ├── sky_background.dart   # 天空渐变背景与配色
│   ├── weather_icon.dart     # 自绘天气图标（日/夜/云/雨/雪/雷/雾…）与插画
│   ├── charts.dart           # 分钟级降水柱图、小时折线图、多日范围图、AQI 仪表、日出弧线
│   ├── common.dart           # BreezyCard、PillTabs、GlassPill、SectionTitle 等通用组件
│   ├── analog_clock.dart     # 自绘模拟表盘
│   └── clock_ticker.dart     # 按整秒对齐的 ClockBuilder
└── screens/
    ├── home_shell.dart       # 底部导航：天气 / 日历 / 时钟（IndexedStack 保持各页状态）
    ├── weather/              # weather_page、weather_cards、cities_page、settings_page、background_guide_page（后台运行保护引导）
    ├── calendar/             # calendar_page、event_editor_sheet
    └── clock/                # clock_page、world_clock_view、stopwatch_view、timer_view、alarm_view
android/app/src/main/
├── AndroidManifest.xml       # 权限、AlarmRingActivity、WeatherKeepAliveService、小组件/闹钟/开机/动作接收器
├── kotlin/com/smartweathertime/smartweathertime/
│   ├── MainActivity.kt       # FlutterActivity + 注册 MethodChannel
│   ├── NativeBridge.kt       # 原生桥接实现：状态查询、权限与厂商设置页跳转、小组件固定、渠道分发
│   ├── NativeStore.kt        # 原生侧持久化（天气载荷、闹钟 JSON、待办操作、服务运行状态）
│   ├── AlarmScheduler.kt     # AlarmManager.setAlarmClock 调度与取消
│   ├── AlarmReceiver.kt      # 闹钟触发：计算下次响铃、标记仅一次闹钟、拉起响铃
│   ├── AlarmRing.kt          # 高优先级全屏通知 + 拉起响铃界面
│   ├── AlarmRingActivity.kt  # 锁屏/后台全屏提醒界面（闹钟 / 计时器 / 日程提醒，铃声循环、震动、稍后提醒/停止）
│   ├── ReminderScheduler.kt  # 计时器与日程提醒原生调度（v1.4.0）
│   ├── ReminderReceiver.kt   # 计时器 / 日程提醒到点接收器 → 直接全屏弹出（v1.4.0）
│   ├── WeatherNative.kt      # 原生侧 Open-Meteo 刷新（预报 + US AQI）
│   ├── WeatherUi.kt          # 通知渠道、常驻通知、桌面小组件 RemoteViews
│   ├── WeatherKeepAliveService.kt # 天气常驻前台服务（10 分钟心跳，25 分钟过期刷新）
│   ├── WeatherWidgetProvider.kt   # 4×2 桌面小组件
│   ├── ActionReceiver.kt     # 小组件/通知「刷新」动作
│   └── BootReceiver.kt       # 开机、时间/时区变化、应用更新后的自动恢复
└── res/
    ├── layout/widget_weather.xml     # 4×2 小组件布局（Breezy ClockDayWeek 同款）
    ├── xml/weather_widget_info.xml   # 小组件元数据（4×2、30 分钟心跳、可缩放）
    ├── drawable/                     # 小组件背景、按钮、通知小图标
    ├── drawable-nodpi/               # Breezy Weather 天气图标（v1.10.0 小组件使用）
    └── values/strings.xml、styles.xml # 小组件描述、AlarmRingTheme
test/
├── helpers.dart              # 示例天气数据、离线 http 客户端、FakeWeatherService / FakeGeoService
├── models_test.dart          # 模型序列化、缓存键、闹钟响铃判定
├── formatters_test.dart      # 各类单位与日期格式化
├── weather_utils_test.dart   # 风级、AQI、月相、降水摘要、生活建议
├── lunar_utils_test.dart     # 农历、节气、节日、宜忌
├── services_test.dart        # MockClient 驱动的接口解析与容错（Open-Meteo / 中国天气（Breezy 小米接口）/ ipwho.is / ip.sb / 枚举与设置迁移）
├── app_state_test.dart       # 状态管理：初始化、城市增删排序、刷新失败回退、日程/闹钟/世界时钟
├── native_bridge_test.dart   # 原生桥接：平台降级、状态解析、方法与参数透传、闹钟变更解析、异常容错
├── background_guide_test.dart# 后台运行保护引导页、设置页后台分区与数据源切换、AppState ↔ 原生同步（闹钟载荷、天气载荷、稍后提醒/停止合并）
└── widget_test.dart          # 组件冒烟：三页渲染、错误态重试、深色主题、新建日程与闹钟
```

### 状态与数据流

- 单一 `AppState`（`ChangeNotifier`）持有全部业务状态，通过 `AppScope.of(context)` 读取；UI 只调用其方法，不直接触网。
- 启动时从 `SharedPreferences` 恢复设置、城市、天气缓存、日程、闹钟与世界时钟；无城市时先尝试定位（默认「优先使用系统定位」，失败或关闭开关时用所选 IP 服务），失败回退默认城市**北京**。
- 日程保存或修改后，`AppState._pushEventReminders()` 会把所有未来提醒（含提前量）批量同步给原生 `ReminderScheduler`；计时器开始 / 暂停 / 重置时同步 `scheduleTimer` / `cancelTimer`，退出应用后由原生在到点时直接弹出全屏界面。
- 天气数据优先展示本地缓存（10 分钟内视为新鲜），后台静默刷新，成功后写回缓存；刷新失败保留旧数据并记录错误文案。应用在前台时每 5 分钟自动刷新当前城市。
- 切换单位 / 主题等设置即时生效并持久化；切换天气接口时把 `WeatherApi` 写入 `WeatherService.api` 并强制重拉全部城市，切换 IP 定位服务时写入 `GeoService.ipProvider`，下次定位即生效。

---

## 🌐 数据来源

所有数据源均为**免费、无需自行申请 API Key** 的公开接口，可在应用内「设置 → 天气数据源」随时切换；具体限额以各服务官网为准。

| 用途 | 可选服务 | 说明 |
| --- | --- | --- |
| 天气预报（默认） | [Open-Meteo Forecast API](https://open-meteo.com/en/docs) | 当前、逐小时（48h）、逐日（15d）、分钟级降水（15 分钟 × 12），全球覆盖、功能最全；空气质量来自 [Open-Meteo Air Quality API](https://open-meteo.com/en/docs/air-quality-api)（US AQI + 六项污染物，失败不阻塞预报） |
| 天气预报（可选 · v1.6.0，参考 Breezy Weather） | **中国天气**（小米天气接口 `weatherapi.market.xiaomi.com/wtr-v3/`） | 与 Breezy Weather `ChinaService` 同样的接口与解析：`location/city/geo`（搜索兜底 `location/city/search`）解析 `weathercn` 城市代码 → `weather/all`（`days=15`，内置公开 `appKey=weather20151024`、`sign=zUFJoAR2ZVrDy1vF3D07`）+ `weather/xm/forecast/minutely`；数据来自北京天气 / 彩云天气 / 中国环境监测总站；提供实况、逐小时、15 天预报、2 小时分钟级降水、中国标准 AQI 与日出日落；仅覆盖中国大陆 |
| 城市搜索 | [Open-Meteo Geocoding API](https://open-meteo.com/en/docs/geocoding-api) | 中文城市名搜索（失败转拼音兜底）；不随天气接口切换；热门城市列表内置于应用 |
| IP 定位（可选） | [ipwho.is](https://ipwho.is/)（默认，中文城市名）、[ip.sb](https://api.ip.sb/geoip) | 仅用于获取大致城市与坐标；只请求所选服务，不回退 |
| 系统定位 + 逆地理编码（v1.3.0，默认） | 系统 GPS / 网络定位（`geolocator`）→ [BigDataCloud Reverse Geocode](https://www.bigdatacloud.com/)（免 Key，中文省 / 市 / 县级地名） | 仅在用户点「使用我的位置」或首次无城市自动定位且授予定位权限时调用 |
| 农历 / 节气 | [`lunar`](https://pub.dev/packages/lunar)（Dart 包） | 本地计算，无网络请求 |
| 时区 | [`timezone`](https://pub.dev/packages/timezone)（IANA 时区库） | 本地计算世界时钟与数据源时区换算 |

> 「中国天气」数据与实现参考 [Breezy Weather](https://github.com/breezy-weather/breezy-weather)（LGPL，仅参考接口与解析行为，应用侧为独立 Dart 实现）；按 Breezy 的署名要求，界面底部标注「北京天气 · 彩云天气 · 中国环境监测总站（经小米天气接口）」。Open-Meteo 数据采用 [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) 许可；使用本应用时请保留下方数据来源署名。

### 数据源可切换（v1.6.0 精简为 2 个）

| 天气接口 | 默认 | 空气质量 | 分钟级降水 | 日出日落 | 特色 |
| --- | --- | --- | --- | --- | --- |
| Open-Meteo | ✅ | ✅（US AQI） | ✅（15 分钟 × 12） | ✅ | 全球覆盖 · 15 天预报 · 功能最全，支持 Android 后台自动刷新 |
| 中国天气（v1.6.0） | | ✅（中国标准 AQI） | ✅（2 小时，15 分钟聚合） | ✅ | 参考 Breezy China 数据源 · 小米天气接口 · 逐小时 + 15 天预报 |

- 在「设置 → 天气数据源」点选即可切换；天气页顶部「数据来源 XXX」、底部署名、常驻通知与小组件上的来源标注都会随之更新。
- 切换天气接口后立即用新接口重新拉取所有城市；两源均提供空气质量、分钟级降水、逐小时与日出日落，卡片都会展示。
- 中国天气通过经纬度解析 `weathercn` 城市代码（查不到时用城市名搜索并自动去掉「市 / 省 / 自治区」后缀兜底），仅覆盖中国大陆城市；若提示「中国天气暂不支持该地区」，请切换 Open-Meteo。空气质量卡片在中国天气下标注为「AQI · 中国标准」，与 Open-Meteo 的「美国标准」区分展示。
- 旧版设置迁移：v1.5.0 的「中国天气网（`weatherCn`）」自动映射到「中国天气（`china`）」；已下线的 `wttrIn` / `metNorway` 回退 `openMeteo`，`geojs` / `ipinfo` / `ipapiis` 回退 `ipwhois`。
- 原生常驻通知 / 小组件的**后台定时刷新**目前只支持 Open-Meteo：选择中国天气时原生层不会用 Open-Meteo 覆盖你的数据，应用打开时的刷新会照常同步到通知与小组件。

---

## 🔒 隐私说明

- **天气、空气质量**请求只发送所选城市的经纬度（以及兜底时可能发送城市中文名；中国天气内置公开 `appKey` / `sign`，不含账号或设备标识）至你选中的天气接口（默认 Open-Meteo；也可选中国天气 / 小米天气接口）；**城市搜索**只把关键词发给 Open-Meteo 地理编码；均不含任何账号或设备标识。
- **定位**仅在首次启动无城市或用户主动点击「使用我的位置」时触发：默认请求系统定位权限，用 GPS / 网络取得经纬度后发给 BigDataCloud 逆地理编码换取中文地名，不在本地或服务器保存轨迹；关闭「优先使用系统定位」或在设置页拒绝权限时，改为向你选中的 IP 定位服务（默认 ipwho.is；也可选 ip.sb）请求一次获取粗略城市，且不会先请求其他定位服务再回退。
- **闹钟、计时器与日程提醒**的响铃与全屏展示全部在设备本地由 Android 系统调度完成，日程内容仅保存在本机存储，不会上传。
- 设置、城市列表、日程、闹钟、世界时钟与最近的天气缓存**全部保存在本机**（Web 为浏览器 `localStorage`，移动端为应用私有存储），不经过任何自有服务器，卸载或清除站点数据即全部删除。
- 应用**没有**埋点、广告、统计或第三方 SDK；网络请求仅限上表所列服务。

---

## ⚠️ 已知限制

- **后台全屏弹出仅 Android 支持**：Android 版已把闹钟、计时器、日程提醒都接入系统 `AlarmManager`，锁屏、退到后台或划掉界面后到点会直接弹出全屏界面并响铃。为保证**亮屏时也直接弹出**（而不是只显示通知），请按引导页允许「全屏提醒」「后台弹出界面（显示在其他应用上层）」并放行自启动 / 电池优化；部分厂商（如小米、华为）对后台启动 Activity 管控较严，若未授予悬浮窗权限，系统可能只显示高优先级通知，点一下即可进入全屏提醒界面。Web、iOS 与桌面端仍为纯 Dart 前台计时 / 闹钟，仅在应用处于打开状态时生效。
- **天气常驻通知、桌面小组件与 Don't kill my app 引导页仅 Android 生效**：其他平台会自动隐藏相关入口。常驻服务使用 Android 14+ 的 `specialUse` 前台服务类型；若系统清理后台（未放行自启动 / 电池优化），通知与小组件更新可能延迟，直到下次打开应用或系统心跳恢复。
- **厂商设置页跳转是尽力而为**：不同 ROM 与版本的管理页组件名可能变化，`NativeBridge.openAutoStartSettings()` 依次尝试常见入口，全部失败时退回应用详情页并提示手动路径，同时提供 dontkillmyapp.com 对应厂商说明。
- **原生后台能力未在真机实测**：当前仓库完成了 `flutter analyze`（0 issues）、全部自动化测试（含原生桥接 Mock、引导页与同步逻辑组件测试）以及 Release APK 构建与 `aapt2` / `apksigner` 产物校验；但受限于开发环境没有 Android 真机或模拟器，AlarmManager 响铃、全屏闹钟界面、常驻通知与桌面小组件的运行时表现未经真机验证，建议安装 APK 后按引导页逐项实测。
- **APK 使用 debug 签名**：便于直接安装体验，不适合直接上架。
- **IP 定位为粗略定位**：IP 库登记的运营商出口常在省会（例如山西临汾霍州的 IP 可能显示为太原），因此 v1.3.0 默认改用系统定位 + 逆地理编码到区县；若关闭该开关或在浏览器 / 桌面端使用 IP 定位，仍可能出现只到市级的偏差。定位失败时首次启动回退到默认城市北京、手动定位则以 SnackBar 提示，不会影响其他功能；应用不会自动改用其他定位接口。
- **中文城市搜索**：Open-Meteo 地理编码对部分县级市中文名无结果，v1.3.0 会用拼音重试（如「霍州」→ `huozhou`）；极少数生僻地名或纯英文名仍可能搜不到，可直接用英文名或从天气城市列表里选择附近城市。
- **数据源差异**：中国天气（Breezy 的 China 源 / 小米天气接口）只覆盖中国大陆城市，提供约 24 小时逐小时、15 天预报、2 小时分钟级降水、中国标准 AQI 与日出日落，但不提供云量、露点、阵风等明细字段（界面显示「—」），其 AQI 口径与中国生态环境部标准一致，与 Open-Meteo 的 US AQI 不可直接对比；Open-Meteo 全球覆盖，逐日预报同为 15 天。两源接口返回的天气预警暂未在界面展示；各公开接口均有频率限制，遇到 429 时会提示稍后再试或切换其他数据源。
- **后台自动刷新仅支持 Open-Meteo**：选择中国天气时，Android 常驻通知与桌面小组件不会在后台定时拉取，而是保持应用内最近一次同步的数据，打开应用刷新后自动更新。
- **中国天气接口复用 Breezy Weather 的公开接口与常量**：`weatherapi.market.xiaomi.com/wtr-v3/` 使用的 `appKey` / `sign` 来自开源项目 Breezy Weather 的公开实现，并非官方开放文档；若小米日后调整接口、签名或字段，解析可能失效，届时可切换到 Open-Meteo。分钟级降水接口偶发失败时应用只隐藏分钟级卡片，不影响主预报。
- **逐小时预报最多请求 48 小时；逐日预报请求并展示最多 15 天**，缓存 10 分钟后视为过期。
- 月相采用平均朔望月推算，月龄与真实值存在 ±0.5 天左右的偏差，用于展示名称与照明比例足够。
- 分钟级降水为 15 分钟粒度的短临预报，与所有短临预报一样存在不确定性，仅供参考。
- 部分中文城市名由 Open-Meteo 地理编码返回，个别境外城市可能为繁体译名（如「倫敦」）。
- 当前 Web 端（Chromium）与自动化测试已完成完整回归；iOS / 桌面端工程已配置应用名与图标，但未在对应平台上打包验证。Android 端已完成 APK 构建与静态校验，运行时行为待真机验证。
- 天气与空气质量数据仅供参考，不构成出行或健康决策的唯一依据。

---

## 📄 许可

应用源码以 MIT 许可开源。第三方数据与依赖遵循各自许可：Open-Meteo（CC BY 4.0）、中国天气（数据来自北京天气 / 彩云天气 / 中国环境监测总站，经小米天气接口；接口与解析行为参考 Breezy Weather，LGPL-3.0）、`lunar`、`timezone`、`http`、`shared_preferences`、`intl`、`material_ui`、`cupertino_icons`。桌面小组件天气图标来自 [Breezy Weather](https://github.com/breezy-weather/breezy-weather)（LGPL-3.0）。

---

## 🗒 版本记录

- **v1.15.2**（当前）：修复闹钟卡片长标签 / 长铃声名与小屏溢出、闹钟时间与重复日数据校验、删除城市的天气缓存清理、跨夏令时日期计算、计时器加时上限、世界时钟选城实时走时；新增详情页 11 分类 320×568 冒烟测试（测试总数 183）。
- **v1.15.1**：适配 320dp 超窄屏与 568dp 矮屏——修复湿度 / 月亮卡片、天气详情温度块、日历月份标题、日程颜色标签、秒表按钮行与闹钟星期行溢出；小屏冒烟测试覆盖 320×568 与 360×640。
- **v1.15.0**：修复检查更新在断网时误报「已是最新版本」、日历跨午夜不更新“今天”、城市搜索旧结果覆盖新关键词、损坏本地数据导致启动失败；修复 360dp 小屏紫外线 / 太阳卡片文字溢出；清理全部静态分析告警，新增小屏全页面冒烟测试。
- **v1.14.0**：移除「我的圣诞树」与纪念日倒计时模块——删除圣诞树、跨年摩天轮、生日 / 纪念日倒计时相关页面、模型、预置项、日历入口、持久化字段、云端接入与测试；保留 Open-Meteo 默认天气源、日历今日诗句与今日宜、自定义闹钟铃音、Breezy 风格天气常驻通知与桌面小组件。
- **v1.13.0**：曾新增可交互「我的圣诞树」（已于 v1.14.0 整体移除）。
- **v1.12.0**：默认天气源改为 Open-Meteo（`weatherApiExplicit` 一次性迁移，未主动选择过数据源的旧用户回到 Open-Meteo，主动选过中国天气的用户保留选择）；日历新增「今日诗句 / 今日宜」卡片，覆盖 24 节气、主要传统节日与四季时令诗句；闹钟编辑弹层新增自定义铃声——系统文件选择器选音频、应用内 `MediaRecorder` 录音、试听与恢复默认，原生响铃用 `MediaPlayer` 循环播放所选音频（缺失时回退系统铃声），新增 `RECORD_AUDIO` 权限；新增纪念日倒计时页与模型，预置圣诞节（自绘动态圣诞树）与跨年（自绘旋转摩天轮）节日插画，支持生日 / 周年按年重复、年龄与周年数、不重复纪念日已过天数，支持添加 / 编辑 / 删除与持久化；日历页新增诗句卡与倒计时入口；**天气常驻通知按 Breezy Weather 重做**——自定义 `RemoteViews` 通知布局，折叠态为「温度 + 晴时 + 更新时间」，展开态为白色圆角卡片（天气图标、大温度、天气状况、空气质量、城市农历 + 未来 5 小时时间 / 图标 / 温度），Dart 载荷新增未来 5 小时 `hourly` 字段；新增每日文化与倒计时 / 铃音字段 / 界面 / 通知载荷测试。
- **v1.11.0**：天气模块全面对齐 Breezy — Open-Meteo 请求改为 16 天并补齐 Breezy 同款逐小时字段（阵风、气压、降雨 / 阵雨 / 降雪）与逐日字段（湿度 / 露点 / 气压 / 云量 / 能见度的均值、最高、最低，日照时长）；空气质量接口增加 8 天逐小时数据（7 天预报 + 1 天过去）与 6 种花粉（含橄榄）；新增中国天气 `alerts` 预警解析与主页预警卡片 / 预警详情弹层；新增花粉指数（Breezy 阈值分段线性插值）、花粉主页卡片与详情、能见度 / 云量主页卡片与详情（逐小时曲线、日均 / 最高 / 最低、等级表）、逐小时空气质量与气压曲线；主页新增独立分钟级降水卡片，指标卡片扩展为 10 项；详情 FAB 目录扩展为 11 项并支持滚动；中国天气 CO 详情单位修正为 µg/m³；新增 15 项测试（测试总数 165）。
- **v1.10.0**：日历补全节日与纪念日——读取 `lunar` 包的 `getOtherFestivals()`（百余个公历 / 农历非正式节日、纪念日、国际日），并补充 12 月 18 日改革开放纪念日、国家宪法日、南京大屠杀死难者国家公祭日、抗战胜利纪念日、国家扶贫日、澳门回归纪念日、全国科技工作者日、全国生态日、国际博物馆日、学雷锋纪念日等；月历格子使用短标签 + 省略号避免溢出，选中日期卡片展示完整节日列表；计时器支持按秒设置（新增 30 秒预设，自定义时长可分别增减分与秒，精确到 1 秒、最长 3 小时，显示与原生调度同步支持秒）；4×2 桌面小组件按 Breezy Weather `ClockDayWeek` 卡片重写：白色 16dp 圆角卡片、56sp 大时钟（`TextClock` 城市时区自动走时）、右上 56dp 当前天气图标、14sp 日期周几 + 农历 + 城市当前温度、5 列未来 5 天夜间图标与 `高°/低°`，图标直接从 Breezy Weather 资源引入；Dart 原生载荷新增 `timeZone` / `lunarText` / `daily`（5 天）并在 Open-Meteo 原生刷新中同步更新；新增计时器与小组件载荷测试。
- **v1.9.0**：新增应用内检查更新——仓库根 `version.json` 作为版本清单，进入应用时通过 GH-Proxy.com 镜像检查一次，有新版本仅在顶部弹出小提示，不自动下载、不强制更新；用户点击「更新」后由 Android `DownloadManager` 在后台经 GH-Proxy 镜像下载 GitHub Releases 中的 APK（镜像失败自动回退直连），下载完成后可在顶部提示条或设置页点击「安装」调起系统安装器（含「安装未知应用」授权引导）。APK 不再存进 Git 仓库，`.gitignore` 忽略 `*.apk` 与 `release/`，历史 `release/` 目录已从仓库清理并改写提交历史；新增更新服务、状态机与顶部提示条测试（145 个测试）。
- **v1.8.3**：设置页 IP 定位服务隐藏选项说明、接口地址与底部提示段落；Android 常驻通知去掉「未来一小时无降水」摘要与「数据来自…」小字，只保留城市天气、最高/最低温、更新时间与刷新按钮；桌面小组件无数据时不再补「数据来自…」小字；新建用户默认天气接口改为「中国天气」（旧设置仍保留用户选择）；同步更新测试。
- **v1.8.2**：设置页天气数据源选项隐藏说明段落、接口地址与底部提示小字，只保留选项名称与标签；修复主页超大温度右侧单位写死 `°C` 的问题，切换华氏度后同步显示 `°F`，供热度日也按所选温标换算显示；新增华氏度与设置页文案回归测试（140 个测试）。
- **v1.8.1**：按验收反馈修正——① 空气质量、紫外线、气压、降水量、风况、湿度、日月升落等缺少数据时统一显示「无可用数据」，且空气质量详情按所选日期判断可用性，非今天不再复用今天的 AQI；② 修复太阳 / 月亮卡片弧线方向（画出地平线以上的拱形），重做紫外线花瓣卡片布局（标题、数值与彩色圆点完整收进花瓣内）；③ 中国天气源逐小时 / 逐日体感温度按气温、风速与湿度估算（实况 `feelsLike` 与气温完全相同时同样估算），详情「实际温度 / 体感温度」切换、逐小时曲线与主页体感显示均有实际差异，并注明为估算值；更新中国天气解析测试。
- **v1.8.0**：按 Breezy Weather 录屏重做主页与详情页布局、动效——主页新增「每日预报」横向 5 列双曲线日期条（15 天可横滑、标准值、昼夜图标、天气情况 / 体感温度切换）、「逐小时预报」三指标胶囊（天气情况 / 风况 / 体感温度 + 两小时降水提示）、2 列 Material 3 Expressive 指标卡片（风况罗盘 / AQI 圆环 / 湿度波浪 / 气压环 / 紫外线花瓣 / 太阳月亮弧线，带按压回弹与入场动画）；详情页改为固定日期条 + 按天 Pager + 交错回弹的 FAB 胶囊目录 + 单图表淡入切换，逐小时曲线支持按住拖动标记；新增风况、空气质量、降水量、日月升落、相对湿度 / 露点、气压、紫外线指数详情与 AQI 六级表、蒲福风级表；新增 `ExpressivePillGroup`、`PressableScale`、`breezy_levels.dart`（AQI / 蒲福 / 日月升落近似）与页面转场动画；组件测试同步更新（139 个测试）。
- **v1.7.0**：新增 Breezy Weather 风格「天气情况」整页（`WeatherDetailPage`）——日期条（含农历）、昼 / 夜温度与偏差、逐小时温度曲线（实际 / 体感切换、日均虚线）、供热度日、降水概率、风况、空气质量、日月升落，以及右下角浮动目录；`DailyPoint` 新增 `nightWeatherCode` 并解析中国天气每日夜间代码；多日预报与单日详情统一跳转该页；新增组件测试（139 个测试）。
- **v1.6.1**：修复多日预报被写死截断为 7 天的问题——`DailyCard` 展示最多 15 天，超过 7 天改为纵向列表（含高低温区间条，点击看单日详情）；Open-Meteo `forecast_days` 同步提高到 15 天，两源均展示 15 天预报；新增 15 天展示的组件测试（138 个测试）。
- **v1.6.0**：按 Breezy Weather 的 China 数据源重做「中国天气」——改为小米天气接口 `weatherapi.market.xiaomi.com/wtr-v3/`：经纬度 `location/city/geo`（`location/city/search` 兜底并缓存）解析 `weathercn` 城市代码，`weather/all`（`days=15`、`isLocated`、内置公开 `appKey` / `sign`）解析实况、逐小时、15 天预报、日出日落、中国标准 AQI 与六项污染物，`weather/xm/forecast/minutely` 解析 2 小时逐分钟降水并聚合为 15 分钟一档；天气源精简为 Open-Meteo / 中国天气，IP 定位精简为 ipwho.is / ip.sb（外加系统定位），旧设置自动迁移 / 回退；设置说明与测试同步更新。
- **v1.5.0**：天气源接入中国本土——新增「中国天气网」免 Key 官方数据源（城市代码搜索带省份消歧与后缀处理并缓存；实况、5 天预报、中国标准 AQI / PM2.5、紫外线指数与生活指数；自动带官方 Referer 与时间戳）；`AirQuality` 新增 `cnAqi` 字段，空气质量卡片按数据源标注「AQI · 中国标准 / 美国标准」；修复世界时钟日期行在部分日期宽度下溢出 3.8px 的问题。
- **v1.4.0**：闹钟、计时器、日程提醒到点统一直接全屏弹出并响铃（新增 `ReminderScheduler` / `ReminderReceiver`，原生 `setAlarmClock` 调度，退出或划掉后仍生效）；新增日程「到点提醒」（准时 / 提前 5、15、30 分钟 / 提前 1 小时 / 不提醒）；后台运行保护引导新增「允许后台弹出界面（显示在其他应用上层）」步骤，设置页状态面板新增对应状态；Android 14+ 使用 `ActivityOptions` 允许后台直启 Activity，并兼容重新打开应用后恢复运行中的计时器。
- **v1.3.0**：定位更准——「优先使用系统定位」默认开启，系统定位（GPS / 网络）+ BigDataCloud 免 Key 逆地理编码到区县级中文地名（解决山西临汾霍州只显示太原的问题），可在设置里切回 IP 定位；中文城市搜索失败时自动拼音重试（「霍州」→ `huozhou`）并以中文展示。
- **v1.2.0**：天气接口可自选（Open-Meteo / wttr.in / MET Norway，均为免 API Key 公开接口）；IP 定位服务可自选（ipwho.is / ip.sb / GeoJS / ipinfo.io / ipapi.is，不再自动回退）；设置页新增「天气数据源」分区，天气页、常驻通知与桌面小组件标注当前数据来源；新增数据源解析与切换测试。
- **v1.1.0**：Android 原生后台能力——系统闹钟（AlarmManager + 全屏响铃界面）、天气常驻通知、4×2 桌面小组件、Don't kill my app 后台运行保护引导页、开机自恢复。
- **v1.0.0**：首个版本——Breezy 风格天气、含农历与日程的日历、世界时钟 / 秒表 / 计时器 / 闹钟。