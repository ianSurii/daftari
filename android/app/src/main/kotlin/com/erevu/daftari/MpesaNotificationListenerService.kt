package com.erevu.daftari

import android.app.Notification
import android.content.ComponentName
import android.content.Context
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.util.Log
import io.flutter.plugin.common.EventChannel
import java.util.UUID
import org.json.JSONArray
import org.json.JSONObject

internal data class PendingMpesaNotification(
    val id: String,
    val sourcePackage: String,
    val text: String,
    val postedAt: Long,
) {
    fun toMap(): Map<String, Any> = mapOf(
        "id" to id,
        "sourcePackage" to sourcePackage,
        "text" to text,
        "postedAt" to postedAt,
    )
}

internal object NotificationEventStream {
    @Volatile
    var sink: EventChannel.EventSink? = null
}

/** Encrypted queue of receipts waiting for the Flutter side to store them. */
internal object EncryptedNotificationInbox {
    private const val preferencesName = "daftari_pending_notifications"
    private const val entriesKey = "entries"
    private val lock = Any()

    fun enqueue(context: Context, sourcePackage: String, text: String, postedAt: Long): PendingMpesaNotification {
        val entry = PendingMpesaNotification(UUID.randomUUID().toString(), sourcePackage, text, postedAt)
        val encrypted = LocalCipher.encrypt(JSONObject(entry.toMap()).toString())
        synchronized(lock) {
            val entries = readStoredEntries(context)
            entries.put(JSONObject().put("id", entry.id).put("payload", encrypted))
            val saved = preferences(context).edit().putString(entriesKey, entries.toString()).commit()
            check(saved) { "Unable to store a pending M-PESA notification." }
        }
        return entry
    }

    fun pending(context: Context): List<PendingMpesaNotification> = synchronized(lock) {
        val entries = readStoredEntries(context)
        (0 until entries.length()).map { index ->
            val json = JSONObject(LocalCipher.decrypt(entries.getJSONObject(index).getString("payload")))
            PendingMpesaNotification(
                id = json.getString("id"),
                sourcePackage = json.getString("sourcePackage"),
                text = json.getString("text"),
                postedAt = json.getLong("postedAt"),
            )
        }
    }

    fun acknowledge(context: Context, ids: Set<String>) {
        synchronized(lock) {
            val existing = readStoredEntries(context)
            val remaining = JSONArray()
            for (index in 0 until existing.length()) {
                val entry = existing.getJSONObject(index)
                if (!ids.contains(entry.getString("id"))) remaining.put(entry)
            }
            val saved = preferences(context).edit().putString(entriesKey, remaining.toString()).commit()
            check(saved) { "Unable to acknowledge pending M-PESA notifications." }
        }
    }

    private fun readStoredEntries(context: Context): JSONArray =
        JSONArray(preferences(context).getString(entriesKey, "[]"))

    private fun preferences(context: Context) =
        context.getSharedPreferences(preferencesName, Context.MODE_PRIVATE)
}

class MpesaNotificationListenerService : NotificationListenerService() {
    override fun onListenerConnected() {
        Log.i(tag, "Listener connected")
        // Catch receipts that arrived while the listener was unbound (boot, update).
        runCatching { activeNotifications }.getOrNull()?.forEach(::capture)
    }

    override fun onListenerDisconnected() {
        Log.i(tag, "Listener disconnected; requesting rebind")
        requestRebind(ComponentName(this, MpesaNotificationListenerService::class.java))
    }

    override fun onNotificationPosted(statusBarNotification: StatusBarNotification) =
        capture(statusBarNotification)

    private fun capture(statusBarNotification: StatusBarNotification) {
        if (statusBarNotification.packageName == packageName) return
        val extras = statusBarNotification.notification.extras
        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()
        val body = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString()
            ?: extras.getCharSequence(Notification.EXTRA_TEXT)?.toString()
        val text = listOfNotNull(title, body).filter { it.isNotBlank() }.joinToString("\n")
        if (!MpesaReceiptText.isLikelyIncoming(text)) return

        val code = MpesaReceiptText.receiptCode(text)
        try {
            if (code != null && PaymentSummaryNotifier.hasSeen(applicationContext, code)) {
                Log.d(tag, "Skipped an already captured receipt")
                return
            }
            val pending = EncryptedNotificationInbox.enqueue(
                applicationContext, statusBarNotification.packageName, text, statusBarNotification.postTime,
            )
            if (code != null) {
                PaymentSummaryNotifier.record(
                    applicationContext, code, MpesaReceiptText.amountMinor(text),
                    MpesaReceiptText.sender(text), statusBarNotification.postTime,
                )
            }
            Log.i(tag, "Captured an incoming M-Pesa receipt from ${statusBarNotification.packageName}")
            NotificationEventStream.sink?.success(pending.toMap())
        } catch (error: Exception) {
            Log.e(tag, "Unable to queue a matching transaction notification.", error)
            NotificationEventStream.sink?.error(
                "CAPTURE_FAILED", "Daftari could not store a transaction notification.", null,
            )
        }
    }

    private companion object {
        const val tag = "Daftari"
    }
}
