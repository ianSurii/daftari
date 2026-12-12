import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../core/material.dart';
import '../../../core/widgets/large_title_page.dart';
import '../../../core/widgets/session_dialogs.dart';
import '../controllers/session_details_controller.dart';
import '../widgets/session_details_content.dart';

class SessionDetailsView extends GetView<SessionDetailsController> {
  const SessionDetailsView({super.key});

  Future<void> _rename(BuildContext context) async {
    final name = await SessionDialogs.rename(context, controller.session.value.name ?? '');
    if (name != null) await controller.rename(name);
  }

  Future<void> _delete(BuildContext context) async {
    if (!await SessionDialogs.confirmDelete(context, controller.session.value.label)) return;
    if (await controller.delete()) Get.back<void>();
  }

  @override
  Widget build(BuildContext context) => Obx(() {
    final session = controller.session.value;
    final time = DateFormat('h:mm a');
    final end = session.end == null ? 'now' : time.format(session.end!);
    return LargeTitlePage(
      title: session.label,
      subtitle: Text('${DateFormat('EEE d MMM y').format(session.start)} · '
          '${time.format(session.start)} – $end',
          style: Theme.of(context).textTheme.bodyMedium),
      onRefresh: controller.load,
      actions: [
        IconButton(tooltip: 'Rename', onPressed: () => _rename(context),
            icon: const Icon(Icons.edit_outlined, size: 22)),
        IconButton(tooltip: 'Delete', onPressed: () => _delete(context),
            icon: const Icon(Icons.delete_outline_rounded, size: 22)),
      ],
      children: const [SessionDetailsContent()],
    );
  });
}
