import '../../../core/material.dart';
import 'package:get/get.dart';

import '../../../core/widgets/grouped_section.dart';
import '../../../core/widgets/receipt_tile.dart';
import '../controllers/receipt_import_controller.dart';

class ImportPreview extends GetView<ReceiptImportController> {
  const ImportPreview({super.key});

  @override
  Widget build(BuildContext context) => Obx(() {
    if (controller.receipts.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 28),
      GroupedSection(
        header: 'New receipts', dividerIndent: 66,
        children: [
          for (final receipt in controller.receipts) ReceiptTile(transaction: receipt),
        ],
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
        child: Text('Only incoming receipts are shown. Copied receipts are not '
            'verified payments.', style: Theme.of(context).textTheme.bodySmall),
      ),
      FilledButton(
        onPressed: controller.saving.value ? null : controller.save,
        child: Text(controller.saving.value ? 'Adding…'
            : 'Add ${controller.receipts.length} to history'),
      ),
    ]);
  });
}
