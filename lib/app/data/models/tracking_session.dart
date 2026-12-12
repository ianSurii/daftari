import 'dart:convert';

import 'package:intl/intl.dart';

import '../services/transaction_period.dart';
import 'mpesa_transaction.dart';

/// A "From now" run: payments captured between [start] and [end].
class TrackingSession {
  const TrackingSession({
    required this.id,
    required this.start,
    this.end,
    this.name,
  });

  factory TrackingSession.decode(String source) {
    final json = jsonDecode(source) as Map<String, Object?>;
    return TrackingSession(
      id: json['id'] as String,
      start: DateTime.parse(json['start'] as String),
      end: json['end'] == null ? null : DateTime.parse(json['end'] as String),
      name: json['name'] as String?,
    );
  }

  final String id;
  final DateTime start;
  final DateTime? end;
  final String? name;

  bool get isRunning => end == null;

  /// Payments Daftari captured while this session ran, newest first.
  List<MpesaTransaction> captured(Iterable<MpesaTransaction> payments, DateTime now) {
    final until = end ?? now;
    return payments
        .where((p) => !p.captureTime.isBefore(start) && !p.captureTime.isAfter(until))
        .toList()
      ..sort((a, b) => b.captureTime.compareTo(a.captureTime));
  }

  TrackingSession finish(DateTime end, {String? name}) {
    final trimmed = name?.trim();
    return TrackingSession(
      id: id,
      start: start,
      end: end,
      name: trimmed == null || trimmed.isEmpty ? this.name : trimmed,
    );
  }

  TrackingSession rename(String name) =>
      TrackingSession(id: id, start: start, end: end, name: name.trim());

  String get label {
    if (name case final name?) return name;
    final time = DateFormat('h:mm a');
    final end = this.end;
    if (end == null) return 'Since ${time.format(start)}';
    final sameDay =
        start.year == end.year &&
        start.month == end.month &&
        start.day == end.day;
    final format = sameDay ? time : DateFormat('d MMM, h:mm a');
    return '${format.format(start)} – ${format.format(end)}';
  }

  TransactionPeriod get period => switch (end) {
    null => TransactionPeriod.since(start),
    final end => TransactionPeriod.session(start, end, label),
  };

  String encode() => jsonEncode({
    'id': id,
    'start': start.toIso8601String(),
    'end': end?.toIso8601String(),
    'name': name,
  });
}
