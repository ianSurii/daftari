import 'package:get/get.dart';

import '../../../data/repositories/session_repository.dart';
import '../../../data/repositories/transaction_repository.dart';
import '../../../data/services/mpesa_receipt_parser.dart';
import '../../../data/services/notification_capture_service.dart';
import '../../../data/services/transaction_analytics.dart';
import '../controllers/dashboard_controller.dart';

class DashboardBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<DashboardController>(
      () => DashboardController(
        repository: Get.find<TransactionRepository>(),
        sessions: Get.find<SessionRepository>(),
        capture: Get.find<NotificationCapture>(),
        parser: Get.find<MpesaReceiptParser>(),
        analytics: Get.find<TransactionAnalytics>(),
      ),
    );
  }
}
