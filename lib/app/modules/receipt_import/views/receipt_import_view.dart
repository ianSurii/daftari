import '../../../core/material.dart';

import 'package:get/get.dart';

import '../../../core/widgets/large_title_page.dart';
import '../controllers/receipt_import_controller.dart';
import '../widgets/clipboard_card.dart';
import '../widgets/import_preview.dart';

class ReceiptImportView extends GetView<ReceiptImportController> {
  const ReceiptImportView({super.key});
  @override
  Widget build(BuildContext context) => LargeTitlePage(
    title: 'From clipboard',
    onRefresh: controller.detectClipboard,
    children: const [ClipboardCard(), ImportPreview()],
  );
}
