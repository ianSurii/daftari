import '../models/mpesa_transaction.dart';

class TransactionAnalytics {
  TransactionSummary summarize(
    Iterable<MpesaTransaction> transactions, {
    required DateTime start,
    required DateTime end,
    bool useCaptureTime = false,
  }) {
    var count = 0;
    var totalMinor = 0;
    var largestMinor = 0;

    for (final transaction in transactions) {
      if (!_inside(transaction, start, end, useCaptureTime)) continue;
      count++;
      totalMinor += transaction.amountMinor;
      if (transaction.amountMinor > largestMinor) {
        largestMinor = transaction.amountMinor;
      }
    }

    return TransactionSummary(
      count: count, totalMinor: totalMinor, largestMinor: largestMinor,
    );
  }

  /// Splits the period into [buckets] equal slices and sums the amount
  /// received in each one, oldest first.
  List<int> distribution(
    Iterable<MpesaTransaction> transactions, {
    required DateTime start,
    required DateTime end,
    required int buckets,
    bool useCaptureTime = false,
  }) {
    final totals = List<int>.filled(buckets, 0);
    final span = end.difference(start).inMicroseconds;
    if (span <= 0) return totals;
    for (final transaction in transactions) {
      if (!_inside(transaction, start, end, useCaptureTime)) continue;
      final offset = _time(transaction, useCaptureTime).difference(start).inMicroseconds;
      final index = (offset * buckets ~/ span).clamp(0, buckets - 1);
      totals[index] += transaction.amountMinor;
    }
    return totals;
  }

  DateTime _time(MpesaTransaction transaction, bool useCaptureTime) =>
      useCaptureTime ? transaction.captureTime : transaction.receivedAt;

  bool _inside(MpesaTransaction transaction, DateTime start, DateTime end,
      bool useCaptureTime) {
    if (transaction.status == PaymentStatus.removed) return false;
    final time = _time(transaction, useCaptureTime);
    return !time.isBefore(start) && !time.isAfter(end);
  }
}

class TransactionSummary {
  const TransactionSummary({
    required this.count,
    required this.totalMinor,
    this.largestMinor = 0,
  });

  final int count;
  final int totalMinor;
  final int largestMinor;

  int get averageMinor => count == 0 ? 0 : totalMinor ~/ count;
}
