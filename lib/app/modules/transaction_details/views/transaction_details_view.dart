import '../../../core/material.dart';

import 'package:get/get.dart';

import '../../../core/widgets/large_title_page.dart';
import '../controllers/transaction_details_controller.dart';
import '../widgets/receipt_details_content.dart';

class TransactionDetailsView extends GetView<TransactionDetailsController> {
  const TransactionDetailsView({super.key});
  @override
  Widget build(BuildContext context) => const LargeTitlePage(
    title: 'Receipt',
    children: [ReceiptDetailsContent()],
  );
}
