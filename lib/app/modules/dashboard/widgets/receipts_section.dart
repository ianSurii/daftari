import '../../../core/material.dart';
import 'package:get/get.dart';

import '../../../core/widgets/app_notice.dart';
import '../../../core/widgets/grouped_section.dart';
import '../../../routes/app_pages.dart';
import '../../transaction_details/controllers/transaction_details_controller.dart';
import '../controllers/dashboard_controller.dart';
import 'swipe_receipt.dart';

class ReceiptsSection extends GetView<DashboardController> {
  const ReceiptsSection({super.key});

  @override
  Widget build(BuildContext context) => Obx(() {
    final receipts = controller.filteredTransactions;
    if (receipts.isEmpty) {
      return const AppNotice(
        icon: Icons.inbox_outlined,
        title: 'No payments yet',
        message: 'Nothing was received in this period. New M-Pesa payments '
            'appear here as they arrive.',
      );
    }
    return GroupedSection(
      header: 'Received', trailing: '${controller.summary.count}', dividerIndent: 66,
      children: [
        for (final (index, receipt) in receipts.indexed)
          SwipeReceipt(key: ValueKey(receipt.id), transaction: receipt,
            onStatusChanged: (status) => controller.setPaymentStatus(receipt.id, status),
            onTap: () => Get.toNamed(Routes.TRANSACTION_DETAILS,
                arguments: ReceiptSelection(List.of(receipts), index))),
      ],
    );
  });
}
