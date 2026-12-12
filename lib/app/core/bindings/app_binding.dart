import 'package:get/get.dart';

import '../../data/repositories/transaction_repository.dart';
import '../../data/services/mpesa_receipt_parser.dart';
import '../../data/services/notification_capture_service.dart';
import '../../data/services/transaction_analytics.dart';

class AppBinding extends Bindings {
  AppBinding(this.repository);
  final TransactionRepository repository;

  @override
  void dependencies() {
    Get.put<TransactionRepository>(repository, permanent: true);
    Get.put<NotificationCapture>(NotificationCaptureService(), permanent: true);
    Get.put(MpesaReceiptParser(), permanent: true);
    Get.put(TransactionAnalytics(), permanent: true);
  }
}
