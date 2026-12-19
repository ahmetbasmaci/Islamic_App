package com.ahmet.zad_almumin

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Automatically restores the persistent prayer-times notification shade widget
 * after device reboot or app update when enabled by the user.
 */
class PrayerBarBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val action = intent?.action ?: return
        if (action == Intent.ACTION_BOOT_COMPLETED ||
            action == Intent.ACTION_LOCKED_BOOT_COMPLETED ||
            action == Intent.ACTION_MY_PACKAGE_REPLACED ||
            action == "android.intent.action.QUICKBOOT_POWERON"
        ) {
            PrayerBarService.startOrUpdate(context)
        }
    }
}
