import '../../../core/material.dart';
import 'package:get/get.dart';

import '../../../core/utils/display_format.dart';
import '../../../core/widgets/app_notice.dart';
import '../../../data/services/transaction_period.dart';
import '../controllers/dashboard_controller.dart';
import 'capture_status.dart';
import '../../../core/widgets/payment_summary.dart';
import 'period_selector.dart';
import 'receipts_section.dart';
import 'session_bar.dart';

class DashboardContent extends GetView<DashboardController> {
  const DashboardContent({super.key});

  @override
  Widget build(BuildContext context) => Obx(() {
    if (controller.isLoading.value) {
      return const Padding(
        padding: EdgeInsets.only(top: 80),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final error = controller.errorMessage.value;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const CaptureStatus(),
      const SizedBox(height: 16),
      PaymentSummary(
        summary: controller.summary,
        periodLabel: _periodLabel(),
        activity: controller.activity,
        footer: const SessionBar(),
      ),
      const SizedBox(height: 14),
      const PeriodSelector(),
      const SizedBox(height: 28),
      if (error != null) ...[
        AppNotice(icon: Icons.error_outline_rounded, title: 'Something needs attention',
          message: error, action: 'Retry', onAction: controller.initialize),
        const SizedBox(height: 20),
      ],
      const ReceiptsSection(),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
        child: Text('Daftari is not affiliated with Safaricom and does not '
            'verify payments.', style: Theme.of(context).textTheme.bodySmall),
      ),
    ]);
  });

  String _periodLabel() {
    final period = controller.selectedPeriod.value;
    return switch (period.preset) {
      PeriodPreset.allTime => 'All time',
      PeriodPreset.session => DisplayFormat.day(period.customStart!),
      PeriodPreset.sinceNow ||
      PeriodPreset.customDates => 'Since ${DisplayFormat.dateTime(controller.selectedWindow.start)}',
      _ => period.label,
    };
  }
}
