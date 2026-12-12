import 'package:get/get.dart';

import '../../../data/repositories/session_repository.dart';
import '../../../data/repositories/transaction_repository.dart';
import '../../../data/services/transaction_analytics.dart';
import '../controllers/sessions_controller.dart';

class SessionsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<SessionsController>(
      () => SessionsController(
        sessions: Get.find<SessionRepository>(),
        transactions: Get.find<TransactionRepository>(),
        analytics: Get.find<TransactionAnalytics>(),
      ),
    );
  }
}
