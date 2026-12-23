package com.ahmet.zad_almumin

import android.app.AlarmManager
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import androidx.core.app.NotificationCompat
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Posts scheduled Hadith, Azkar, Quran, Fasting, and Dua notifications on the
 * v4 sound channels AND runs a bounded 7.5-second [ShakeDetector] window via
 * [goAsync] so shaking the phone immediately silences and dismisses the
 * ringing notification — even when the app is closed or the screen is off.
 */
class SmartReminderReceiver : BroadcastReceiver() {

    companion object {
        const val ACTION_FIRE_REMINDER = "com.ahmet.zad_almumin.ACTION_FIRE_REMINDER"
        const val EXTRA_ID = "extra_id"
        const val EXTRA_REPEAT_MODE = "extra_repeat_mode"
        const val EXTRA_HOUR = "extra_hour"
        const val EXTRA_MINUTE = "extra_minute"
        const val EXTRA_WEEKDAY = "extra_weekday"
        const val EXTRA_CHANNEL_ID = "extra_channel_id"
        const val EXTRA_TITLE = "extra_title"
        const val EXTRA_BODY = "extra_body"
        const val EXTRA_PAYLOAD = "extra_payload"

        // Covers 100% of our 3.9s-7.1s notification sounds while finishing safely
        // before Android's 10-second BroadcastReceiver ANR window.
        private const val SHAKE_LISTEN_WINDOW_MS = 7_500L
    }

    override fun onReceive(context: Context, intent: Intent?) {
        val action = intent?.action ?: return
        when (action) {
            ACTION_FIRE_REMINDER -> handleFireReminder(context, intent)
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_LOCKED_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED,
            "android.intent.action.QUICKBOOT_POWERON",
            "com.htc.intent.action.QUICKBOOT_POWERON",
            AlarmManager.ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED -> {
                SmartReminderScheduler.rescheduleAllSaved(context)
            }
        }
    }

    private fun handleFireReminder(context: Context, intent: Intent) {
        val id = intent.getIntExtra(EXTRA_ID, 2000)
        val repeatMode = intent.getStringExtra(EXTRA_REPEAT_MODE) ?: SmartReminderScheduler.REPEAT_ONCE
        val hour = intent.getIntExtra(EXTRA_HOUR, 9)
        val minute = intent.getIntExtra(EXTRA_MINUTE, 0)
        val weekday = intent.getIntExtra(EXTRA_WEEKDAY, 0)
        val channelId = intent.getStringExtra(EXTRA_CHANNEL_ID) ?: "zad_almumin_reminders_v4"
        val title = intent.getStringExtra(EXTRA_TITLE) ?: "زاد المؤمن"
        val body = intent.getStringExtra(EXTRA_BODY) ?: ""
        val payload = intent.getStringExtra(EXTRA_PAYLOAD) ?: "open_home"

        postNotification(context, id, channelId, title, body, payload)

        // Reschedule recurring daily/weekly reminders
        if (repeatMode == SmartReminderScheduler.REPEAT_DAILY) {
            val next = SmartReminderScheduler.computeNextDaily(hour, minute, forceNextDay = true)
            SmartReminderScheduler.scheduleReminder(
                context = context,
                id = id,
                triggerAtMillis = next,
                repeatMode = repeatMode,
                hour = hour,
                minute = minute,
                weekday = weekday,
                channelId = channelId,
                title = title,
                body = body,
                payload = payload,
            )
        } else if (repeatMode == SmartReminderScheduler.REPEAT_WEEKLY && weekday in 1..7) {
            val next = SmartReminderScheduler.computeNextWeekly(
                dartWeekday = weekday,
                hour = hour,
                minute = minute,
                forceNextWeek = true,
            )
            SmartReminderScheduler.scheduleReminder(
                context = context,
                id = id,
                triggerAtMillis = next,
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

        if (!ShakeDetector.isEnabled(context)) return

        val appCtx = context.applicationContext
        val pendingResult = goAsync()
        val finished = AtomicBoolean(false)
        val handler = Handler(Looper.getMainLooper())
        lateinit var detector: ShakeDetector

        fun finishOnce() {
            if (finished.compareAndSet(false, true)) {
                handler.removeCallbacksAndMessages(null)
                detector.stop()
                try {
                    pendingResult.finish()
                } catch (_: Exception) {
                    // Already finished
                }
            }
        }

        detector = ShakeDetector(appCtx) {
            try {
                val nm = appCtx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                nm.cancel(id)
                AdhanPlaybackService.stopPlayback(appCtx)
            } catch (_: Exception) {
                // Ignore
            }
            finishOnce()
        }

        if (!detector.start()) {
            finishOnce()
            return
        }

        handler.postDelayed({ finishOnce() }, SHAKE_LISTEN_WINDOW_MS)
    }

    private fun postNotification(
        context: Context,
        id: Int,
        channelId: String,
        title: String,
        body: String,
        payload: String,
    ) {
        val launchIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra("notification_payload", payload)
        }
        val contentPi = PendingIntent.getActivity(
            context,
            id,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val notif = NotificationCompat.Builder(context, channelId)
            .setSmallIcon(R.drawable.ic_stat_zad_almumin)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setAutoCancel(true)
            .setContentIntent(contentPi)
            .build()

        try {
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.notify(id, notif)
        } catch (_: Exception) {
            // Ignore if POST_NOTIFICATIONS is revoked
        }
    }
}
