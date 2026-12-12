import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';

import '../../../data/models/mpesa_transaction.dart';
import '../../../data/models/tracking_session.dart';
import '../../../data/repositories/session_repository.dart';
import '../../../data/repositories/transaction_repository.dart';
import '../../../data/services/mpesa_receipt_parser.dart';
import '../../../data/services/notification_capture_service.dart';
import '../../../data/services/transaction_analytics.dart';
import '../../../data/services/transaction_period.dart';
import '../../../routes/app_pages.dart';

class DashboardController extends GetxController with WidgetsBindingObserver {
  DashboardController({
    required this._repository,
    required this._sessions,
    required this._capture,
    required this._parser,
    required this._analytics,
  });

  final TransactionRepository _repository;
  final SessionRepository _sessions;
  final NotificationCapture _capture;
  final MpesaReceiptParser _parser;
  final TransactionAnalytics _analytics;

  final transactions = <MpesaTransaction>[].obs;
  final selectedPeriod = TransactionPeriod.preset(
    PeriodPreset.last24Hours,
  ).obs;
  final activeSession = Rxn<TrackingSession>();
  final now = DateTime.now().obs;
  final accessGranted = false.obs;
  final isLoading = true.obs;
  final errorMessage = RxnString();
  final captureError = RxnString();
  StreamSubscription<IncomingNotification>? _subscription;
  Timer? _clock;
  Future<void> _pendingWork = Future<void>.value();
  bool _askedForSummaries = false;

  bool get isCaptureSupported => _capture.isSupported;

  PeriodWindow get selectedWindow => selectedPeriod.value.resolve(now.value);

  TransactionSummary get summary => _analytics.summarize(
    transactions,
    start: selectedWindow.start,
    end: selectedWindow.end,
    useCaptureTime: _byCaptureTime,
  );

  bool get _byCaptureTime => selectedPeriod.value.usesCaptureTime;

  bool get isViewingRunningSession =>
      selectedPeriod.value.preset == PeriodPreset.sinceNow && activeSession.value != null;

  /// Amounts received across the selected period, for the activity chart.
  /// "All time" starts at the oldest stored receipt instead of 1970.
  List<int> get activity {
    var start = selectedWindow.start;
    if (selectedPeriod.value.preset == PeriodPreset.allTime) {
      start = transactions.isEmpty ? now.value.subtract(const Duration(days: 1))
          : transactions.map((t) => t.receivedAt).reduce((a, b) => a.isBefore(b) ? a : b);
    }
    return _analytics.distribution(
      transactions, start: start, end: selectedWindow.end,
      buckets: 24, useCaptureTime: _byCaptureTime,
    );
  }

