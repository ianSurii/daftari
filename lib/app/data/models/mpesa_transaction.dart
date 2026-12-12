import 'dart:convert';

enum PaymentStatus { received, checked, removed }

class MpesaTransaction {
  const MpesaTransaction({
    required this.id,
    required this.amountMinor,
    required this.receivedAt,
    required this.rawText,
    this.receiptId,
    this.senderName,
    this.senderPhone,
    this.sourcePackage,
    this.capturedAt,
    this.status = PaymentStatus.received,
  });

  final String id;
  final int amountMinor;
  final DateTime receivedAt;
  final String rawText;
  final String? receiptId;
  final String? senderName;
  final String? senderPhone;
  final String? sourcePackage;
  final DateTime? capturedAt;
  final PaymentStatus status;

  DateTime get captureTime => capturedAt ?? receivedAt;

  MpesaTransaction withStatus(PaymentStatus status) => MpesaTransaction(
    id: id, amountMinor: amountMinor, receivedAt: receivedAt, rawText: rawText,
    receiptId: receiptId, senderName: senderName, senderPhone: senderPhone,
    sourcePackage: sourcePackage, capturedAt: capturedAt, status: status,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'amountMinor': amountMinor,
    'receivedAt': receivedAt.toIso8601String(),
    'rawText': rawText,
    'receiptId': receiptId,
    'senderName': senderName,
    'senderPhone': senderPhone,
    'sourcePackage': sourcePackage,
    'capturedAt': capturedAt?.toIso8601String(),
    'status': status.name,
  };

  String encode() => jsonEncode(toJson());

  factory MpesaTransaction.decode(String value) {
    final json = jsonDecode(value) as Map<String, dynamic>;
    return MpesaTransaction(
      id: json['id'] as String,
      amountMinor: json['amountMinor'] as int,
      receivedAt: DateTime.parse(json['receivedAt'] as String),
      rawText: json['rawText'] as String,
      receiptId: json['receiptId'] as String?,
      senderName: json['senderName'] as String?,
      senderPhone: json['senderPhone'] as String?,
      sourcePackage: json['sourcePackage'] as String?,
      capturedAt: json['capturedAt'] == null
          ? null : DateTime.parse(json['capturedAt'] as String),
      status: json['status'] == null
          ? PaymentStatus.received
          : PaymentStatus.values.byName(json['status'] as String),
    );
  }
}
