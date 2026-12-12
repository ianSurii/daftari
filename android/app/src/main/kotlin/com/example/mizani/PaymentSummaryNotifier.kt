package com.example.mizani

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import java.security.MessageDigest
import java.text.DecimalFormat
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale
import org.json.JSONArray
import org.json.JSONObject

internal data class SummaryReceipt(
    val code: String,
    val amountMinor: Long,
    val receivedAt: Long,
    val capturedAt: Long,
    val removed: Boolean,
)

private data class LedgerEntry(val hash: String, val amount: Long, val receivedAt: Long, val capturedAt: Long)

private data class Totals(val total: Long, val count: Int, val largest: Long)

private data class Ledger(val entries: List<LedgerEntry>, val archive: Totals)

private typealias Editor = android.content.SharedPreferences.Editor

/**
 * Keeps an encrypted ledger of received payments plus the period the user is
 * tracking, so the listener can total that period without the app running.
 * Also remembers which receipt codes were seen so nothing is counted twice.
 */
internal object PaymentSummaryNotifier {
    private const val channelId = "payment_summaries"
    private const val notificationId = 4101
    private const val preferencesName = "mizani_summary"
    private const val seenKey = "seen"
    private const val ledgerKey = "ledger"
    private const val archiveKey = "archive"
    private const val latestKey = "latest"
    private const val periodKey = "period"
    private const val maxSeen = 2000
    private const val retentionMillis = 62L * 24 * 60 * 60 * 1000
    private val lock = Any()

    fun hasSeen(context: Context, code: String): Boolean = synchronized(lock) {
        seen(context).contains(hash(code))
    }

    /** Records a new receipt; returns false when it was already counted. */
    fun record(
        context: Context, code: String, amountMinor: Long?, sender: String?, postedAt: Long,
    ): Boolean {
        val view = synchronized(lock) {
            val seen = seen(context)
            val digest = hash(code)
            if (!seen.add(digest)) return false
            val editor = preferences(context).edit()
                .putString(seenKey, JSONArray(seen.toList().takeLast(maxSeen)).toString())
            var view: SummaryView? = null
            if (amountMinor != null) {
                val period = period(context)
                val current = ledger(context)
                val previous = totals(current, period).total
                val entry = LedgerEntry(digest, amountMinor, postedAt, postedAt)
                val saved = saveLedger(editor, current.entries + entry, current.archive, period)
                val latest = JSONObject().put("last", amountMinor).put("lastAt", postedAt)
                    .put("sender", sender ?: "").put("previous", previous).put("adjusted", false)
                editor.putString(latestKey, LocalCipher.encrypt(latest.toString()))
                view = SummaryView(period, totals(saved, period), latest)
            }
            check(editor.commit()) { "Unable to store the payment summary." }
            view
        }
        view?.let { show(context, it) }
        return true
    }

    /** Replaces the ledger with the app's saved receipts (after a removal, restore or reopen). */
    fun update(context: Context, receipts: List<SummaryReceipt>, show: Boolean) {
        val view = synchronized(lock) {
            val known = receipts.mapTo(mutableSetOf()) { it.code }
            val entries = receipts.filterNot { it.removed }
                .map { LedgerEntry(hash(it.code), it.amountMinor, it.receivedAt, it.capturedAt) }
                .toMutableList()
            // Include alerts captured while Dart was saving the user's change.
            for (pending in EncryptedNotificationInbox.pending(context)) {
                val code = MpesaReceiptText.receiptCode(pending.text) ?: continue
                val amount = MpesaReceiptText.amountMinor(pending.text) ?: continue
                if (known.add(code)) entries.add(LedgerEntry(hash(code), amount, pending.postedAt, pending.postedAt))
            }
            val period = period(context)
            val previous = totals(ledger(context), period).total
            val seen = seen(context).apply { addAll(known.map(::hash)) }.toList().takeLast(maxSeen)
            val editor = preferences(context).edit().putString(seenKey, JSONArray(seen).toString())
            val saved = saveLedger(editor, entries, Totals(0, 0, 0), period)
            val view = adjustedView(editor, saved, period, previous)
            check(editor.commit()) { "Unable to store the updated payment summary." }
            view
        }
        if (show || isShowing(context)) show(context, view)
    }

    /** Saves the period chosen in the app and re-totals the notification for it. */
    fun setPeriod(context: Context, period: JSONObject) {
        val view = synchronized(lock) {
            val editor = preferences(context).edit().putString(periodKey, period.toString())
            val view = adjustedView(editor, ledger(context), period, null)
            check(editor.commit()) { "Unable to store the tracked period." }
            view
        }
        show(context, view)
    }

