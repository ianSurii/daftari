import 'package:daftari/app/core/material.dart' show DateTimeRange;
import 'package:flutter_test/flutter_test.dart';
import 'package:daftari/app/data/models/mpesa_transaction.dart';
import 'package:daftari/app/data/models/tracking_session.dart';
import 'package:daftari/app/data/services/transaction_analytics.dart';
import 'package:daftari/app/modules/sessions/controllers/sessions_controller.dart';

import 'support/in_memory_session_repository.dart';
import 'support/in_memory_transaction_repository.dart';

void main() {
  MpesaTransaction paid(String id, int minor, DateTime at,
          {DateTime? capturedAt, String? sender}) =>
      MpesaTransaction(id: id, receiptId: id, amountMinor: minor, receivedAt: at,
          capturedAt: capturedAt, senderName: sender, rawText: id);

  test('each session totals the payments captured while it ran', () async {
    final transactions = InMemoryTransactionRepository();
    final sessions = InMemorySessionRepository();
    final start = DateTime(2026, 12, 12, 20);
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

  group('managing many sessions', () {
    late InMemorySessionRepository sessions;
    late SessionsController controller;
    final now = DateTime(2026, 12, 12, 21); // A Saturday.

    Future<void> session(String id, DateTime start, {String? name}) => sessions.save(
        TrackingSession(id: id, start: start)
            .finish(start.add(const Duration(hours: 1)), name: name));

    setUp(() async {
      sessions = InMemorySessionRepository();
      final transactions = InMemoryTransactionRepository();
      await session('today', DateTime(2026, 12, 12, 9), name: 'Market stall');
      await session('monday', DateTime(2026, 12, 7, 9));
      await session('month', DateTime(2026, 12, 2, 9), name: 'Harambee');
      await session('november', DateTime(2026, 11, 20, 9));
      await transactions.addIfAbsent(paid('T1', 20000,
          DateTime(2026, 12, 12, 9, 10), sender: 'ALICE WANJIRU'));
      await transactions.addIfAbsent(paid('M1', 90000,
          DateTime(2026, 12, 2, 9, 10), sender: 'BRIAN OTIENO'));
      await transactions.addIfAbsent(paid('N1', 5000,
          DateTime(2026, 11, 20, 9, 10), sender: 'CAROL MUTUA'));
      controller = SessionsController(sessions: sessions,
          transactions: transactions, analytics: TransactionAnalytics());
      await controller.load(now: now);
    });

    List<String> visible() => controller.visible.map((e) => e.session.id).toList();

    test('search matches session names, payers and receipt codes', () {
      controller.query.value = 'market';
      expect(visible(), ['today']);
      controller.query.value = 'brian';
      expect(visible(), ['month']);
      controller.query.value = 'n1';
      expect(visible(), ['november']);
    });

    test('date filters keep sessions that started in the range', () {
      controller.range.value = SessionRange.today;
      expect(visible(), ['today']);
      controller.range.value = SessionRange.thisWeek;
      expect(visible(), ['today', 'monday']);
      controller.range.value = SessionRange.thisMonth;
      expect(visible(), ['today', 'monday', 'month']);
      controller.pickDates(DateTimeRange(
          start: DateTime(2026, 11, 1), end: DateTime(2026, 12, 2)));
      expect(controller.range.value, SessionRange.custom);
      expect(visible(), ['month', 'november']);
    });

    test('sorts by date or amount', () {
      controller.sort.value = SessionSort.oldest;
      expect(visible(), ['november', 'month', 'monday', 'today']);
      controller.sort.value = SessionSort.highestTotal;
      expect(visible().take(2), ['month', 'today']);
    });

    test('groups newest sessions by month with each month total', () {
      final groups = controller.groups;
      expect(groups.map((g) => g.title), ['December 2026', 'November 2026']);
      expect(groups.first.entries, hasLength(3));
      expect(groups.first.totalMinor, 110000);
    });

    test('the overview totals only what the filters show', () {
      controller.range.value = SessionRange.thisWeek;
      expect(controller.overview.sessions, 2);
      expect(controller.overview.totalMinor, 20000);
    });

    test('renames and deletes ended sessions', () async {
      await controller.rename(controller.visible.last.session, '  Fundraiser ');
      expect(sessions.records['november']!.name, 'Fundraiser');
      await controller.delete(controller.visible.first.session);
      expect(sessions.records.containsKey('today'), isFalse);
      expect(visible(), ['monday', 'month', 'november']);
    });
  });
}
