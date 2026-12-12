import '../../../core/material.dart';
import 'package:get/get.dart';

import '../../../core/widgets/app_notice.dart';
import '../../../core/widgets/grouped_section.dart';
import '../controllers/sessions_controller.dart';
import 'session_row.dart';

class SessionList extends GetView<SessionsController> {
  const SessionList({super.key});

  @override
  Widget build(BuildContext context) => Obx(() {
    if (controller.isLoading.value) {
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
    final running = controller.entries.where((e) => e.session.isRunning).toList();
    final ended = controller.entries.where((e) => !e.session.isRunning).toList();
    if (running.isEmpty && ended.isEmpty) {
      return const AppNotice(
        icon: Icons.timer_outlined,
        title: 'No sessions yet',
        message: 'Tap From now on the dashboard to record payments from a '
            'moment you choose. Each session you end is kept here.',
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (running.isNotEmpty) ...[
        GroupedSection(header: 'Recording', children: [
          for (final entry in running)
            SessionRow(entry: entry, onTap: () => controller.open(entry.session)),
        ]),
        const SizedBox(height: 28),
      ],
      if (ended.isNotEmpty) GroupedSection(
        header: 'Past sessions', trailing: '${ended.length}',
        children: [
          for (final entry in ended)
            SessionRow(entry: entry, onTap: () => controller.open(entry.session)),
        ],
      ),
    ]);
  });
}
