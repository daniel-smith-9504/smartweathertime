package com.smartweathertime.smartweathertime

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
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

    /** 按载荷里的温标格式化温度，例如 "13°"。 */
    fun fmtTemp(value: Double, unit: String): String {
        val t = if (unit == "fahrenheit") value * 9 / 5 + 32 else value
        return "${t.roundToInt()}°"
    }

    fun timeText(ms: Long): String {
        if (ms <= 0) return ""
        return SimpleDateFormat("HH:mm", Locale.getDefault()).format(Date(ms))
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
            .addAction(Notification.Action.Builder(R.drawable.ic_stat_refresh, "刷新", refresh).build())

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
        val title = "${emoji(code, isDay)} $city $tempText · $label"

        val parts = mutableListOf<String>()
        if (p.has("hi") && p.has("lo") && !p.isNull("hi") && !p.isNull("lo")) {
            parts.add("↑${fmtTemp(p.optDouble("hi", 0.0), unit)} ↓${fmtTemp(p.optDouble("lo", 0.0), unit)}")
        }
        if (p.has("aqi") && !p.isNull("aqi")) {
            val aqi = p.optDouble("aqi", 0.0)
            if (!aqi.isNaN()) parts.add("空气${aqiLevel(aqi)} ${aqi.roundToInt()}")
        }
        val updated = p.optLong("updatedAt", 0L)
        if (updated > 0) parts.add("${timeText(updated)} 更新")
        val text = parts.joinToString(" · ")

        val source = p.optString("sourceLabel", "Open-Meteo")
        val nativeRefresh = p.optString("api", "openMeteo") == "openMeteo"
        val detail = buildString {
            if (text.isNotEmpty()) append(text).append("\n")
            val summary = p.optString("summary", "")
            if (summary.isNotEmpty()) append(summary).append("\n")
            if (nativeRefresh) {
                append("数据来自 ").append(source).append(" · 常驻通知约每 30 分钟自动更新")
            } else {
                append("数据来自 ").append(source).append(" · 打开应用时更新（后台自动刷新仅支持 Open-Meteo）")
            }
        }
        b.setContentTitle(title)
            .setContentText(text)
            .setStyle(Notification.BigTextStyle().bigText(detail))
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
        val refresh = PendingIntent.getBroadcast(
            c,
            201,
            Intent(c, ActionReceiver::class.java).setAction(ActionReceiver.ACTION_REFRESH),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        views.setOnClickPendingIntent(R.id.widget_root, open)
        views.setOnClickPendingIntent(R.id.widget_refresh, refresh)

        val p = NativeStore.payload(c)
        if (p == null) {
            views.setTextViewText(R.id.widget_city, "晴时")
            views.setTextViewText(R.id.widget_temp, "--")
            views.setTextViewText(R.id.widget_emoji, "⛅")
            views.setTextViewText(R.id.widget_desc, "轻触获取实时天气")
            views.setTextViewText(R.id.widget_range, "")
            views.setTextViewText(R.id.widget_meta, "天气 · 日历 · 时钟")
            return views
        }
        val unit = p.optString("tempUnit", "celsius")
        val hasTemp = p.has("temp") && !p.isNull("temp")
        val code = if (p.has("weatherCode")) p.optInt("weatherCode", -1) else -1
        val isDay = p.optBoolean("isDay", true)

        views.setTextViewText(R.id.widget_city, p.optString("cityName", "天气"))
        views.setTextViewText(R.id.widget_temp, if (hasTemp) fmtTemp(p.optDouble("temp", 0.0), unit) else "--")
        views.setTextViewText(R.id.widget_emoji, emoji(code, isDay))
        views.setTextViewText(R.id.widget_desc, if (code >= 0) weatherLabel(code) else p.optString("label", "天气"))
        val range = if (p.has("hi") && p.has("lo") && !p.isNull("hi") && !p.isNull("lo")) {
            "↑${fmtTemp(p.optDouble("hi", 0.0), unit)}  ↓${fmtTemp(p.optDouble("lo", 0.0), unit)}"
        } else {
            ""
        }
        views.setTextViewText(R.id.widget_range, range)

        val meta = mutableListOf<String>()
        if (p.has("aqi") && !p.isNull("aqi")) {
            val aqi = p.optDouble("aqi", 0.0)
            if (!aqi.isNaN()) meta.add("空气质量 ${aqiLevel(aqi)} ${aqi.roundToInt()}")
        }
        val updated = p.optLong("updatedAt", 0L)
        if (updated > 0) meta.add("${timeText(updated)} 更新")
        if (meta.isEmpty()) meta.add("数据来自 " + p.optString("sourceLabel", "Open-Meteo"))
        views.setTextViewText(R.id.widget_meta, meta.joinToString(" · "))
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