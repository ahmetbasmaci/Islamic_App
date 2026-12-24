package com.ahmet.zad_almumin

import android.content.Context
import org.json.JSONObject
import java.util.Calendar
import java.util.Locale

/**
 * Offline 30-day prayer-time calendar store backed by [SharedPreferences].
 *
 * Keeps exact daily Fajr, Sunrise, Dhuhr, Asr, Maghrib, Isha times and Hijri
 * dates for up to 30+ days ahead so that:
 * - [PrayerBarService] and [ZadPrayerHomeWidgetProvider] automatically roll
 *   over at midnight with exact daily times even completely offline.
 * - [AdhanAlarmScheduler] and [PrayerAutoMuteScheduler] schedule tomorrow's
 *   exact prayer minute (zero daily drift) without opening the app or needing
 *   an internet connection.
 */
object PrayerScheduleCalendarStore {
    private const val PREFS_NAME = "zad_prayer_calendar_prefs"
    private const val KEY_DAYS_JSON = "days_json"

    data class DaySchedule(
        val dateKey: String,
        val fajr: String,
        val sunrise: String,
        val duhr: String,
        val asr: String,
        val maghrib: String,
        val isha: String,
        val hijri: String,
    )

    fun formatDateKey(cal: Calendar): String {
        val y = cal.get(Calendar.YEAR)
        val m = cal.get(Calendar.MONTH) + 1
        val d = cal.get(Calendar.DAY_OF_MONTH)
        return String.format(Locale.US, "%04d-%02d-%02d", y, m, d)
    }

    fun saveCalendar(context: Context, daysJson: String) {
        if (daysJson.isBlank()) return
        try {
            // Validate JSON before saving
            JSONObject(daysJson)
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putString(KEY_DAYS_JSON, daysJson)
                .apply()
        } catch (_: Exception) {
            // Ignore malformed payload
        }
    }

    fun getDay(context: Context, cal: Calendar): DaySchedule? {
        val raw = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .getString(KEY_DAYS_JSON, null) ?: return null
        return try {
            val root = JSONObject(raw)
            val key = formatDateKey(cal)
            val exact = root.optJSONObject(key)
            if (exact != null) {
                parseDay(key, exact)
            } else {
                // Graceful fallback if offline beyond the 30-day window: pick closest date key
                var bestKey: String? = null
                val keys = root.keys()
                while (keys.hasNext()) {
                    val candidate = keys.next()
                    if (bestKey == null || candidate > bestKey) {
                        bestKey = candidate
                    }
                }
                if (bestKey != null) parseDay(bestKey, root.getJSONObject(bestKey)) else null
            }
        } catch (_: Exception) {
            null
        }
    }

    fun getPrayerHourMinuteForDate(
        context: Context,
        prayerKey: String,
        cal: Calendar,
    ): Pair<Int, Int>? {
        if (prayerKey.isBlank()) return null
        val day = getDay(context, cal) ?: return null
        val hhmm = when (prayerKey.lowercase(Locale.US)) {
            "fajr", "fajradhan" -> day.fajr
            "sunrise", "sun" -> day.sunrise
            "duhr", "dhuhr", "duhradhan" -> day.duhr
            "asr", "asradhan" -> day.asr
            "maghrib", "maghribadhan" -> day.maghrib
            "isha", "ishaadhan" -> day.isha
            else -> return null
        }
        val parts = hhmm.trim().split(":")
        val h = parts.getOrNull(0)?.toIntOrNull() ?: return null
        val m = parts.getOrNull(1)?.toIntOrNull() ?: return null
        if (h !in 0..23 || m !in 0..59) return null
        return h to m
    }

    private fun parseDay(dateKey: String, obj: JSONObject): DaySchedule {
        return DaySchedule(
            dateKey = dateKey,
            fajr = obj.optString("fajr", "05:00"),
            sunrise = obj.optString("sunrise", "06:30"),
            duhr = obj.optString("duhr", "12:15"),
            asr = obj.optString("asr", "15:30"),
            maghrib = obj.optString("maghrib", "18:00"),
            isha = obj.optString("isha", "19:30"),
            hijri = obj.optString("hijri", ""),
        )
    }
}
