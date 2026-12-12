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
    PeriodPreset.sinceNow, PeriodPreset.last30Minutes, PeriodPreset.lastHour,
    PeriodPreset.last6Hours, PeriodPreset.last24Hours, PeriodPreset.today,
    PeriodPreset.last7Days, PeriodPreset.thisWeek, PeriodPreset.last30Days,
    PeriodPreset.thisMonth, PeriodPreset.allTime,
  ];

  @override
  Widget build(BuildContext context) => Obx(() {
    final selected = controller.selectedPeriod.value.preset;
    final custom = selected == PeriodPreset.customDuration ||
        selected == PeriodPreset.customDates;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(children: [
        for (final preset in _presets) Padding(
          padding: const EdgeInsets.only(right: 8),
          child: RevealOnFirstBuild(
            enabled: selected == preset,
            child: PillChoice(
              label: preset == PeriodPreset.sinceNow
                  ? 'From now' : TransactionPeriod.preset(preset).label,
              selected: selected == preset,
              onTap: () => controller.selectPeriod(preset == PeriodPreset.sinceNow
                  ? TransactionPeriod.since(DateTime.now())
                  : TransactionPeriod.preset(preset)),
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
