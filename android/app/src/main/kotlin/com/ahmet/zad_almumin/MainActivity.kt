package com.ahmet.zad_almumin

import android.app.AppOpsManager
import android.app.NotificationManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.media.AudioManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.os.Process
import android.provider.Settings
import androidx.core.app.NotificationManagerCompat
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    companion object {
        private const val POWER_CHANNEL = "com.ahmet.zad_almumin/device_power"
        private const val PRAYER_BAR_CHANNEL = "com.ahmet.zad_almumin/prayer_bar"
        private const val ADHAN_ENGINE_CHANNEL = "com.ahmet.zad_almumin/adhan_engine"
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
                    "openChannelSettings" -> {
                        val channelId = call.argument<String>("channelId") ?: ""
                        openChannelSettings(channelId)
                        result.success(true)
                    }
                    "checkNotificationSoundHealth" -> {
                        result.success(checkNotificationSoundHealth())
                    }
                    "openExactAlarmSettings" -> {
                        openExactAlarmSettings()
                        result.success(true)
                    }
                    "getDeviceTimeZone" -> {
                        result.success(java.util.TimeZone.getDefault().id)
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
                        val sunrise = call.argument<String>("sunrise") ?: "06:30"
                        val duhr = call.argument<String>("duhr") ?: "12:15"
                        val asr = call.argument<String>("asr") ?: "15:30"
                        val maghrib = call.argument<String>("maghrib") ?: "18:00"
                        val isha = call.argument<String>("isha") ?: "19:30"
                        val hijri = call.argument<String>("hijri") ?: ""
                        val locale = call.argument<String>("locale") ?: "ar"
                        val enabled = call.argument<Boolean>("enabled") ?: PrayerBarService.isEnabled(this)
                        PrayerBarService.saveSchedule(
                            context = this,
                            fajr = fajr,
                            sunrise = sunrise,
                            duhr = duhr,
                            asr = asr,
                            maghrib = maghrib,
                            isha = isha,
                            hijri = hijri,
                            enabled = enabled,
                            locale = locale,
                        )
                        PrayerBarService.startOrUpdate(this)
                        result.success(true)
                    }
                    "savePrayerCalendar" -> {
                        val daysJson = call.argument<String>("daysJson") ?: "{}"
                        PrayerScheduleCalendarStore.saveCalendar(this, daysJson)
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

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, ADHAN_ENGINE_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "ensureAdhanChannel" -> {
                        AdhanPlaybackService.ensureChannel(this)
                        result.success(true)
                    }
                    "scheduleDailyAdhan" -> {
                        val id = call.argument<Int>("id") ?: 1000
                        val hour = call.argument<Int>("hour") ?: 0
                        val minute = call.argument<Int>("minute") ?: 0
                        val title = call.argument<String>("title") ?: "الأذان"
                        val body = call.argument<String>("body") ?: ""
                        val rawName = call.argument<String>("rawName") ?: "adhan_makkah"
                        val stopLabel = call.argument<String>("stopLabel") ?: "إيقاف الأذان"
                        val prayerKey = call.argument<String>("prayerKey") ?: ""
                        AdhanAlarmScheduler.scheduleDailyAdhan(
                            context = this,
                            id = id,
                            hour = hour,
                            minute = minute,
                            title = title,
                            body = body,
                            rawName = rawName,
                            stopLabel = stopLabel,
                            prayerKey = prayerKey,
                        )
                        result.success(true)
                    }
                    "scheduleTestAdhan" -> {
                        val id = call.argument<Int>("id") ?: 9998
                        val delaySeconds = call.argument<Int>("delaySeconds") ?: 5
                        val title = call.argument<String>("title") ?: "تجربة الأذان"
                        val body = call.argument<String>("body") ?: ""
                        val rawName = call.argument<String>("rawName") ?: "adhan_makkah"
                        val stopLabel = call.argument<String>("stopLabel") ?: "إيقاف الأذان"
                        AdhanAlarmScheduler.scheduleOneShotTestAdhan(
                            context = this,
                            id = id,
                            delaySeconds = delaySeconds,
                            title = title,
                            body = body,
                            rawName = rawName,
                            stopLabel = stopLabel,
                        )
                        result.success(true)
                    }
                    "playAdhanNow" -> {
                        val id = call.argument<Int>("id") ?: 9999
                        val title = call.argument<String>("title") ?: "تجربة الأذان"
                        val body = call.argument<String>("body") ?: ""
                        val rawName = call.argument<String>("rawName") ?: "adhan_makkah"
                        val stopLabel = call.argument<String>("stopLabel") ?: "إيقاف الأذان"
                        AdhanPlaybackService.startPlayback(
                            context = this,
                            notificationId = id,
                            title = title,
                            body = body,
                            rawName = rawName,
                            stopLabel = stopLabel,
                        )
                        result.success(true)
                    }
                    "stopAdhan" -> {
                        AdhanPlaybackService.stopPlayback(this)
                        result.success(true)
                    }
                    "cancelAdhan" -> {
                        val id = call.argument<Int>("id") ?: 1000
                        AdhanAlarmScheduler.cancelAdhan(this, id)
                        result.success(true)
                    }
                    "isDndAccessGranted" -> {
                        result.success(PrayerAutoMuteScheduler.isNotificationPolicyAccessGranted(this))
                    }
                    "openDndAccessSettings" -> {
                        openDndAccessSettings()
                        result.success(true)
                    }
                    "syncAutoMuteSchedule" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        val windowsJson = call.argument<String>("windowsJson") ?: "[]"
                        val notifTitlePrefix = call.argument<String>("notifTitlePrefix") ?: ""
                        val notifBodyTemplate = call.argument<String>("notifBodyTemplate") ?: ""
                        val notifUnmuteAction = call.argument<String>("notifUnmuteAction") ?: ""
                        PrayerAutoMuteScheduler.syncSchedule(
                            context = this,
                            enabled = enabled,
                            windowsJson = windowsJson,
                            notifTitlePrefix = notifTitlePrefix,
                            notifBodyTemplate = notifBodyTemplate,
                            notifUnmuteAction = notifUnmuteAction,
                        )
                        result.success(true)
                    }
                    "isCurrentlyMuted" -> {
                        result.success(PrayerAutoMuteScheduler.isCurrentlyMuted(this))
                    }
                    "unmuteNow" -> {
                        PrayerAutoMuteScheduler.unmuteNow(this)
                        result.success(true)
                    }
                    "isShakeToSilenceEnabled" -> {
                        result.success(ShakeDetector.isEnabled(this))
                    }
                    "setShakeToSilenceEnabled" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: true
                        ShakeDetector.setEnabled(this, enabled)
                        result.success(true)
                    }
                    "scheduleReminder" -> {
                        val id = call.argument<Int>("id") ?: 2000
                        val triggerAtMillis = (call.argument<Number>("triggerAtMillis") ?: 0L).toLong()
                        val repeatMode = call.argument<String>("repeatMode") ?: SmartReminderScheduler.REPEAT_ONCE
                        val hour = call.argument<Int>("hour") ?: 9
                        val minute = call.argument<Int>("minute") ?: 0
                        val weekday = call.argument<Int>("weekday") ?: 0
                        val channelId = call.argument<String>("channelId") ?: "zad_almumin_reminders_v4"
                        val title = call.argument<String>("title") ?: "زاد المؤمن"
                        val body = call.argument<String>("body") ?: ""
                        val payload = call.argument<String>("payload") ?: "open_home"
                        SmartReminderScheduler.scheduleReminder(
                            context = this,
                            id = id,
                            triggerAtMillis = triggerAtMillis,
                            repeatMode = repeatMode,
                            hour = hour,
                            minute = minute,
                            weekday = weekday,
                            channelId = channelId,
                            title = title,
                            body = body,
                            payload = payload,
                        )
                        result.success(true)
                    }
                    "cancelReminder" -> {
                        val id = call.argument<Int>("id") ?: 2000
                        SmartReminderScheduler.cancelReminder(this, id)
                        result.success(true)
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

    private fun openChannelSettings(channelId: String) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && channelId.isNotBlank()) {
            try {
                val intent = Intent(Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS).apply {
                    putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                    putExtra(Settings.EXTRA_CHANNEL_ID, channelId)
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(intent)
                return
            } catch (_: Exception) {
                // Fall back to app notification settings
            }
        }
        openNotificationSettings()
    }

    private fun checkNotificationSoundHealth(): Map<String, Any?> {
        val notificationsEnabled = NotificationManagerCompat.from(this).areNotificationsEnabled()
        var mutedChannelId: String? = null
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val soundChannels = listOf(
                "zad_almumin_hadith_v4",
                "zad_almumin_azkar_v4",
                "zad_almumin_reminders_v4",
            )
            for (chId in soundChannels) {
                val ch = nm.getNotificationChannel(chId) ?: continue
                if (ch.importance == NotificationManager.IMPORTANCE_NONE ||
                    ch.importance == NotificationManager.IMPORTANCE_MIN ||
                    ch.sound == null
                ) {
                    mutedChannelId = chId
                    break
                }
            }
            if (mutedChannelId == null) {
                val adhanLive = nm.getNotificationChannel(AdhanPlaybackService.CHANNEL_ID)
                if (adhanLive != null && adhanLive.importance == NotificationManager.IMPORTANCE_NONE) {
                    mutedChannelId = AdhanPlaybackService.CHANNEL_ID
                }
            }
        }

        val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val alarmVol = am.getStreamVolume(AudioManager.STREAM_ALARM)
        val notifVol = am.getStreamVolume(AudioManager.STREAM_NOTIFICATION)
        val mediaVol = am.getStreamVolume(AudioManager.STREAM_MUSIC)

        return mapOf(
            "notificationsEnabled" to notificationsEnabled,
            "channelsMuted" to (mutedChannelId != null),
            "mutedChannelId" to mutedChannelId,
            "alarmVolumeZero" to (alarmVol == 0),
            "notificationVolumeZero" to (notifVol == 0),
            "allVolumesZero" to (alarmVol == 0 && notifVol == 0 && mediaVol == 0),
        )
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

    private fun openDndAccessSettings() {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                val intent = Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(intent)
                return
            }
        } catch (_: Exception) {
            // Fall through to app settings
        }
        openAppDetailsSettings()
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
