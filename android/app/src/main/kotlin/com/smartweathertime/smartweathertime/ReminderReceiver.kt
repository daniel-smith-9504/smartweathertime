package com.smartweathertime.smartweathertime

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import kotlin.math.abs

/** 计时器、日程提醒与稍后提醒的到点广播：一律直接弹出全屏提醒界面并响铃。 */
class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val ctx = context.applicationContext
        when (intent.action) {
            ReminderScheduler.ACTION_TIMER -> onTimer(ctx, intent)
            ReminderScheduler.ACTION_EVENT -> onEvent(ctx, intent)
            ReminderScheduler.ACTION_SNOOZE -> onSnooze(ctx, intent)
        }
    }

    private fun onTimer(ctx: Context, intent: Intent) {
        val id = intent.getStringExtra(ReminderScheduler.EXTRA_ID) ?: return
        val triggerAt = intent.getLongExtra(ReminderScheduler.EXTRA_TRIGGER_AT, 0L)
        val snap = NativeStore.timer(ctx)
        val label = intent.getStringExtra(ReminderScheduler.EXTRA_LABEL).orEmpty()
        if (snap != null && snap.optString("id") == id) {
            val endAt = snap.optLong("endAt", 0L)
            // 已被「加 1 分钟 / 暂停 / 重新开始」改期的旧调度直接丢弃。
            if (triggerAt > 0 && abs(endAt - triggerAt) > 2000L) return
            NativeStore.clearTimer(ctx)
            val durationLabel = label.ifBlank { snap.optString("label", "") }
            AlarmRing.show(
                ctx,
                kind = AlarmRing.KIND_TIMER,
                id = id,
                timeText = "00:00",
                title = "计时结束",
                detail = if (durationLabel.isNotBlank()) "$durationLabel 计时已结束" else "设定的计时已结束",
                isOnce = true,
            )
        } else if (snap == null) {
            // 快照缺失（例如已被取消后残留的广播）：不再弹出。
            return
        }
    }

    private fun onEvent(ctx: Context, intent: Intent) {
        val id = intent.getStringExtra(ReminderScheduler.EXTRA_ID) ?: return
        val triggerAt = intent.getLongExtra(ReminderScheduler.EXTRA_TRIGGER_AT, 0L)
        val ev = NativeStore.findEvent(ctx, id) ?: return
        // 已被编辑 / 删除改期的旧调度直接丢弃。
        if (triggerAt > 0 && abs(ev.optLong("triggerAt", 0L) - triggerAt) > 2000L) return
        // 一次性提醒：触发后从原生快照移除，避免设备重启或应用重启后重复提醒。
        NativeStore.removeEvent(ctx, id)
        val timeLabel = ev.optString("timeLabel", "--:--")
        val detailRaw = ev.optString("detail", "")
        AlarmRing.show(
            ctx,
            kind = AlarmRing.KIND_EVENT,
            id = id,
            timeText = timeLabel,
            title = ev.optString("title", "日程提醒"),
            detail = detailRaw,
            isOnce = true,
        )
    }

    private fun onSnooze(ctx: Context, intent: Intent) {
        val kind = intent.getStringExtra(ReminderScheduler.EXTRA_KIND) ?: return
        AlarmRing.show(
            ctx,
            kind = kind,
            id = intent.getStringExtra(ReminderScheduler.EXTRA_ID) ?: "",
            timeText = intent.getStringExtra(ReminderScheduler.EXTRA_TIME) ?: "--:--",
            title = intent.getStringExtra(ReminderScheduler.EXTRA_TITLE) ?: "",
            detail = intent.getStringExtra(ReminderScheduler.EXTRA_DETAIL) ?: "",
            isOnce = true,
        )
    }
}