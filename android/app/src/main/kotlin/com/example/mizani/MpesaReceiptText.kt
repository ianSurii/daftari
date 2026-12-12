package com.example.mizani

/** Lightweight native checks; the Dart parser remains the source of truth. */
internal object MpesaReceiptText {
    private val received = Regex("\\breceived\\b", RegexOption.IGNORE_CASE)
    private val from = Regex("\\bfrom\\b", RegexOption.IGNORE_CASE)
    private val amount = Regex("\\b(?:Ksh|KES)\\s*([\\d,]+(?:\\.\\d{1,2})?)", RegexOption.IGNORE_CASE)
    private val outgoing = Regex("\\b(sent to|paid to|withdrawn|withdrawal)\\b", RegexOption.IGNORE_CASE)
    private val confirmed = Regex("\\bConfirmed\\b", RegexOption.IGNORE_CASE)
    private val receiptCode = Regex("\\b(?=[A-Z0-9]{10}\\b)(?=[A-Z0-9]*[A-Z])[A-Z0-9]{10}\\b", RegexOption.IGNORE_CASE)

    private val sender = Regex(
        "\\bfrom\\s+(.+?)(?=\\s+(?:\\+?254|0)\\d{9}\\b|\\s+on\\s+\\d|\\.\\s|\\.?$)",
        setOf(RegexOption.IGNORE_CASE, RegexOption.MULTILINE),
    )

    fun isLikelyIncoming(text: String): Boolean =
        received.containsMatchIn(text) && from.containsMatchIn(text) &&
            amount.containsMatchIn(text) && !outgoing.containsMatchIn(text)

    fun receiptCode(text: String): String? =
        if (confirmed.containsMatchIn(text)) receiptCode.find(text)?.value?.uppercase() else null

    fun amountMinor(text: String): Long? {
        val parts = amount.find(text)?.groupValues?.get(1)?.replace(",", "")?.split(".") ?: return null
        val whole = parts[0].toLongOrNull() ?: return null
        val fraction = if (parts.size == 1) 0L else parts[1].padEnd(2, '0').toLongOrNull() ?: return null
        return whole * 100 + fraction
    }

    fun sender(text: String): String? =
        sender.find(text)?.groupValues?.get(1)?.trim()?.takeIf { it.isNotEmpty() }?.take(40)
}
