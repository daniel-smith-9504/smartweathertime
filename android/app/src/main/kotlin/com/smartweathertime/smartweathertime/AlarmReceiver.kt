package com.smartweathertime.smartweathertime

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import org.json.JSONObject
import kotlin.math.abs

/** 系统闹钟到点广播：确认是哪一次触发、推进下一次调度，并启动响铃界面。 */
class AlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != AlarmScheduler.ACTION_FIRE) return
        val id = intent.getStringExtra(AlarmScheduler.EXTRA_ID) ?: return
        val triggerAt = intent.getLongExtra(AlarmScheduler.EXTRA_TRIGGER_AT, 0L)
        val ctx = context.applicationContext
        val alarm = NativeStore.findAlarm(ctx, id) ?: return
        val now = System.currentTimeMillis()
        // 过期太久的旧调度（如手动改过系统时间）直接丢弃并重新调度。
        if (triggerAt > 0 && now - triggerAt > 10 * 60 * 1000L) {
            AlarmScheduler.scheduleAll(ctx)
            return
        }
        val snoozeUntil = if (alarm.isNull("snoozeUntil")) 0L else alarm.optLong("snoozeUntil", 0L)
        val isSnoozeFire = triggerAt > 0 && abs(snoozeUntil - triggerAt) < 2000L
        val repeatCount = alarm.optJSONArray("repeatDays")?.length() ?: 0
        val isOnce = repeatCount == 0

        val updated = JSONObject(alarm.toString())
        if (isSnoozeFire) {
            updated.put("snoozeUntil", JSONObject.NULL)
        } else if (snoozeUntil > 0 && snoozeUntil < now) {
            // 清理过期的稍后提醒
            updated.put("snoozeUntil", JSONObject.NULL)
        }
        // 仅一次的闹钟触发后即关闭主开关；稍后提醒仍可依靠 snoozeUntil 触发。
        if (isOnce) updated.put("enabled", false)
        NativeStore.updateAlarm(ctx, updated)
        AlarmScheduler.scheduleAll(ctx)

        val hour = updated.optInt("hour", 0)
        val minute = updated.optInt("minute", 0)
        val timeText = String.format("%02d:%02d", hour, minute)
        val label = updated.optString("label", "")
        val soundPath = updated.optString("soundPath", "")
        AlarmRing.show(
            ctx,
            kind = AlarmRing.KIND_ALARM,
            id = id,
            timeText = timeText,
            title = label,
            detail = "",
            isOnce = isOnce,
            soundPath = soundPath,
        )
    }
}