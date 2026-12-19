package com.ahmet.zad_almumin

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat
import java.util.Calendar

/**
 * Lightweight, zero-polling native Android foreground service that keeps a
 * silent, persistent prayer-times & Hijri-date widget pinned in the device
 * notification shade ("البرداية") even when the Flutter app is closed.
 *
 * Logic:
 *  - Shows Hijri date + current/upcoming prayer clock time.
 *  - For the first 20 minutes after any prayer Adhan, displays how many minutes
 *    have elapsed since that prayer (e.g., "مضى على أذان الظهر ١٢ دقيقة").
 *  - After 20 minutes, automatically switches to the next upcoming prayer and
 *    shows the remaining time until it (e.g., "المتبقي على أذان العصر: ساعتان و١٠ دقائق").
 *  - Refreshes automatically on system ACTION_TIME_TICK (1-minute tick only
 *    while screen is awake) and ACTION_SCREEN_ON for virtually 0% battery cost.
 */
class PrayerBarService : Service() {

    companion object {
        const val PREFS_NAME = "zad_prayer_bar_prefs"
        const val KEY_ENABLED = "enabled"
        const val KEY_FAJR = "fajr"
        const val KEY_DUHR = "duhr"
        const val KEY_ASR = "asr"
        const val KEY_MAGHRIB = "maghrib"
        const val KEY_ISHA = "isha"
        const val KEY_HIJRI = "hijri"
        const val KEY_SAVED_DAY = "saved_day_key"

        const val CHANNEL_ID = "zad_almumin_prayer_bar_v1"
        const val NOTIFICATION_ID = 7701
        private const val POST_ADHAN_WINDOW_MINUTES = 20

        fun saveSchedule(
            context: Context,
            fajr: String,
            duhr: String,
            asr: String,
            maghrib: String,
            isha: String,
            hijri: String,
            enabled: Boolean = true,
        ) {
            val cal = Calendar.getInstance()
            val dayKey = "${cal.get(Calendar.YEAR)}-${cal.get(Calendar.MONTH) + 1}-${cal.get(Calendar.DAY_OF_MONTH)}"
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE).edit()
                .putBoolean(KEY_ENABLED, enabled)
                .putString(KEY_FAJR, fajr)
                .putString(KEY_DUHR, duhr)
                .putString(KEY_ASR, asr)
                .putString(KEY_MAGHRIB, maghrib)
                .putString(KEY_ISHA, isha)
                .putString(KEY_HIJRI, hijri)
                .putString(KEY_SAVED_DAY, dayKey)
                .apply()
        }

