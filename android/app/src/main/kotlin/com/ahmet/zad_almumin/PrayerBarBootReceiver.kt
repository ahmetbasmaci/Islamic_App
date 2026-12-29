package com.ahmet.zad_almumin

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build

/**
 * Automatically restores the persistent prayer-times notification shade widget
 * after device reboot or app update when enabled by the user.
 *
 * On Android 15 (API 35+), `specialUse` foreground services may not be started
 * from `BOOT_COMPLETED`, so we refresh the home-screen widget directly instead
 * of triggering a `ForegroundServiceStartNotAllowedException`.
 */
class PrayerBarBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val action = intent?.action ?: return
        if (action == Intent.ACTION_BOOT_COMPLETED ||
            action == Intent.ACTION_LOCKED_BOOT_COMPLETED ||
            action == Intent.ACTION_MY_PACKAGE_REPLACED ||
            action == "android.intent.action.QUICKBOOT_POWERON"
        ) {
            if (Build.VERSION.SDK_INT >= 35 &&
                (action == Intent.ACTION_BOOT_COMPLETED ||
                    action == Intent.ACTION_LOCKED_BOOT_COMPLETED ||
                    action == "android.intent.action.QUICKBOOT_POWERON")
            ) {
                ZadPrayerHomeWidgetProvider.updateAllWidgets(context)
            } else {
                PrayerBarService.startOrUpdate(context)
            }
        }
    }
}
