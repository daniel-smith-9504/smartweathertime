package com.smartweathertime.smartweathertime

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * 开机、应用更新、系统时间 / 时区变化后：
 * - 重新按当前时间调度全部闹钟（AlarmManager 的调度在重启后会丢失）；
 * - 若用户开启了天气常驻通知则重新启动前台服务；
 * - 刷新桌面小组件。
 */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val ctx = context.applicationContext
        try {
            AlarmScheduler.scheduleAll(ctx)
        } catch (_: Exception) {
        }
        try {
            ReminderScheduler.restore(ctx)
        } catch (_: Exception) {
        }
        try {
            WeatherUi.ensureChannels(ctx)
            if (NativeStore.serviceEnabled(ctx)) WeatherKeepAliveService.start(ctx)
            WeatherUi.updateWidgets(ctx)
        } catch (_: Exception) {
        }
    }
}