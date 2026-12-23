package com.smartweathertime.smartweathertime

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.view.View
import android.widget.RemoteViews
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import kotlin.math.roundToInt

/** 通知渠道、常驻天气通知与小组件的展示逻辑。 */
object WeatherUi {
    const val CHANNEL_ALARM = "swt_alarm_ring"
    const val CHANNEL_PERSISTENT = "swt_weather_persistent"
    const val FG_NOTIF_ID = 1001

    fun ensureChannels(c: Context) {
        if (Build.VERSION.SDK_INT < 26) return
        val nm = c.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (nm.getNotificationChannel(CHANNEL_ALARM) == null) {
            val ch = NotificationChannel(CHANNEL_ALARM, "闹钟响铃", NotificationManager.IMPORTANCE_HIGH)
            ch.description = "到点响铃时的全屏提醒（铃声与震动由响铃界面播放）"
            ch.setSound(null, null)
            ch.enableVibration(false)
            ch.lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            nm.createNotificationChannel(ch)
        }
        if (nm.getNotificationChannel(CHANNEL_PERSISTENT) == null) {
            val ch = NotificationChannel(CHANNEL_PERSISTENT, "天气常驻通知", NotificationManager.IMPORTANCE_LOW)
            ch.description = "在通知栏持续显示当前城市的实时天气，并保持后台定时更新与闹钟调度"
            ch.setShowBadge(false)
            ch.enableVibration(false)
            nm.createNotificationChannel(ch)
        }
    }

    // ---------------- 天气文案（与 Dart 侧保持一致） ----------------

    fun weatherLabel(code: Int): String = when (code) {
        0 -> "晴"
        1 -> "晴间多云"
        2 -> "多云"
        3 -> "阴"
        45 -> "雾"
        48 -> "冻雾"
        51 -> "小毛毛雨"
        53 -> "毛毛雨"
        55 -> "大毛毛雨"
        56 -> "冻毛毛雨"
        57 -> "强冻毛毛雨"
        61 -> "小雨"
        63 -> "中雨"
        65 -> "大雨"
        66 -> "冻雨"
        67 -> "强冻雨"
        71 -> "小雪"
        73 -> "中雪"
        75 -> "大雪"
        77 -> "米雪"
        80 -> "小阵雨"
        81 -> "阵雨"
        82 -> "强阵雨"
        85 -> "小阵雪"
        86 -> "大阵雪"
        95 -> "雷阵雨"
        96 -> "雷阵雨伴冰雹"
        99 -> "强雷阵雨伴冰雹"
        else -> "多云"
    }

    fun emoji(code: Int, isDay: Boolean): String = when (code) {
        0 -> if (isDay) "☀️" else "🌙"
        1, 2 -> if (isDay) "⛅" else "☁️"
        3 -> "☁️"
        45, 48 -> "🌫️"
        51, 53, 55, 56, 57 -> "🌦️"
        61, 63, 65, 66, 67, 80, 81, 82 -> "🌧️"
        71, 73, 75, 77, 85, 86 -> "🌨️"
        95, 96, 99 -> "⛈️"
        else -> "⛅"
    }

    fun aqiLevel(aqi: Double): String = when {
        aqi <= 50 -> "优"
        aqi <= 100 -> "良"
        aqi <= 150 -> "轻度污染"
        aqi <= 200 -> "中度污染"
        aqi <= 300 -> "重度污染"
        else -> "严重污染"
    }

    /** 与 Breezy Weather 一致的天气图标（按 WMO 天气代码与昼夜选择）。 */
    fun weatherIconRes(code: Int, isDay: Boolean): Int = when (code) {
        0 -> if (isDay) R.drawable.weather_clear_day else R.drawable.weather_clear_night
        1, 2 -> if (isDay) R.drawable.weather_partly_cloudy_day else R.drawable.weather_partly_cloudy_night
        3 -> R.drawable.weather_cloudy
        45, 48 -> R.drawable.weather_fog
        51, 53, 55, 61, 63, 65, 80, 81, 82 -> R.drawable.weather_rain
        56, 57, 66, 67 -> R.drawable.weather_sleet
        71, 73, 75, 77, 85, 86 -> R.drawable.weather_snow
        95, 96, 99 -> R.drawable.weather_thunderstorm
        else -> R.drawable.weather_cloudy
    }

    /** 按载荷里的温标格式化温度，例如 "13°"。 */
    fun fmtTemp(value: Double, unit: String): String {
        val t = if (unit == "fahrenheit") value * 9 / 5 + 32 else value
        return "${t.roundToInt()}°"
    }

    fun timeText(ms: Long): String {
        if (ms <= 0) return ""
        return SimpleDateFormat("HH:mm", Locale.getDefault()).format(Date(ms))
    }

    /** 相对更新时间，如「24 分钟前」「2 小时前」。 */
    fun updatedAgo(ms: Long): String {
        if (ms <= 0) return "天气常驻"
        val diff = System.currentTimeMillis() - ms
        if (diff < 60_000L) return "刚刚"
        val mins = diff / 60_000L
        if (mins < 60L) return "$mins 分钟前"
        val hours = mins / 60L
        if (hours < 24L) return "$hours 小时前"
        return "${hours / 24L} 天前"
    }

