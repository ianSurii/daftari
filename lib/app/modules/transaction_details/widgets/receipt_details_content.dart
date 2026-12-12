import '../../../core/material.dart';
import 'package:get/get.dart';

import '../../../core/widgets/app_notice.dart';
import '../../../data/models/mpesa_transaction.dart';
import '../controllers/transaction_details_controller.dart';
import 'receipt_information.dart';

class ReceiptDetailsContent extends GetView<TransactionDetailsController> {
  const ReceiptDetailsContent({super.key, required this.page});
  final int page;

  @override
  Widget build(BuildContext context) => Obx(() {
    final transaction = page < controller.receipts.length ? controller.receipts[page] : null;
    final isCurrent = controller.index.value == page;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (isCurrent && controller.errorMessage.value != null) ...[
        AppNotice(title: 'Receipt unavailable', message: controller.errorMessage.value!),
        const SizedBox(height: 20),
      ],
      if (transaction != null) ...[
        ReceiptInformation(transaction: transaction),
        const SizedBox(height: 28),
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: transaction.status == PaymentStatus.removed
                ? Theme.of(context).colorScheme.onSurface
                : Theme.of(context).colorScheme.error,
            minimumSize: const Size(48, 50),
          ),
          onPressed: controller.deleting.value ? null : () => controller.setStatus(
            transaction.status == PaymentStatus.removed
                ? PaymentStatus.checked : PaymentStatus.removed,
          ),
          child: Text(transaction.status == PaymentStatus.removed
              ? 'Restore & check receipt' : 'Remove from totals'),
        ),
        Text(transaction.status == PaymentStatus.removed
            ? 'Removed from totals. The original receipt is still saved.'
            : 'Removing a payment keeps its receipt in your history.',
          textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
      ],
    ]);
  });

}
