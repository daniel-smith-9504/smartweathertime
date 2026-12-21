package com.smartweathertime.smartweathertime

import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper

/**
 * 天气常驻前台服务：
 * 1) 在通知栏持续显示当前城市天气（低优先级、静默、常驻）；
 * 2) 作为进程的“保活”载体，约每 30 分钟在原生层拉取一次 Open-Meteo 更新通知与桌面小组件；
 * 3) 配合 AlarmManager.setAlarmClock 的系统闹钟，保证应用退到后台后依然准时响铃。
 */
class WeatherKeepAliveService : Service() {
    private val handler = Handler(Looper.getMainLooper())
    private var worker: Thread? = null

    private val ticker = object : Runnable {
        override fun run() {
            refreshAsync(force = false)
            handler.postDelayed(this, 10 * 60 * 1000L)
        }
    }

    override fun onCreate() {
        super.onCreate()
        WeatherUi.ensureChannels(this)
        NativeStore.setServiceRunning(this, true)
        val notif = WeatherUi.buildPersistentNotification(this)
        try {
            if (Build.VERSION.SDK_INT >= 34) {
                startForeground(WeatherUi.FG_NOTIF_ID, notif, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
            } else {
                startForeground(WeatherUi.FG_NOTIF_ID, notif)
            }
        } catch (_: Exception) {
            try {
                startForeground(WeatherUi.FG_NOTIF_ID, notif)
            } catch (_: Exception) {
            }
        }
        handler.postDelayed(ticker, 8_000L)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ActionReceiver.ACTION_REFRESH -> refreshAsync(force = true)
        }
        return START_STICKY
    }

    private fun refreshAsync(force: Boolean) {
        if (worker?.isAlive == true) return
        val t = Thread {
            try {
                WeatherNative.refresh(applicationContext, force)
            } catch (_: Exception) {
            }
        }
        worker = t
        t.start()
    }

    override fun onDestroy() {
        handler.removeCallbacks(ticker)
        NativeStore.setServiceRunning(this, false)
        try {
            if (Build.VERSION.SDK_INT >= 24) stopForeground(STOP_FOREGROUND_REMOVE)
        } catch (_: Exception) {
        }
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    companion object {
        fun start(c: Context) {
            val i = Intent(c, WeatherKeepAliveService::class.java)
            try {
                if (Build.VERSION.SDK_INT >= 26) c.startForegroundService(i) else c.startService(i)
            } catch (_: Exception) {
                try {
                    c.startService(i)
                } catch (_: Exception) {
                }
            }
        }

        fun stop(c: Context) {
            try {
                c.stopService(Intent(c, WeatherKeepAliveService::class.java))
            } catch (_: Exception) {
            }
        }

        /** 请求立即刷新：服务在运行时交给服务（可绕过后台启动限制），否则直接广播刷新。 */
        fun requestRefresh(c: Context) {
            if (NativeStore.serviceRunning(c)) {
                try {
                    c.startService(Intent(c, WeatherKeepAliveService::class.java).setAction(ActionReceiver.ACTION_REFRESH))
                    return
                } catch (_: Exception) {
                }
            }
            ActionReceiver.triggerRefresh(c)
        }
    }
}