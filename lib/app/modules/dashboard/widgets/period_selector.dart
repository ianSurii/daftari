import '../../../core/material.dart';
import 'package:get/get.dart';

import '../../../core/widgets/pill_choice.dart';
import '../../../core/widgets/reveal_on_first_build.dart';
import '../../../data/services/transaction_period.dart';
import '../controllers/dashboard_controller.dart';
import 'custom_period_dialog.dart';

class PeriodSelector extends GetView<DashboardController> {
  const PeriodSelector({super.key});

  static const _presets = [
    PeriodPreset.last30Minutes, PeriodPreset.lastHour,
    PeriodPreset.last6Hours, PeriodPreset.last24Hours, PeriodPreset.today,
    PeriodPreset.last7Days, PeriodPreset.thisWeek, PeriodPreset.last30Days,
    PeriodPreset.thisMonth, PeriodPreset.allTime,
  ];

  @override
  Widget build(BuildContext context) => Obx(() {
    final period = controller.selectedPeriod.value;
    final selected = period.preset;
    final running = controller.activeSession.value;
    final custom = selected == PeriodPreset.customDuration ||
        selected == PeriodPreset.customDates;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(children: [
        if (selected == PeriodPreset.session) Padding(
          padding: const EdgeInsets.only(right: 8),
          child: PillChoice(icon: Icons.history_rounded, label: period.label,
              selected: true, onTap: controller.openSessions),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: PillChoice(
            label: running == null ? 'From now' : running.label,
            live: running != null,
            selected: selected == PeriodPreset.sinceNow,
            onTap: controller.trackFromNow,
          ),
        ),
        for (final preset in _presets) Padding(
          padding: const EdgeInsets.only(right: 8),
          child: RevealOnFirstBuild(
            enabled: selected == preset,
            child: PillChoice(
              label: TransactionPeriod.preset(preset).label,
              selected: selected == preset,
              onTap: () => controller.selectPeriod(TransactionPeriod.preset(preset)),
            ),
          ),
        ),
        PillChoice(
          icon: Icons.tune_rounded,
          label: custom ? controller.selectedPeriod.value.label : 'Custom',
          selected: custom,
          onTap: () => CustomPeriodDialog.show(context, controller.selectPeriod),
        ),
      ]),
    );
  });
}
