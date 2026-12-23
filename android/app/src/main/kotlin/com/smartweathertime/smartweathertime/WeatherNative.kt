package com.smartweathertime.smartweathertime

import android.content.Context
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale
import java.util.concurrent.atomic.AtomicBoolean

/**
 * 原生侧天气拉取（Open-Meteo，无需 Key；仅在用户选择 Open-Meteo 时生效）：
 * 当应用被切到后台或划掉后，由前台服务 / 小组件刷新在原生层直接更新载荷，
 * 从而让常驻通知与桌面小组件持续保持最新。
 */
object WeatherNative {
    private val fetching = AtomicBoolean(false)

    /**
     * 同步拉取指定城市（载荷中的 latitude / longitude）的最新天气并合并进载荷副本。
     * 网络失败或数据异常时返回 null，调用方保留旧载荷。
     */
    fun fetch(c: Context, payload: JSONObject): JSONObject? {
        // 用户在应用内选择了其他天气接口（如中国天气）时，原生层不直接用 Open-Meteo 覆盖其数据；
        // 常驻通知与小组件会保持应用内刷新后的最新内容。
        if (payload.optString("api", "openMeteo") != "openMeteo") return null
        val lat = payload.optDouble("latitude", Double.NaN)
        val lon = payload.optDouble("longitude", Double.NaN)
        if (lat.isNaN() || lon.isNaN()) return null
        val latS = String.format(Locale.US, "%.4f", lat)
        val lonS = String.format(Locale.US, "%.4f", lon)
        val forecastUrl = "https://api.open-meteo.com/v1/forecast?latitude=$latS&longitude=$lonS" +
            "&current=temperature_2m,apparent_temperature,weather_code,is_day,wind_speed_10m,relative_humidity_2m" +
            "&daily=weather_code,temperature_2m_max,temperature_2m_min&forecast_days=5&timezone=auto"
        val root = JSONObject(httpGet(forecastUrl))
        val cur = root.optJSONObject("current") ?: return null
        val out = JSONObject(payload.toString())
        if (cur.has("temperature_2m")) out.put("temp", cur.optDouble("temperature_2m", 0.0))
        if (cur.has("apparent_temperature")) out.put("apparent", cur.optDouble("apparent_temperature", 0.0))
        out.put("weatherCode", cur.optInt("weather_code", out.optInt("weatherCode", 0)))
        out.put("isDay", cur.optInt("is_day", 1) == 1)
        if (cur.has("wind_speed_10m")) out.put("windSpeed", cur.optDouble("wind_speed_10m", 0.0))
        if (cur.has("relative_humidity_2m")) out.put("humidity", cur.optDouble("relative_humidity_2m", 0.0))
        val daily = root.optJSONObject("daily")
        if (daily != null) {
            val his = daily.optJSONArray("temperature_2m_max")
            val los = daily.optJSONArray("temperature_2m_min")
            if (his != null && his.length() > 0 && !his.isNull(0)) out.put("hi", his.optDouble(0))
            if (los != null && los.length() > 0 && !los.isNull(0)) out.put("lo", los.optDouble(0))
            // 同步未来 5 天预报，供桌面时钟 + 天气小组件使用。
            val times = daily.optJSONArray("time")
            val codes = daily.optJSONArray("weather_code")
            if (times != null && codes != null) {
                val weekdays = arrayOf("周日", "周一", "周二", "周三", "周四", "周五", "周六")
                val dayFmt = SimpleDateFormat("yyyy-MM-dd", Locale.US)
                val list = org.json.JSONArray()
                for (i in 0 until minOf(5, times.length())) {
                    val dateStr = times.optString(i, "")
                    val item = JSONObject()
                    val label = if (i == 0) {
                        "今天"
                    } else {
                        try {
                            val cal = Calendar.getInstance()
                            cal.time = dayFmt.parse(dateStr) ?: throw Exception()
                            weekdays[cal.get(Calendar.DAY_OF_WEEK) - 1]
                        } catch (_: Exception) {
                            ""
                        }
                    }
                    item.put("label", label)
                    if (!codes.isNull(i)) item.put("weatherCode", codes.optInt(i))
                    if (his != null && i < his.length() && !his.isNull(i)) item.put("hi", his.optDouble(i))
                    if (los != null && i < los.length() && !los.isNull(i)) item.put("lo", los.optDouble(i))
                    item.put("isDay", false)
                    list.put(item)
                }
                if (list.length() > 0) out.put("daily", list)
            }
        }
        // 原生刷新不计算分钟级降水摘要，清空旧摘要避免展示过期文案。
        out.put("summary", "")
        out.put("updatedAt", System.currentTimeMillis())

        // 空气质量：失败不影响主数据。
        try {
            val airUrl = "https://air-quality-api.open-meteo.com/v1/air-quality?latitude=$latS&longitude=$lonS&current=us_aqi"
            val air = JSONObject(httpGet(airUrl))
            val aqi = air.optJSONObject("current")?.optDouble("us_aqi", Double.NaN)
            if (aqi != null && !aqi.isNaN()) out.put("aqi", aqi)
        } catch (_: Exception) {
        }
        return out
    }

    /** 是否需要刷新：从未更新过或距上次更新超过 [maxAgeMs]。 */
    fun isStale(payload: JSONObject, maxAgeMs: Long): Boolean {
        val last = payload.optLong("updatedAt", 0L)
        return last <= 0 || System.currentTimeMillis() - last > maxAgeMs
    }

    /**
     * 拉取并落盘，成功后刷新常驻通知与小组件。会在当前线程执行网络请求。
     * @return 是否真的发起了刷新并成功更新
     */
    fun refresh(c: Context, force: Boolean, maxAgeMs: Long = 25 * 60 * 1000L): Boolean {
        val payload = NativeStore.payload(c) ?: return false
        if (payload.optString("api", "openMeteo") != "openMeteo") return false
        if (!force && !isStale(payload, maxAgeMs)) return false
        if (!fetching.compareAndSet(false, true)) return false
        try {
            val updated = fetch(c, payload) ?: return false
            NativeStore.savePayload(c, updated)
            WeatherUi.updatePersistentNotification(c)
            WeatherUi.updateWidgets(c)
            return true
        } catch (_: Exception) {
            return false
        } finally {
            fetching.set(false)
        }
    }

    private fun httpGet(url: String): String {
        val conn = URL(url).openConnection() as HttpURLConnection
        conn.connectTimeout = 10_000
        conn.readTimeout = 15_000
        conn.setRequestProperty("Accept", "application/json")
        conn.setRequestProperty("User-Agent", "SmartWeatherTime/1.2 (Android)")
        try {
            val code = conn.responseCode
            if (code !in 200..299) throw java.io.IOException("HTTP $code")
            return conn.inputStream.bufferedReader(Charsets.UTF_8).use { it.readText() }
        } finally {
            conn.disconnect()
        }
    }
}