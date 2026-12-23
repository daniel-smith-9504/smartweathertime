package com.smartweathertime.smartweathertime

import android.Manifest
import android.app.Activity
import android.app.AlarmManager
import android.app.NotificationManager
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
import java.util.Locale

/**
 * Flutter ↔ Android 原生桥接：
 * 闹钟同步、天气载荷同步、常驻服务开关、权限状态查询与各类系统设置页跳转、小组件添加。
 */
object NativeBridge {
    const val CHANNEL = "com.smartweathertime/native"
    const val REQ_NOTIFICATIONS = 4201
    private var pendingPermissionResult: MethodChannel.Result? = null

    fun handle(activity: Activity, call: MethodCall, result: MethodChannel.Result) {
        val c = activity.applicationContext
        when (call.method) {
            "getStatus" -> result.success(status(activity))
            "requestNotificationPermission" -> requestNotifications(activity, result)
            "openNotificationSettings" -> {
                openNotificationSettings(activity)
                result.success(true)
            }
            "openBatteryOptimizationSettings" -> {
                try {
                    activity.startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
                } catch (_: Exception) {
                    openAppDetails(activity)
                }
                result.success(true)
            }
            "requestIgnoreBatteryOptimizations" -> {
                requestIgnoreBattery(activity)
                result.success(true)
            }
            "openExactAlarmSettings" -> {
                openExactAlarmSettings(activity)
                result.success(true)
            }
            "openFullScreenIntentSettings" -> {
                openFullScreenIntentSettings(activity)
                result.success(true)
            }
            "openOverlaySettings" -> {
                openOverlaySettings(activity)
                result.success(true)
            }
            "openAutoStartSettings" -> result.success(openAutoStart(activity))
            "openAppDetailsSettings" -> {
                openAppDetails(activity)
                result.success(true)
            }
            "openDontKillMyApp" -> {
                val slug = call.argument<String>("vendor") ?: ""
                openUrl(activity, if (slug.isNotEmpty()) "https://dontkillmyapp.com/$slug" else "https://dontkillmyapp.com")
                result.success(true)
            }
            "openUrl" -> {
                call.argument<String>("url")?.let { openUrl(activity, it) }
                result.success(true)
            }
            "requestPinWidget" -> result.success(requestPinWidget(activity))
            "syncAlarms" -> {
                val json = call.argument<String>("alarms") ?: "[]"
                AlarmScheduler.sync(c, json)
                result.success(true)
            }
            "syncEventReminders" -> {
                val json = call.argument<String>("events") ?: "[]"
                ReminderScheduler.syncEvents(c, json)
                result.success(true)
            }
            "scheduleTimer" -> {
                val id = call.argument<String>("id") ?: "timer"
                val endAt = (call.argument<Number>("endAt"))?.toLong() ?: 0L
                val label = call.argument<String>("label") ?: ""
                val totalSeconds = (call.argument<Number>("totalSeconds"))?.toInt() ?: 0
                ReminderScheduler.scheduleTimer(c, id, endAt, label, totalSeconds)
                result.success(true)
            }
            "cancelTimer" -> {
                ReminderScheduler.cancelTimer(c)
                result.success(true)
            }
            "getTimer" -> result.success(ReminderScheduler.timerSnapshot(c))
            "setWeather" -> {
                val json = call.argument<String>("weather") ?: ""
                val obj = try {
                    JSONObject(json)
                } catch (_: Exception) {
                    null
                }
                if (obj != null) {
                    NativeStore.savePayload(c, obj)
                    WeatherUi.updatePersistentNotification(c)
                    WeatherUi.updateWidgets(c)
                }
                result.success(true)
            }
            "setBackgroundService" -> {
                val on = call.argument<Boolean>("enabled") ?: false
                NativeStore.setServiceEnabled(c, on)
                if (on) WeatherKeepAliveService.start(c) else WeatherKeepAliveService.stop(c)
                result.success(true)
            }
            "refreshWeather" -> {
                WeatherKeepAliveService.requestRefresh(c)
                result.success(true)
            }
            "startUpdateDownload" -> {
                val url = call.argument<String>("url") ?: ""
                val fallbackUrl = call.argument<String>("fallbackUrl") ?: ""
                val fileName = call.argument<String>("fileName") ?: "qingshi-update.apk"
                val versionName = call.argument<String>("versionName") ?: ""
                result.success(UpdateManager.startDownload(c, url, fallbackUrl, fileName, versionName))
            }
            "getUpdateDownloadStatus" -> result.success(UpdateManager.status(c))
            "installUpdate" -> UpdateManager.install(activity, result)
            "consumeAlarmChanges" -> result.success(NativeStore.consumeOps(c))
            else -> result.notImplemented()
        }
    }

