package com.smartweathertime.smartweathertime

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** 处理通知 / 小组件上的「刷新」操作。 */
class ActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != ACTION_REFRESH) return
        val ctx = context.applicationContext
        // 常驻服务在运行时，直接交给服务在后台线程刷新（同时更新通知与小组件）。
        if (NativeStore.serviceRunning(ctx)) {
            WeatherKeepAliveService.requestRefresh(ctx)
            return
        }
        val pending = goAsync()
        Thread {
            try {
                val ok = WeatherNative.refresh(ctx, force = true)
                if (!ok) WeatherUi.updateWidgets(ctx)
            } catch (_: Exception) {
            } finally {
                try {
                    pending.finish()
                } catch (_: Exception) {
                }
            }
        }.start()
    }

    companion object {
        const val ACTION_REFRESH = "com.smartweathertime.action.REFRESH"

        fun triggerRefresh(c: Context) {
            try {
                c.sendBroadcast(Intent(c, ActionReceiver::class.java).setAction(ACTION_REFRESH))
            } catch (_: Exception) {
            }
        }
    }
}