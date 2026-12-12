import '../models/mpesa_transaction.dart';

abstract interface class TransactionRepository {
  Future<bool> addIfAbsent(MpesaTransaction transaction);

  Future<List<MpesaTransaction>> all();

  Future<void> setStatus(String id, PaymentStatus status);
}