    fun period(context: Context): JSONObject =
        preferences(context).getString(periodKey, null)
            ?.let { runCatching { JSONObject(it) }.getOrNull() }
            ?: JSONObject().put("preset", "last24Hours").put("label", "24 hours")
                .put("durationMs", 24L * 60 * 60 * 1000)

    fun savedPeriod(context: Context): Map<String, Any>? =
        preferences(context).getString(periodKey, null)
            ?.let { runCatching { JSONObject(it) }.getOrNull() }
            ?.let { json -> json.keys().asSequence().associateWith { json.get(it) } }

    private class SummaryView(val period: JSONObject, val totals: Totals, val latest: JSONObject)

    private fun adjustedView(editor: Editor, ledger: Ledger, period: JSONObject, previous: Long?): SummaryView {
        val totals = totals(ledger, period)
        val latest = JSONObject().put("last", 0L).put("lastAt", System.currentTimeMillis())
            .put("sender", "").put("previous", previous ?: totals.total).put("adjusted", true)
        editor.putString(latestKey, LocalCipher.encrypt(latest.toString()))
        return SummaryView(period, totals, latest)
    }

    private fun totals(ledger: Ledger, period: JSONObject): Totals {
        val now = System.currentTimeMillis()
        val (start, end) = window(period, now)
        val byCapture = period.optString("preset") == "sinceNow"
        val archive = ledger.archive
        val included = ledger.entries.filter {
            val time = if (byCapture) it.capturedAt else it.receivedAt
            time in start..end
        }
        val withArchive = period.optString("preset") == "allTime"
        return Totals(
            included.sumOf { it.amount } + if (withArchive) archive.total else 0,
            included.size + if (withArchive) archive.count else 0,
            maxOf(included.maxOfOrNull { it.amount } ?: 0, if (withArchive) archive.largest else 0),
        )
    }

