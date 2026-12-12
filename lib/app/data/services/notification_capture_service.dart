import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../models/mpesa_transaction.dart';
import 'transaction_period.dart';

abstract interface class NotificationCapture {
  bool get isSupported;

  Stream<IncomingNotification> get notifications;

  Future<bool> hasAccess();

  Future<void> openSettings();

  Future<List<IncomingNotification>> pending();

  Future<void> acknowledge(Iterable<String> ids);

  /// Asks Android (13+) to allow Daftari's own payment summary notifications.
  Future<void> requestSummaryPermission();

  /// Re-syncs Android's background totals; [show] also refreshes the notification.
  Future<void> updateSummary(Iterable<MpesaTransaction> transactions, {bool show = true});

  /// Saves the tracked period where the background listener can read it.
  Future<void> saveTrackingPeriod(TransactionPeriod period);

  Future<TransactionPeriod?> trackingPeriod();
}

class IncomingNotification {
  const IncomingNotification({
    required this.id,
    required this.sourcePackage,
    required this.text,
    required this.postedAt,
  });

  final String id;
  final String sourcePackage;
  final String text;
  final DateTime postedAt;

  factory IncomingNotification.fromMap(Map<Object?, Object?> map) {
    final id = map['id'];
    final sourcePackage = map['sourcePackage'];
    final text = map['text'];
    final postedAt = map['postedAt'];
    if (id is! String ||
        sourcePackage is! String ||
        text is! String ||
        postedAt is! int) {
      throw const FormatException('Invalid notification received from Android.');
    }
    return IncomingNotification(
      id: id,
      sourcePackage: sourcePackage,
      text: text,
      postedAt: DateTime.fromMillisecondsSinceEpoch(postedAt),
    );
  }
}

class NotificationCaptureService extends GetxService
    implements NotificationCapture {
  NotificationCaptureService({
    this._methodChannel = const MethodChannel(
      'daftari/notification_listener',
    ),
    this._eventChannel = const EventChannel(
      'daftari/notification_events',
    ),
  });

  final MethodChannel _methodChannel;
  final EventChannel _eventChannel;

  @override
  bool get isSupported => defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<bool> hasAccess() async {
    if (!isSupported) return false;
    return await _methodChannel.invokeMethod<bool>('hasAccess') ?? false;
  }

  @override
  Future<void> openSettings() {
    if (!isSupported) {
      throw UnsupportedError('Notification access is available on Android.');
    }
    return _methodChannel.invokeMethod<void>('openSettings');
  }

  @override
  Stream<IncomingNotification> get notifications => isSupported
      ? _eventChannel.receiveBroadcastStream().map(
          (event) => IncomingNotification.fromMap(
            Map<Object?, Object?>.from(event as Map),
          ),
        )
      : const Stream<IncomingNotification>.empty();

  @override
  Future<List<IncomingNotification>> pending() async {
    if (!isSupported) return const [];
    final events = await _methodChannel.invokeListMethod<Object?>(
      'readPending',
    );
    return (events ?? const [])
        .map(
          (event) => IncomingNotification.fromMap(
            Map<Object?, Object?>.from(event! as Map),
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<void> acknowledge(Iterable<String> ids) =>
        isSupported
        ? _methodChannel.invokeMethod<void>(
        'acknowledgePending',
        {'ids': ids.toList(growable: false)},
        )
        : Future<void>.value();

  @override
  Future<void> requestSummaryPermission() => isSupported
      ? _methodChannel.invokeMethod<void>('requestSummaryPermission')
      : Future<void>.value();

  @override
  Future<void> updateSummary(
    Iterable<MpesaTransaction> transactions, {bool show = true}
  ) => isSupported
      ? _methodChannel.invokeMethod<void>('updateSummary', {
          'receipts': [
            for (final receipt in transactions)
              {
                'code': receipt.receiptId,
                'amountMinor': receipt.amountMinor,
                'sender': receipt.senderName ?? '',
                'receivedAt': receipt.receivedAt.millisecondsSinceEpoch,
                'capturedAt': receipt.captureTime.millisecondsSinceEpoch,
                'removed': receipt.status == PaymentStatus.removed,
              },
          ],
          'show': show,
        })
      : Future<void>.value();

  @override
  Future<void> saveTrackingPeriod(TransactionPeriod period) => isSupported
      ? _methodChannel.invokeMethod<void>('setTrackingPeriod', period.toJson())
      : Future<void>.value();

  @override
  Future<TransactionPeriod?> trackingPeriod() async {
    if (!isSupported) return null;
    final stored = await _methodChannel.invokeMapMethod<Object?, Object?>('trackingPeriod');
    return stored == null ? null : TransactionPeriod.fromJson(stored);
  }
}
