package com.example.data_usage_app

import android.app.AppOpsManager
import android.app.usage.NetworkStats
import android.app.usage.NetworkStatsManager
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.net.ConnectivityManager
import android.net.Uri
import android.os.Build
import android.os.Process
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

class MainActivity : FlutterActivity() {

    private val channelName = "data_usage_app/native"
    private val labelCache = HashMap<Int, Pair<String, String>>()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hasPermission" -> result.success(hasUsagePermission())
                    "openSettings" -> {
                        openUsageSettings()
                        result.success(null)
                    }
                    "getTotals" -> {
                        val start = (call.argument<Number>("start") ?: 0).toLong()
                        val end = (call.argument<Number>("end") ?: 0).toLong()
                        runInBackground(result) { totals(start, end) }
                    }
                    "getSummary" -> {
                        val start = (call.argument<Number>("start") ?: 0).toLong()
                        val end = (call.argument<Number>("end") ?: 0).toLong()
                        runInBackground(result) { summary(start, end) }
                    }
                    "getIcon" -> {
                        val pkg = call.argument<String>("package") ?: ""
                        runInBackground(result) { iconBytes(pkg) }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    // کارهای سنگین را در پس‌زمینه انجام می‌دهیم تا اپ قفل نکند
    private fun runInBackground(result: MethodChannel.Result, work: () -> Any) {
        Thread {
            try {
                val data = work()
                runOnUiThread { result.success(data) }
            } catch (e: Exception) {
                runOnUiThread { result.error("ERR", e.message, null) }
            }
        }.start()
    }

    // آیکون یک اپ به شکل عکس PNG
    private fun iconBytes(pkg: String): ByteArray {
        return try {
            val drawable = packageManager.getApplicationIcon(pkg)
            val size = 96
            val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bitmap)
            drawable.setBounds(0, 0, size, size)
            drawable.draw(canvas)
            val out = ByteArrayOutputStream()
            bitmap.compress(Bitmap.CompressFormat.PNG, 100, out)
            out.toByteArray()
        } catch (e: Exception) {
            ByteArray(0)
        }
    }

    // آیا کاربر «دسترسی به میزان استفاده» را داده است؟
    @Suppress("DEPRECATION")
    private fun hasUsagePermission(): Boolean {
        val appOps = getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            appOps.unsafeCheckOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                packageName
            )
        } else {
            appOps.checkOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                packageName
            )
        }
        return mode == AppOpsManager.MODE_ALLOWED
    }

    // باز کردن صفحه‌ی تنظیمات برای دادن اجازه
    private fun openUsageSettings() {
        try {
            val intent = Intent(
                Settings.ACTION_USAGE_ACCESS_SETTINGS,
                Uri.parse("package:$packageName")
            )
            startActivity(intent)
        } catch (e: Exception) {
            try {
                startActivity(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS))
            } catch (e2: Exception) {
            }
        }
    }

    // مجموع مصرف کل دستگاه در یک بازه
    private fun deviceTotal(type: Int, start: Long, end: Long): Long {
        return try {
            val nsm = getSystemService(Context.NETWORK_STATS_SERVICE) as NetworkStatsManager
            val b = nsm.querySummaryForDevice(type, null, start, end)
            b.rxBytes + b.txBytes
        } catch (e: Exception) {
            0L
        }
    }

    // مصرف هر اپ (بر اساس شناسه‌ی uid) در یک بازه
    private fun perUid(type: Int, start: Long, end: Long): HashMap<Int, Long> {
        val map = HashMap<Int, Long>()
        try {
            val nsm = getSystemService(Context.NETWORK_STATS_SERVICE) as NetworkStatsManager
            val stats = nsm.querySummary(type, null, start, end)
            val bucket = NetworkStats.Bucket()
            while (stats.hasNextBucket()) {
                stats.getNextBucket(bucket)
                map[bucket.uid] = (map[bucket.uid] ?: 0L) + bucket.rxBytes + bucket.txBytes
            }
            stats.close()
        } catch (e: Exception) {
        }
        return map
    }

    // پیدا کردن اسم اپ از روی uid
    @Suppress("DEPRECATION")
    private fun labelFor(uid: Int): Pair<String, String> {
        labelCache[uid]?.let { return it }
        val value: Pair<String, String> = when (uid) {
            NetworkStats.Bucket.UID_REMOVED -> Pair("removed", "برنامه‌های حذف‌شده")
            NetworkStats.Bucket.UID_TETHERING -> Pair("tethering", "اشتراک‌گذاری اینترنت (هات‌اسپات)")
            else -> {
                val pkgs = packageManager.getPackagesForUid(uid)
                if (pkgs == null || pkgs.isEmpty()) {
                    Pair("uid_$uid", "سیستم ($uid)")
                } else {
                    val pkg = pkgs[0]
                    try {
                        val info = packageManager.getApplicationInfo(pkg, 0)
                        Pair(pkg, packageManager.getApplicationLabel(info).toString())
                    } catch (e: Exception) {
                        Pair(pkg, pkg)
                    }
                }
            }
        }
        labelCache[uid] = value
        return value
    }

    private fun totals(start: Long, end: Long): HashMap<String, Any> {
        return hashMapOf<String, Any>(
            "mobile" to deviceTotal(ConnectivityManager.TYPE_MOBILE, start, end),
            "wifi" to deviceTotal(ConnectivityManager.TYPE_WIFI, start, end)
        )
    }

    private fun summary(start: Long, end: Long): HashMap<String, Any> {
        val mobileByUid = perUid(ConnectivityManager.TYPE_MOBILE, start, end)
        val wifiByUid = perUid(ConnectivityManager.TYPE_WIFI, start, end)

        val uids = HashSet<Int>()
        uids.addAll(mobileByUid.keys)
        uids.addAll(wifiByUid.keys)

        val apps = ArrayList<HashMap<String, Any>>()
        for (uid in uids) {
            val m = mobileByUid[uid] ?: 0L
            val w = wifiByUid[uid] ?: 0L
            if (m + w <= 0L) continue
            val (pkg, name) = labelFor(uid)
            apps.add(
                hashMapOf<String, Any>(
                    "package" to pkg,
                    "name" to name,
                    "mobile" to m,
                    "wifi" to w
                )
            )
        }

        return hashMapOf<String, Any>(
            "mobile" to deviceTotal(ConnectivityManager.TYPE_MOBILE, start, end),
            "wifi" to deviceTotal(ConnectivityManager.TYPE_WIFI, start, end),
            "apps" to apps
        )
    }
}