    // ---------------- 权限 ----------------

    private fun requestNotifications(activity: Activity, result: MethodChannel.Result) {
        val nm = activity.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (nm.areNotificationsEnabled()) {
            result.success(true)
            return
        }
        if (Build.VERSION.SDK_INT >= 33) {
            if (activity.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED) {
                result.success(true)
                return
            }
            try {
                pendingPermissionResult?.success(false)
                pendingPermissionResult = result
                activity.requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), REQ_NOTIFICATIONS)
            } catch (_: Exception) {
                pendingPermissionResult = null
                result.success(false)
            }
        } else {
            // 13 以下没有运行时权限，只能引导用户去系统设置里打开通知。
            result.success(false)
        }
    }

    fun onPermissionResult(requestCode: Int, grantResults: IntArray) {
        if (requestCode != REQ_NOTIFICATIONS) return
        val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
        pendingPermissionResult?.success(granted)
        pendingPermissionResult = null
    }

    // ---------------- 状态 ----------------

    private fun status(activity: Activity): Map<String, Any> {
        val c = activity.applicationContext
        val nm = c.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val am = c.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pkg = c.packageName
        val notifEnabled = nm.areNotificationsEnabled()
        val exact = if (Build.VERSION.SDK_INT >= 31) am.canScheduleExactAlarms() else true
        val fsi = if (Build.VERSION.SDK_INT >= 34) nm.canUseFullScreenIntent() else true
        val power = c.getSystemService(Context.POWER_SERVICE) as PowerManager
        val ignoring = power.isIgnoringBatteryOptimizations(pkg)
        val identity = "${Build.MANUFACTURER} ${Build.BRAND}".lowercase(Locale.ROOT)
        val pinSupported = try {
            (AppWidgetManager.getInstance(c))?.isRequestPinAppWidgetSupported == true
        } catch (_: Exception) {
            false
        }
        return mapOf(
            "sdkInt" to Build.VERSION.SDK_INT,
            "manufacturer" to (Build.MANUFACTURER ?: ""),
            "brand" to (Build.BRAND ?: ""),
            "model" to (Build.MODEL ?: ""),
            "vendorSlug" to vendorSlug(identity),
            "vendorName" to vendorName(identity),
            "notificationsEnabled" to notifEnabled,
            "exactAlarmAllowed" to exact,
            "canUseFullScreenIntent" to fsi,
            "overlayAllowed" to overlayAllowed(c),
            "ignoringBatteryOptimizations" to ignoring,
            "serviceRunning" to NativeStore.serviceRunning(c),
            "serviceEnabled" to NativeStore.serviceEnabled(c),
            "widgetPinSupported" to pinSupported,
        )
    }

    private fun vendorSlug(s: String): String = when {
        s.contains("xiaomi") || s.contains("redmi") || s.contains("poco") -> "xiaomi"
        s.contains("honor") -> "huawei"
        s.contains("huawei") -> "huawei"
        s.contains("oneplus") -> "oneplus"
        s.contains("realme") -> "realme"
        s.contains("oppo") || s.contains("oplus") -> "oppo"
        s.contains("vivo") || s.contains("iqoo") -> "vivo"
        s.contains("samsung") -> "samsung"
        s.contains("meizu") -> "meizu"
        s.contains("google") -> "google"
        s.contains("sony") -> "sony"
        s.contains("nokia") -> "nokia"
        s.contains("motorola") || s.contains("moto") -> "motorola"
        s.contains("zte") -> "zte"
        s.contains("asus") -> "asus"
        s.contains("lenovo") -> "lenovo"
        else -> ""
    }

    private fun vendorName(s: String): String = when (vendorSlug(s)) {
        "xiaomi" -> "小米 / 红米"
        "huawei" -> if (s.contains("honor")) "荣耀" else "华为"
        "oneplus" -> "一加"
        "realme" -> "realme"
        "oppo" -> "OPPO"
        "vivo" -> "vivo / iQOO"
        "samsung" -> "三星"
        "meizu" -> "魅族"
        "google" -> "Google Pixel"
        else -> "Android"
    }

    // ---------------- 设置页跳转 ----------------

    private fun openNotificationSettings(activity: Activity) {
        try {
            if (Build.VERSION.SDK_INT >= 26) {
                activity.startActivity(
                    Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                        .putExtra(Settings.EXTRA_APP_PACKAGE, activity.packageName),
                )
            } else {
                openAppDetails(activity)
            }
        } catch (_: Exception) {
            openAppDetails(activity)
        }
    }

    private fun openAppDetails(activity: Activity) {
        try {
            activity.startActivity(
                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:${activity.packageName}")),
            )
        } catch (_: Exception) {
        }
    }

    private fun requestIgnoreBattery(activity: Activity) {
        val pm = activity.getSystemService(Context.POWER_SERVICE) as PowerManager
        if (pm.isIgnoringBatteryOptimizations(activity.packageName)) return
        try {
            activity.startActivity(
                Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, Uri.parse("package:${activity.packageName}")),
            )
        } catch (_: Exception) {
            try {
                activity.startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
            } catch (_: Exception) {
                openAppDetails(activity)
            }
        }
    }

    private fun openExactAlarmSettings(activity: Activity) {
        try {
            if (Build.VERSION.SDK_INT >= 31) {
                activity.startActivity(
                    Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM, Uri.parse("package:${activity.packageName}")),
                )
            } else {
                openAppDetails(activity)
            }
        } catch (_: Exception) {
            openAppDetails(activity)
        }
    }

    private fun openFullScreenIntentSettings(activity: Activity) {
        try {
            if (Build.VERSION.SDK_INT >= 34) {
                activity.startActivity(
                    Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT, Uri.parse("package:${activity.packageName}")),
                )
            } else {
                openNotificationSettings(activity)
            }
        } catch (_: Exception) {
            openNotificationSettings(activity)
        }
    }

    private fun overlayAllowed(c: Context): Boolean = try {
        if (Build.VERSION.SDK_INT >= 23) Settings.canDrawOverlays(c) else true
    } catch (_: Exception) {
        false
    }

    /** 打开「显示在其他应用上层 / 后台弹出界面」授权页：允许后应用在后台也能直接弹出全屏提醒界面。 */
    private fun openOverlaySettings(activity: Activity) {
        try {
            if (Build.VERSION.SDK_INT >= 23) {
                activity.startActivity(
                    Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, Uri.parse("package:${activity.packageName}")),
                )
            } else {
                openAppDetails(activity)
            }
        } catch (_: Exception) {
            openAppDetails(activity)
        }
    }

    private fun openUrl(activity: Activity, url: String) {
        try {
            activity.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)))
        } catch (_: Exception) {
        }
    }

    private fun requestPinWidget(activity: Activity): Boolean {
        if (Build.VERSION.SDK_INT < 26) return false
        return try {
            val mgr = AppWidgetManager.getInstance(activity)
            if (!mgr.isRequestPinAppWidgetSupported) return false
            mgr.requestPinAppWidget(ComponentName(activity, WeatherWidgetProvider::class.java), null, null)
        } catch (_: Exception) {
            false
        }
    }

    /**
     * 打开厂商的「自启动 / 后台运行」管理页。各家 ROM 的入口 Activity 经常变化，
     * 这里按 Don't kill my app 汇总的入口依次尝试，全部不可用时退回应用详情页。
     * @return true 表示打开了厂商自启动页；false 表示退回了应用详情页
     */
    private fun openAutoStart(activity: Activity): Boolean {
        val identity = "${Build.MANUFACTURER} ${Build.BRAND}".lowercase(Locale.ROOT)
        val candidates = mutableListOf<String>()
        when (vendorSlug(identity)) {
            "xiaomi" -> candidates += listOf(
                "com.miui.securitycenter/com.miui.permcenter.autostart.AutoStartManagementActivity",
            )
            "huawei" -> candidates += listOf(
                "com.huawei.systemmanager/com.huawei.systemmanager.startupmgr.ui.StartupNormalAppListActivity",
                "com.huawei.systemmanager/com.huawei.systemmanager.appcontrol.activity.StartupAppControlActivity",
                "com.huawei.systemmanager/com.huawei.systemmanager.optimize.process.ProtectActivity",
                "com.hihonor.systemmanager/com.hihonor.systemmanager.startupmgr.ui.StartupNormalAppListActivity",
                "com.hihonor.systemmanager/com.hihonor.systemmanager.appcontrol.activity.StartupAppControlActivity",
            )
            "oppo", "realme", "oneplus" -> candidates += listOf(
                "com.coloros.safecenter/com.coloros.safecenter.permission.startup.StartupAppListActivity",
                "com.coloros.safecenter/com.coloros.safecenter.startupapp.StartupAppListActivity",
                "com.oppo.safe/com.oppo.safe.permission.startup.StartupAppListActivity",
                "com.coloros.oppoguardelf/com.coloros.oppoguardelf.ColorOSGuardActivity",
            )
            "vivo" -> candidates += listOf(
                "com.iqoo.secure/com.iqoo.secure.ui.phoneoptimize.AddWhiteListActivity",
                "com.iqoo.secure/com.iqoo.secure.ui.phoneoptimize.BgStartUpManager",
                "com.vivo.permissionmanager/com.vivo.permissionmanager.activity.BgStartUpManagerActivity",
                "com.iqoo.secure/com.iqoo.secure.safeguard.PurgeTableActivity",
            )
            "samsung" -> candidates += listOf(
                "com.samsung.android.lool/com.samsung.android.sm.ui.battery.BatteryActivity",
                "com.samsung.android.sm_cn/com.samsung.android.sm.ui.ram.RamActivity",
                "com.samsung.android.lool/com.samsung.android.sm.battery.ui.BatteryActivity",
            )
            "meizu" -> candidates += listOf(
                "com.meizu.safe/com.meizu.safe.security.SmartManagerActivity",
                "com.meizu.safe/com.meizu.safe.permission.SmartBGActivity",
            )
            "google" -> candidates += listOf("com.google.android.apps.turbo/com.google.android.apps.turbo.launcher.BatterySettingsActivity")
            else -> {
                // 原生 Android：若系统支持则直达应用「电池」页，否则退回应用详情。
                try {
                    activity.startActivity(
                        Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:${activity.packageName}")),
                    )
                } catch (_: Exception) {
                }
                return false
            }
        }
        for (name in candidates) {
            try {
                val comp = ComponentName.unflattenFromString(name) ?: continue
                val intent = Intent().setComponent(comp).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                activity.startActivity(intent)
                return true
            } catch (_: Exception) {
                // 尝试下一个候选入口
            }
        }
        openAppDetails(activity)
        return false
    }
}