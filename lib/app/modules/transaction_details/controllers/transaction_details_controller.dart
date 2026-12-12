import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:flutter/services.dart';

import '../../../data/models/mpesa_transaction.dart';
import '../../../data/repositories/transaction_repository.dart';
import '../../../data/services/notification_capture_service.dart';
import '../../dashboard/controllers/dashboard_controller.dart';

/// Opens the receipt at [index] and lets the user swipe through [receipts].
class ReceiptSelection {
  const ReceiptSelection(this.receipts, this.index);
  final List<MpesaTransaction> receipts;
  final int index;
}

class TransactionDetailsController extends GetxController {
  TransactionDetailsController({required this._repository});
  final TransactionRepository _repository;
  final receipts = <MpesaTransaction>[].obs;
  final index = 0.obs;
  final errorMessage = RxnString();
  final deleting = false.obs;
  late final PageController pages;

  MpesaTransaction? get transaction =>
      index.value < receipts.length ? receipts[index.value] : null;

  @override
  void onInit() {
    super.onInit();
    final argument = Get.arguments;
    if (argument is ReceiptSelection && argument.receipts.isNotEmpty) {
      receipts.assignAll(argument.receipts);
      index.value = argument.index.clamp(0, argument.receipts.length - 1);
    } else if (argument is MpesaTransaction) {
      receipts.assignAll([argument]);
    } else {
      errorMessage.value = 'This receipt could not be opened. Return to your history.';
    }
    pages = PageController(initialPage: index.value);
  }

  void showPage(int page) {
    index.value = page;
    errorMessage.value = null;
  }

  @override
  void onClose() {
    pages.dispose();
    super.onClose();
  }

  Future<void> setStatus(PaymentStatus status) async {
    final receipt = transaction;
    final page = index.value;
    if (receipt == null || deleting.value) return;
    deleting.value = true;
    try {
      if (Get.isRegistered<DashboardController>()) {
        final dashboard = Get.find<DashboardController>();
        await dashboard.setPaymentStatus(receipt.id, status);
        receipts[page] = dashboard.transactions.firstWhere((t) => t.id == receipt.id);
        errorMessage.value = dashboard.errorMessage.value ?? dashboard.captureError.value;
      } else {
        await _repository.setStatus(receipt.id, status);
        receipts[page] = receipt.withStatus(status);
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
