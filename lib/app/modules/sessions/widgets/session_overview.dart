import 'package:get/get.dart';

import '../../../core/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/display_format.dart';
import '../../../core/widgets/surface_card.dart';
import '../controllers/sessions_controller.dart';

/// Totals across the sessions currently shown, so filters double as reports.
class SessionOverviewCard extends GetView<SessionsController> {
  const SessionOverviewCard({super.key});

  @override
  Widget build(BuildContext context) => Obx(() {
    final overview = controller.overview;
    return SurfaceCard(child: Row(children: [
      _Figure(label: 'Sessions', value: '${overview.sessions}'),
      _Figure(label: 'Payments', value: '${overview.payments}'),
      _Figure(label: 'Received', value: DisplayFormat.moneyCompact(overview.totalMinor)),
    ]));
  });
}

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: TextStyle(color: AppColors.of(context).secondaryLabel, fontSize: 13)),
      const SizedBox(height: 3),
      FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: const TextStyle(
        fontSize: 17, fontWeight: FontWeight.w600,
        fontFeatures: [FontFeature.tabularFigures()],
      ))),
    ]),
  );
}
