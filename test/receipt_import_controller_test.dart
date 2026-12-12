import 'package:flutter_test/flutter_test.dart';
import 'package:daftari/app/data/services/mpesa_receipt_parser.dart';
import 'package:daftari/app/modules/receipt_import/controllers/receipt_import_controller.dart';

import 'support/in_memory_transaction_repository.dart';

const _jane = 'ABC1234567 Confirmed. Ksh100 received from Jane 0711111111 '
    'on 12/12/26 at 3:20 PM.';
const _otieno = 'DEF1234567 Confirmed. Ksh250 received from Otieno 0722222222 '
    'on 12/12/26 at 4:05 PM.';

void main() {
  late InMemoryTransactionRepository repository;
  late String? clipboard;
  late ReceiptImportController controller;

  setUp(() {
    repository = InMemoryTransactionRepository();
    clipboard = null;
    controller = ReceiptImportController(
      repository: repository, parser: MpesaReceiptParser(),
      readClipboard: () async => clipboard,
    );
  });

  test('detects copied receipts and lists only ones not yet saved', () async {
    clipboard = '$_jane\n\n$_jane\n\n$_otieno';
    await controller.detectClipboard();
    expect(controller.receipts.map((r) => r.receiptId), ['ABC1234567', 'DEF1234567']);

    await controller.save();
    expect(repository.records, hasLength(2));
    expect(controller.receipts, isEmpty);
    expect(controller.clipboardState.value, ClipboardState.allSaved);
    expect(controller.alreadySaved.value, 2);
  });

  test('reports when the clipboard has no incoming receipt', () async {
    clipboard = 'Lunch at 1?';
    await controller.detectClipboard();
    expect(controller.clipboardState.value, ClipboardState.noReceipts);

    clipboard = null;
    await controller.detectClipboard();
    expect(controller.clipboardState.value, ClipboardState.empty);
  });
}
