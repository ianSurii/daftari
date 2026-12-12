import '../../../core/material.dart';

import 'package:get/get.dart';

import '../controllers/transaction_details_controller.dart';
import '../widgets/receipt_page.dart';

class TransactionDetailsView extends GetView<TransactionDetailsController> {
  const TransactionDetailsView({super.key});
  @override
  Widget build(BuildContext context) => Obx(() {
    final count = controller.receipts.length;
    if (count == 0) return const ReceiptPage(page: 0, count: 0);
    return PageView.builder(
      controller: controller.pages,
      itemCount: count,
      onPageChanged: controller.showPage,
      itemBuilder: (_, page) => ReceiptPage(page: page, count: count),
    );
  });
}