  List<MpesaTransaction> get filteredTransactions {
    final window = selectedWindow;
    return transactions
        .where((transaction) {
          final time = _byCaptureTime ? transaction.captureTime : transaction.receivedAt;
          return !time.isBefore(window.start) && !time.isAfter(window.end);
        })
        .toList(growable: false);
  }

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _subscription = _capture.notifications.listen(
      (notification) => unawaited(_enqueue(notification)),
      onError: (Object error) {
        captureError.value = 'Live notifications are temporarily unavailable.';
      },
    );
    _clock = Timer.periodic(const Duration(minutes: 1), (_) {
      now.value = DateTime.now();
    });
    unawaited(initialize());
  }

  Future<void> initialize() async {
    isLoading.value = true;
    errorMessage.value = null;
    try {
      await reload();
      await _restoreTrackingPeriod();
      await _restoreSession();
      await refreshAccess();
      await _syncSummary(show: false);
    } on HiveError {
      errorMessage.value = 'Local transaction storage is unavailable.';
    } on PlatformException {
      captureError.value = 'Notification access could not be checked.';
    } on FormatException {
      errorMessage.value = 'Some local records could not be read.';
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> reload() async {
    transactions.assignAll(await _repository.all());
    now.value = DateTime.now();
    errorMessage.value = null;
  }

  Future<void> refreshAccess() async {
    try {
      accessGranted.value = await _capture.hasAccess();
      if (!accessGranted.value) return;
      await _consumePending();
      if (!_askedForSummaries) {
        _askedForSummaries = true;
        await _requestSummaryPermission();
      }
    } on PlatformException {
      captureError.value = 'Notification access could not be checked. Try again.';
    } on FormatException {
      captureError.value = 'Android returned an unreadable notification.';
    }
  }

  // Summary notifications are optional; capture must keep working without them.
  Future<void> _requestSummaryPermission() async {
    try {
      await _capture.requestSummaryPermission();
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }

  Future<void> openNotificationSettings() async {
    try {
      await _capture.openSettings();
      captureError.value = null;
    } on PlatformException {
      captureError.value = 'Android notification settings could not be opened.';
    } on UnsupportedError {
      captureError.value = 'Automatic capture is available on Android only.';
    }
  }

  /// Switches the view and tells the background listener what to total.
  Future<void> selectPeriod(TransactionPeriod period) {
    selectedPeriod.value = period;
    now.value = DateTime.now();
    final work = _pendingWork.then((_) => _saveTrackingPeriod(period));
    _pendingWork = work;
    return work;
  }

  Future<void> _saveTrackingPeriod(TransactionPeriod period) async {
    try {
      await _capture.saveTrackingPeriod(period);
    } on MissingPluginException {
      captureError.value = 'Rebuild the Android app so background tracking can use this period.';
    } on PlatformException {
      captureError.value = 'Background tracking could not switch to this period.';
    }
  }

  Future<void> _restoreTrackingPeriod() async {
    try {
      final saved = await _capture.trackingPeriod();
      if (saved != null) selectedPeriod.value = saved;
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    } on FormatException {
      return;
    }
  }

  Future<void> _restoreSession() async {
    final running = (await _sessions.all()).where((s) => s.isRunning).firstOrNull;
    final period = selectedPeriod.value;
    if (running != null) {
      activeSession.value = running;
      if (period.preset == PeriodPreset.sinceNow) selectedPeriod.value = running.period;
    } else if (period.preset == PeriodPreset.sinceNow) {
      await _startSession(period.customStart!);
    }
  }

  /// Shows the running session, or starts one if none is running.
  /// A repeat tap never moves the start of a running session.
  Future<void> trackFromNow() async {
    final running = activeSession.value ?? await _startSession(DateTime.now());
    await selectPeriod(running.period);
  }

  Future<TrackingSession> _startSession(DateTime start) async {
    final session = TrackingSession(
      id: start.microsecondsSinceEpoch.toString(), start: start,
    );
    await _sessions.save(session);
    return activeSession.value = session;
  }

  /// Stops the running session and switches to its fixed results.
  Future<TrackingSession?> endSession({String? name}) async {
    final running = activeSession.value;
    if (running == null) return null;
    final ended = running.finish(DateTime.now(), name: name);
    try {
      await _sessions.save(ended);
    } on HiveError {
      errorMessage.value = 'This session could not be saved. Try again.';
      return null;
    }
    activeSession.value = null;
    await selectPeriod(ended.period);
    return ended;
  }

  Future<void> openSessions() async {
    final picked = await Get.toNamed<Object?>(Routes.SESSIONS);
    if (picked is TrackingSession) await viewSession(picked);
  }

  Future<void> viewSession(TrackingSession session) => session.isRunning
      ? trackFromNow() : selectPeriod(session.period);

  // Keeps Android's background totals in step with the receipts saved here.
  Future<void> _syncSummary({required bool show}) async {
    try {
      await _capture.updateSummary(transactions, show: show);
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }

  Future<void> setPaymentStatus(String id, PaymentStatus status) {
    final work = _pendingWork.then((_) => _setPaymentStatus(id, status));
    _pendingWork = work;
    return work;
  }

  Future<void> _setPaymentStatus(String id, PaymentStatus status) async {
    try {
      await _repository.setStatus(id, status);
      await reload();
      await _capture.updateSummary(transactions);
    } on HiveError {
      errorMessage.value = 'This payment could not be updated. Try again.';
    } on FormatException {
      errorMessage.value = 'This saved receipt could not be read.';
    } on StateError {
      errorMessage.value = 'This payment is no longer available. Refresh your history.';
    } on MissingPluginException {
      captureError.value = 'Payment saved. Rebuild the Android app to update its stats notification.';
    } on PlatformException {
      captureError.value = 'Payment saved, but the stats notification could not be updated.';
    }
  }

  Future<void> _consumePending() async {
    for (final notification in await _capture.pending()) {
      await _enqueue(notification);
    }
  }

  Future<void> _enqueue(IncomingNotification notification) {
    _pendingWork = _pendingWork
        .then((_) => _processNotification(notification))
        .onError((Object error, StackTrace stack) {
          captureError.value = 'A payment could not be processed. Retry capture; '
              'the pending receipt has been kept.';
          FlutterError.reportError(FlutterErrorDetails(
            exception: error, stack: stack,
            library: 'Daftari notification capture',
            context: ErrorDescription('while processing a queued notification'),
          ));
        });
    return _pendingWork;
  }

  Future<void> _processNotification(
    IncomingNotification notification,
  ) async {
    try {
      final transaction = _parser.parse(
        notification.text,
        sourcePackage: notification.sourcePackage,
        receivedAt: notification.postedAt,
      );
      // Sent, withdrawn and other non-payment alerts are skipped on purpose.
      if (transaction == null) {
        await _capture.acknowledge([notification.id]);
        return;
      }
      await _repository.addIfAbsent(transaction);
      await _capture.acknowledge([notification.id]);
      await reload();
      captureError.value = null;
    } on HiveError {
      errorMessage.value = 'A received payment could not be saved.';
    } on PlatformException {
      captureError.value = 'A captured notification could not be processed.';
    } on FormatException {
      captureError.value = 'A receipt has an invalid date. Check the source alert.';
      try {
        await _capture.acknowledge([notification.id]);
      } on PlatformException {
        captureError.value = 'An invalid receipt could not be dismissed. Try again.';
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(refreshAccess());
    }
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _clock?.cancel();
    unawaited(_subscription?.cancel());
    super.onClose();
  }
}
