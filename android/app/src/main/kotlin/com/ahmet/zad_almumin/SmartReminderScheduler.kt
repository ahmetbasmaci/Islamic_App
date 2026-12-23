package com.ahmet.zad_almumin

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import org.json.JSONObject
import java.util.Calendar

/**
 * Schedules and persists native Android reminder notifications (Hadith, Azkar,
 * Quran Wird, Surah Al-Kahf, Fasting, Palestine Duas) so that each notification
 * is paired with an instantaneous Shake-to-Silence listener when it fires.
 */
object SmartReminderScheduler {
    private const val PREFS_NAME = "zad_smart_reminders_prefs"
    private const val KEY_PREFIX = "rem_"

    const val REPEAT_ONCE = "once"
    const val REPEAT_DAILY = "daily"
    const val REPEAT_WEEKLY = "weekly"

    fun scheduleReminder(
        context: Context,
        id: Int,
        triggerAtMillis: Long,
        repeatMode: String,
        hour: Int,
        minute: Int,
        weekday: Int,
        channelId: String,
        title: String,
        body: String,
        payload: String,
    ) {
        val json = JSONObject().apply {
            put("id", id)
            put("triggerAtMillis", triggerAtMillis)
            put("repeatMode", repeatMode)
            put("hour", hour)
            put("minute", minute)
            put("weekday", weekday)
            put("channelId", channelId)
            put("title", title)
            put("body", body)
            put("payload", payload)
        }
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putString("$KEY_PREFIX$id", json.toString())
            .apply()

        scheduleAlarm(
            context = context,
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
    }

    fun cancelReminder(context: Context, id: Int) {
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .remove("$KEY_PREFIX$id")
            .apply()

        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, SmartReminderReceiver::class.java).apply {
            action = SmartReminderReceiver.ACTION_FIRE_REMINDER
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
        val now = System.currentTimeMillis()
        for ((key, value) in prefs.all) {
            if (!key.startsWith(KEY_PREFIX) || value !is String) continue
            try {
                val json = JSONObject(value)
                val id = json.getInt("id")
                val repeatMode = json.optString("repeatMode", REPEAT_ONCE)
                val hour = json.optInt("hour", 9)
                val minute = json.optInt("minute", 0)
                val weekday = json.optInt("weekday", 0)
                val channelId = json.optString("channelId", "zad_almumin_reminders_v4")
                val title = json.optString("title", "زاد المؤمن")
                val body = json.optString("body", "")
                val payload = json.optString("payload", "open_home")

                val triggerAt = when (repeatMode) {
                    REPEAT_DAILY -> computeNextDaily(hour, minute, forceNextDay = false)
                    REPEAT_WEEKLY -> computeNextWeekly(weekday, hour, minute, forceNextWeek = false)
                    else -> {
                        val saved = json.optLong("triggerAtMillis", 0L)
                        if (saved <= now) {
                            prefs.edit().remove(key).apply()
                            continue
                        }
                        saved
                    }
                }

                scheduleAlarm(
                    context = context,
                    id = id,
                    triggerAtMillis = triggerAt,
                    repeatMode = repeatMode,
                    hour = hour,
                    minute = minute,
                    weekday = weekday,
                    channelId = channelId,
                    title = title,
                    body = body,
                    payload = payload,
                )
            } catch (_: Exception) {
                // Skip invalid saved item
            }
        }
    }

    fun computeNextDaily(hour: Int, minute: Int, forceNextDay: Boolean): Long {
        val now = Calendar.getInstance()
        val cal = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, hour)
            set(Calendar.MINUTE, minute)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        if (forceNextDay || !cal.after(now)) {
            cal.add(Calendar.DAY_OF_YEAR, 1)
        }
        return cal.timeInMillis
    }

    /**
     * [dartWeekday] uses ISO/Dart convention: 1 = Monday .. 7 = Sunday.
     */
    fun computeNextWeekly(
        dartWeekday: Int,
        hour: Int,
        minute: Int,
        forceNextWeek: Boolean,
    ): Long {
        val calWeekday = if (dartWeekday == 7) Calendar.SUNDAY else dartWeekday + 1
        val now = Calendar.getInstance()
        val cal = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, hour)
            set(Calendar.MINUTE, minute)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        if (forceNextWeek) {
            cal.add(Calendar.DAY_OF_YEAR, 1)
        }
        while (cal.get(Calendar.DAY_OF_WEEK) != calWeekday || !cal.after(now)) {
            cal.add(Calendar.DAY_OF_YEAR, 1)
        }
        return cal.timeInMillis
    }

    private fun scheduleAlarm(
        context: Context,
        id: Int,
        triggerAtMillis: Long,
        repeatMode: String,
        hour: Int,
        minute: Int,
        weekday: Int,
        channelId: String,
        title: String,
        body: String,
        payload: String,
    ) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, SmartReminderReceiver::class.java).apply {
            action = SmartReminderReceiver.ACTION_FIRE_REMINDER
            putExtra(SmartReminderReceiver.EXTRA_ID, id)
            putExtra(SmartReminderReceiver.EXTRA_REPEAT_MODE, repeatMode)
            putExtra(SmartReminderReceiver.EXTRA_HOUR, hour)
            putExtra(SmartReminderReceiver.EXTRA_MINUTE, minute)
            putExtra(SmartReminderReceiver.EXTRA_WEEKDAY, weekday)
            putExtra(SmartReminderReceiver.EXTRA_CHANNEL_ID, channelId)
            putExtra(SmartReminderReceiver.EXTRA_TITLE, title)
            putExtra(SmartReminderReceiver.EXTRA_BODY, body)
            putExtra(SmartReminderReceiver.EXTRA_PAYLOAD, payload)
        }
        val pi = PendingIntent.getBroadcast(
            context,
            id,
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
}
