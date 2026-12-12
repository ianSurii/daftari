import 'package:get/get.dart';

import '../../../core/material.dart';
import '../../../core/widgets/large_title_page.dart';
import '../controllers/sessions_controller.dart';
import '../widgets/session_list.dart';
import '../widgets/session_range_filter.dart';
import '../widgets/session_search_field.dart';
import '../widgets/session_sort_menu.dart';

class SessionsView extends GetView<SessionsController> {
  const SessionsView({super.key});
  @override
  Widget build(BuildContext context) => LargeTitlePage(
    title: 'Sessions',
    onRefresh: controller.load,
    actions: const [SessionSortMenu()],
    children: const [
      SessionSearchField(),
      SizedBox(height: 12),
      SessionRangeFilter(),
      SizedBox(height: 24),
      SessionList(),
    ],
  );
}
