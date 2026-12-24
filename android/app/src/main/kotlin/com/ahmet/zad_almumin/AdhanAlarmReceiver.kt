package com.ahmet.zad_almumin

import android.app.AlarmManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Receives exact Adhan alarms, stop-Adhan notification button taps, and device
 * boot/time/timezone broadcasts to keep daily Adhan playback reliable on every OEM.
 */
class AdhanAlarmReceiver : BroadcastReceiver() {

    companion object {
        const val ACTION_FIRE_ADHAN = "com.ahmet.zad_almumin.ACTION_FIRE_ADHAN"
        const val ACTION_STOP_ADHAN = "com.ahmet.zad_almumin.ACTION_STOP_ADHAN"
        const val EXTRA_HOUR = "extra_hour"
        const val EXTRA_MINUTE = "extra_minute"
        const val EXTRA_PRAYER_KEY = "extra_prayer_key"
        const val EXTRA_REPEATING = "extra_repeating"
    }

    override fun onReceive(context: Context, intent: Intent?) {
        val action = intent?.action ?: return
        when (action) {
            ACTION_FIRE_ADHAN -> {
                val id = intent.getIntExtra(
                    AdhanPlaybackService.EXTRA_NOTIFICATION_ID,
                    AdhanPlaybackService.DEFAULT_NOTIFICATION_ID,
                )
                val title = intent.getStringExtra(AdhanPlaybackService.EXTRA_TITLE) ?: "الأذان"
                val body = intent.getStringExtra(AdhanPlaybackService.EXTRA_BODY)
                    ?: "حيّ على الصلاة، حيّ على الفلاح"
                val rawName = intent.getStringExtra(AdhanPlaybackService.EXTRA_RAW_NAME)
                    ?: "adhan_makkah"
                val stopLabel = intent.getStringExtra(AdhanPlaybackService.EXTRA_STOP_LABEL)
                    ?: "إيقاف الأذان"
                val repeating = intent.getBooleanExtra(EXTRA_REPEATING, false)

                AdhanPlaybackService.startPlayback(
                    context = context,
                    notificationId = id,
                    title = title,
                    body = body,
                    rawName = rawName,
                    stopLabel = stopLabel,
                )

                if (repeating) {
                    val hour = intent.getIntExtra(EXTRA_HOUR, -1)
                    val minute = intent.getIntExtra(EXTRA_MINUTE, -1)
                    val prayerKey = intent.getStringExtra(EXTRA_PRAYER_KEY) ?: ""
                    if (hour in 0..23 && minute in 0..59) {
                        AdhanAlarmScheduler.scheduleDailyAdhan(
                            context = context,
                            id = id,
                            hour = hour,
                            minute = minute,
                            title = title,
                            body = body,
                            rawName = rawName,
                            stopLabel = stopLabel,
                            prayerKey = prayerKey,
                            forceNextDay = true,
                        )
                    }
                }
            }

            ACTION_STOP_ADHAN -> {
                AdhanPlaybackService.stopPlayback(context)
            }

            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_LOCKED_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED,
            "android.intent.action.QUICKBOOT_POWERON",
            "com.htc.intent.action.QUICKBOOT_POWERON",
            AlarmManager.ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED -> {
                AdhanAlarmScheduler.rescheduleAllSaved(context)
            }
        }
    }
}
