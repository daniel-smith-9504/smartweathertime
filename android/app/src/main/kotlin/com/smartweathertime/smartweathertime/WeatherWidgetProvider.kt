package com.smartweathertime.smartweathertime

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context

/** 桌面小组件（4×2）：当前城市天气速览，轻触打开应用，右上角按钮立即刷新。 */
class WeatherWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        val ctx = context.applicationContext
        for (id in appWidgetIds) {
            try {
                appWidgetManager.updateAppWidget(id, WeatherUi.buildWidgetViews(ctx))
            } catch (_: Exception) {
            }
        }
        // 系统每 30 分钟回调一次 onUpdate：缓存缺失或已过期时顺便在后台刷新。
        val payload = NativeStore.payload(ctx)
        if (payload == null || WeatherNative.isStale(payload, 25 * 60 * 1000L)) {
            WeatherKeepAliveService.requestRefresh(ctx)
        }
    }

    override fun onEnabled(context: Context) {
        super.onEnabled(context)
        val ctx = context.applicationContext
        WeatherUi.updateWidgets(ctx)
    }
}