import 'package:daftari/app/core/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daftari/app/core/widgets/receipt_tile.dart';
import 'package:daftari/app/data/models/mpesa_transaction.dart';
import 'package:daftari/app/data/services/transaction_analytics.dart';
import 'package:daftari/app/modules/dashboard/widgets/payment_summary.dart';
import 'package:daftari/app/modules/dashboard/widgets/swipe_receipt.dart';

void main() {
  testWidgets('summary shows total received and payment count', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: PaymentSummary(
        summary: TransactionSummary(count: 3, totalMinor: 125050, largestMinor: 100000),
        periodLabel: 'Today',
      )),
    ));
    expect(find.textContaining('1,250.50'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('Payments'), findsOneWidget);
    expect(find.text('KSh 1,000'), findsOneWidget);
  });

  testWidgets('receipt row opens its details when tapped', (tester) async {
    var opened = false;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: ReceiptTile(
        transaction: MpesaTransaction(
          id: 'one', amountMinor: 10000,
          receivedAt: DateTime(2026, 12, 12),
          senderName: 'Jane Doe', rawText: 'receipt',
        ),
        onTap: () => opened = true,
      )),
    ));
    await tester.tap(find.text('Jane Doe'));
    expect(opened, isTrue);
  });

  testWidgets('left removes and collapses; right restores and checks a receipt', (tester) async {
    var receipt = MpesaTransaction(
      id: 'swipe', amountMinor: 150000, receivedAt: DateTime(2026, 12, 12),
      senderName: 'Jane Doe', rawText: 'receipt',
    );
    await tester.pumpWidget(MaterialApp(home: Scaffold(
      body: StatefulBuilder(builder: (context, setState) => SwipeReceipt(
        transaction: receipt,
        onStatusChanged: (status) async {
          setState(() => receipt = receipt.withStatus(status));
        },
        onTap: () {},
      )),
    )));
    final originalHeight = tester.getSize(find.byType(SwipeReceipt)).height;
    await tester.drag(find.byType(SwipeReceipt), const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(receipt.status, PaymentStatus.removed);
    expect(find.textContaining('Removed'), findsOneWidget);
    expect(find.text('Jane Doe'), findsOneWidget);
    expect(tester.getSize(find.byType(SwipeReceipt)).height, lessThan(originalHeight));
    await tester.drag(find.byType(SwipeReceipt), const Offset(600, 0));
    await tester.pumpAndSettle();
    expect(receipt.status, PaymentStatus.checked);
    expect(find.byTooltip('Checked'), findsOneWidget);
    expect(tester.getSize(find.byType(SwipeReceipt)).height, originalHeight);
    expect(tester.takeException(), isNull);
  });
}
