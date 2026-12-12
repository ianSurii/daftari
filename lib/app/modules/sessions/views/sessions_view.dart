import '../../../core/material.dart';

import 'package:get/get.dart';

import '../../../core/widgets/large_title_page.dart';
import '../controllers/sessions_controller.dart';
import '../widgets/session_list.dart';

class SessionsView extends GetView<SessionsController> {
  const SessionsView({super.key});
  @override
  Widget build(BuildContext context) => LargeTitlePage(
    title: 'Sessions',
    onRefresh: controller.load,
    children: const [SessionList()],
  );
}
