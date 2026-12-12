import 'package:get/get.dart';

import '../../../core/material.dart';
import '../../../core/widgets/app_notice.dart';
import '../../../core/widgets/grouped_section.dart';
import '../../../core/widgets/payment_summary.dart';
import '../../../core/widgets/receipt_tile.dart';
import '../../../core/utils/display_format.dart';
import '../../../routes/app_pages.dart';
import '../../transaction_details/controllers/transaction_details_controller.dart';
import '../controllers/session_details_controller.dart';

class SessionDetailsContent extends GetView<SessionDetailsController> {
  const SessionDetailsContent({super.key});

  @override
  Widget build(BuildContext context) => Obx(() {
    if (controller.errorMessage.value case final error?) {
      return AppNotice(icon: Icons.error_outline_rounded,
          title: 'Something needs attention', message: error,
          action: 'Retry', onAction: controller.load);
    }
    final session = controller.session.value;
    final payments = controller.payments;
    final length = DisplayFormat.duration(
        (session.end ?? DateTime.now()).difference(session.start));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      PaymentSummary(summary: controller.summary, periodLabel: length,
          activity: controller.activity),
      const SizedBox(height: 28),
      if (payments.isEmpty && !controller.isLoading.value) const AppNotice(
        icon: Icons.inbox_outlined,
        title: 'No payments in this session',
        message: 'Nothing was captured between its start and end.',
      ) else GroupedSection(
        header: 'Received', trailing: '${payments.length}', dividerIndent: 66,
        children: [
          for (final (index, receipt) in payments.indexed)
            ReceiptTile(transaction: receipt, onTap: () => Get.toNamed(
                Routes.TRANSACTION_DETAILS,
                arguments: ReceiptSelection(List.of(payments), index))),
        ],
      ),
    ]);
  });
}
