import 'package:get/get.dart';
import 'package:hive/hive.dart';

import '../../../data/models/tracking_session.dart';
import '../../../data/repositories/session_repository.dart';
import '../../../data/repositories/transaction_repository.dart';
import '../../../data/services/transaction_analytics.dart';

class SessionEntry {
  const SessionEntry(this.session, this.summary, this.duration);
  final TrackingSession session;
  final TransactionSummary summary;
  final Duration duration;
}

class SessionsController extends GetxController {
  SessionsController({
    required this._sessions,
    required this._transactions,
    required this._analytics,
  });

  final SessionRepository _sessions;
  final TransactionRepository _transactions;
  final TransactionAnalytics _analytics;

  final entries = <SessionEntry>[].obs;
  final isLoading = true.obs;
  final errorMessage = RxnString();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load({DateTime? now}) async {
    final at = now ?? DateTime.now();
    isLoading.value = true;
    try {
      final payments = await _transactions.all();
      entries.assignAll([
        for (final session in await _sessions.all())
          SessionEntry(
            session,
            _analytics.summarize(payments, start: session.start,
                end: session.end ?? at, useCaptureTime: true),
            (session.end ?? at).difference(session.start),
          ),
      ]);
      errorMessage.value = null;
    } on HiveError {
      errorMessage.value = 'Your sessions could not be opened.';
    } on FormatException {
      errorMessage.value = 'Some saved sessions could not be read.';
    } finally {
      isLoading.value = false;
    }
  }

  void open(TrackingSession session) => Get.back(result: session);
}
