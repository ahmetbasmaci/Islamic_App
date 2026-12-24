package com.ahmet.zad_almumin

import android.app.AlarmManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Handles scheduled prayer auto-mute, automatic unmute, manual "Unmute Now"
 * notification action, and reboot/time-change recovery.
 */
class PrayerAutoMuteReceiver : BroadcastReceiver() {

    companion object {
        const val ACTION_MUTE_PHONE = "com.ahmet.zad_almumin.ACTION_MUTE_PHONE"
        const val ACTION_UNMUTE_PHONE = "com.ahmet.zad_almumin.ACTION_UNMUTE_PHONE"
        const val ACTION_UNMUTE_NOW = "com.ahmet.zad_almumin.ACTION_UNMUTE_NOW"

        const val EXTRA_SLOT_INDEX = "extra_slot_index"
        const val EXTRA_ADHAN_HOUR = "extra_adhan_hour"
        const val EXTRA_ADHAN_MINUTE = "extra_adhan_minute"
        const val EXTRA_DELAY_MINUTES = "extra_delay_minutes"
        const val EXTRA_DURATION_MINUTES = "extra_duration_minutes"
        const val EXTRA_PRAYER_LABEL = "extra_prayer_label"
        const val EXTRA_PRAYER_KEY = "extra_prayer_key"
    }

    override fun onReceive(context: Context, intent: Intent?) {
        val action = intent?.action ?: return
        when (action) {
            ACTION_MUTE_PHONE -> {
                val slotIndex = intent.getIntExtra(EXTRA_SLOT_INDEX, 0)
                val adhanHour = intent.getIntExtra(EXTRA_ADHAN_HOUR, -1)
                val adhanMinute = intent.getIntExtra(EXTRA_ADHAN_MINUTE, -1)
                val delayMinutes = intent.getIntExtra(EXTRA_DELAY_MINUTES, 0)
                val durationMinutes = intent.getIntExtra(EXTRA_DURATION_MINUTES, 20)
                val prayerLabel = intent.getStringExtra(EXTRA_PRAYER_LABEL) ?: ""
                val prayerKey = intent.getStringExtra(EXTRA_PRAYER_KEY) ?: ""

                PrayerAutoMuteScheduler.muteNow(
                    context = context,
                    slotIndex = slotIndex,
                    durationMinutes = durationMinutes,
                    prayerLabel = prayerLabel,
                )

                if (adhanHour in 0..23 && adhanMinute in 0..59) {
                    PrayerAutoMuteScheduler.scheduleSinglePrayerMute(
                        context = context,
                        slotIndex = slotIndex,
                        adhanHour = adhanHour,
                        adhanMinute = adhanMinute,
                        delayMinutes = delayMinutes,
                        durationMinutes = durationMinutes,
                        prayerLabel = prayerLabel,
                        prayerKey = prayerKey,
                        forceNextDay = true,
                    )
                }
            }

            ACTION_UNMUTE_PHONE,
            ACTION_UNMUTE_NOW -> {
                PrayerAutoMuteScheduler.unmuteNow(context)
            }

            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_LOCKED_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED,
            "android.intent.action.QUICKBOOT_POWERON",
            "com.htc.intent.action.QUICKBOOT_POWERON",
            AlarmManager.ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED -> {
                PrayerAutoMuteScheduler.rescheduleAllSaved(context)
            }
        }
    }
}
