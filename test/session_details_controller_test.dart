import 'package:flutter_test/flutter_test.dart';
import 'package:daftari/app/data/models/mpesa_transaction.dart';
import 'package:daftari/app/data/models/tracking_session.dart';
import 'package:daftari/app/data/services/transaction_analytics.dart';
import 'package:daftari/app/modules/session_details/controllers/session_details_controller.dart';

import 'support/in_memory_session_repository.dart';
import 'support/in_memory_transaction_repository.dart';

void main() {
  final start = DateTime(2026, 12, 12, 9);
  late InMemorySessionRepository sessions;
  late SessionDetailsController controller;

  setUp(() async {
    sessions = InMemorySessionRepository();
    final transactions = InMemoryTransactionRepository();
    final session = TrackingSession(id: 's', start: start)
        .finish(start.add(const Duration(hours: 1)), name: 'Stall');
    await sessions.save(session);
    for (final (id, minutes) in [('IN1', 10), ('IN2', 50), ('OUT', 70)]) {
      final at = start.add(Duration(minutes: minutes));
      await transactions.addIfAbsent(MpesaTransaction(id: id, receiptId: id,
          amountMinor: 10000, receivedAt: at, capturedAt: at, rawText: id));
    }
    controller = SessionDetailsController(session: session, sessions: sessions,
        transactions: transactions, analytics: TransactionAnalytics());
    await controller.load();
  });

  test('lists only the payments captured while the session ran, newest first', () {
    expect(controller.payments.map((p) => p.id), ['IN2', 'IN1']);
    expect(controller.summary.totalMinor, 20000);
  });

  test('renames and deletes the session', () async {
    await controller.rename('Saturday stall');
    expect(controller.session.value.label, 'Saturday stall');
    expect(sessions.records['s']!.name, 'Saturday stall');
    await controller.delete();
    expect(sessions.records, isEmpty);
  });
}
