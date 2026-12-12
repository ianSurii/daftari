import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daftari/app/data/services/notification_capture_service.dart';
import 'package:daftari/app/data/models/mpesa_transaction.dart';
import 'package:daftari/app/data/services/transaction_period.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('daftari/notification_listener');

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('decodes pending Android notifications and acknowledges their ids', () async {
    final acknowledged = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'readPending') {
        return [{
          'id': 'pending-1', 'sourcePackage': 'com.example.sms',
          'text': 'ABC1234567 Confirmed. Ksh100 received from Jane.',
          'postedAt': 1797070800000,
        }];
      }
      if (call.method == 'acknowledgePending') {
        final arguments = Map<Object?, Object?>.from(call.arguments as Map);
        acknowledged.addAll(List<String>.from(arguments['ids']! as List));
      }
      return null;
    });

    final capture = NotificationCaptureService();
    final notifications = await capture.pending();
    expect(notifications.single.sourcePackage, 'com.example.sms');
    await capture.acknowledge(notifications.map((notification) => notification.id));
    expect(acknowledged, ['pending-1']);
  });

  test('sends removed receipts to Android rather than losing their duplicate IDs', () async {
    MethodCall? update;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          update = call;
          return null;
        });
    final date = DateTime(2026, 12, 12, 12);
    await NotificationCaptureService().updateSummary([
      MpesaTransaction(
        id: 'hash', receiptId: 'ABC1234567', amountMinor: 150000,
        receivedAt: date, rawText: 'receipt', status: PaymentStatus.removed,
        senderName: 'IAN DOE',
      ),
    ]);
    expect(update?.method, 'updateSummary');
    expect(update?.arguments, {
      'receipts': [{
        'code': 'ABC1234567', 'amountMinor': 150000, 'sender': 'IAN DOE',
        'receivedAt': date.millisecondsSinceEpoch,
        'capturedAt': date.millisecondsSinceEpoch, 'removed': true,
      }],
      'show': true,
    });
  });

  test('stores the tracked period natively so the background listener can use it', () async {
    final calls = <MethodCall>[];
    final start = DateTime(2026, 12, 12, 20, 15);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return call.method == 'trackingPeriod'
              ? {'preset': 'sinceNow', 'label': 'From now', 'startMs': start.millisecondsSinceEpoch}
              : null;
        });
    final capture = NotificationCaptureService();
    await capture.saveTrackingPeriod(TransactionPeriod.since(start));
    expect(calls.single.method, 'setTrackingPeriod');
    expect(calls.single.arguments, TransactionPeriod.since(start).toJson());
    final restored = await capture.trackingPeriod();
    expect(restored?.preset, PeriodPreset.sinceNow);
    expect(restored?.customStart, start);
  });
}
