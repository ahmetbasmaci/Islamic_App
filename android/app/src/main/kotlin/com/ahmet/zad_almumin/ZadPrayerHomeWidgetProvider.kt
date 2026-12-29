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
 * Localized automatically across AR / EN / TR using the app's active locale.
 */
class ZadPrayerHomeWidgetProvider : AppWidgetProvider() {

    companion object {
        private val DAILY_ZIKRS_AR = arrayOf(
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

        private val DAILY_ZIKRS_EN = arrayOf(
            "Verily, in the remembrance of Allah do hearts find rest.",
            "Glory be to Allah and praise Him; Glory be to Allah the Almighty.",
            "So remember Me; I will remember you.",
            "Verily, with hardship comes ease.",
            "Sufficient for us is Allah, and He is the best Disposer of affairs.",
            "And whoever relies upon Allah — He is sufficient for him.",
        )

        private val DAILY_ZIKRS_TR = arrayOf(
            "Bilesiniz ki, kalpler ancak Allah'ı anmakla huzur bulur.",
            "Sübhanallahi ve bihamdihi, Sübhanallahil azim.",
            "Beni anın ki, ben de sizi anayım.",
            "Şüphesiz zorlukla beraber bir kolaylık vardır.",
            "Allah bize yeter, O ne güzel vekildir.",
            "Kim Allah'a tevekkül ederse, O kendisine yeter.",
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

            val brandName = when (snap.locale) {
                "en", "tr" -> "Zad Al-Mumin"
                else -> "زاد المؤمن"
            }
            views.setTextViewText(R.id.tv_widget_brand, brandName)
            views.setTextViewText(R.id.tv_widget_hijri, snap.hijriLabel)
            views.setTextViewText(R.id.tv_widget_headline, snap.headline)
            views.setTextViewText(R.id.tv_widget_countdown, snap.badgeText)

            views.setTextViewText(R.id.w_time_fajr, PrayerBarService.formatDigits(snap.fajr, snap.locale))
            views.setTextViewText(R.id.w_time_sunrise, PrayerBarService.formatDigits(snap.sunrise, snap.locale))
            views.setTextViewText(R.id.w_time_duhr, PrayerBarService.formatDigits(snap.duhr, snap.locale))
            views.setTextViewText(R.id.w_time_asr, PrayerBarService.formatDigits(snap.asr, snap.locale))
            views.setTextViewText(R.id.w_time_maghrib, PrayerBarService.formatDigits(snap.maghrib, snap.locale))
            views.setTextViewText(R.id.w_time_isha, PrayerBarService.formatDigits(snap.isha, snap.locale))

            val lbls = snap.prayerLabels.ifEmpty { PrayerBarService.prayerNamesFor(snap.locale) }
            if (lbls.size >= 6) {
                views.setTextViewText(R.id.w_label_fajr, lbls[0])
                views.setTextViewText(R.id.w_label_sunrise, lbls[1])
                views.setTextViewText(R.id.w_label_duhr, lbls[2])
                views.setTextViewText(R.id.w_label_asr, lbls[3])
                views.setTextViewText(R.id.w_label_maghrib, lbls[4])
                views.setTextViewText(R.id.w_label_isha, lbls[5])
            }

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
            val zikrs = when (snap.locale) {
                "en" -> DAILY_ZIKRS_EN
                "tr" -> DAILY_ZIKRS_TR
                else -> DAILY_ZIKRS_AR
            }
            views.setTextViewText(R.id.tv_widget_daily_zikr, zikrs[dayOfYear % zikrs.size])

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
