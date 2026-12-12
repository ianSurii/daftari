import 'package:daftari/app/data/models/mpesa_transaction.dart';
import 'package:daftari/app/data/repositories/transaction_repository.dart';

class InMemoryTransactionRepository implements TransactionRepository {
  final records = <String, MpesaTransaction>{};
  @override
  Future<bool> addIfAbsent(MpesaTransaction transaction) async {
    if (records.containsKey(transaction.id)) return false;
    records[transaction.id] = transaction;
    return true;
  }
  @override
  Future<List<MpesaTransaction>> all() async => records.values.toList();
  @override
  Future<void> setStatus(String id, PaymentStatus status) async {
    final transaction = records[id];
    if (transaction == null) throw StateError('The payment is no longer available.');
    records[id] = transaction.withStatus(status);
  }
}