        fun setEnabledFlag(context: Context, enabled: Boolean) {
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE).edit()
                .putBoolean(KEY_ENABLED, enabled)
                .apply()
        }

        fun isEnabled(context: Context): Boolean {
            return context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .getBoolean(KEY_ENABLED, true)
        }

        fun startOrUpdate(context: Context) {
            if (!isEnabled(context)) {
                stop(context)
                return
            }
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            if (prefs.getString(KEY_FAJR, null).isNullOrEmpty()) return

            val intent = Intent(context, PrayerBarService::class.java)
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    context.startForegroundService(intent)
                } else {
                    context.startService(intent)
                }
            } catch (_: Exception) {
                // Gracefully ignore if OS blocks FGS start from restricted background state
            }
        }

        fun stop(context: Context) {
            try {
                context.stopService(Intent(context, PrayerBarService::class.java))
            } catch (_: Exception) {
            }
            try {
                val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                nm.cancel(NOTIFICATION_ID)
            } catch (_: Exception) {
            }
        }
    }

    private data class PrayerSlot(val nameAr: String, val rawTime: String, val totalMinutes: Int)

    private var receiverRegistered = false

    private val tickReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (!isEnabled(this@PrayerBarService)) {
                stopSelf()
                return
            }
            refreshNotification()
        }
    }

    override fun onCreate() {
        super.onCreate()
        ensureChannel()
        registerTickReceiver()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (!isEnabled(this)) {
            stopSelf()
            return START_NOT_STICKY
        }
        val notification = buildNotification()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE,
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
        return START_STICKY
    }

    override fun onDestroy() {
        if (receiverRegistered) {
            try {
                unregisterReceiver(tickReceiver)
            } catch (_: Exception) {
            }
            receiverRegistered = false
        }
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun registerTickReceiver() {
        if (receiverRegistered) return
        val filter = IntentFilter().apply {
            addAction(Intent.ACTION_TIME_TICK)
            addAction(Intent.ACTION_TIME_CHANGED)
            addAction(Intent.ACTION_TIMEZONE_CHANGED)
            addAction(Intent.ACTION_DATE_CHANGED)
            addAction(Intent.ACTION_SCREEN_ON)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(tickReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            registerReceiver(tickReceiver, filter)
        }
        receiverRegistered = true
    }

    private fun ensureChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val existing = nm.getNotificationChannel(CHANNEL_ID)
            if (existing == null) {
                val channel = NotificationChannel(
                    CHANNEL_ID,
                    "شريط مواقيت الصلاة الدائم",
                    NotificationManager.IMPORTANCE_LOW,
                ).apply {
                    description = "يعرض التاريخ الهجري وموعد الصلاة القادمة والوقت المتبقي في شريط الإشعارات"
                    setSound(null, null)
                    enableVibration(false)
                    setShowBadge(false)
                    lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                }
                nm.createNotificationChannel(channel)
            }
        }
    }

    private fun refreshNotification() {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.notify(NOTIFICATION_ID, buildNotification())
    }

    private fun buildNotification(): Notification {
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val fajrStr = prefs.getString(KEY_FAJR, "05:00") ?: "05:00"
        val duhrStr = prefs.getString(KEY_DUHR, "12:15") ?: "12:15"
        val asrStr = prefs.getString(KEY_ASR, "15:30") ?: "15:30"
        val maghribStr = prefs.getString(KEY_MAGHRIB, "18:00") ?: "18:00"
        val ishaStr = prefs.getString(KEY_ISHA, "19:30") ?: "19:30"

        val cal = Calendar.getInstance()
        val todayKey = "${cal.get(Calendar.YEAR)}-${cal.get(Calendar.MONTH) + 1}-${cal.get(Calendar.DAY_OF_MONTH)}"
        val savedDayKey = prefs.getString(KEY_SAVED_DAY, "")
        val savedHijri = prefs.getString(KEY_HIJRI, "") ?: ""
        val hijriLabel = if (savedDayKey == todayKey && savedHijri.isNotEmpty()) {
            savedHijri
        } else {
            computeArabicHijriDate(cal)
        }

        val prayers = listOf(
            PrayerSlot("الفجر", fajrStr, parseMinutes(fajrStr)),
            PrayerSlot("الظهر", duhrStr, parseMinutes(duhrStr)),
            PrayerSlot("العصر", asrStr, parseMinutes(asrStr)),
            PrayerSlot("المغرب", maghribStr, parseMinutes(maghribStr)),
            PrayerSlot("العشاء", ishaStr, parseMinutes(ishaStr)),
        )

        val nowMin = cal.get(Calendar.HOUR_OF_DAY) * 60 + cal.get(Calendar.MINUTE)

        // Check if we are within 0..20 minutes after the most recent prayer Adhan
        var recentPrayer: PrayerSlot? = null
        var elapsedMin = -1
        for (p in prayers) {
            if (p.totalMinutes <= nowMin) {
                val diff = nowMin - p.totalMinutes
                if (elapsedMin == -1 || diff < elapsedMin) {
                    elapsedMin = diff
                    recentPrayer = p
                }
            }
        }
        // Handle midnight wrap (e.g. Isha at 23:50 and now is 00:05)
        if (recentPrayer == null) {
            val isha = prayers.last()
            val wrappedDiff = (1440 - isha.totalMinutes) + nowMin
            if (wrappedDiff in 0..POST_ADHAN_WINDOW_MINUTES) {
                recentPrayer = isha
                elapsedMin = wrappedDiff
            }
        }

        // Determine next upcoming prayer strictly after nowMin (or tomorrow's Fajr)
        val nextPrayer = prayers.firstOrNull { it.totalMinutes > nowMin } ?: prayers.first()
        val remainingToNext = if (nextPrayer.totalMinutes > nowMin) {
            nextPrayer.totalMinutes - nowMin
        } else {
            (1440 - nowMin) + nextPrayer.totalMinutes
        }

        val title: String
        val body: String
        if (recentPrayer != null && elapsedMin in 0..POST_ADHAN_WINDOW_MINUTES) {
            title = "أذان ${recentPrayer.nameAr} (${toArabicDigits(recentPrayer.rawTime)}) • $hijriLabel"
            body = if (elapsedMin == 0) {
                "حان الآن موعد أذان ${recentPrayer.nameAr} • القادم: ${nextPrayer.nameAr} (${toArabicDigits(nextPrayer.rawTime)})"
            } else {
                "مضى على أذان ${recentPrayer.nameAr} ${formatMinutesAr(elapsedMin)} • القادم: ${nextPrayer.nameAr} (${toArabicDigits(nextPrayer.rawTime)})"
            }
        } else {
            title = "الصلاة القادمة: ${nextPrayer.nameAr} (${toArabicDigits(nextPrayer.rawTime)}) • $hijriLabel"
            body = "المتبقي على أذان ${nextPrayer.nameAr}: ${formatDurationAr(remainingToNext)}"
        }

        val allTimesLine =
            "الفجر ${toArabicDigits(fajrStr)}  •  الظهر ${toArabicDigits(duhrStr)}  •  العصر ${toArabicDigits(asrStr)}  •  المغرب ${toArabicDigits(maghribStr)}  •  العشاء ${toArabicDigits(ishaStr)}"

        val launchIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
        }
        val pendingIntent = PendingIntent.getActivity(
            this,
            NOTIFICATION_ID,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(body)
            .setSubText(hijriLabel)
            .setStyle(
                NotificationCompat.BigTextStyle()
                    .setBigContentTitle(title)
                    .bigText("$body\n$allTimesLine"),
            )
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setSilent(true)
            .setShowWhen(false)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setCategory(NotificationCompat.CATEGORY_STATUS)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setContentIntent(pendingIntent)
            .build()
    }

    private fun parseMinutes(hhmm: String): Int {
        val parts = hhmm.trim().split(":")
        val h = parts.getOrNull(0)?.toIntOrNull() ?: 0
        val m = parts.getOrNull(1)?.toIntOrNull() ?: 0
        return (h.coerceIn(0, 23) * 60) + m.coerceIn(0, 59)
    }

    private fun formatMinutesAr(minutes: Int): String {
        val n = toArabicDigits(minutes.toString())
        return when {
            minutes == 1 -> "دقيقة واحدة"
            minutes == 2 -> "دقيقتان"
            minutes in 3..10 -> "$n دقائق"
            else -> "$n دقيقة"
        }
    }

    private fun formatDurationAr(totalMinutes: Int): String {
        val safe = totalMinutes.coerceAtLeast(1)
        val hours = safe / 60
        val mins = safe % 60
        if (hours == 0) return formatMinutesAr(mins)
        val hoursPart = when {
            hours == 1 -> "ساعة"
            hours == 2 -> "ساعتان"
            hours in 3..10 -> "${toArabicDigits(hours.toString())} ساعات"
            else -> "${toArabicDigits(hours.toString())} ساعة"
        }
        return if (mins == 0) hoursPart else "$hoursPart و${formatMinutesAr(mins)}"
    }

    private fun toArabicDigits(input: String): String {
        val arabic = charArrayOf('٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩')
        val sb = StringBuilder(input.length)
        for (c in input) {
            if (c in '0'..'9') sb.append(arabic[c - '0']) else sb.append(c)
        }
        return sb.toString()
    }

    private fun computeArabicHijriDate(cal: Calendar): String {
        val gYear = cal.get(Calendar.YEAR)
        val gMonth = cal.get(Calendar.MONTH) + 1
        val gDay = cal.get(Calendar.DAY_OF_MONTH)

        val jd = ((1461 * (gYear + 4800 + ((gMonth - 14) / 12))) / 4) +
            ((367 * (gMonth - 2 - 12 * ((gMonth - 14) / 12))) / 12) -
            ((3 * ((gYear + 4900 + ((gMonth - 14) / 12)) / 100)) / 4) +
            gDay - 32075
        var l = jd - 1948440 + 10632
        val n = (l - 1) / 10631
        l = l - 10631 * n + 354
        val j = ((10985 - l) / 5316) * ((50 * l) / 17719) +
            (l / 5670) * ((43 * l) / 15238)
        l = l - ((30 - j) / 15) * ((17719 * j) / 50) - (j / 16) * ((15238 * j) / 43) + 29
        val month = (24 * l) / 709
        val day = l - (709 * month) / 24
        val year = 30 * n + j - 30

        val months = arrayOf(
            "محرّم", "صفر", "ربيع الأول", "ربيع الآخر",
            "جمادى الأولى", "جمادى الآخرة", "رجب", "شعبان",
            "رمضان", "شوّال", "ذو القعدة", "ذو الحجة",
        )
        val monthName = months[(month - 1).coerceIn(0, 11)]
        return "${toArabicDigits(day.toString())} $monthName ${toArabicDigits(year.toString())} هـ"
    }
}
