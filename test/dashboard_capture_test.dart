import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mizani/app/data/models/mpesa_transaction.dart';
import 'package:mizani/app/data/services/mpesa_receipt_parser.dart';
import 'package:mizani/app/data/services/notification_capture_service.dart';
import 'package:mizani/app/data/services/transaction_analytics.dart';
import 'package:mizani/app/data/services/transaction_period.dart';
import 'package:mizani/app/modules/dashboard/controllers/dashboard_controller.dart';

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
}

DashboardController _controller(
  InMemoryTransactionRepository repository,
  _Capture capture,
) => DashboardController(
  repository: repository,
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
