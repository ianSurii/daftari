import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../core/material.dart';
import '../../../core/widgets/pill_choice.dart';
import '../controllers/sessions_controller.dart';

class SessionRangeFilter extends GetView<SessionsController> {
  const SessionRangeFilter({super.key});

  static const _labels = {
    SessionRange.all: 'All',
    SessionRange.today: 'Today',
    SessionRange.thisWeek: 'This week',
    SessionRange.thisMonth: 'This month',
  };

  Future<void> _pickDates(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context, firstDate: DateTime(2020), lastDate: now,
      initialDateRange: controller.customRange.value,
      helpText: 'Sessions started between',
    );
    if (picked != null) controller.pickDates(picked);
  }

  @override
  Widget build(BuildContext context) => Obx(() {
    final range = controller.range.value;
    final custom = controller.customRange.value;
    final format = DateFormat('d MMM');
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(children: [
        for (final MapEntry(:key, :value) in _labels.entries) Padding(
          padding: const EdgeInsets.only(right: 8),
          child: PillChoice(label: value, selected: range == key,
              onTap: () => controller.range.value = key),
        ),
        PillChoice(
          icon: Icons.calendar_today_rounded,
          label: range == SessionRange.custom && custom != null
              ? '${format.format(custom.start)} – ${format.format(custom.end)}'
              : 'Dates',
          selected: range == SessionRange.custom,
          onTap: () => _pickDates(context),
        ),
      ]),
    );
  });
}
