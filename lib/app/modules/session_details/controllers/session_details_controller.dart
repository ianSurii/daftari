import 'package:get/get.dart';
import 'package:hive/hive.dart';

import '../../../data/models/mpesa_transaction.dart';
import '../../../data/models/tracking_session.dart';
import '../../../data/repositories/session_repository.dart';
import '../../../data/repositories/transaction_repository.dart';
import '../../../data/services/transaction_analytics.dart';

class SessionDetailsController extends GetxController {
  SessionDetailsController({
    required TrackingSession session,
    required this._sessions,
    required this._transactions,
    required this._analytics,
  }) : session = session.obs;

  final Rx<TrackingSession> session;
  final SessionRepository _sessions;
  final TransactionRepository _transactions;
  final TransactionAnalytics _analytics;

  final payments = <MpesaTransaction>[].obs;
  final isLoading = true.obs;
  final errorMessage = RxnString();

  DateTime get _end => session.value.end ?? DateTime.now();

  TransactionSummary get summary => _analytics.summarize(payments,
      start: session.value.start, end: _end, useCaptureTime: true);

  List<int> get activity => _analytics.distribution(payments,
      start: session.value.start, end: _end, buckets: 24, useCaptureTime: true);

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    try {
      payments.assignAll(session.value.captured(await _transactions.all(), DateTime.now()));
      errorMessage.value = null;
    } on HiveError {
      errorMessage.value = 'This session could not be opened.';
    } on FormatException {
      errorMessage.value = 'Some saved receipts could not be read.';
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> rename(String name) async {
    if (name.trim().isEmpty) return;
    final renamed = session.value.rename(name);
    try {
      await _sessions.save(renamed);
      session.value = renamed;
    } on HiveError {
      errorMessage.value = 'The new name could not be saved. Try again.';
    }
  }

  /// Returns whether the session is gone, so the page can close.
  Future<bool> delete() async {
    try {
      await _sessions.delete(session.value.id);
      return true;
    } on HiveError {
      errorMessage.value = 'This session could not be deleted. Try again.';
      return false;
    }
  }
}
