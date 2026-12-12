import 'package:get/get.dart';

import '../../../data/models/tracking_session.dart';
import '../../../data/repositories/session_repository.dart';
import '../../../data/repositories/transaction_repository.dart';
import '../../../data/services/transaction_analytics.dart';
import '../controllers/session_details_controller.dart';

class SessionDetailsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<SessionDetailsController>(
      () => SessionDetailsController(
        session: Get.arguments as TrackingSession,
        sessions: Get.find<SessionRepository>(),
        transactions: Get.find<TransactionRepository>(),
        analytics: Get.find<TransactionAnalytics>(),
      ),
    );
  }
}
