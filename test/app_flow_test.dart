import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:mizani/app/core/material.dart';
import 'package:mizani/app/mizani_app.dart';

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

    await tester.pumpWidget(MizaniApp(repository: repository));
    await tester.pumpAndSettle();
    expect(find.text('Mizani'), findsOneWidget);
    expect(find.text('Total received'), findsOneWidget);
    await tester.tap(find.byTooltip('Add from clipboard'));
    await tester.pumpAndSettle();
    expect(find.text('1 new from clipboard'), findsOneWidget);
    await tester.tap(find.text('Add 1 to history'));
    await tester.pumpAndSettle();
    expect(repository.records.length, 1);
    expect(find.text('Already in Mizani'), findsOneWidget);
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
}
