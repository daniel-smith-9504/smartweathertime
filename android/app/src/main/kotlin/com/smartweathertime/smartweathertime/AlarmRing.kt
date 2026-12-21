package com.smartweathertime.smartweathertime

import android.app.Notification
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build

/** 发布闹钟响铃通知（高优先级 + 全屏 Intent），并尝试直接拉起响铃界面。 */
object AlarmRing {
    const val RING_NOTIF_ID = 9001

    fun show(c: Context, alarmId: String, timeText: String, label: String, isOnce: Boolean) {
        WeatherUi.ensureChannels(c)
        val intent = Intent(c, AlarmRingActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            .putExtra("alarm_id", alarmId)
            .putExtra("time", timeText)
            .putExtra("label", label)
            .putExtra("is_once", isOnce)
        val pi = PendingIntent.getActivity(
            c,
            9100,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val nm = c.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        @Suppress("DEPRECATION")
        val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(c, WeatherUi.CHANNEL_ALARM) else Notification.Builder(c)
        val title = if (label.isNotBlank()) "⏰ $timeText · $label" else "⏰ 闹钟响铃 $timeText"
        builder.setSmallIcon(R.drawable.ic_stat_alarm)
            .setContentTitle(title)
            .setContentText("点击打开闹钟，选择停止或稍后提醒")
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
        try {
            c.startActivity(intent)
        } catch (_: Exception) {
            // 后台启动 Activity 受限时由上面的全屏 Intent 通知兜底
        }
    }

    fun clearNotification(c: Context) {
        try {
            (c.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).cancel(RING_NOTIF_ID)
        } catch (_: Exception) {
        }
    }
}