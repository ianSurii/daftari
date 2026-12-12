import 'package:hive/hive.dart';

import '../models/mpesa_transaction.dart';
import 'transaction_repository.dart';

class HiveTransactionRepository implements TransactionRepository {
  HiveTransactionRepository(this._box);

  final Box<String> _box;

  @override
  Future<bool> addIfAbsent(MpesaTransaction transaction) async {
    if (_box.containsKey(transaction.id)) return false;
    await _box.put(transaction.id, transaction.encode());
    return true;
  }

  @override
  Future<List<MpesaTransaction>> all() async {
    final transactions = _box.values
        .map(MpesaTransaction.decode)
        .toList(growable: false);
    transactions.sort((a, b) => b.receivedAt.compareTo(a.receivedAt));
    return transactions;
  }

  @override
  Future<void> setStatus(String id, PaymentStatus status) async {
    final stored = _box.get(id);
    if (stored == null) throw StateError('The payment is no longer available.');
    final transaction = MpesaTransaction.decode(stored);
    await _box.put(id, transaction.withStatus(status).encode());
  }
}
