import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daftari/app/data/models/mpesa_transaction.dart';
import 'package:daftari/app/data/services/mpesa_receipt_parser.dart';
import 'package:daftari/app/data/services/notification_capture_service.dart';
import 'package:daftari/app/data/services/transaction_analytics.dart';
import 'package:daftari/app/data/services/transaction_period.dart';
import 'package:daftari/app/modules/dashboard/controllers/dashboard_controller.dart';

import 'support/in_memory_session_repository.dart';
import 'support/in_memory_transaction_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'one unexpected storage failure does not poison later capture',
    () async {
      final repository = _FailingRepository();
      final capture = _Capture();
      final controller = _controller(repository, capture);
      final reported = <FlutterErrorDetails>[];
      final original = FlutterError.onError;
      FlutterError.onError = reported.add;
      addTearDown(() async {
        controller.onClose();
        await capture.events.close();
        FlutterError.onError = original;
      });
      controller.onInit();
      await controller.initialize();
      capture.emit('ABC1234567');
      await Future<void>.delayed(const Duration(milliseconds: 10));
      capture.emit('DEF1234567');
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(repository.records, hasLength(1));
      expect(reported, hasLength(1));
    },
  );

  test(
    'from-now includes a notification received later in the same minute',
    () async {
      final repository = InMemoryTransactionRepository();
      final capture = _Capture();
      final controller = _controller(repository, capture);
      addTearDown(() async {
        controller.onClose();
        await capture.events.close();
      });
      controller.onInit();
      await controller.initialize();
      final start = DateTime(2026, 12, 12, 15, 20, 40);
      controller.selectPeriod(TransactionPeriod.since(start));
      capture.events.add(
        IncomingNotification(
          id: 'same-minute',
          sourcePackage: 'test.app',
          postedAt: start.add(const Duration(seconds: 10)),
          text:
              'ABC1234567 Confirmed. Ksh100 received from Jane 0711111111 '
              'on 12/12/26 at 3:20 PM.',
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 10));
      controller.now.value = start.add(const Duration(seconds: 20));
      expect(controller.summary.count, 1);
      expect(controller.filteredTransactions, hasLength(1));
    },
  );
  test(
    'an unavailable summary permission request does not block capture',
    () async {
      final capture = _Capture()..summaryPermissionMissing = true;
      final controller = _controller(InMemoryTransactionRepository(), capture);
      addTearDown(() async {
        controller.onClose();
        await capture.events.close();
      });
      controller.onInit();
      await controller.initialize();
      expect(controller.accessGranted.value, isTrue);
      expect(controller.captureError.value, isNull);
    },
  );

  test('the selected period is handed to the background listener and restored', () async {
    final capture = _Capture();
    final first = _controller(InMemoryTransactionRepository(), capture);
    addTearDown(() async {
      first.onClose();
      await capture.events.close();
    });
    await first.initialize();
    final start = DateTime(2026, 12, 12, 20, 15);
    await first.selectPeriod(TransactionPeriod.since(start));
    expect(capture.tracking?['preset'], 'sinceNow');

    final reopened = _controller(InMemoryTransactionRepository(), capture);
    addTearDown(reopened.onClose);
    await reopened.initialize();
    expect(reopened.selectedPeriod.value.preset, PeriodPreset.sinceNow);
    expect(reopened.selectedWindow.start, start);
  });

  test('alerts that are not received payments are ignored quietly', () async {
    final capture = _Capture();
    final controller = _controller(InMemoryTransactionRepository(), capture);
    addTearDown(() async {
      controller.onClose();
      await capture.events.close();
    });
    controller.onInit();
    await controller.initialize();
    capture.events.add(IncomingNotification(
      id: 'sent', sourcePackage: 'test.app', postedAt: DateTime.now(),
      text: 'ULC48K92XP Confirmed. Ksh1,500.00 sent to JANE DOE 0712345678 '
          'on 12/12/26 at 7:55 PM. You received a bonus from Safaricom.',
    ));
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(capture.acknowledged, ['sent']);
    expect(controller.captureError.value, isNull);
  });

  test('removed payments remain visible and restore without double counting', () async {
    final repository = InMemoryTransactionRepository();
    final capture = _Capture();
    final receipt = MpesaTransaction(
      id: 'one', receiptId: 'ABC1234567', amountMinor: 150000,
      receivedAt: DateTime.now().subtract(const Duration(minutes: 1)), rawText: 'receipt',
    );
    await repository.addIfAbsent(receipt);
    final controller = _controller(repository, capture);
    addTearDown(() async {
      controller.onClose();
      await capture.events.close();
    });
    await controller.reload();
    expect(controller.summary.totalMinor, 150000);
    await controller.setPaymentStatus(receipt.id, PaymentStatus.removed);
    expect(controller.summary.count, 0);
    expect(controller.summary.totalMinor, 0);
    expect(controller.filteredTransactions.single.status, PaymentStatus.removed);
    expect(await repository.addIfAbsent(receipt), isFalse);
    await controller.setPaymentStatus(receipt.id, PaymentStatus.checked);
    await controller.setPaymentStatus(receipt.id, PaymentStatus.checked);
    expect(controller.summary.count, 1);
    expect(controller.summary.totalMinor, 150000);
    expect(controller.filteredTransactions.single.status, PaymentStatus.checked);
  });

  group('from-now sessions', () {
    late InMemoryTransactionRepository repository;
    late InMemorySessionRepository sessions;
    late _Capture capture;
    late DashboardController controller;

    setUp(() async {
      repository = InMemoryTransactionRepository();
      sessions = InMemorySessionRepository();
      capture = _Capture();
      controller = _controller(repository, capture, sessions);
      await controller.initialize();
    });
    tearDown(() => capture.events.close());

    test('tapping from now again keeps the running session start', () async {
      await controller.trackFromNow();
      final started = controller.activeSession.value!;
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await controller.selectPeriod(TransactionPeriod.preset(PeriodPreset.lastHour));
      await controller.trackFromNow();
      expect(controller.activeSession.value!.start, started.start);
      expect(controller.selectedPeriod.value.customStart, started.start);
      expect(sessions.records, hasLength(1));
    });

    test('ending a session saves it and leaves the period row on the next period', () async {
      await controller.trackFromNow();
      final ended = await controller.endSession(name: 'Stall');
      expect(controller.activeSession.value, isNull);
      expect(sessions.records[ended!.id]!.end, isNotNull);
      expect(sessions.records[ended.id]!.name, 'Stall');
      expect(controller.selectedPeriod.value.preset, PeriodPreset.last24Hours);
      expect(capture.tracking!['preset'], 'last24Hours');
    });

    test('ending a session can switch straight to the period that was tapped', () async {
      await controller.trackFromNow();
      await controller.endSession(
          then: TransactionPeriod.preset(PeriodPreset.last30Minutes));
      expect(controller.selectedPeriod.value.preset, PeriodPreset.last30Minutes);
    });

    test('a running session is shown again after the app restarts', () async {
      await controller.trackFromNow();
      final start = controller.activeSession.value!.start;
      await controller.selectPeriod(TransactionPeriod.preset(PeriodPreset.today));
      final reopened = _controller(repository, capture, sessions);
      await reopened.initialize();
      expect(reopened.activeSession.value!.start, start);
      expect(reopened.selectedPeriod.value.customStart, start);
    });

    test('a past session saved as the period is not brought back to the row', () async {
      final start = DateTime(2026, 12, 12, 20);
      capture.tracking = TransactionPeriod.session(
          start, start.add(const Duration(hours: 1)), 'Old').toJson();
      final reopened = _controller(repository, capture, sessions);
      await reopened.initialize();
      expect(reopened.selectedPeriod.value.preset, PeriodPreset.last24Hours);
    });

    test('a from-now period saved before sessions existed becomes one', () async {
      final legacy = DateTime(2026, 12, 12, 20, 31);
      capture.tracking = TransactionPeriod.since(legacy).toJson();
      final reopened = _controller(repository, capture, InMemorySessionRepository());
      await reopened.initialize();
      expect(reopened.activeSession.value!.start, legacy);
    });
  });
}

