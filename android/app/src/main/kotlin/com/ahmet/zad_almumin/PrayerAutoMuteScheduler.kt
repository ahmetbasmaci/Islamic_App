package com.ahmet.zad_almumin

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.media.AudioManager
import android.os.Build
import androidx.core.app.NotificationCompat
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

/**
 * Schedules, executes, persists, and restores automatic silent mode around daily
 * prayers with user-configurable post-Adhan start delay (Iqamah offset) and
 * configurable mute duration.
 */
object PrayerAutoMuteScheduler {
    private const val PREFS_NAME = "zad_auto_mute_prefs"
    private const val KEY_ENABLED = "auto_mute_enabled"
    private const val KEY_WINDOWS_JSON = "auto_mute_windows_json"
    private const val KEY_NOTIF_TITLE_PREFIX = "notif_title_prefix"
    private const val KEY_NOTIF_BODY_TEMPLATE = "notif_body_template"
    private const val KEY_NOTIF_UNMUTE_ACTION = "notif_unmute_action"

    private const val KEY_IS_CURRENTLY_MUTED = "is_currently_muted"
    private const val KEY_SAVED_RINGER_MODE = "saved_ringer_mode"
    private const val KEY_SAVED_INTERRUPTION_FILTER = "saved_interruption_filter"
    private const val KEY_UNMUTE_AT_MILLIS = "unmute_at_millis"
    private const val KEY_ACTIVE_PRAYER_LABEL = "active_prayer_label"

    const val CHANNEL_ID = "zad_almumin_auto_mute_v1"
    const val NOTIFICATION_ID = 7901
    private const val MUTE_ALARM_BASE_ID = 8100
    private const val UNMUTE_ALARM_BASE_ID = 8200
    private const val MAX_SLOTS = 5

    fun isNotificationPolicyAccessGranted(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        return nm.isNotificationPolicyAccessGranted
    }

    fun isCurrentlyMuted(context: Context): Boolean {
        return context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .getBoolean(KEY_IS_CURRENTLY_MUTED, false)
    }

    fun syncSchedule(
        context: Context,
        enabled: Boolean,
        windowsJson: String,
        notifTitlePrefix: String,
        notifBodyTemplate: String,
        notifUnmuteAction: String,
    ) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit()
            .putBoolean(KEY_ENABLED, enabled)
            .putString(KEY_WINDOWS_JSON, windowsJson)
            .putString(KEY_NOTIF_TITLE_PREFIX, notifTitlePrefix)
            .putString(KEY_NOTIF_BODY_TEMPLATE, notifBodyTemplate)
            .putString(KEY_NOTIF_UNMUTE_ACTION, notifUnmuteAction)
            .apply()

        cancelAllMuteAlarms(context)

        if (!enabled) {
            if (isCurrentlyMuted(context)) {
                unmuteNow(context)
            }
            cancelAllUnmuteAlarms(context)
            return
        }

