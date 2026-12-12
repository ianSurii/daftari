import '../../../core/material.dart';
import 'package:get/get.dart';

import '../../../core/widgets/app_notice.dart';
import '../controllers/receipt_import_controller.dart';

class ClipboardCard extends GetView<ReceiptImportController> {
  const ClipboardCard({super.key});

  @override
  Widget build(BuildContext context) => Obx(() {
    final known = controller.alreadySaved.value;
    final (icon, title, message) = switch (controller.clipboardState.value) {
      ClipboardState.checking => (Icons.content_paste_search_rounded,
          'Checking clipboard', 'Looking for copied M-Pesa receipts…'),
      ClipboardState.empty => (Icons.content_paste_off_rounded,
          'Nothing copied', 'In Messages, long-press an M-Pesa receipt, copy it, '
              'then come back. Daftari picks it up automatically.'),
      ClipboardState.noReceipts => (Icons.help_outline_rounded,
          'No receipt found', 'What you copied is not an incoming M-Pesa receipt. '
              'Sent payments and other messages are ignored.'),
      ClipboardState.allSaved => (Icons.check_rounded,
          'Already in Daftari', '$known copied ${known == 1 ? 'receipt is' : 'receipts are'} '
              'already saved. Duplicates are never added twice.'),
      ClipboardState.ready => (Icons.content_paste_rounded,
          '${controller.receipts.length} new from clipboard',
          known == 0 ? 'Review them below, then add them to your history.'
              : '$known already saved ${known == 1 ? 'was' : 'were'} skipped.'),
    };
    return AppNotice(
      icon: icon, title: title,
      message: controller.errorMessage.value ?? controller.resultMessage.value ?? message,
      action: controller.clipboardState.value == ClipboardState.ready ? null : 'Check again',
      onAction: controller.detectClipboard,
    );
  });
}
