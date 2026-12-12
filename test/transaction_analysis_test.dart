import 'package:flutter_test/flutter_test.dart';

import 'package:daftari/app/data/models/mpesa_transaction.dart';
import 'package:daftari/app/data/services/mpesa_receipt_parser.dart';
import 'package:daftari/app/data/services/transaction_period.dart';
import 'package:daftari/app/data/services/transaction_analytics.dart';

void main() {
  group('MpesaReceiptParser', () {
    final parser = MpesaReceiptParser();
    final receivedAt = DateTime(2026, 12, 12, 15, 20);

    test('parses a confirmed incoming receipt and its amount', () {
      final transaction = parser.parse(
        'RKT9H2QMZ3 Confirmed. Ksh1,250.50 received from Jane Doe '
        '0712345678 on 12/12/26 at 3:20 PM.',
        sourcePackage: 'com.safaricom.mpesa',
        receivedAt: receivedAt,
      );

      expect(transaction, isNotNull);
      expect(transaction!.amountMinor, 125050);
      expect(transaction.receiptId, 'RKT9H2QMZ3');
      expect(transaction.senderName, 'Jane Doe');
      expect(transaction.senderPhone, '0712345678');
      expect(transaction.receivedAt, receivedAt);
    });

    test('does not classify a sent payment as money received', () {
      final transaction = parser.parse(
        'RKT9H2QMZ3 Confirmed. Ksh1,250.50 sent to Jane Doe 0712345678.',
        sourcePackage: 'com.example.messages',
        receivedAt: receivedAt,
      );

      expect(transaction, isNull);
    });

    test('ignores a receipt-shaped alert without a monetary amount', () {
      final transaction = parser.parse(
        'RKT9H2QMZ3 Confirmed. received from Jane Doe 0712345678.',
        sourcePackage: 'com.example.messages',
        receivedAt: receivedAt,
      );

      expect(transaction, isNull);
    });

    test('parses multiple pasted receipts separated by a blank line', () {
      final transactions = parser.parseMany(
        'ABC1234567 Confirmed. Ksh100 received from Alex 0711111111.\n\n'
        'DEF1234567 Confirmed. Ksh250 received from Sam 0722222222.',
        sourcePackage: 'manual-paste',
        receivedAt: receivedAt,
      );

      expect(transactions, hasLength(2));
      expect(transactions.map((transaction) => transaction.amountMinor), [
        10000,
        25000,
      ]);
    });

    test(
      'uses receipt time rather than paste time for historical analytics',
      () {
        final transaction = parser.parse(
          'ABC1234567 Confirmed. Ksh100 received from Alex 0711111111 '
          'on 11/12/26 at 11:45 PM.',
          sourcePackage: 'manual-paste',
          receivedAt: receivedAt,
        );
        expect(transaction!.receivedAt, DateTime(2026, 12, 11, 23, 45));
      },
    );

    test(
      'does not store a generic received-money alert without a receipt ID',
      () {
        expect(
          parser.parse(
            'KES100 received from Alex',
            sourcePackage: 'any.app',
            receivedAt: receivedAt,
          ),
          isNull,
        );
      },
    );
  });

  group('TransactionAnalytics', () {
    final analytics = TransactionAnalytics();
    final start = DateTime(2026, 12, 12, 15);
    final end = DateTime(2026, 12, 12, 16);
    final transactions = [
      MpesaTransaction(
        id: 'before',
        amountMinor: 10000,
        receivedAt: start.subtract(const Duration(microseconds: 1)),
        rawText: 'before',
      ),
      MpesaTransaction(
        id: 'start',
        amountMinor: 125050,
        receivedAt: start,
        rawText: 'at start',
      ),
      MpesaTransaction(
        id: 'inside',
        amountMinor: 50000,
        receivedAt: DateTime(2026, 12, 12, 15, 30),
        rawText: 'inside',
      ),
      MpesaTransaction(
        id: 'end',
        amountMinor: 2500,
        receivedAt: end,
        rawText: 'at end',
      ),
      MpesaTransaction(
        id: 'after',
        amountMinor: 90000,
        receivedAt: end.add(const Duration(microseconds: 1)),
        rawText: 'after',
      ),
    ];

    test('sums only transactions inside the inclusive selected period', () {
      final summary = analytics.summarize(transactions, start: start, end: end);

      expect(summary.count, 3);
      expect(summary.totalMinor, 177550);
      expect(summary.largestMinor, 125050);
      expect(summary.averageMinor, 59183);
    });

    test('spreads in-period amounts across equal time buckets', () {
      final buckets = analytics.distribution(
        transactions, start: start, end: end, buckets: 4,
      );

      expect(buckets, [125050, 0, 50000, 2500]);
    });

    test('counts unchecked and checked payments but excludes removed ones', () {
      final receipts = [
        transactions[1],
        transactions[2].withStatus(PaymentStatus.checked),
        transactions[3].withStatus(PaymentStatus.removed),
      ];
      final summary = analytics.summarize(receipts, start: start, end: end);
      expect(summary.count, 2);
      expect(summary.totalMinor, 175050);
      expect(summary.largestMinor, 125050);
      expect(summary.averageMinor, 87525);
      expect(analytics.distribution(receipts, start: start, end: end, buckets: 4),
          [125050, 0, 50000, 0]);
    });
  });

  group('TransactionPeriod', () {
    final now = DateTime(2026, 12, 12, 15, 20);

    test('supports a custom rolling duration such as 1 hour 30 minutes', () {
      final range = TransactionPeriod.customDuration(
        const Duration(hours: 1, minutes: 30),
      ).resolve(now);

      expect(range.start, DateTime(2026, 12, 12, 13, 50));
      expect(range.end, now);
    });

    test('resolves calendar presets to local calendar boundaries', () {
      final range = TransactionPeriod.preset(
        PeriodPreset.thisMonth,
      ).resolve(now);

      expect(range.start, DateTime(2026, 12));
      expect(range.end, now);
    });

    test('keeps from-now start fixed while new payments arrive', () {
      final period = TransactionPeriod.since(now);
      final range = period.resolve(now.add(const Duration(hours: 1)));
      expect(range.start, now);
      expect(range.end, DateTime(2026, 12, 12, 16, 20));
    });

    test('survives being stored for the background listener', () {
      for (final period in [
        TransactionPeriod.since(now),
        TransactionPeriod.customDuration(const Duration(hours: 1, minutes: 30)),
        TransactionPeriod.customDates(DateTime(2026, 12), now),
        TransactionPeriod.preset(PeriodPreset.last30Minutes),
      ]) {
        final restored = TransactionPeriod.fromJson(period.toJson());
        expect(restored.preset, period.preset);
        expect(restored.resolve(now).start, period.resolve(now).start);
        expect(restored.resolve(now).end, period.resolve(now).end);
      }
      expect(
        TransactionPeriod.preset(PeriodPreset.last30Minutes).toJson(),
        {'preset': 'last30Minutes', 'label': '30 min', 'durationMs': 1800000},
      );
      expect(() => TransactionPeriod.fromJson({'preset': 'nope'}), throwsFormatException);
    });
  });
}
