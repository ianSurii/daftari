import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:daftari/app/core/material.dart';
import 'package:daftari/app/core/widgets/pill_choice.dart';
import 'package:daftari/app/data/models/mpesa_transaction.dart';
import 'package:daftari/app/data/services/secure_hive_initializer.dart';
import 'package:daftari/app/daftari_app.dart';

import 'support/in_memory_session_repository.dart';
import 'support/in_memory_transaction_repository.dart';

void main() {
  testWidgets('adds a copied receipt, filters history, and opens its details', (tester) async {
    final repository = InMemoryTransactionRepository();
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    Get.testMode = true;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform, (call) async => call.method == 'Clipboard.getData'
          ? {'text': 'ABC1234567 Confirmed. Ksh100 received from Jane Doe '
              '0711111111 on 11/12/26 at 3:20 PM.'}
          : null,
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      Get.reset();
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
      debugDefaultTargetPlatformOverride = null;
    });

    await tester.pumpWidget(DaftariApp(stores: LocalStores(
      transactions: repository, sessions: InMemorySessionRepository(),
    )));
    await tester.pumpAndSettle();
    expect(find.text('Daftari'), findsOneWidget);
    expect(find.text('Total received'), findsOneWidget);
    await tester.tap(find.byTooltip('Add from clipboard'));
    await tester.pumpAndSettle();
    expect(find.text('1 new from clipboard'), findsOneWidget);
    await tester.tap(find.text('Add 1 to history'));
    await tester.pumpAndSettle();
    expect(repository.records.length, 1);
    expect(find.text('Already in Daftari'), findsOneWidget);
    Get.back<void>();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('All time'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All time'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Jane Doe'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Jane Doe'));
    await tester.pumpAndSettle();
    expect(find.text('ORIGINAL RECEIPT'), findsOneWidget);
    expect(find.text('ABC1234567'), findsOneWidget);
  });

  testWidgets('any period tap during a session asks before ending it', (tester) async {
    final sessions = InMemorySessionRepository();
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    Get.testMode = true;
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      Get.reset();
      debugDefaultTargetPlatformOverride = null;
    });
    await tester.pumpWidget(DaftariApp(stores: LocalStores(
      transactions: InMemoryTransactionRepository(), sessions: sessions,
    )));
    await tester.pumpAndSettle();

    await tester.tap(find.text('From now'));
    await tester.pumpAndSettle();
    final chip = find.textContaining(RegExp(r'^Since \d{1,2}:\d\d [AP]M$'));
    expect(chip, findsOneWidget);
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(find.text('End this session?'), findsOneWidget);
    await tester.tap(find.text('Keep recording'));
    await tester.pumpAndSettle();
    expect(sessions.records.values.single.isRunning, isTrue);

    await tester.ensureVisible(find.text('30 min'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('30 min'));
    await tester.pumpAndSettle();
    expect(find.text('End this session?'), findsOneWidget);
    await tester.enterText(find.byType(EditableText), 'Market stall');
    await tester.tap(find.text('End session').last);
    await tester.pumpAndSettle();
    expect(sessions.records.values.single.isRunning, isFalse);
    expect(find.text('From now'), findsOneWidget);
    expect(find.text('Market stall'), findsNothing);
    expect(find.textContaining('Ended session'), findsNothing);
    expect(tester.widget<PillChoice>(find.widgetWithText(PillChoice, '30 min')).selected, isTrue);

    await tester.tap(find.byTooltip('Sessions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Market stall'));
    await tester.pumpAndSettle();
    expect(find.text('Market stall'), findsWidgets);
    expect(find.text('Total received'), findsOneWidget);
    expect(find.text('No payments in this session'), findsOneWidget);
  });

  testWidgets('swipes between receipts in the order they are listed', (tester) async {
    final repository = InMemoryTransactionRepository();
    final now = DateTime.now();
    _seedReceipt(repository, 'NEW0000001', 'Newest Sender', now.subtract(const Duration(minutes: 1)));
    _seedReceipt(repository, 'MID0000002', 'Middle Sender', now.subtract(const Duration(minutes: 2)));
    _seedReceipt(repository, 'OLD0000003', 'Oldest Sender', now.subtract(const Duration(minutes: 3)));
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    Get.testMode = true;
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      Get.reset();
      debugDefaultTargetPlatformOverride = null;
    });
    await tester.pumpWidget(DaftariApp(stores: LocalStores(
      transactions: repository, sessions: InMemorySessionRepository(),
    )));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Middle Sender'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Middle Sender'));
    await tester.pumpAndSettle();
    expect(find.text('2 of 3'), findsOneWidget);
    expect(find.text('MID0000002'), findsOneWidget);

    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('3 of 3'), findsOneWidget);
    expect(find.text('OLD0000003'), findsOneWidget);

    await tester.fling(find.byType(PageView), const Offset(400, 0), 1000);
    await tester.pumpAndSettle();
    await tester.fling(find.byType(PageView), const Offset(400, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('1 of 3'), findsOneWidget);
    expect(find.text('NEW0000001'), findsOneWidget);
  });
}

void _seedReceipt(InMemoryTransactionRepository repository, String id, String sender,
    DateTime at) {
  repository.records[id] = MpesaTransaction(
    id: id, amountMinor: 10000, receivedAt: at, receiptId: id, senderName: sender,
    rawText: '$id Confirmed. Ksh100 received from $sender.',
  );
}
