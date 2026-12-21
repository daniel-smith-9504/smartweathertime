package com.smartweathertime.smartweathertime

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import org.json.JSONArray
import org.json.JSONObject

/**
 * 计时器与日程提醒的原生调度：
 * - 计时器：[scheduleTimer] 用 AlarmManager 精确登记结束时刻（应用退到后台 / 被划掉也会触发）；
 * - 日程提醒：[syncEvents] 按 Flutter 传来的提醒列表重新登记全部未来提醒；
 * - 稍后提醒：[scheduleSnooze] 为计时器 / 日程临时登记 5 分钟后的再次提醒。
 * 到点统一由 [ReminderReceiver] 直接弹出全屏提醒界面（[AlarmRingActivity]）并响铃。
 */
object ReminderScheduler {
    const val ACTION_TIMER = "com.smartweathertime.action.TIMER_FIRE"
    const val ACTION_EVENT = "com.smartweathertime.action.EVENT_FIRE"
    const val ACTION_SNOOZE = "com.smartweathertime.action.REMINDER_SNOOZE"

    const val EXTRA_KIND = "kind"
    const val EXTRA_ID = "id"
    const val EXTRA_TRIGGER_AT = "trigger_at"
    const val EXTRA_TIME = "time"
    const val EXTRA_TITLE = "title"
    const val EXTRA_LABEL = "label"
    const val EXTRA_DETAIL = "detail"

    private const val RC_TIMER = 20101
    private const val RC_SNOOZE = 20102

    // ---------------- 计时器 ----------------

    /** 登记 / 更新计时器结束提醒；[endAt] 已过期时等价于取消。 */
    fun scheduleTimer(c: Context, id: String, endAt: Long, durationLabel: String, totalSeconds: Int) {
        val now = System.currentTimeMillis()
        if (endAt <= now) {
            cancelTimer(c)
            return
        }
        NativeStore.saveTimer(
            c,
            JSONObject()
                .put("id", id)
                .put("endAt", endAt)
                .put("label", durationLabel)
                .put("totalSeconds", totalSeconds),
        )
        val am = c.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(c, ReminderReceiver::class.java)
            .setAction(ACTION_TIMER)
            .putExtra(EXTRA_ID, id)
            .putExtra(EXTRA_TRIGGER_AT, endAt)
            .putExtra(EXTRA_LABEL, durationLabel)
        val pi = PendingIntent.getBroadcast(c, RC_TIMER, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        setExact(c, am, endAt, pi)
    }

    fun cancelTimer(c: Context) {
        NativeStore.clearTimer(c)
        val am = c.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pi = PendingIntent.getBroadcast(
            c,
            RC_TIMER,
            Intent(c, ReminderReceiver::class.java).setAction(ACTION_TIMER),
            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
        )
        if (pi != null) {
            try {
                am.cancel(pi)
            } catch (_: Exception) {
            }
            pi.cancel()
        }
    }

    /** 当前仍在计时的快照（JSON 字符串）；没有则返回 null。 */
    fun timerSnapshot(c: Context): String? {
        val snap = NativeStore.timer(c) ?: return null
        if (snap.optLong("endAt", 0L) <= System.currentTimeMillis()) return null
        return snap.toString()
    }

    // ---------------- 日程提醒 ----------------

    /** 用 Flutter 传来的提醒数组覆盖原生快照，并重新登记全部未来提醒。 */
    fun syncEvents(c: Context, json: String) {
        val list = try {
            JSONArray(json)
        } catch (_: Exception) {
            return
        }
        val am = c.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val oldIds = NativeStore.eventScheduledIds(c)
        for (id in oldIds) cancelEventAlarm(c, am, id)

        NativeStore.saveEvents(c, list)
        val now = System.currentTimeMillis()
        val newIds = mutableSetOf<String>()
        for (i in 0 until list.length()) {
            val o = list.optJSONObject(i) ?: continue
            val id = o.optString("id")
            val triggerAt = o.optLong("triggerAt", 0L)
            if (id.isEmpty() || triggerAt <= now) continue
            val intent = Intent(c, ReminderReceiver::class.java)
                .setAction(ACTION_EVENT)
                .putExtra(EXTRA_ID, id)
                .putExtra(EXTRA_TRIGGER_AT, triggerAt)
            val pi = PendingIntent.getBroadcast(c, id.hashCode(), intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
            setExact(c, am, triggerAt, pi)
            newIds.add(id)
        }
        NativeStore.saveEventScheduledIds(c, newIds)
    }

    private fun cancelEventAlarm(c: Context, am: AlarmManager, id: String) {
        val pi = PendingIntent.getBroadcast(
            c,
            id.hashCode(),
            Intent(c, ReminderReceiver::class.java).setAction(ACTION_EVENT).putExtra(EXTRA_ID, id),
            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
        )
        if (pi != null) {
            try {
                am.cancel(pi)
            } catch (_: Exception) {
            }
            pi.cancel()
        }
    }

    // ---------------- 稍后提醒（计时器 / 日程） ----------------

    fun scheduleSnooze(
        c: Context,
        kind: String,
        id: String,
        timeText: String,
        title: String,
        detail: String,
        delayMs: Long = 5 * 60 * 1000L,
    ) {
        val at = System.currentTimeMillis() + delayMs
        val intent = Intent(c, ReminderReceiver::class.java)
            .setAction(ACTION_SNOOZE)
            .putExtra(EXTRA_KIND, kind)
            .putExtra(EXTRA_ID, id)
            .putExtra(EXTRA_TIME, timeText)
            .putExtra(EXTRA_TITLE, title)
            .putExtra(EXTRA_DETAIL, detail)
            .putExtra(EXTRA_TRIGGER_AT, at)
        val pi = PendingIntent.getBroadcast(c, RC_SNOOZE, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        setExact(c, c.getSystemService(Context.ALARM_SERVICE) as AlarmManager, at, pi)
    }

    // ---------------- 开机 / 时间变化后恢复 ----------------

    fun restore(c: Context) {
        // 计时器：仍在计时则重新登记；已过期则清除快照。
        val t = NativeStore.timer(c)
        if (t != null) {
            val endAt = t.optLong("endAt", 0L)
            if (endAt > System.currentTimeMillis()) {
                scheduleTimer(c, t.optString("id", "timer"), endAt, t.optString("label", ""), t.optInt("totalSeconds", 0))
            } else {
                NativeStore.clearTimer(c)
            }
        }
        // 日程提醒：丢弃已过期的，重新登记未来的。
        val arr = NativeStore.events(c)
        val keep = JSONArray()
        val now = System.currentTimeMillis()
        for (i in 0 until arr.length()) {
            val o = arr.optJSONObject(i) ?: continue
            if (o.optLong("triggerAt", 0L) > now) keep.put(o)
        }
        syncEvents(c, keep.toString())
    }

    private fun setExact(c: Context, am: AlarmManager, triggerAt: Long, pi: PendingIntent) {
        try {
            val showIntent = PendingIntent.getActivity(
                c,
                0,
                Intent(c, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            am.setAlarmClock(AlarmManager.AlarmClockInfo(triggerAt, showIntent), pi)
        } catch (_: Exception) {
            try {
                am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pi)
            } catch (_: Exception) {
                am.set(AlarmManager.RTC_WAKEUP, triggerAt, pi)
            }
        }
    }
}