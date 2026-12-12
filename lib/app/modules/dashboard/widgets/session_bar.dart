import '../../../core/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/display_format.dart';
import '../../../data/services/transaction_period.dart';
import '../controllers/dashboard_controller.dart';
import 'end_session_dialog.dart';

/// Sits under the summary figures while a session is shown: lets a running
/// session be ended on purpose, or leads back to the list of past ones.
class SessionBar extends GetView<DashboardController> {
  const SessionBar({super.key});

  @override
  Widget build(BuildContext context) => Obx(() {
    final period = controller.selectedPeriod.value;
    final running = controller.isViewingRunningSession;
    if (!running && period.preset != PeriodPreset.session) return const SizedBox.shrink();
    final window = controller.selectedWindow;
    final length = DisplayFormat.duration(window.end.difference(window.start));
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: running
          ? _Bar(status: 'Recording · $length', live: true, action: 'End session',
              onAction: () => EndSessionDialog.show(context, controller))
          : _Bar(status: 'Ended session · $length', action: 'All sessions',
              onAction: controller.openSessions),
    );
  });
}

class _Bar extends StatelessWidget {
  const _Bar({required this.status, required this.action,
      required this.onAction, this.live = false});
  final String status;
  final String action;
  final VoidCallback onAction;
  final bool live;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Row(children: [
      if (live) ...[
        Container(width: 8, height: 8, decoration: BoxDecoration(
          color: colors.positive, shape: BoxShape.circle,
        )),
        const SizedBox(width: 8),
      ],
      Expanded(child: Text(status, style: TextStyle(
        color: colors.onHero.withValues(alpha: 0.7), fontSize: 14,
      ))),
      Material(
        color: colors.onHero.withValues(alpha: 0.12),
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onAction,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            child: Text(action, style: TextStyle(
              color: colors.onHero, fontSize: 14, fontWeight: FontWeight.w600,
            )),
          ),
        ),
      ),
    ]);
  }
}
