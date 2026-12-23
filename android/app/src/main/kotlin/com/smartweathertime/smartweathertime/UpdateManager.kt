package com.smartweathertime.smartweathertime

import android.app.Activity
import android.app.DownloadManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * 应用自动更新：通过系统 DownloadManager 在后台下载 GitHub Releases 的 APK，
 * 优先使用 GH-Proxy 镜像地址，镜像失败时自动回退到 GitHub 直连地址。
 * 下载完成后可由通知栏直接点击安装，也可从应用内调用 [install] 调起安装界面。
 */
object UpdateManager {
    private const val PREFS = "swt_update"
    private const val K_DOWNLOAD_ID = "download_id"
    private const val K_VERSION = "version_name"
    private const val K_FILENAME = "file_name"
    private const val K_FALLBACK = "fallback_url"
    private const val K_TRIED_FALLBACK = "tried_fallback"

    private fun prefs(c: Context) = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    private fun dir(c: Context): File = c.getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS) ?: c.cacheDir

    private fun sanitize(name: String): String {
        val cleaned = name.replace(Regex("[^A-Za-z0-9._-]"), "_")
        return if (cleaned.endsWith(".apk")) cleaned else "$cleaned.apk"
    }

    private fun enqueue(c: Context, url: String, fileName: String, versionName: String): Long {
        return try {
            val dm = c.getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager
            val req = DownloadManager.Request(Uri.parse(url))
                .setTitle("晴时 v$versionName 更新")
                .setDescription("正在后台下载新版本…")
                .setMimeType("application/vnd.android.package-archive")
                .setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED)
                .setAllowedOverMetered(true)
                .setAllowedOverRoaming(false)
                .setDestinationInExternalFilesDir(c, Environment.DIRECTORY_DOWNLOADS, fileName)
            dm.enqueue(req)
        } catch (_: Exception) {
            -1L
        }
    }

    /** 开始（或复用）后台下载，返回当前下载状态。 */
    fun startDownload(c: Context, url: String, fallbackUrl: String, fileName: String, versionName: String): Map<String, Any?> {
        if (url.isEmpty()) return mapOf("status" to "failed", "progress" to 0)
        val safeName = sanitize(fileName)
        val file = File(dir(c), safeName)
        val p = prefs(c)

        // 同一个版本已经下载完成：直接返回完成状态，不重复下载。
        if (file.exists() && file.length() > 100_000 && p.getString(K_FILENAME, null) == safeName) {
            return status(c)
        }
        // 同一个版本正在下载：复用现有任务。
        val prevId = p.getLong(K_DOWNLOAD_ID, -1L)
        if (prevId > 0 && p.getString(K_VERSION, null) == versionName) {
            val st = queryStatus(c, prevId, safeName, versionName)["status"]
            if (st == "downloading" || st == "downloaded") return status(c)
        }

        try {
            if (file.exists()) file.delete()
        } catch (_: Exception) {
        }
        p.edit()
            .putString(K_VERSION, versionName)
            .putString(K_FILENAME, safeName)
            .putString(K_FALLBACK, fallbackUrl)
            .putBoolean(K_TRIED_FALLBACK, false)
            .putLong(K_DOWNLOAD_ID, -1L)
            .apply()
        val id = enqueue(c, url, safeName, versionName)
        if (id <= 0) return mapOf("status" to "failed", "progress" to 0)
        p.edit().putLong(K_DOWNLOAD_ID, id).apply()
        return status(c)
    }

    private fun queryStatus(c: Context, id: Long, fileName: String, versionName: String): Map<String, Any?> {
        val file = File(dir(c), fileName)
        return try {
            val dm = c.getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager
            val cur = dm.query(DownloadManager.Query().setFilterById(id))
            if (cur != null && cur.moveToFirst()) {
                val status = cur.getInt(cur.getColumnIndexOrThrow(DownloadManager.COLUMN_STATUS))
                val have = cur.getLong(cur.getColumnIndexOrThrow(DownloadManager.COLUMN_BYTES_DOWNLOADED_SO_FAR))
                val total = cur.getLong(cur.getColumnIndexOrThrow(DownloadManager.COLUMN_TOTAL_SIZE_BYTES))
                when (status) {
                    DownloadManager.STATUS_SUCCESSFUL -> mapOf(
                        "status" to "downloaded",
                        "progress" to 100,
                        "path" to file.absolutePath,
                        "fileName" to fileName,
                        "versionName" to versionName,
                    )
                    DownloadManager.STATUS_FAILED -> mapOf("status" to "failed", "progress" to 0, "versionName" to versionName)
                    else -> {
                        val prog = if (total > 0) ((have * 100.0 / total).toInt()).coerceIn(0, 99) else 0
                        mapOf("status" to "downloading", "progress" to prog, "versionName" to versionName)
                    }
                }
            } else {
                if (file.exists() && file.length() > 100_000) {
                    mapOf("status" to "downloaded", "progress" to 100, "path" to file.absolutePath, "fileName" to fileName, "versionName" to versionName)
                } else {
                    mapOf("status" to "idle", "progress" to 0, "versionName" to versionName)
                }
            }
        } catch (_: Exception) {
            mapOf("status" to "failed", "progress" to 0, "versionName" to versionName)
        }
    }

    /** 查询下载状态；镜像下载失败时自动改用 GitHub 直连重试一次。 */
    fun status(c: Context): Map<String, Any?> {
        val p = prefs(c)
        val id = p.getLong(K_DOWNLOAD_ID, -1L)
        val fileName = p.getString(K_FILENAME, null)
        val versionName = p.getString(K_VERSION, "") ?: ""
        if (id <= 0 || fileName == null) return mapOf("status" to "idle", "progress" to 0)
        val st = queryStatus(c, id, fileName, versionName)
        if (st["status"] == "failed" && !p.getBoolean(K_TRIED_FALLBACK, false)) {
            val fb = p.getString(K_FALLBACK, null)
            p.edit().putBoolean(K_TRIED_FALLBACK, true).apply()
            if (!fb.isNullOrEmpty()) {
                try {
                    File(dir(c), fileName).delete()
                } catch (_: Exception) {
                }
                val nid = enqueue(c, fb, fileName, versionName)
                if (nid > 0) {
                    p.edit().putLong(K_DOWNLOAD_ID, nid).apply()
                    return mapOf("status" to "downloading", "progress" to 0, "versionName" to versionName)
                }
            }
        }
        return st
    }

    /** 调起系统安装包安装界面；未授予「安装未知应用」权限时跳到授权页。 */
    fun install(activity: Activity, result: MethodChannel.Result) {
        val c = activity.applicationContext
        val p = prefs(c)
        val fileName = p.getString(K_FILENAME, null)
        val file = if (fileName != null) File(dir(c), fileName) else null
        if (file == null || !file.exists() || file.length() < 100_000) {
            result.success(mapOf("status" to "missing"))
            return
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && !c.packageManager.canRequestPackageInstalls()) {
            try {
                activity.startActivity(
                    Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:${c.packageName}"))
                        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                )
            } catch (_: Exception) {
            }
            result.success(mapOf("status" to "needPermission"))
            return
        }
        try {
            val uri = FileProvider.getUriForFile(c, "${c.packageName}.fileprovider", file)
            val i = Intent(Intent.ACTION_VIEW)
                .setDataAndType(uri, "application/vnd.android.package-archive")
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_GRANT_READ_URI_PERMISSION)
            activity.startActivity(i)
            result.success(mapOf("status" to "installing"))
        } catch (e: Exception) {
            result.success(mapOf("status" to "error", "message" to e.message))
        }
    }
}
