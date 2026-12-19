package com.ahmet.zad_almumin

import android.app.AppOpsManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.os.Process
import android.provider.Settings
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    companion object {
        private const val POWER_CHANNEL = "com.ahmet.zad_almumin/device_power"
        private const val PRAYER_BAR_CHANNEL = "com.ahmet.zad_almumin/prayer_bar"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, POWER_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isIgnoringBatteryOptimizations" -> {
                        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
                        val ignoring = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            pm.isIgnoringBatteryOptimizations(packageName)
                        } else {
                            true
                        }
                        result.success(ignoring)
                    }
                    "requestIgnoreBatteryOptimizations" -> {
                        try {
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                                val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                                    data = Uri.parse("package:$packageName")
                                }
                                startActivity(intent)
                                result.success(true)
                            } else {
                                result.success(true)
                            }
                        } catch (e: Exception) {
                            openAppDetailsSettings()
                            result.success(false)
                        }
                    }
                    "openXiaomiAutostartSettings" -> {
                        val opened = tryOpenXiaomiAutostart()
                        if (!opened) {
                            openAppDetailsSettings()
                        }
                        result.success(opened)
                    }
                    "checkXiaomiAutostart" -> {
                        result.success(checkXiaomiAutostartOp())
                    }
                    "isXiaomiDevice" -> {
                        val manufacturer = (Build.MANUFACTURER ?: "").lowercase()
                        val brand = (Build.BRAND ?: "").lowercase()
                        val isXiaomi = manufacturer.contains("xiaomi") ||
                            manufacturer.contains("redmi") ||
                            manufacturer.contains("poco") ||
                            brand.contains("xiaomi") ||
                            brand.contains("redmi") ||
                            brand.contains("poco")
                        result.success(isXiaomi)
                    }
                    "openNotificationSettings" -> {
                        openNotificationSettings()
                        result.success(true)
                    }
                    "openExactAlarmSettings" -> {
                        openExactAlarmSettings()
                        result.success(true)
                    }
                    "openEmailComposer" -> {
                        val to = call.argument<String>("to") ?: ""
                        val subject = call.argument<String>("subject") ?: ""
                        val body = call.argument<String>("body") ?: ""
                        result.success(openEmailComposer(to, subject, body))
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PRAYER_BAR_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "updateAndStart" -> {
                        val fajr = call.argument<String>("fajr") ?: "05:00"
                        val duhr = call.argument<String>("duhr") ?: "12:15"
                        val asr = call.argument<String>("asr") ?: "15:30"
                        val maghrib = call.argument<String>("maghrib") ?: "18:00"
                        val isha = call.argument<String>("isha") ?: "19:30"
                        val hijri = call.argument<String>("hijri") ?: ""
                        val enabled = call.argument<Boolean>("enabled") ?: PrayerBarService.isEnabled(this)
                        PrayerBarService.saveSchedule(
                            context = this,
                            fajr = fajr,
                            duhr = duhr,
                            asr = asr,
                            maghrib = maghrib,
                            isha = isha,
                            hijri = hijri,
                            enabled = enabled,
                        )
                        PrayerBarService.startOrUpdate(this)
                        result.success(true)
                    }
                    "setEnabled" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: true
                        PrayerBarService.setEnabledFlag(this, enabled)
                        if (enabled) {
                            PrayerBarService.startOrUpdate(this)
                        } else {
                            PrayerBarService.stop(this)
                        }
                        result.success(true)
                    }
                    "isEnabled" -> {
                        result.success(PrayerBarService.isEnabled(this))
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun checkXiaomiAutostartOp(): Boolean? {
        return try {
            val mgr = getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
            val method = AppOpsManager::class.java.getMethod(
                "checkOpNoThrow",
                Int::class.javaPrimitiveType,
                Int::class.javaPrimitiveType,
                String::class.java
            )
            // MIUI/HyperOS OP_AUTO_START = 10008
            val mode = method.invoke(mgr, 10008, Process.myUid(), packageName) as Int
            mode == AppOpsManager.MODE_ALLOWED
        } catch (_: Exception) {
            null
        }
    }

    private fun tryOpenXiaomiAutostart(): Boolean {
        val candidates = listOf(
            ComponentName(
                "com.miui.securitycenter",
                "com.miui.permcenter.autostart.AutoStartManagementActivity"
            ),
            ComponentName(
                "com.miui.securitycenter",
                "com.miui.powercenter.PowerSettings"
            ),
        )
        for (component in candidates) {
            try {
                val intent = Intent().apply {
                    this.component = component
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(intent)
                return true
            } catch (_: Exception) {
                // Try next MIUI/HyperOS component
            }
        }
        return false
    }

    private fun openNotificationSettings() {
        try {
            val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                    putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
            } else {
                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                    data = Uri.parse("package:$packageName")
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
            }
            startActivity(intent)
        } catch (_: Exception) {
            openAppDetailsSettings()
        }
    }

    private fun openExactAlarmSettings() {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val intent = Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).apply {
                    data = Uri.parse("package:$packageName")
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(intent)
            } else {
                openAppDetailsSettings()
            }
        } catch (_: Exception) {
            openAppDetailsSettings()
        }
    }

    private fun openEmailComposer(to: String, subject: String, body: String): Boolean {
        return try {
            val encodedSubject = Uri.encode(subject)
            val encodedBody = Uri.encode(body)
            val mailtoUri = Uri.parse("mailto:$to?subject=$encodedSubject&body=$encodedBody")
            val intent = Intent(Intent.ACTION_SENDTO).apply {
                data = mailtoUri
                putExtra(Intent.EXTRA_EMAIL, arrayOf(to))
                putExtra(Intent.EXTRA_SUBJECT, subject)
                putExtra(Intent.EXTRA_TEXT, body)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(Intent.createChooser(intent, "إرسال عبر البريد الإلكتروني"))
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun openAppDetailsSettings() {
        try {
            val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.parse("package:$packageName")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
        } catch (_: Exception) {
            // Ignore if settings cannot be opened
        }
    }
}