    // ---------------- 常驻通知 ----------------

    fun buildPersistentNotification(c: Context): Notification {
        ensureChannels(c)
        @Suppress("DEPRECATION")
        val b = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(c, CHANNEL_PERSISTENT) else Notification.Builder(c)
        val open = PendingIntent.getActivity(
            c,
            100,
            Intent(c, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val refresh = PendingIntent.getBroadcast(
            c,
            101,
            Intent(c, ActionReceiver::class.java).setAction(ActionReceiver.ACTION_REFRESH),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        b.setSmallIcon(R.drawable.ic_stat_weather)
            .setColor(0xFF2F7AD6.toInt())
            .setContentIntent(open)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setShowWhen(false)
            .setVisibility(Notification.VISIBILITY_PUBLIC)

        val p = NativeStore.payload(c)
        if (p == null) {
            b.setContentTitle("晴时 · 天气常驻").setContentText("正在准备天气数据…")
            return b.build()
        }
        val unit = p.optString("tempUnit", "celsius")
        val city = p.optString("cityName", "天气")
        val hasTemp = p.has("temp") && !p.isNull("temp")
        val tempText = if (hasTemp) fmtTemp(p.optDouble("temp", 0.0), unit) else "--"
        val code = if (p.has("weatherCode")) p.optInt("weatherCode", -1) else -1
        val isDay = p.optBoolean("isDay", true)
        val label = if (code >= 0) weatherLabel(code) else p.optString("label", "天气")
        val updated = p.optLong("updatedAt", 0L)
        val ago = updatedAgo(updated)
        val lunar = p.optString("lunarText", "")
        val cityLine = if (lunar.isNotEmpty()) "$city，$lunar" else city

        // 顶部头（折叠 / 展开共用）：温度 + 应用名 + 更新时间
        fun bindHeader(v: RemoteViews) {
            v.setTextViewText(R.id.notif_header_temp, tempText)
            v.setTextViewText(R.id.notif_header_app, "晴时")
            v.setTextViewText(R.id.notif_header_time, ago)
            v.setOnClickPendingIntent(R.id.notif_root, open)
            v.setOnClickPendingIntent(R.id.notif_refresh, refresh)
        }

        // 折叠态：仅顶部一行
        val collapsed = RemoteViews(c.packageName, R.layout.notification_weather)
        bindHeader(collapsed)
        collapsed.setViewVisibility(R.id.notif_card, View.GONE)

        // 展开态：白色圆角卡片（大温度 / 天气 / 空气质量 / 城市农历 + 未来 5 小时）
        val views = RemoteViews(c.packageName, R.layout.notification_weather)
        bindHeader(views)
        views.setOnClickPendingIntent(R.id.notif_card, open)
        views.setTextViewText(R.id.notif_temp, tempText)
        views.setTextViewText(R.id.notif_label, label)
        views.setTextViewText(R.id.notif_city, cityLine)
        if (code >= 0) views.setImageViewResource(R.id.notif_current_icon, weatherIconRes(code, isDay))

        val aqi = if (p.has("aqi") && !p.isNull("aqi")) p.optDouble("aqi", Double.NaN) else Double.NaN
        if (!aqi.isNaN()) {
            views.setTextViewText(R.id.notif_aqi, "空气质量 - ${aqiLevel(aqi)}")
            views.setViewVisibility(R.id.notif_aqi, View.VISIBLE)
        } else {
            views.setViewVisibility(R.id.notif_aqi, View.GONE)
        }

        val hourCols = intArrayOf(
            R.id.notif_hour_col_1, R.id.notif_hour_col_2, R.id.notif_hour_col_3, R.id.notif_hour_col_4, R.id.notif_hour_col_5
        )
        val hourTimeIds = intArrayOf(
            R.id.notif_hour_time_1, R.id.notif_hour_time_2, R.id.notif_hour_time_3, R.id.notif_hour_time_4, R.id.notif_hour_time_5
        )
        val hourIconIds = intArrayOf(
            R.id.notif_hour_icon_1, R.id.notif_hour_icon_2, R.id.notif_hour_icon_3, R.id.notif_hour_icon_4, R.id.notif_hour_icon_5
        )
        val hourTempIds = intArrayOf(
            R.id.notif_hour_temp_1, R.id.notif_hour_temp_2, R.id.notif_hour_temp_3, R.id.notif_hour_temp_4, R.id.notif_hour_temp_5
        )
        val hourly = p.optJSONArray("hourly")
        var shownHours = 0
        for (i in 0 until 5) {
            val h = hourly?.optJSONObject(i)
            val hTemp = if (h != null && h.has("temp") && !h.isNull("temp")) h.optDouble("temp", Double.NaN) else Double.NaN
            if (h == null || hTemp.isNaN()) {
                views.setViewVisibility(hourCols[i], View.GONE)
                continue
            }
            shownHours++
            views.setViewVisibility(hourCols[i], View.VISIBLE)
            views.setTextViewText(hourTimeIds[i], h.optString("label", ""))
            views.setTextViewText(hourTempIds[i], fmtTemp(hTemp, unit))
            val hCode = if (h.has("weatherCode")) h.optInt("weatherCode", -1) else -1
            if (hCode >= 0) {
                views.setImageViewResource(hourIconIds[i], weatherIconRes(hCode, h.optBoolean("isDay", true)))
            }
        }
        views.setViewVisibility(R.id.notif_hourly_row, if (shownHours > 0) View.VISIBLE else View.GONE)

        b.setCustomContentView(collapsed)
            .setCustomBigContentView(views)
            .setContentTitle("$tempText 晴时")
            .setContentText("$label · $cityLine")
        return b.build()
    }

    /** 服务运行时刷新常驻通知。 */
    fun updatePersistentNotification(c: Context) {
        if (!NativeStore.serviceRunning(c)) return
        try {
            val nm = c.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.notify(FG_NOTIF_ID, buildPersistentNotification(c))
        } catch (_: Exception) {
        }
    }

    // ---------------- 桌面小组件视图 ----------------

    fun buildWidgetViews(c: Context): android.widget.RemoteViews {
        val views = android.widget.RemoteViews(c.packageName, R.layout.widget_weather)
        val open = PendingIntent.getActivity(
            c,
            200,
            Intent(c, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        views.setOnClickPendingIntent(R.id.widget_root, open)

        val p = NativeStore.payload(c) ?: return views
        val tz = p.optString("timeZone", "")
        if (tz.isNotEmpty()) {
            try {
                // TextClock 自行走时；时区跟随当前城市。
                views.setString(R.id.widget_clock, "setTimeZone", tz)
                views.setString(R.id.widget_date, "setTimeZone", tz)
            } catch (_: Exception) {
            }
        }

        val unit = p.optString("tempUnit", "celsius")
        val hasTemp = p.has("temp") && !p.isNull("temp")
        val code = if (p.has("weatherCode")) p.optInt("weatherCode", -1) else -1
        val isDay = p.optBoolean("isDay", true)
        if (code >= 0) views.setImageViewResource(R.id.widget_current_icon, weatherIconRes(code, isDay))

        val lunar = p.optString("lunarText", "")
        views.setTextViewText(R.id.widget_lunar, if (lunar.isEmpty()) "" else " – $lunar")

        val city = p.optString("cityName", "天气")
        val cityTemp = if (hasTemp) "$city ${fmtTemp(p.optDouble("temp", 0.0), unit)}" else city
        views.setTextViewText(R.id.widget_city_temp, cityTemp)

        val daily = p.optJSONArray("daily")
        val weekIds = intArrayOf(
            R.id.widget_week_1, R.id.widget_week_2, R.id.widget_week_3, R.id.widget_week_4, R.id.widget_week_5
        )
        val iconIds = intArrayOf(
            R.id.widget_icon_1, R.id.widget_icon_2, R.id.widget_icon_3, R.id.widget_icon_4, R.id.widget_icon_5
        )
        val tempIds = intArrayOf(
            R.id.widget_temp_1, R.id.widget_temp_2, R.id.widget_temp_3, R.id.widget_temp_4, R.id.widget_temp_5
        )
        for (i in 0 until 5) {
            val day = daily?.optJSONObject(i)
            if (day == null) {
                views.setTextViewText(weekIds[i], "")
                views.setTextViewText(tempIds[i], "")
                views.setViewVisibility(iconIds[i], android.view.View.GONE)
                continue
            }
            views.setViewVisibility(iconIds[i], android.view.View.VISIBLE)
            views.setTextViewText(weekIds[i], day.optString("label", ""))
            val hi = if (day.has("hi") && !day.isNull("hi")) day.optDouble("hi", Double.NaN) else Double.NaN
            val lo = if (day.has("lo") && !day.isNull("lo")) day.optDouble("lo", Double.NaN) else Double.NaN
            val range = if (!hi.isNaN() && !lo.isNaN()) {
                "${fmtTemp(hi, unit)}/${fmtTemp(lo, unit)}"
            } else {
                "--"
            }
            views.setTextViewText(tempIds[i], range)
            val dayCode = if (day.has("weatherCode")) day.optInt("weatherCode", -1) else -1
            if (dayCode >= 0) {
                views.setImageViewResource(iconIds[i], weatherIconRes(dayCode, day.optBoolean("isDay", false)))
            }
        }
        return views
    }

    fun updateWidgets(c: Context) {
        try {
            val mgr = android.appwidget.AppWidgetManager.getInstance(c) ?: return
            val ids = mgr.getAppWidgetIds(android.content.ComponentName(c, WeatherWidgetProvider::class.java))
            if (ids == null || ids.isEmpty()) return
            for (id in ids) {
                mgr.updateAppWidget(id, buildWidgetViews(c))
            }
        } catch (_: Exception) {
        }
    }
}