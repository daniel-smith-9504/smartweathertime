package com.smartweathertime.smartweathertime

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar

/**
 * 使用系统闹钟 [AlarmManager.setAlarmClock] 调度闹钟：
 * 精确到秒、在 Doze 省电模式下也会准时触发、系统状态栏显示闹钟图标，且无需额外权限。
 */
object AlarmScheduler {
    const val ACTION_FIRE = "com.smartweathertime.action.ALARM_FIRE"
    const val EXTRA_ID = "alarm_id"
    const val EXTRA_TRIGGER_AT = "trigger_at"

    /** 用 Flutter 传来的闹钟数组（JSON）覆盖原生快照并重新调度全部闹钟。 */
    fun sync(c: Context, alarmsJson: String) {
        try {
            val arr = JSONArray(alarmsJson)
            NativeStore.saveAlarms(c, arr)
        } catch (_: Exception) {
            return
        }
        scheduleAll(c)
    }

    /** 按原生快照重新计算并设置每个闹钟的下一次触发；同时取消已删除 / 已关闭闹钟的调度。 */
    fun scheduleAll(c: Context) {
        val am = c.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val alarms = NativeStore.alarms(c)
        val now = System.currentTimeMillis()
        val ids = mutableSetOf<String>()
        for (i in 0 until alarms.length()) {
            val a = alarms.optJSONObject(i) ?: continue
            val id = a.optString("id")
            if (id.isEmpty()) continue
            val trigger = nextTrigger(a, now) ?: continue
            val pi = fireIntent(c, id, trigger)
            try {
                val showIntent = PendingIntent.getActivity(
                    c,
                    id.hashCode(),
                    Intent(c, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP),
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                )
                am.setAlarmClock(AlarmManager.AlarmClockInfo(trigger, showIntent), pi)
            } catch (_: Exception) {
                try {
                    am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, trigger, pi)
                } catch (_: Exception) {
                    am.set(AlarmManager.RTC_WAKEUP, trigger, pi)
                }
            }
            ids.add(id)
        }
        val old = NativeStore.scheduledIds(c)
        for (id in old) {
            if (id !in ids) {
                val pi = PendingIntent.getBroadcast(
                    c,
                    id.hashCode(),
                    Intent(c, AlarmReceiver::class.java).setAction(ACTION_FIRE).putExtra(EXTRA_ID, id),
                    PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
                )
                if (pi != null) {
                    am.cancel(pi)
                    pi.cancel()
                }
            }
        }
        NativeStore.saveScheduledIds(c, ids)
    }

    private fun fireIntent(c: Context, id: String, trigger: Long): PendingIntent {
        val intent = Intent(c, AlarmReceiver::class.java)
            .setAction(ACTION_FIRE)
            .putExtra(EXTRA_ID, id)
            .putExtra(EXTRA_TRIGGER_AT, trigger)
        return PendingIntent.getBroadcast(c, id.hashCode(), intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    }

    /**
     * 计算下一次触发时间（毫秒时间戳），没有可用触发点返回 null。
     * - snoozeUntil 在将来时优先作为一次触发；
     * - enabled 为真时按 hour/minute 与 repeatDays（1=周一 … 7=周日，空数组=仅一次）找最近一次。
     */
    fun nextTrigger(alarm: JSONObject, now: Long): Long? {
        var best: Long? = null
        if (!alarm.isNull("snoozeUntil")) {
            val s = alarm.optLong("snoozeUntil", 0L)
            if (s > now) best = s
        }
        if (alarm.optBoolean("enabled", false)) {
            val hour = alarm.optInt("hour", 0)
            val minute = alarm.optInt("minute", 0)
            val days = mutableSetOf<Int>()
            val arr = alarm.optJSONArray("repeatDays")
            if (arr != null) for (i in 0 until arr.length()) days.add(arr.optInt(i))
            val cal = Calendar.getInstance()
            for (offset in 0..8) {
                cal.timeInMillis = now
                cal.add(Calendar.DAY_OF_YEAR, offset)
                cal.set(Calendar.HOUR_OF_DAY, hour)
                cal.set(Calendar.MINUTE, minute)
                cal.set(Calendar.SECOND, 0)
                cal.set(Calendar.MILLISECOND, 0)
                val t = cal.timeInMillis
                if (t <= now) continue
                // Calendar.DAY_OF_WEEK：1=周日 … 7=周六 → 转为 1=周一 … 7=周日
                val weekday = ((cal.get(Calendar.DAY_OF_WEEK) + 5) % 7) + 1
                if (days.isEmpty() || days.contains(weekday)) {
                    best = if (best == null) t else minOf(best, t)
                    break
                }
            }
        }
        return best
    }
}