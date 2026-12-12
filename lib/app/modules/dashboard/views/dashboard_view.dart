import '../../../core/material.dart';

import 'package:get/get.dart';

import '../../../core/widgets/large_title_page.dart';
import '../../../routes/app_pages.dart';
import '../controllers/dashboard_controller.dart';
import '../widgets/dashboard_content.dart';
import '../widgets/greeting_line.dart';

class DashboardView extends GetView<DashboardController> {
  const DashboardView({super.key});
  @override
  Widget build(BuildContext context) => LargeTitlePage(
    title: 'Daftari',
    subtitle: const GreetingLine(),
    onRefresh: controller.initialize,
    actions: [
      IconButton(
        tooltip: 'Sessions',
        onPressed: controller.openSessions,
        icon: const Icon(Icons.history_rounded, size: 22),
      ),
      IconButton(
        tooltip: 'Add from clipboard',
        onPressed: () => Get.toNamed(Routes.RECEIPT_IMPORT),
        icon: const Icon(Icons.content_paste_rounded, size: 22),
      ),
    ],
    children: const [DashboardContent()],
  );
}
