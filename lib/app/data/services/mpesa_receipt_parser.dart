import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../models/mpesa_transaction.dart';

class MpesaReceiptParser {
  static final _amountPattern = RegExp(
    r'\b(?:Ksh|KES)\s*([\d,]+(?:\.\d{1,2})?)',
    caseSensitive: false,
  );
  static final _receiptIdPattern = RegExp(
    r'\b(?=[A-Z0-9]{10}\b)(?=[A-Z0-9]*[A-Z])[A-Z0-9]{10}\b',
    caseSensitive: false,
  );
  static final _phonePattern = RegExp(r'((?:\+?254|0)\d{9})\b');

  List<MpesaTransaction> parseMany(
    String text, {
    required String sourcePackage,
    required DateTime receivedAt,
  }) {
    final transactions = <MpesaTransaction>[];
    final ids = <String>{};
    for (final message in text.split(RegExp(
      r'\n\s*\n+|(?=\b[A-Z0-9]{10}\s+Confirmed\b)',
      caseSensitive: false,
    ))) {
      final transaction = parse(
        message,
        sourcePackage: sourcePackage,
        receivedAt: receivedAt,
      );
      if (transaction != null && ids.add(transaction.id)) {
        transactions.add(transaction);
      }
    }
    return transactions;
  }

  MpesaTransaction? parse(
    String text, {
    required String sourcePackage,
    required DateTime receivedAt,
  }) {
    final normalizedText = text.trim();
    if (normalizedText.isEmpty || !_isIncomingReceipt(normalizedText)) {
      return null;
    }

    final amountMatch = _amountPattern.firstMatch(normalizedText);
    if (amountMatch == null) return null;

    final amountMinor = _parseAmount(amountMatch.group(1)!);
    if (amountMinor == null || amountMinor <= 0) return null;

    final receiptId = _receiptIdPattern.firstMatch(normalizedText)?.group(0);
    if (receiptId == null ||
        !RegExp(r'\bConfirmed\b', caseSensitive: false).hasMatch(normalizedText)) {
      return null;
    }
    final sender = _parseSender(normalizedText);
    final id = sha256
        .convert(utf8.encode(receiptId.toUpperCase()))
        .toString();

    return MpesaTransaction(
      id: id,
      amountMinor: amountMinor,
      receivedAt: _receiptTime(normalizedText) ?? receivedAt,
      rawText: normalizedText,
      receiptId: receiptId,
      senderName: sender.name,
      senderPhone: sender.phone,
      sourcePackage: sourcePackage,
      capturedAt: sourcePackage == 'manual-paste' ? null : receivedAt,
    );
  }

  DateTime? _receiptTime(String text) {
    final match = RegExp(
      r'\bon\s+(\d{1,2})/(\d{1,2})/(\d{2,4})\s+at\s+(\d{1,2}):(\d{2})\s*(AM|PM)\b',
      caseSensitive: false,
    ).firstMatch(text);
    if (match == null) return null;
    final day = int.parse(match[1]!);
    final month = int.parse(match[2]!);
    var year = int.parse(match[3]!);
    if (year < 100) year += 2000;
    final hour = int.parse(match[4]!);
    final minute = int.parse(match[5]!);
    if (hour < 1 || hour > 12 || minute > 59 || month < 1 || month > 12) {
      throw const FormatException('The receipt date or time is invalid.');
    }
    final result = DateTime(year, month, day,
        hour % 12 + (match[6]!.toUpperCase() == 'PM' ? 12 : 0), minute);
    if (result.day != day || result.month != month) {
      throw const FormatException('The receipt date is invalid.');
    }
    return result;
  }

  bool _isIncomingReceipt(String text) {
    final hasReceived = RegExp(
      r'\breceived\b',
      caseSensitive: false,
    ).hasMatch(text);
    final hasSender = RegExp(r'\bfrom\b', caseSensitive: false).hasMatch(text);
    final isOutgoing = RegExp(
      r'\b(sent to|paid to|withdrawn|withdrawal)\b',
      caseSensitive: false,
    ).hasMatch(text);
    return hasReceived && hasSender && !isOutgoing;
  }

  int? _parseAmount(String value) {
    final parts = value.replaceAll(',', '').split('.');
    final whole = int.tryParse(parts.first);
    if (whole == null) return null;
    final fraction = parts.length == 1
        ? 0
        : int.tryParse(parts[1].padRight(2, '0'));
    if (fraction == null) return null;
    return whole * 100 + fraction;
  }

  ({String? name, String? phone}) _parseSender(String text) {
    final fromIndex = text.toLowerCase().indexOf('from ');
    if (fromIndex < 0) return (name: null, phone: null);

    final senderText = text.substring(fromIndex + 5).trim();
    final phoneMatch = _phonePattern.firstMatch(senderText);
    final name =
        (phoneMatch == null
                ? senderText
                : senderText.substring(0, phoneMatch.start))
            .replaceFirst(RegExp(r'\s+on\b.*$', caseSensitive: false), '')
            .replaceFirst(RegExp(r'[.,!]+$'), '')
            .trim();

    return (name: name.isEmpty ? null : name, phone: phoneMatch?.group(1));
  }
}
