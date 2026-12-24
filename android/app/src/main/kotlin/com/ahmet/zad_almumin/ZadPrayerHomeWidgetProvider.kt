package com.ahmet.zad_almumin

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import java.util.Calendar

/**
 * Native Android Home Screen Widget ("زاد اليوم ومواقيت الصلاة").
 * Displays Hijri date, current/next prayer countdown (including 20-minute post-Adhan elapsed),
 * compact 5-prayer schedule highlighting the active/upcoming slot, and a daily rotating zikr/ayah.
 */
class ZadPrayerHomeWidgetProvider : AppWidgetProvider() {

    companion object {
        private val DAILY_ZIKRS = arrayOf(
            "﴿أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ﴾",
            "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ",
            "﴿فَاذْكُرُونِي أَذْكُرْكُمْ وَاشْكُرُوا لِي وَلَا تَكْفُرُونِ﴾",
            "لَا إِلَهَ إِلَّا أَنْتَ سُبْحَانَكَ إِنِّي كُنْتُ مِنَ الظَّالِمِينَ",
            "اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ ﷺ",
            "﴿إِنَّ مَعَ الْعُسْرِ يُسْراً﴾",
            "حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ",
            "لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ الْعَلِيِّ الْعَظِيمِ",
            "﴿وَمَن يَتَوَكَّلْ عَلَى اللَّهِ فَهُوَ حَسْبُهُ﴾",
            "أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ وَأَتُوبُ إِلَيْهِ",
            "﴿رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً﴾",
            "اللَّهُمَّ أَعِنِّي عَلَى ذِكْرِكَ وَشُكْرِكَ وَحُسْنِ عِبَادَتِكَ",
        )

        fun updateAllWidgets(context: Context) {
            try {
                val manager = AppWidgetManager.getInstance(context)
                val component = ComponentName(context, ZadPrayerHomeWidgetProvider::class.java)
                val ids = manager.getAppWidgetIds(component)
                if (ids.isEmpty()) return
                val views = buildWidgetViews(context)
                for (id in ids) {
                    manager.updateAppWidget(id, views)
                }
            } catch (_: Exception) {
                // Gracefully ignore if widget host is unavailable
            }
        }

        fun buildWidgetViews(context: Context): RemoteViews {
            val snap = PrayerBarService.computeSnapshot(context)
            val views = RemoteViews(context.packageName, R.layout.widget_home_prayer)

            views.setTextViewText(R.id.tv_widget_hijri, snap.hijriLabel)
            views.setTextViewText(R.id.tv_widget_headline, snap.headline)
            views.setTextViewText(R.id.tv_widget_countdown, snap.badgeText)

            views.setTextViewText(R.id.w_time_fajr, PrayerBarService.toArabicDigits(snap.fajr))
            views.setTextViewText(R.id.w_time_sunrise, PrayerBarService.toArabicDigits(snap.sunrise))
            views.setTextViewText(R.id.w_time_duhr, PrayerBarService.toArabicDigits(snap.duhr))
            views.setTextViewText(R.id.w_time_asr, PrayerBarService.toArabicDigits(snap.asr))
            views.setTextViewText(R.id.w_time_maghrib, PrayerBarService.toArabicDigits(snap.maghrib))
            views.setTextViewText(R.id.w_time_isha, PrayerBarService.toArabicDigits(snap.isha))

            val slotIds = intArrayOf(
                R.id.w_slot_fajr,
                R.id.w_slot_sunrise,
                R.id.w_slot_duhr,
                R.id.w_slot_asr,
                R.id.w_slot_maghrib,
                R.id.w_slot_isha,
            )
            for (i in slotIds.indices) {
                val bg = if (i == snap.highlightIndex) {
                    R.drawable.bg_widget_slot_active
                } else {
                    R.drawable.bg_widget_slot_idle
                }
                views.setInt(slotIds[i], "setBackgroundResource", bg)
            }

            val dayOfYear = Calendar.getInstance().get(Calendar.DAY_OF_YEAR)
            val zikr = DAILY_ZIKRS[dayOfYear % DAILY_ZIKRS.size]
            views.setTextViewText(R.id.tv_widget_daily_zikr, zikr)

            val launchIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            }
            val pendingIntent = PendingIntent.getActivity(
                context,
                7702,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.widget_root, pendingIntent)

            return views
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        val views = buildWidgetViews(context)
        for (appWidgetId in appWidgetIds) {
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
