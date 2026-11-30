package com.campusruntoolbox.flutter

import android.Manifest
import android.app.DownloadManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.Settings
import android.widget.Toast
import io.flutter.plugin.common.MethodChannel

/** Uses DownloadManager's public Downloads destination and content URI for installation. */
class UpdateManager(private val activity: MainActivity) {
    private val downloads = activity.getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager
    private val prefs = activity.getSharedPreferences("updates", Context.MODE_PRIVATE)
    private var resumed = false
    private var permissionPrompted = false
    private var pendingRequest: Pair<String, String>? = null
    private val receiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            if (intent.getLongExtra(DownloadManager.EXTRA_DOWNLOAD_ID, -1) == prefs.getLong("downloadId", -1)) checkDownload()
        }
    }

    fun register() {
        val filter = IntentFilter(DownloadManager.ACTION_DOWNLOAD_COMPLETE)
        if (Build.VERSION.SDK_INT >= 33) activity.registerReceiver(receiver, filter, Context.RECEIVER_EXPORTED)
        else @Suppress("DEPRECATION") activity.registerReceiver(receiver, filter)
    }

    fun unregister() { activity.unregisterReceiver(receiver) }
    fun onResume() { resumed = true; checkDownload() }
    fun onPause() { resumed = false }

    fun handle(call: io.flutter.plugin.common.MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "version" -> result.success(activity.packageManager.getPackageInfo(activity.packageName, 0).versionName)
            "download" -> {
                val url = call.argument<String>("url") ?: ""
                val version = call.argument<String>("version") ?: ""
                val uri = Uri.parse(url)
                if (uri.scheme != "https" || uri.host !in listOf("github.com", "gitee.com") || !version.matches(Regex("[vV]?[0-9A-Za-z.+-]+"))) {
                    result.error("invalid_download", "下载地址或版本无效", null)
                    return
                }
                if (Build.VERSION.SDK_INT <= 28 && activity.checkSelfPermission(Manifest.permission.WRITE_EXTERNAL_STORAGE) != PackageManager.PERMISSION_GRANTED) {
                    pendingRequest = url to version
                    activity.requestPermissions(arrayOf(Manifest.permission.WRITE_EXTERNAL_STORAGE), 4721)
                    result.success(null)
                } else {
                    try { enqueue(url, version); result.success(null) }
                    catch (e: Exception) { result.error("download_failed", e.message, null) }
                }
            }
            else -> result.notImplemented()
        }
    }

    fun onPermissionResult(requestCode: Int, grantResults: IntArray) {
        if (requestCode != 4721) return
        val request = pendingRequest
        pendingRequest = null
        if (request != null && grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED) {
            try { enqueue(request.first, request.second) }
            catch (_: Exception) { Toast.makeText(activity, "无法开始下载", Toast.LENGTH_LONG).show() }
        } else Toast.makeText(activity, "需要存储权限才能下载更新", Toast.LENGTH_LONG).show()
    }

    private fun enqueue(url: String, version: String) {
        val filename = "SchoolRunToolBox-${version}-${System.currentTimeMillis()}.apk"
        val request = DownloadManager.Request(Uri.parse(url))
            .setTitle("RunToolBox $version")
            .setDescription("正在下载更新")
            .setMimeType("application/vnd.android.package-archive")
            .setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED)
            .setDestinationInExternalPublicDir(Environment.DIRECTORY_DOWNLOADS, filename)
        prefs.edit().putLong("downloadId", downloads.enqueue(request)).apply()
        permissionPrompted = false
    }

    private fun checkDownload() {
        if (!resumed) return
        val id = prefs.getLong("downloadId", -1)
        if (id == -1L) return
        downloads.query(DownloadManager.Query().setFilterById(id))?.use { cursor ->
            if (!cursor.moveToFirst()) return
            when (cursor.getInt(cursor.getColumnIndexOrThrow(DownloadManager.COLUMN_STATUS))) {
                DownloadManager.STATUS_FAILED -> {
                    prefs.edit().remove("downloadId").apply()
                    Toast.makeText(activity, "更新下载失败，请检查网络后重试", Toast.LENGTH_LONG).show()
                }
                DownloadManager.STATUS_SUCCESSFUL -> install(id)
            }
        }
    }

    private fun install(id: Long) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && !activity.packageManager.canRequestPackageInstalls()) {
            if (!permissionPrompted) {
                permissionPrompted = true
                Toast.makeText(activity, "请允许 RunToolBox 安装应用，然后返回继续安装", Toast.LENGTH_LONG).show()
                activity.startActivity(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:${activity.packageName}")))
            }
            return
        }
        val uri = downloads.getUriForDownloadedFile(id) ?: return
        try {
            activity.startActivity(Intent(Intent.ACTION_VIEW).setDataAndType(uri, "application/vnd.android.package-archive").addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION))
            prefs.edit().remove("downloadId").apply()
        } catch (_: Exception) {
            Toast.makeText(activity, "无法打开安装界面，请从下载目录打开 APK", Toast.LENGTH_LONG).show()
        }
    }
}