DashboardController _controller(
  InMemoryTransactionRepository repository,
  _Capture capture, [
  InMemorySessionRepository? sessions,
]) => DashboardController(
  repository: repository,
  sessions: sessions ?? InMemorySessionRepository(),
  capture: capture,
  parser: MpesaReceiptParser(),
  analytics: TransactionAnalytics(),
);

class _FailingRepository extends InMemoryTransactionRepository {
  var fail = true;
  @override
  Future<bool> addIfAbsent(MpesaTransaction transaction) async {
    if (fail) {
      fail = false;
      throw StateError('Simulated storage failure');
    }
    return super.addIfAbsent(transaction);
  }
}

class _Capture implements NotificationCapture {
  final events = StreamController<IncomingNotification>.broadcast();
  void emit(String receiptId) => events.add(
    IncomingNotification(
      id: receiptId,
      sourcePackage: 'test.app',
      postedAt: DateTime.now(),
      text: '$receiptId Confirmed. Ksh100 received from Jane 0711111111.',
    ),
  );
  @override
  bool get isSupported => true;
  @override
  Stream<IncomingNotification> get notifications => events.stream;
  @override
  Future<bool> hasAccess() async => true;
  @override
  Future<void> openSettings() async {}
  @override
  Future<List<IncomingNotification>> pending() async {
    return [];
  }

  @override
  Future<void> acknowledge(Iterable<String> ids) async => acknowledged.addAll(ids);
  final acknowledged = <String>[];
  var summaryPermissionMissing = false;
  Map<String, Object?>? tracking;
  @override
  Future<void> requestSummaryPermission() async {
    if (summaryPermissionMissing) throw MissingPluginException();
  }
  @override
  Future<void> updateSummary(
    Iterable<MpesaTransaction> transactions, {bool show = true}
  ) async {}
  @override
  Future<void> saveTrackingPeriod(TransactionPeriod period) async =>
      tracking = period.toJson();
  @override
  Future<TransactionPeriod?> trackingPeriod() async =>
      tracking == null ? null : TransactionPeriod.fromJson(tracking!);
}
