package com.smartweathertime.smartweathertime

import android.app.ActivityOptions
import android.app.Notification
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build

/**
 * 到点提醒入口（闹钟 / 计时器 / 日程提醒）：
 * 1) 发布高优先级「全屏 Intent」通知（锁屏 / 息屏时系统直接拉起全屏界面）；
 * 2) 同时主动 startActivity 直接弹出全屏界面（已授予「显示在其他应用上层 / 后台弹出界面」或前台服务存活时生效），
 *    而不是只留一条需要用户点开查看的普通通知。通知仅作为系统限制后台弹窗时的兜底。
 */
object AlarmRing {
    const val RING_NOTIF_ID = 9001
    const val KIND_ALARM = "alarm"
    const val KIND_TIMER = "timer"
    const val KIND_EVENT = "event"

    fun show(
        c: Context,
        kind: String,
        id: String,
        timeText: String,
        title: String,
        detail: String = "",
        isOnce: Boolean = false,
        soundPath: String = "",
    ) {
        WeatherUi.ensureChannels(c)
        val intent = Intent(c, AlarmRingActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            .putExtra("kind", kind)
            .putExtra("alarm_id", id)
            .putExtra("time", timeText)
            .putExtra("label", title)
            .putExtra("detail", detail)
            .putExtra("is_once", isOnce)
            .putExtra("sound_path", soundPath)
        val pi = PendingIntent.getActivity(
            c,
            9100,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val nm = c.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        @Suppress("DEPRECATION")
        val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(c, WeatherUi.CHANNEL_ALARM) else Notification.Builder(c)
        val notifTitle = when (kind) {
            KIND_TIMER -> "⏳ 计时结束" + if (detail.isNotBlank()) " · $detail" else ""
            KIND_EVENT -> "📅 日程提醒" + if (title.isNotBlank()) " · $title" else ""
            else -> "⏰ " + (if (title.isNotBlank()) "$title · " else "") + timeText
        }
        builder.setSmallIcon(R.drawable.ic_stat_alarm)
            .setContentTitle(notifTitle)
            .setContentText("正在响铃中，若未自动弹出请点此打开")
            .setCategory(Notification.CATEGORY_ALARM)
            .setPriority(Notification.PRIORITY_MAX)
            .setOngoing(true)
            .setAutoCancel(false)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setContentIntent(pi)
            .setFullScreenIntent(pi, true)
            .setColor(0xFF2F7AD6.toInt())
        try {
            nm.notify(RING_NOTIF_ID, builder.build())
        } catch (_: SecurityException) {
            // 没有通知权限时仍尝试直接拉起界面
        }
        launchDirect(c, intent)
    }

    /** 直接拉起全屏响铃界面。Android 14+ 显式声明允许后台启动 Activity；有悬浮窗权限时系统也会放行。 */
    private fun launchDirect(c: Context, intent: Intent) {
        try {
            if (Build.VERSION.SDK_INT >= 34) {
                val options = ActivityOptions.makeBasic()
                    .setPendingIntentBackgroundActivityStartMode(ActivityOptions.MODE_BACKGROUND_ACTIVITY_START_ALLOWED)
                    .toBundle()
                c.startActivity(intent, options)
            } else {
                c.startActivity(intent)
            }
        } catch (_: Exception) {
            // 系统限制后台弹窗时，由上面的全屏 Intent 通知兜底（锁屏会直接弹出，亮屏则显示横幅提醒）。
        }
    }

    fun clearNotification(c: Context) {
        try {
            (c.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).cancel(RING_NOTIF_ID)
        } catch (_: Exception) {
        }
    }
}
