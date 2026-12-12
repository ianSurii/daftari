package com.erevu.daftari

import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.service.notification.NotificationListenerService

/**
 * Android rebinds granted listeners itself after boot; this nudges it after
 * a reboot or app update so capture resumes without opening Daftari.
 */
class ListenerRebindReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            -> NotificationListenerService.requestRebind(
                ComponentName(context, MpesaNotificationListenerService::class.java),
            )
        }
    }
}
