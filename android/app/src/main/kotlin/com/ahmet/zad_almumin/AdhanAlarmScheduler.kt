package com.ahmet.zad_almumin

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import org.json.JSONObject
import java.util.Calendar

/**
 * Schedules, persists, cancels, and restores daily native Adhan alarms using
 * Android [AlarmManager.setAlarmClock] (with graceful fallback when exact alarm
 * permission is revoked on Android 12+).
 */
object AdhanAlarmScheduler {
    private const val PREFS_NAME = "zad_adhan_alarms_prefs"
    private const val KEY_ALARMS_PREFIX = "adhan_alarm_"

    fun scheduleDailyAdhan(
        context: Context,
        id: Int,
        hour: Int,
        minute: Int,
        title: String,
        body: String,
        rawName: String,
        stopLabel: String,
        forceNextDay: Boolean = false,
    ) {
        saveRecord(
            context = context,
            id = id,
            hour = hour,
            minute = minute,
            title = title,
            body = body,
            rawName = rawName,
            stopLabel = stopLabel,
        )

        val triggerAt = computeNextTriggerMillis(hour, minute, forceNextDay = forceNextDay)
        scheduleAlarmIntent(
            context = context,
            id = id,
            triggerAtMillis = triggerAt,
            hour = hour,
            minute = minute,
            title = title,
            body = body,
            rawName = rawName,
            stopLabel = stopLabel,
            repeating = true,
        )
    }

    fun scheduleOneShotTestAdhan(
        context: Context,
        id: Int,
        delaySeconds: Int,
        title: String,
        body: String,
        rawName: String,
        stopLabel: String,
    ) {
        val safeDelay = delaySeconds.coerceAtLeast(1)
        val triggerAt = System.currentTimeMillis() + (safeDelay * 1000L)
        scheduleAlarmIntent(
            context = context,
            id = id,
            triggerAtMillis = triggerAt,
            hour = 0,
            minute = 0,
            title = title,
            body = body,
            rawName = rawName,
            stopLabel = stopLabel,
            repeating = false,
        )
    }

    fun cancelAdhan(context: Context, id: Int) {
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .remove("$KEY_ALARMS_PREFIX$id")
            .apply()

        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, AdhanAlarmReceiver::class.java).apply {
            action = AdhanAlarmReceiver.ACTION_FIRE_ADHAN
        }
        val pi = PendingIntent.getBroadcast(
            context,
            id,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        alarmManager.cancel(pi)
        pi.cancel()
    }

    fun rescheduleAllSaved(context: Context) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        for ((key, value) in prefs.all) {
            if (!key.startsWith(KEY_ALARMS_PREFIX) || value !is String) continue
            try {
                val json = JSONObject(value)
                val id = json.getInt("id")
                val hour = json.getInt("hour")
                val minute = json.getInt("minute")
                val title = json.optString("title", "الأذان")
                val body = json.optString("body", "حيّ على الصلاة، حيّ على الفلاح")
                val rawName = json.optString("rawName", "adhan_makkah")
                val stopLabel = json.optString("stopLabel", "إيقاف الأذان")

                val triggerAt = computeNextTriggerMillis(hour, minute, forceNextDay = false)
                scheduleAlarmIntent(
                    context = context,
                    id = id,
                    triggerAtMillis = triggerAt,
                    hour = hour,
                    minute = minute,
                    title = title,
                    body = body,
                    rawName = rawName,
                    stopLabel = stopLabel,
                    repeating = true,
                )
            } catch (_: Exception) {
                // Skip corrupted entry
            }
        }
    }

    private fun scheduleAlarmIntent(
        context: Context,
        id: Int,
        triggerAtMillis: Long,
        hour: Int,
        minute: Int,
        title: String,
        body: String,
        rawName: String,
        stopLabel: String,
        repeating: Boolean,
    ) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val fireIntent = Intent(context, AdhanAlarmReceiver::class.java).apply {
            action = AdhanAlarmReceiver.ACTION_FIRE_ADHAN
            putExtra(AdhanPlaybackService.EXTRA_NOTIFICATION_ID, id)
            putExtra(AdhanPlaybackService.EXTRA_TITLE, title)
            putExtra(AdhanPlaybackService.EXTRA_BODY, body)
            putExtra(AdhanPlaybackService.EXTRA_RAW_NAME, rawName)
            putExtra(AdhanPlaybackService.EXTRA_STOP_LABEL, stopLabel)
            putExtra(AdhanAlarmReceiver.EXTRA_HOUR, hour)
            putExtra(AdhanAlarmReceiver.EXTRA_MINUTE, minute)
            putExtra(AdhanAlarmReceiver.EXTRA_REPEATING, repeating)
        }
        val operationPi = PendingIntent.getBroadcast(
            context,
            id,
            fireIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val canUseExact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
            alarmManager.canScheduleExactAlarms()

        try {
            if (canUseExact) {
                val showIntent = context.packageManager
                    .getLaunchIntentForPackage(context.packageName)
                    ?: Intent(context, MainActivity::class.java)
                val showPi = PendingIntent.getActivity(
                    context,
                    id + 10000,
                    showIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                )
                val info = AlarmManager.AlarmClockInfo(triggerAtMillis, showPi)
                alarmManager.setAlarmClock(info, operationPi)
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    triggerAtMillis,
                    operationPi,
                )
            } else {
                alarmManager.set(AlarmManager.RTC_WAKEUP, triggerAtMillis, operationPi)
            }
        } catch (_: SecurityException) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    triggerAtMillis,
                    operationPi,
                )
            }
        }
    }

    private fun saveRecord(
        context: Context,
        id: Int,
        hour: Int,
        minute: Int,
        title: String,
        body: String,
        rawName: String,
        stopLabel: String,
    ) {
        val json = JSONObject().apply {
            put("id", id)
            put("hour", hour)
            put("minute", minute)
            put("title", title)
            put("body", body)
            put("rawName", rawName)
            put("stopLabel", stopLabel)
        }
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putString("$KEY_ALARMS_PREFIX$id", json.toString())
            .apply()
    }

    private fun computeNextTriggerMillis(
        hour: Int,
        minute: Int,
        forceNextDay: Boolean,
    ): Long {
        val now = Calendar.getInstance()
        val target = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, hour)
            set(Calendar.MINUTE, minute)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        if (forceNextDay || !target.after(now)) {
            target.add(Calendar.DAY_OF_YEAR, 1)
        }
        return target.timeInMillis
    }
}
