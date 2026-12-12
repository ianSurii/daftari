import 'package:get/get.dart';

import '../../../core/material.dart';
import '../controllers/sessions_controller.dart';

class SessionSortMenu extends GetView<SessionsController> {
  const SessionSortMenu({super.key});

  static const _labels = {
    SessionSort.newest: 'Newest first',
    SessionSort.oldest: 'Oldest first',
    SessionSort.highestTotal: 'Highest total',
    SessionSort.mostPayments: 'Most payments',
  };

  @override
  Widget build(BuildContext context) => PopupMenuButton<SessionSort>(
    tooltip: 'Sort',
    icon: const Icon(Icons.swap_vert_rounded, size: 22),
    onSelected: (sort) => controller.sort.value = sort,
    itemBuilder: (_) => [
      for (final MapEntry(:key, :value) in _labels.entries)
        CheckedPopupMenuItem(value: key, checked: controller.sort.value == key,
            child: Text(value)),
    ],
  );
}
