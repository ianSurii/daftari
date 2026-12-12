import 'package:flutter_test/flutter_test.dart';
import 'package:daftari/app/data/models/mpesa_transaction.dart';
import 'package:daftari/app/data/models/tracking_session.dart';
import 'package:daftari/app/data/services/transaction_analytics.dart';
import 'package:daftari/app/modules/sessions/controllers/sessions_controller.dart';

import 'support/in_memory_session_repository.dart';
import 'support/in_memory_transaction_repository.dart';

void main() {
  test('each session totals the payments captured while it ran', () async {
    final transactions = InMemoryTransactionRepository();
    final sessions = InMemorySessionRepository();
    final start = DateTime(2026, 12, 12, 20);
    MpesaTransaction paid(String id, int minor, DateTime at, {DateTime? capturedAt}) =>
        MpesaTransaction(id: id, receiptId: id, amountMinor: minor,
            receivedAt: at, capturedAt: capturedAt, rawText: id);
    await transactions.addIfAbsent(paid('A', 10000, start.add(const Duration(minutes: 5))));
    // Received earlier but only captured during the session, so it counts.
    await transactions.addIfAbsent(paid('B', 5000, start.subtract(const Duration(hours: 2)),
        capturedAt: start.add(const Duration(minutes: 10))));
    await transactions.addIfAbsent(paid('C', 9900, start.add(const Duration(hours: 2))));
    await sessions.save(TrackingSession(id: 'old', start: start)
        .finish(start.add(const Duration(hours: 1))));
    await sessions.save(TrackingSession(id: 'live', start: start.add(const Duration(minutes: 90))));

    final controller = SessionsController(
      sessions: sessions, transactions: transactions,
      analytics: TransactionAnalytics(),
    );
    await controller.load(now: start.add(const Duration(hours: 3)));

    expect(controller.entries.map((e) => e.session.id), ['live', 'old']);
    expect(controller.entries.last.summary.totalMinor, 15000);
    expect(controller.entries.last.summary.count, 2);
    expect(controller.entries.first.summary.totalMinor, 9900);
  });
}
