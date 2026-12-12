import 'package:get/get.dart';

import '../../../core/material.dart';
import '../../../core/utils/display_format.dart';
import '../../../core/widgets/app_notice.dart';
import '../../../core/widgets/grouped_section.dart';
import '../controllers/sessions_controller.dart';
import 'session_overview.dart';
import 'session_row.dart';
import 'swipe_session_row.dart';

class SessionList extends GetView<SessionsController> {
  const SessionList({super.key});

  @override
  Widget build(BuildContext context) => Obx(() {
    if (controller.isLoading.value && controller.entries.isEmpty) {
      return const Padding(
        padding: EdgeInsets.only(top: 80),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (controller.errorMessage.value case final error?) {
      return AppNotice(icon: Icons.error_outline_rounded,
          title: 'Something needs attention', message: error,
          action: 'Retry', onAction: controller.load);
    }
    if (controller.entries.isEmpty) {
      return const AppNotice(
        icon: Icons.timer_outlined,
        title: 'No sessions yet',
        message: 'Tap From now on the dashboard to record payments from a '
            'moment you choose. Each session you end is kept here.',
      );
    }
    final running = controller.running;
    final groups = controller.groups;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (running != null) ...[
        GroupedSection(header: 'Recording', children: [
          SessionRow(entry: running, onTap: () => controller.open(running)),
        ]),
        const SizedBox(height: 24),
      ],
      const SessionOverviewCard(),
      const SizedBox(height: 24),
      if (groups.isEmpty) AppNotice(
        icon: Icons.search_off_rounded,
        title: 'No matching sessions',
        message: 'Try another name, payer or date range.',
        action: controller.isFiltering ? 'Clear filters' : null,
        onAction: controller.isFiltering ? controller.clearFilters : null,
      ),
      for (final group in groups) ...[
        GroupedSection(
          header: group.title,
          trailing: DisplayFormat.money(group.totalMinor),
          children: [
            for (final entry in group.entries) SwipeSessionRow(
              entry: entry,
              onTap: () => controller.open(entry),
              onRename: (name) => controller.rename(entry.session, name),
              onDelete: () => controller.delete(entry.session),
            ),
          ],
        ),
        const SizedBox(height: 24),
      ],
    ]);
  });
}