    private fun window(period: JSONObject, now: Long): Pair<Long, Long> {
        val calendar = Calendar.getInstance().apply {
            timeInMillis = now
            set(Calendar.HOUR_OF_DAY, 0); set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0); set(Calendar.MILLISECOND, 0)
        }
        return when (period.optString("preset")) {
            "today" -> calendar.timeInMillis to now
            "thisWeek" -> calendar.apply {
                add(Calendar.DAY_OF_YEAR, -((get(Calendar.DAY_OF_WEEK) + 5) % 7))
            }.timeInMillis to now
            "thisMonth" -> calendar.apply { set(Calendar.DAY_OF_MONTH, 1) }.timeInMillis to now
            "allTime" -> 0L to now
            "sinceNow" -> period.optLong("startMs") to now
            "customDates" -> period.optLong("startMs") to period.optLong("endMs")
            else -> now - period.optLong("durationMs", 24L * 60 * 60 * 1000) to now
        }
    }

    /** Moves old receipts into an aggregate so the ledger stays small; only "All time" needs them. */
    private fun saveLedger(editor: Editor, entries: List<LedgerEntry>, archive: Totals, period: JSONObject): Ledger {
        val fixedStart = when (period.optString("preset")) {
            "sinceNow", "customDates" -> period.optLong("startMs")
            else -> Long.MAX_VALUE
        }
        val keepFrom = minOf(System.currentTimeMillis() - retentionMillis, fixedStart)
        val (kept, old) = entries.partition { maxOf(it.receivedAt, it.capturedAt) >= keepFrom }
        val merged = Totals(
            archive.total + old.sumOf { it.amount }, archive.count + old.size,
            maxOf(archive.largest, old.maxOfOrNull { it.amount } ?: 0),
        )
        val stored = JSONArray(kept.map {
            JSONObject().put("h", it.hash).put("a", it.amount).put("t", it.receivedAt).put("c", it.capturedAt)
        })
        val archived = JSONObject().put("total", merged.total).put("count", merged.count).put("largest", merged.largest)
        editor.putString(ledgerKey, LocalCipher.encrypt(stored.toString()))
            .putString(archiveKey, LocalCipher.encrypt(archived.toString()))
        return Ledger(kept, merged)
    }

    private fun ledger(context: Context): Ledger {
        val prefs = preferences(context)
        val archive = prefs.getString(archiveKey, null)
            ?.let { runCatching { JSONObject(LocalCipher.decrypt(it)) }.getOrNull() }
            ?.let { Totals(it.optLong("total"), it.optInt("count"), it.optLong("largest")) }
            ?: Totals(0, 0, 0)
        val array = prefs.getString(ledgerKey, null)
            ?.let { runCatching { JSONArray(LocalCipher.decrypt(it)) }.getOrNull() }
            ?: return Ledger(emptyList(), archive)
        val entries = (0 until array.length()).map { index ->
            val entry = array.getJSONObject(index)
            LedgerEntry(entry.getString("h"), entry.getLong("a"), entry.getLong("t"), entry.getLong("c"))
        }
        return Ledger(entries, archive)
    }

    private fun isShowing(context: Context): Boolean =
        context.getSystemService(NotificationManager::class.java)
            .activeNotifications.any { it.id == notificationId }

    private fun show(context: Context, view: SummaryView) {
        if (Build.VERSION.SDK_INT >= 33 &&
            context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED
        ) return
        val manager = context.getSystemService(NotificationManager::class.java)
        manager.createNotificationChannel(
            NotificationChannel(channelId, "Payment summaries", NotificationManager.IMPORTANCE_LOW).apply {
                description = "Totals of M-Pesa payments received in the period you track"
                setShowBadge(false)
            },
        )
        val (total, count, largest) = view.totals
        val latest = view.latest
        val adjusted = latest.optBoolean("adjusted")
        val sender = latest.optString("sender")
        val label = periodLabel(view.period)
        val payments = "$count ${if (count == 1) "payment" else "payments"}"
        val headline = if (adjusted) "${money(total)} received"
            else "+${money(latest.optLong("last"))}" + if (sender.isBlank()) "" else " from $sender"
        val change = if (adjusted) "$label: ${money(total)}"
            else "$label: ${money(latest.optLong("previous"))} → ${money(total)}"
        val details = listOf(
            change,
            "$payments · average ${money(if (count == 0) 0 else total / count)}",
            "Largest ${money(largest)}",
        ).joinToString("\n")
        val open = PendingIntent.getActivity(
            context, 0,
            Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val builder = Notification.Builder(context, channelId)
            .setSmallIcon(R.drawable.ic_stat_mizani)
            .setContentTitle(headline)
            .setContentText("$label · ${money(total)} · $payments")
            .setStyle(Notification.BigTextStyle().bigText(details))
            .setOnlyAlertOnce(true)
            .setWhen(latest.optLong("lastAt"))
            .setShowWhen(!adjusted)
            .setContentIntent(open)
        if (view.period.optString("preset") == "today") builder.setTimeoutAfter(millisUntilMidnight())
        manager.notify(notificationId, builder.build())
    }

    private fun periodLabel(period: JSONObject): String {
        val label = period.optString("label")
        return when (period.optString("preset")) {
            "today", "thisWeek", "thisMonth", "allTime" -> label
            "sinceNow" -> "Since " + shortTime(period.optLong("startMs"))
            "customDates" -> "${shortDate(period.optLong("startMs"))} – ${shortDate(period.optLong("endMs"))}"
            else -> "Last $label"
        }
    }

    private fun shortTime(millis: Long): String {
        val sameDay = dayKey(millis) == dayKey(System.currentTimeMillis())
        val pattern = if (sameDay) "h:mm a" else "d MMM, h:mm a"
        return SimpleDateFormat(pattern, Locale.US).format(Date(millis))
    }

    private fun shortDate(millis: Long) = SimpleDateFormat("d MMM", Locale.US).format(Date(millis))

    private fun seen(context: Context): LinkedHashSet<String> {
        val array = JSONArray(preferences(context).getString(seenKey, "[]"))
        return LinkedHashSet((0 until array.length()).map(array::getString))
    }

    private fun preferences(context: Context) =
        context.getSharedPreferences(preferencesName, Context.MODE_PRIVATE)

    private fun hash(code: String): String =
        MessageDigest.getInstance("SHA-256").digest(code.toByteArray())
            .joinToString("") { "%02x".format(it) }

    private fun dayKey(millis: Long) = SimpleDateFormat("yyyyMMdd", Locale.US).format(Date(millis))

    private fun money(minor: Long) = "KSh " + DecimalFormat("#,##0.00").format(minor / 100.0)

    private fun millisUntilMidnight(): Long {
        val midnight = Calendar.getInstance().apply {
            add(Calendar.DAY_OF_YEAR, 1)
            set(Calendar.HOUR_OF_DAY, 0); set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0); set(Calendar.MILLISECOND, 0)
        }
        return midnight.timeInMillis - System.currentTimeMillis()
    }
}
