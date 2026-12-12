import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:flutter/services.dart';

import '../../../data/models/mpesa_transaction.dart';
import '../../../data/repositories/transaction_repository.dart';
import '../../../data/services/notification_capture_service.dart';
import '../../dashboard/controllers/dashboard_controller.dart';

class TransactionDetailsController extends GetxController {
  TransactionDetailsController({required this._repository});
  final TransactionRepository _repository;
  final transaction = Rxn<MpesaTransaction>();
  final errorMessage = RxnString();
  final deleting = false.obs;

  @override
  void onInit() {
    super.onInit();
    final argument = Get.arguments;
    if (argument is MpesaTransaction) {
      transaction.value = argument;
    } else {
      errorMessage.value = 'This receipt could not be opened. Return to your history.';
    }
  }

  Future<void> setStatus(PaymentStatus status) async {
    final receipt = transaction.value;
    if (receipt == null || deleting.value) return;
    deleting.value = true;
    try {
      if (Get.isRegistered<DashboardController>()) {
        final dashboard = Get.find<DashboardController>();
        await dashboard.setPaymentStatus(receipt.id, status);
        transaction.value = dashboard.transactions.firstWhere((t) => t.id == receipt.id);
        errorMessage.value = dashboard.errorMessage.value ?? dashboard.captureError.value;
      } else {
        await _repository.setStatus(receipt.id, status);
        transaction.value = receipt.withStatus(status);
        await Get.find<NotificationCaptureService>().updateSummary(await _repository.all());
      }
    } on HiveError {
      errorMessage.value = 'This receipt could not be updated. Try again.';
    } on FormatException {
      errorMessage.value = 'History could not be refreshed after this change.';
    } on StateError {
      errorMessage.value = 'This payment is no longer available.';
    } on MissingPluginException {
      errorMessage.value = 'Payment saved. Rebuild Android to refresh the stats notification.';
    } on PlatformException {
      errorMessage.value = 'Payment saved, but the stats notification could not be updated.';
    } finally {
      deleting.value = false;
    }
  }
}