        scheduleAllFromSaved(context)
    }

    fun rescheduleAllSaved(context: Context) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

        // First recover any in-progress mute window across device reboot/time change
        if (prefs.getBoolean(KEY_IS_CURRENTLY_MUTED, false)) {
            val unmuteAt = prefs.getLong(KEY_UNMUTE_AT_MILLIS, 0L)
            if (unmuteAt <= System.currentTimeMillis()) {
                unmuteNow(context)
            } else {
                scheduleExactBroadcast(
                    context = context,
                    requestCode = UNMUTE_ALARM_BASE_ID,
                    triggerAtMillis = unmuteAt,
                    intent = Intent(context, PrayerAutoMuteReceiver::class.java).apply {
                        action = PrayerAutoMuteReceiver.ACTION_UNMUTE_PHONE
                    },
                )
            }
        }

        if (!prefs.getBoolean(KEY_ENABLED, false)) return
        cancelAllMuteAlarms(context)
        scheduleAllFromSaved(context)
    }

    private fun scheduleAllFromSaved(context: Context) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val rawJson = prefs.getString(KEY_WINDOWS_JSON, null) ?: return
        try {
            val arr = JSONArray(rawJson)
            for (i in 0 until minOf(arr.length(), MAX_SLOTS)) {
                val obj = arr.getJSONObject(i)
                if (!obj.optBoolean("enabled", true)) continue
                val adhanHour = obj.optInt("adhanHour", -1)
                val adhanMinute = obj.optInt("adhanMinute", -1)
                if (adhanHour !in 0..23 || adhanMinute !in 0..59) continue
                val delayMinutes = obj.optInt("delayMinutes", 0).coerceIn(0, 60)
                val durationMinutes = obj.optInt("durationMinutes", 20).coerceIn(1, 180)
                val prayerLabel = obj.optString("prayerLabel", "")
                val prayerKey = obj.optString("prayerKey", "")

                scheduleSinglePrayerMute(
                    context = context,
                    slotIndex = i,
                    adhanHour = adhanHour,
                    adhanMinute = adhanMinute,
                    delayMinutes = delayMinutes,
                    durationMinutes = durationMinutes,
                    prayerLabel = prayerLabel,
                    prayerKey = prayerKey,
                    forceNextDay = false,
                )
            }
        } catch (_: Exception) {
            // Ignore malformed JSON
        }
    }

    fun scheduleSinglePrayerMute(
        context: Context,
        slotIndex: Int,
        adhanHour: Int,
        adhanMinute: Int,
        delayMinutes: Int,
        durationMinutes: Int,
        prayerLabel: String,
        prayerKey: String = "",
        forceNextDay: Boolean,
    ) {
        val triggerAt = computeNextMuteTriggerMillis(
            context = context,
            adhanHour = adhanHour,
            adhanMinute = adhanMinute,
            delayMinutes = delayMinutes,
            prayerKey = prayerKey,
            forceNextDay = forceNextDay,
        )

        val intent = Intent(context, PrayerAutoMuteReceiver::class.java).apply {
            action = PrayerAutoMuteReceiver.ACTION_MUTE_PHONE
            putExtra(PrayerAutoMuteReceiver.EXTRA_SLOT_INDEX, slotIndex)
            putExtra(PrayerAutoMuteReceiver.EXTRA_ADHAN_HOUR, adhanHour)
            putExtra(PrayerAutoMuteReceiver.EXTRA_ADHAN_MINUTE, adhanMinute)
            putExtra(PrayerAutoMuteReceiver.EXTRA_DELAY_MINUTES, delayMinutes)
            putExtra(PrayerAutoMuteReceiver.EXTRA_DURATION_MINUTES, durationMinutes)
            putExtra(PrayerAutoMuteReceiver.EXTRA_PRAYER_LABEL, prayerLabel)
            putExtra(PrayerAutoMuteReceiver.EXTRA_PRAYER_KEY, prayerKey)
        }
        scheduleExactBroadcast(
            context = context,
            requestCode = MUTE_ALARM_BASE_ID + slotIndex,
            triggerAtMillis = triggerAt,
            intent = intent,
        )
    }

    fun muteNow(
        context: Context,
        slotIndex: Int,
        durationMinutes: Int,
        prayerLabel: String,
    ) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        if (!prefs.getBoolean(KEY_ENABLED, false)) return

        val am = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        val alreadyMutedByUs = prefs.getBoolean(KEY_IS_CURRENTLY_MUTED, false)
        if (!alreadyMutedByUs) {
            val prevRinger = am.ringerMode
            val prevFilter = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                nm.currentInterruptionFilter
            } else {
                0
            }
            prefs.edit()
                .putInt(KEY_SAVED_RINGER_MODE, prevRinger)
                .putInt(KEY_SAVED_INTERRUPTION_FILTER, prevFilter)
                .apply()
        }

        val muted = applySilentMode(context, am)
        if (!muted) return

        val safeDuration = durationMinutes.coerceIn(1, 180)
        val unmuteAt = System.currentTimeMillis() + (safeDuration * 60_000L)

        prefs.edit()
            .putBoolean(KEY_IS_CURRENTLY_MUTED, true)
            .putLong(KEY_UNMUTE_AT_MILLIS, unmuteAt)
            .putString(KEY_ACTIVE_PRAYER_LABEL, prayerLabel)
            .apply()

        val unmuteIntent = Intent(context, PrayerAutoMuteReceiver::class.java).apply {
            action = PrayerAutoMuteReceiver.ACTION_UNMUTE_PHONE
        }
        scheduleExactBroadcast(
            context = context,
            requestCode = UNMUTE_ALARM_BASE_ID + slotIndex.coerceIn(0, MAX_SLOTS - 1),
            triggerAtMillis = unmuteAt,
            intent = unmuteIntent,
        )

        showMutedStatusNotification(context, prayerLabel, unmuteAt)
    }

    fun unmuteNow(context: Context) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val wasMutedByUs = prefs.getBoolean(KEY_IS_CURRENTLY_MUTED, false)
        val savedRinger = prefs.getInt(KEY_SAVED_RINGER_MODE, AudioManager.RINGER_MODE_NORMAL)

        prefs.edit()
            .putBoolean(KEY_IS_CURRENTLY_MUTED, false)
            .remove(KEY_UNMUTE_AT_MILLIS)
            .remove(KEY_ACTIVE_PRAYER_LABEL)
            .apply()

        cancelAllUnmuteAlarms(context)
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.cancel(NOTIFICATION_ID)

        if (!wasMutedByUs) return

        val am = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        try {
            if (isNotificationPolicyAccessGranted(context)) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    val savedFilter = prefs.getInt(
                        KEY_SAVED_INTERRUPTION_FILTER,
                        NotificationManager.INTERRUPTION_FILTER_ALL,
                    )
                    if (savedFilter != NotificationManager.INTERRUPTION_FILTER_UNKNOWN) {
                        nm.setInterruptionFilter(savedFilter)
                    }
                }
                am.ringerMode = savedRinger
            } else if (savedRinger == AudioManager.RINGER_MODE_NORMAL) {
                am.ringerMode = AudioManager.RINGER_MODE_NORMAL
            }
        } catch (_: Exception) {
            // Best-effort restore on OEMs with strict policy restrictions
        }
    }

    private fun applySilentMode(context: Context, am: AudioManager): Boolean {
        return try {
            if (isNotificationPolicyAccessGranted(context)) {
                am.ringerMode = AudioManager.RINGER_MODE_SILENT
                true
            } else {
                // Graceful fallback if user hasn't granted DND access yet
                am.ringerMode = AudioManager.RINGER_MODE_VIBRATE
                true
            }
        } catch (_: SecurityException) {
            try {
                am.ringerMode = AudioManager.RINGER_MODE_VIBRATE
                true
            } catch (_: Exception) {
                false
            }
        } catch (_: Exception) {
            false
        }
    }

    private fun showMutedStatusNotification(
        context: Context,
        prayerLabel: String,
        unmuteAtMillis: Long,
    ) {
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            if (nm.getNotificationChannel(CHANNEL_ID) == null) {
                val ch = NotificationChannel(
                    CHANNEL_ID,
                    "كتم الهاتف وقت الصلاة",
                    NotificationManager.IMPORTANCE_LOW,
                ).apply {
                    description = "إشعار صامت يظهر أثناء تفعيل كتم الهاتف التلقائي وقت الصلاة مع زر فك الكتم"
                    setSound(null, null)
                    enableVibration(false)
                    lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                }
                nm.createNotificationChannel(ch)
            }
        }

        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val titlePrefix = prefs.getString(KEY_NOTIF_TITLE_PREFIX, null)
            ?.takeIf { it.isNotBlank() } ?: "الهاتف مكتوم وقت الصلاة"
        val bodyTemplate = prefs.getString(KEY_NOTIF_BODY_TEMPLATE, null)
            ?.takeIf { it.isNotBlank() } ?: "سيُعاد الصوت تلقائياً الساعة {time}"
        val unmuteLabel = prefs.getString(KEY_NOTIF_UNMUTE_ACTION, null)
            ?.takeIf { it.isNotBlank() } ?: "فك الكتم الآن"

        val formattedTime = SimpleDateFormat("HH:mm", Locale.getDefault()).format(Date(unmuteAtMillis))
        val title = if (prayerLabel.isNotBlank()) "$titlePrefix • $prayerLabel" else titlePrefix
        val body = bodyTemplate.replace("{time}", formattedTime)

        val unmuteIntent = Intent(context, PrayerAutoMuteReceiver::class.java).apply {
            action = PrayerAutoMuteReceiver.ACTION_UNMUTE_NOW
        }
        val unmutePi = PendingIntent.getBroadcast(
            context,
            NOTIFICATION_ID + 1,
            unmuteIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val launchIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)
            ?: Intent(context, MainActivity::class.java)
        val contentPi = PendingIntent.getActivity(
            context,
            NOTIFICATION_ID,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val notif = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_zad_almumin)
            .setContentTitle(title)
            .setContentText(body)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setOngoing(true)
            .setSound(null)
            .setContentIntent(contentPi)
            .addAction(0, unmuteLabel, unmutePi)
            .build()

        try {
            nm.notify(NOTIFICATION_ID, notif)
        } catch (_: Exception) {
            // Ignore if POST_NOTIFICATIONS is revoked
        }
    }

    private fun computeNextMuteTriggerMillis(
        context: Context,
        adhanHour: Int,
        adhanMinute: Int,
        delayMinutes: Int,
        prayerKey: String,
        forceNextDay: Boolean,
    ): Long {
        val now = Calendar.getInstance()
        val target = Calendar.getInstance()
        if (forceNextDay) {
            target.add(Calendar.DAY_OF_YEAR, 1)
        }
        val initialHM = PrayerScheduleCalendarStore.getPrayerHourMinuteForDate(
            context,
            prayerKey,
            target,
        ) ?: (adhanHour to adhanMinute)

        target.set(Calendar.HOUR_OF_DAY, initialHM.first)
        target.set(Calendar.MINUTE, initialHM.second)
        target.set(Calendar.SECOND, 0)
        target.set(Calendar.MILLISECOND, 0)
        target.add(Calendar.MINUTE, delayMinutes)

        if (!target.after(now)) {
            val nextDay = Calendar.getInstance().apply { add(Calendar.DAY_OF_YEAR, 1) }
            val nextHM = PrayerScheduleCalendarStore.getPrayerHourMinuteForDate(
                context,
                prayerKey,
                nextDay,
            ) ?: initialHM
            nextDay.set(Calendar.HOUR_OF_DAY, nextHM.first)
            nextDay.set(Calendar.MINUTE, nextHM.second)
            nextDay.set(Calendar.SECOND, 0)
            nextDay.set(Calendar.MILLISECOND, 0)
            nextDay.add(Calendar.MINUTE, delayMinutes)
            return nextDay.timeInMillis
        }
        return target.timeInMillis
    }

    private fun scheduleExactBroadcast(
        context: Context,
        requestCode: Int,
        triggerAtMillis: Long,
        intent: Intent,
    ) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pi = PendingIntent.getBroadcast(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val canExact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
            alarmManager.canScheduleExactAlarms()
        try {
            if (canExact && Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pi)
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pi)
            } else {
                alarmManager.set(AlarmManager.RTC_WAKEUP, triggerAtMillis, pi)
            }
        } catch (_: SecurityException) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pi)
            }
        }
    }

    private fun cancelAllMuteAlarms(context: Context) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        for (i in 0 until MAX_SLOTS) {
            val intent = Intent(context, PrayerAutoMuteReceiver::class.java).apply {
                action = PrayerAutoMuteReceiver.ACTION_MUTE_PHONE
            }
            val pi = PendingIntent.getBroadcast(
                context,
                MUTE_ALARM_BASE_ID + i,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            alarmManager.cancel(pi)
            pi.cancel()
        }
    }

    private fun cancelAllUnmuteAlarms(context: Context) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        for (i in 0 until MAX_SLOTS) {
            val intent = Intent(context, PrayerAutoMuteReceiver::class.java).apply {
                action = PrayerAutoMuteReceiver.ACTION_UNMUTE_PHONE
            }
            val pi = PendingIntent.getBroadcast(
                context,
                UNMUTE_ALARM_BASE_ID + i,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            alarmManager.cancel(pi)
            pi.cancel()
        }
    }
}
