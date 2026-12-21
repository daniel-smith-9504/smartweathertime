package com.smartweathertime.smartweathertime

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONArray
import org.json.JSONObject

/** 原生侧轻量存储：天气载荷、闹钟快照、待同步给 Flutter 的变更与服务状态。 */
object NativeStore {
    private const val PREFS = "swt_native"
    private const val K_PAYLOAD = "weather_payload"
    private const val K_ALARMS = "alarms_json"
    private const val K_OPS = "pending_ops"
    private const val K_SERVICE_ENABLED = "service_enabled"
    private const val K_SERVICE_RUNNING = "service_running"
    private const val K_SCHEDULED_IDS = "scheduled_ids"
    private const val K_TIMER = "timer_json"
    private const val K_EVENTS = "event_reminders_json"
    private const val K_EVENT_IDS = "event_scheduled_ids"

    fun prefs(c: Context): SharedPreferences = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    // ---------------- 天气载荷 ----------------

    fun payload(c: Context): JSONObject? {
        val raw = prefs(c).getString(K_PAYLOAD, null) ?: return null
        return try {
            JSONObject(raw)
        } catch (_: Exception) {
            null
        }
    }

    fun savePayload(c: Context, obj: JSONObject) {
        prefs(c).edit().putString(K_PAYLOAD, obj.toString()).apply()
    }

    // ---------------- 闹钟 ----------------

    fun alarms(c: Context): JSONArray {
        val raw = prefs(c).getString(K_ALARMS, null) ?: return JSONArray()
        return try {
            JSONArray(raw)
        } catch (_: Exception) {
            JSONArray()
        }
    }

    fun saveAlarms(c: Context, arr: JSONArray) {
        prefs(c).edit().putString(K_ALARMS, arr.toString()).apply()
    }

    fun findAlarm(c: Context, id: String): JSONObject? {
        val arr = alarms(c)
        for (i in 0 until arr.length()) {
            val o = arr.optJSONObject(i) ?: continue
            if (o.optString("id") == id) return o
        }
        return null
    }

    fun updateAlarm(c: Context, alarm: JSONObject) {
        val arr = alarms(c)
        val id = alarm.optString("id")
        for (i in 0 until arr.length()) {
            val o = arr.optJSONObject(i) ?: continue
            if (o.optString("id") == id) {
                arr.put(i, alarm)
                saveAlarms(c, arr)
                return
            }
        }
    }

    /** 原生侧处理了闹钟（停止 / 稍后提醒）后记录一条待同步变更，Flutter 恢复时消费。 */
    fun addOp(c: Context, op: JSONObject) {
        val raw = prefs(c).getString(K_OPS, null)
        val arr = try {
            if (raw != null) JSONArray(raw) else JSONArray()
        } catch (_: Exception) {
            JSONArray()
        }
        arr.put(op)
        prefs(c).edit().putString(K_OPS, arr.toString()).apply()
    }

    fun consumeOps(c: Context): String {
        val raw = prefs(c).getString(K_OPS, null) ?: "[]"
        prefs(c).edit().remove(K_OPS).apply()
        return raw
    }

    // ---------------- 计时器与日程提醒 ----------------

    fun timer(c: Context): JSONObject? {
        val raw = prefs(c).getString(K_TIMER, null) ?: return null
        return try {
            JSONObject(raw)
        } catch (_: Exception) {
            null
        }
    }

    fun saveTimer(c: Context, obj: JSONObject) {
        prefs(c).edit().putString(K_TIMER, obj.toString()).apply()
    }

    fun clearTimer(c: Context) {
        prefs(c).edit().remove(K_TIMER).apply()
    }

    fun events(c: Context): JSONArray {
        val raw = prefs(c).getString(K_EVENTS, null) ?: return JSONArray()
        return try {
            JSONArray(raw)
        } catch (_: Exception) {
            JSONArray()
        }
    }

    fun saveEvents(c: Context, arr: JSONArray) {
        prefs(c).edit().putString(K_EVENTS, arr.toString()).apply()
    }

    fun findEvent(c: Context, id: String): JSONObject? {
        val arr = events(c)
        for (i in 0 until arr.length()) {
            val o = arr.optJSONObject(i) ?: continue
            if (o.optString("id") == id) return o
        }
        return null
    }

    /** 一次性日程提醒触发后从原生快照移除，避免设备重启或页面重建时重复提醒。 */
    fun removeEvent(c: Context, id: String) {
        val arr = events(c)
        val out = JSONArray()
        for (i in 0 until arr.length()) {
            val o = arr.optJSONObject(i) ?: continue
            if (o.optString("id") != id) out.put(o)
        }
        saveEvents(c, out)
    }

    fun eventScheduledIds(c: Context): Set<String> =
        prefs(c).getStringSet(K_EVENT_IDS, emptySet())?.toSet() ?: emptySet()

    fun saveEventScheduledIds(c: Context, ids: Set<String>) {
        prefs(c).edit().putStringSet(K_EVENT_IDS, ids).apply()
    }

    // ---------------- 调度状态 ----------------

    fun scheduledIds(c: Context): Set<String> =
        prefs(c).getStringSet(K_SCHEDULED_IDS, emptySet())?.toSet() ?: emptySet()

    fun saveScheduledIds(c: Context, ids: Set<String>) {
        prefs(c).edit().putStringSet(K_SCHEDULED_IDS, ids).apply()
    }

    // ---------------- 常驻服务 ----------------

    fun serviceEnabled(c: Context): Boolean = prefs(c).getBoolean(K_SERVICE_ENABLED, false)

    fun setServiceEnabled(c: Context, enabled: Boolean) {
        prefs(c).edit().putBoolean(K_SERVICE_ENABLED, enabled).apply()
    }

    fun serviceRunning(c: Context): Boolean = prefs(c).getBoolean(K_SERVICE_RUNNING, false)

    fun setServiceRunning(c: Context, running: Boolean) {
        prefs(c).edit().putBoolean(K_SERVICE_RUNNING, running).apply()
    }
}