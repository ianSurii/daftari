import 'package:get/get.dart';

import '../../../data/repositories/transaction_repository.dart';
import '../../../data/services/mpesa_receipt_parser.dart';
import '../controllers/receipt_import_controller.dart';

class ReceiptImportBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ReceiptImportController>(
      () => ReceiptImportController(
        repository: Get.find<TransactionRepository>(),
        parser: Get.find<MpesaReceiptParser>(),
      ),
    );
  }
}
