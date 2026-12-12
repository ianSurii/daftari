import 'dart:io';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:daftari/app/data/models/mpesa_transaction.dart';
import 'package:daftari/app/data/repositories/hive_transaction_repository.dart';

void main() {
  late Directory directory;
  late Box<String> box;
  late HiveTransactionRepository repository;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('daftari-hive-test-');
    Hive.init(directory.path);
    box = await Hive.openBox<String>(
      'transactions',
      encryptionCipher: HiveAesCipher(List<int>.filled(32, 7)),
    );
    repository = HiveTransactionRepository(box);
  });

  tearDown(() async {
    await box.close();
    await Hive.deleteBoxFromDisk('transactions');
    await directory.delete(recursive: true);
  });

  test('persists transactions and ignores duplicate receipt ids', () async {
    final transaction = MpesaTransaction(
      id: 'receipt-id',
      receiptId: 'RKT9H2QMZ3',
      amountMinor: 125050,
      receivedAt: DateTime(2026, 12, 12, 15, 20),
      rawText: 'original alert',
    );

    expect(await repository.addIfAbsent(transaction), isTrue);
    expect(await repository.addIfAbsent(transaction), isFalse);

    final saved = await repository.all();
    expect(saved, hasLength(1));
    expect(saved.single.receiptId, 'RKT9H2QMZ3');
    expect(saved.single.rawText, 'original alert');
  });

  test('removal survives reopening, prevents duplicates, and can be restored', () async {
    final receipt = MpesaTransaction(
      id: 'removed', amountMinor: 150000,
      receivedAt: DateTime(2026, 12, 12), rawText: 'original receipt',
    );
    await repository.addIfAbsent(receipt);
    await repository.setStatus(receipt.id, PaymentStatus.removed);
    await box.close();
    box = await Hive.openBox<String>(
      'transactions', encryptionCipher: HiveAesCipher(List<int>.filled(32, 7)),
    );
    repository = HiveTransactionRepository(box);
    expect((await repository.all()).single.status, PaymentStatus.removed);
    expect(await repository.addIfAbsent(receipt), isFalse);
    await repository.setStatus(receipt.id, PaymentStatus.checked);
    final restored = (await repository.all()).single;
    expect(restored.status, PaymentStatus.checked);
    expect(restored.rawText, receipt.rawText);
    expect(restored.amountMinor, 150000);
  });

  test('existing receipts without a status still count as received', () async {
    final receipt = MpesaTransaction(
      id: 'legacy', amountMinor: 10000,
      receivedAt: DateTime(2026, 12, 12), rawText: 'old receipt',
    );
    final json = receipt.toJson()..remove('status');
    await box.put(receipt.id, jsonEncode(json));
    expect((await repository.all()).single.status, PaymentStatus.received);
  });
}
