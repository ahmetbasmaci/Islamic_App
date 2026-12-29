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
import android.widget.RemoteViews
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import java.util.Calendar

/**
 * Lightweight, zero-polling native Android foreground service that keeps a
 * silent, custom graphical RTL prayer-times & Hijri-date widget pinned in the
 * device notification shade ("البرداية") even when the Flutter app is closed.
 *
 * Also automatically synchronizes [ZadPrayerHomeWidgetProvider] on every minute tick.
 */
class PrayerBarService : Service() {

    data class PrayerSnapshot(
        val fajr: String,
        val sunrise: String,
        val duhr: String,
        val asr: String,
        val maghrib: String,
        val isha: String,
        val hijriLabel: String,
        val headline: String,
        val badgeText: String,
        val subtitle: String,
        val highlightIndex: Int,
        val locale: String = "ar",
        val prayerLabels: List<String> = emptyList(),
    )

    companion object {
        const val PREFS_NAME = "zad_prayer_bar_prefs"
        const val KEY_ENABLED = "enabled"
        const val KEY_FAJR = "fajr"
        const val KEY_SUNRISE = "sunrise"
        const val KEY_DUHR = "duhr"
        const val KEY_ASR = "asr"
        const val KEY_MAGHRIB = "maghrib"
        const val KEY_ISHA = "isha"
        const val KEY_HIJRI = "hijri"
        const val KEY_SAVED_DAY = "saved_day_key"
        const val KEY_LOCALE = "locale"

        const val CHANNEL_ID = "zad_almumin_prayer_bar_v1"
        const val NOTIFICATION_ID = 7701
        private const val POST_ADHAN_WINDOW_MINUTES = 20

        private data class PrayerSlot(
            val index: Int,
            val name: String,
            val rawTime: String,
            val totalMinutes: Int,
            val isAdhan: Boolean,
        )

        fun prayerNamesFor(locale: String): List<String> = when (locale) {
            "en" -> listOf("Fajr", "Sunrise", "Dhuhr", "Asr", "Maghrib", "Isha")
            "tr" -> listOf("İmsak", "Güneş", "Öğle", "İkindi", "Akşam", "Yatsı")
            else -> listOf("الفجر", "الشروق", "الظهر", "العصر", "المغرب", "العشاء")
        }

        fun formatDigits(input: String, locale: String): String =
            if (locale == "ar") toArabicDigits(input) else input

        fun saveSchedule(
            context: Context,
            fajr: String,
            sunrise: String,
            duhr: String,
            asr: String,
            maghrib: String,
            isha: String,
            hijri: String,
            enabled: Boolean = true,
            locale: String = "ar",
        ) {
            val cal = Calendar.getInstance()
            val dayKey =
                "${cal.get(Calendar.YEAR)}-${cal.get(Calendar.MONTH) + 1}-${cal.get(Calendar.DAY_OF_MONTH)}"
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE).edit()
                .putBoolean(KEY_ENABLED, enabled)
                .putString(KEY_FAJR, fajr)
                .putString(KEY_SUNRISE, sunrise)
                .putString(KEY_DUHR, duhr)
                .putString(KEY_ASR, asr)
                .putString(KEY_MAGHRIB, maghrib)
                .putString(KEY_ISHA, isha)
                .putString(KEY_HIJRI, hijri)
                .putString(KEY_SAVED_DAY, dayKey)
                .putString(KEY_LOCALE, locale)
                .apply()
            ZadPrayerHomeWidgetProvider.updateAllWidgets(context)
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
            ZadPrayerHomeWidgetProvider.updateAllWidgets(context)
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

        fun computeSnapshot(context: Context): PrayerSnapshot {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val cal = Calendar.getInstance()
            val cachedToday = PrayerScheduleCalendarStore.getDay(context, cal)

            val fajrStr = cachedToday?.fajr ?: (prefs.getString(KEY_FAJR, "05:00") ?: "05:00")
            val sunriseStr = cachedToday?.sunrise ?: (prefs.getString(KEY_SUNRISE, "06:30") ?: "06:30")
            val duhrStr = cachedToday?.duhr ?: (prefs.getString(KEY_DUHR, "12:15") ?: "12:15")
            val asrStr = cachedToday?.asr ?: (prefs.getString(KEY_ASR, "15:30") ?: "15:30")
            val maghribStr = cachedToday?.maghrib ?: (prefs.getString(KEY_MAGHRIB, "18:00") ?: "18:00")
            val ishaStr = cachedToday?.isha ?: (prefs.getString(KEY_ISHA, "19:30") ?: "19:30")

            val locale = prefs.getString(KEY_LOCALE, "ar") ?: "ar"
            val labels = prayerNamesFor(locale)
            val todayKey =
                "${cal.get(Calendar.YEAR)}-${cal.get(Calendar.MONTH) + 1}-${cal.get(Calendar.DAY_OF_MONTH)}"
            val savedDayKey = prefs.getString(KEY_SAVED_DAY, "")
            val savedHijri = prefs.getString(KEY_HIJRI, "") ?: ""
            val hijriLabel = when {
                savedDayKey == todayKey && savedHijri.isNotEmpty() -> savedHijri
                cachedToday != null && cachedToday.hijri.isNotBlank() && locale == "ar" -> cachedToday.hijri
                else -> computeHijriDate(cal, locale)
            }

            val slots = listOf(
                PrayerSlot(0, labels[0], fajrStr, parseMinutes(fajrStr), isAdhan = true),
                PrayerSlot(1, labels[1], sunriseStr, parseMinutes(sunriseStr), isAdhan = false),
                PrayerSlot(2, labels[2], duhrStr, parseMinutes(duhrStr), isAdhan = true),
                PrayerSlot(3, labels[3], asrStr, parseMinutes(asrStr), isAdhan = true),
                PrayerSlot(4, labels[4], maghribStr, parseMinutes(maghribStr), isAdhan = true),
                PrayerSlot(5, labels[5], ishaStr, parseMinutes(ishaStr), isAdhan = true),
            )

            val nowMin = cal.get(Calendar.HOUR_OF_DAY) * 60 + cal.get(Calendar.MINUTE)

            // Check if within 0..20 minutes after the most recent prayer Adhan (excluding Sunrise)
            var recentAdhan: PrayerSlot? = null
            var elapsedMin = -1
            for (p in slots) {
                if (p.isAdhan && p.totalMinutes <= nowMin) {
                    val diff = nowMin - p.totalMinutes
                    if (elapsedMin == -1 || diff < elapsedMin) {
                        elapsedMin = diff
                        recentAdhan = p
                    }
                }
            }
            if (recentAdhan == null) {
                val isha = slots.last()
                val wrappedDiff = (1440 - isha.totalMinutes) + nowMin
                if (wrappedDiff in 0..POST_ADHAN_WINDOW_MINUTES) {
                    recentAdhan = isha
                    elapsedMin = wrappedDiff
                }
            }

            val nextInToday = slots.firstOrNull { it.totalMinutes > nowMin }
            val nextSlot: PrayerSlot
            val remainingToNext: Int
            if (nextInToday != null) {
                nextSlot = nextInToday
                remainingToNext = nextInToday.totalMinutes - nowMin
            } else {
                // Past Isha: use tomorrow's exact Fajr time from the 30-day offline calendar when available
                val tomorrowCal = (cal.clone() as Calendar).apply { add(Calendar.DAY_OF_YEAR, 1) }
                val tomorrowFajr = PrayerScheduleCalendarStore.getDay(context, tomorrowCal)?.fajr ?: fajrStr
                val tomorrowFajrMin = parseMinutes(tomorrowFajr)
                nextSlot = PrayerSlot(0, labels[0], tomorrowFajr, tomorrowFajrMin, isAdhan = true)
                remainingToNext = (1440 - nowMin) + tomorrowFajrMin
            }

            val headline: String
            val badgeText: String
            val subtitle: String
            val highlightIndex: Int

            if (recentAdhan != null && elapsedMin in 0..POST_ADHAN_WINDOW_MINUTES) {
                val adhanTime = formatDigits(recentAdhan.rawTime, locale)
                val nextTime = formatDigits(nextSlot.rawTime, locale)
                headline = when (locale) {
                    "en" -> "${recentAdhan.name} Adhan • $adhanTime"
                    "tr" -> "${recentAdhan.name} Ezanı • $adhanTime"
                    else -> "أذان ${recentAdhan.name} • $adhanTime"
                }
                badgeText = if (elapsedMin == 0) {
                    when (locale) {
                        "en" -> "Adhan now"
                        "tr" -> "Ezan vakti"
                        else -> "الآن الأذان"
                    }
                } else {
                    when (locale) {
                        "en" -> "${elapsedMin}m ago"
                        "tr" -> "${elapsedMin} dk geçti"
                        else -> "مضى ${formatMinutesAr(elapsedMin)}"
                    }
                }
                subtitle = when (locale) {
                    "en" -> "Next: ${nextSlot.name} ($nextTime)"
                    "tr" -> "Sonraki: ${nextSlot.name} ($nextTime)"
                    else -> "القادم: ${nextSlot.name} ($nextTime)"
                }
                highlightIndex = recentAdhan.index
            } else {
                val nextTime = formatDigits(nextSlot.rawTime, locale)
                headline = when (locale) {
                    "en" -> "Next: ${nextSlot.name} • $nextTime"
                    "tr" -> "Sonraki: ${nextSlot.name} • $nextTime"
                    else -> "القادم: ${nextSlot.name} • $nextTime"
                }
                badgeText = when (locale) {
                    "en" -> "In ${formatDurationCompact(remainingToNext)}"
                    "tr" -> "${formatDurationCompactTr(remainingToNext)} kaldı"
                    else -> "متبقي ${formatDurationAr(remainingToNext)}"
                }
                subtitle = when (locale) {
                    "en" -> "${nextSlot.name} at $nextTime"
                    "tr" -> "${nextSlot.name} saati $nextTime"
                    else -> if (nextSlot.isAdhan) {
                        "موعد أذان ${nextSlot.name} الساعة $nextTime"
                    } else {
                        "موعد ${nextSlot.name} الساعة $nextTime"
                    }
                }
                highlightIndex = nextSlot.index
            }

            return PrayerSnapshot(
                fajr = fajrStr,
                sunrise = sunriseStr,
                duhr = duhrStr,
                asr = asrStr,
                maghrib = maghribStr,
                isha = ishaStr,
                hijriLabel = hijriLabel,
                headline = headline,
                badgeText = badgeText,
                subtitle = subtitle,
                highlightIndex = highlightIndex,
                locale = locale,
                prayerLabels = labels,
            )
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
                minutes == 1 -> "دقيقة"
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

        fun toArabicDigits(input: String): String {
            val arabic = charArrayOf('٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩')
            val sb = StringBuilder(input.length)
            for (c in input) {
                if (c in '0'..'9') sb.append(arabic[c - '0']) else sb.append(c)
            }
            return sb.toString()
        }

        private fun formatDurationCompact(totalMinutes: Int): String {
            val safe = totalMinutes.coerceAtLeast(1)
            val h = safe / 60
            val m = safe % 60
            return when {
                h == 0 -> "${m}m"
                m == 0 -> "${h}h"
                else -> "${h}h ${m}m"
            }
        }

        private fun formatDurationCompactTr(totalMinutes: Int): String {
            val safe = totalMinutes.coerceAtLeast(1)
            val h = safe / 60
            val m = safe % 60
            return when {
                h == 0 -> "$m dk"
                m == 0 -> "$h sa"
                else -> "$h sa $m dk"
            }
        }

        fun computeHijriDate(cal: Calendar, locale: String): String {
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

            val months = when (locale) {
                "en" -> arrayOf(
                    "Muharram", "Safar", "Rabi' I", "Rabi' II",
                    "Jumada I", "Jumada II", "Rajab", "Sha'ban",
                    "Ramadan", "Shawwal", "Dhul Qa'dah", "Dhul Hijjah",
                )
                "tr" -> arrayOf(
                    "Muharrem", "Safer", "Rebiülevvel", "Rebiülahir",
                    "Cemaziyelevvel", "Cemaziyelahir", "Recep", "Şaban",
                    "Ramazan", "Şevval", "Zilkade", "Zilhicce",
                )
                else -> arrayOf(
                    "محرّم", "صفر", "ربيع الأول", "ربيع الآخر",
                    "جمادى الأولى", "جمادى الآخرة", "رجب", "شعبان",
                    "رمضان", "شوّال", "ذو القعدة", "ذو الحجة",
                )
            }
            val monthName = months[(month - 1).coerceIn(0, 11)]
            val era = when (locale) {
                "en" -> "AH"
                "tr" -> "H"
                else -> "هـ"
            }
            return "${formatDigits(day.toString(), locale)} $monthName ${formatDigits(year.toString(), locale)} $era"
        }

        fun computeArabicHijriDate(cal: Calendar): String = computeHijriDate(cal, "ar")
    }

    private var receiverRegistered = false

    private val tickReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (!isEnabled(this@PrayerBarService)) {
                stopSelf()
                return
            }
            refreshNotification()
            ZadPrayerHomeWidgetProvider.updateAllWidgets(this@PrayerBarService)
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
        ZadPrayerHomeWidgetProvider.updateAllWidgets(this)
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
        val snap = computeSnapshot(this)

        val collapsedView = RemoteViews(packageName, R.layout.notification_prayer_bar_collapsed).apply {
            setTextViewText(R.id.tv_collapsed_title, snap.headline)
            setTextViewText(R.id.tv_collapsed_hijri, snap.hijriLabel)
            setTextViewText(R.id.tv_collapsed_badge, snap.badgeText)
            setTextViewText(R.id.tv_collapsed_subtitle, snap.subtitle)
        }

        val expandedView = RemoteViews(packageName, R.layout.notification_prayer_bar_expanded).apply {
            setTextViewText(R.id.tv_exp_title, snap.headline)
            setTextViewText(R.id.tv_exp_hijri, snap.hijriLabel)
            setTextViewText(R.id.tv_exp_badge, snap.badgeText)
            setTextViewText(R.id.tv_exp_subtitle, snap.subtitle)

            setTextViewText(R.id.tv_time_fajr, formatDigits(snap.fajr, snap.locale))
            setTextViewText(R.id.tv_time_sunrise, formatDigits(snap.sunrise, snap.locale))
            setTextViewText(R.id.tv_time_duhr, formatDigits(snap.duhr, snap.locale))
            setTextViewText(R.id.tv_time_asr, formatDigits(snap.asr, snap.locale))
            setTextViewText(R.id.tv_time_maghrib, formatDigits(snap.maghrib, snap.locale))
            setTextViewText(R.id.tv_time_isha, formatDigits(snap.isha, snap.locale))

            val lbls = snap.prayerLabels.ifEmpty { prayerNamesFor(snap.locale) }
            if (lbls.size >= 6) {
                setTextViewText(R.id.tv_label_fajr, lbls[0])
                setTextViewText(R.id.tv_label_sunrise, lbls[1])
                setTextViewText(R.id.tv_label_duhr, lbls[2])
                setTextViewText(R.id.tv_label_asr, lbls[3])
                setTextViewText(R.id.tv_label_maghrib, lbls[4])
                setTextViewText(R.id.tv_label_isha, lbls[5])
            }

            val slotIds = intArrayOf(
                R.id.slot_fajr,
                R.id.slot_sunrise,
                R.id.slot_duhr,
                R.id.slot_asr,
                R.id.slot_maghrib,
                R.id.slot_isha,
            )
            for (i in slotIds.indices) {
                val bg = if (i == snap.highlightIndex) {
                    R.drawable.bg_prayer_pill_active
                } else {
                    R.drawable.bg_prayer_pill_idle
                }
                setInt(slotIds[i], "setBackgroundResource", bg)
            }
        }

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
            .setSmallIcon(R.drawable.ic_stat_zad_almumin)
            .setColor(ContextCompat.getColor(this, R.color.ic_launcher_background))
            .setContentTitle("${snap.headline} • ${snap.hijriLabel}")
            .setContentText("${snap.badgeText} — ${snap.subtitle}")
            .setCustomContentView(collapsedView)
            .setCustomBigContentView(expandedView)
            .setStyle(NotificationCompat.DecoratedCustomViewStyle())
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
}
