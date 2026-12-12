import '../../../core/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_notice.dart';
import '../controllers/dashboard_controller.dart';

class CaptureStatus extends GetView<DashboardController> {
  const CaptureStatus({super.key});

  @override
  Widget build(BuildContext context) => Obx(() {
    final error = controller.captureError.value;
    if (error != null) {
      return AppNotice(
        icon: Icons.error_outline_rounded,
        title: 'Check notification capture', message: error,
        action: 'Retry', onAction: controller.refreshAccess,
      );
    }
    if (!controller.isCaptureSupported) {
      return const AppNotice(
        icon: Icons.phone_android_rounded,
        title: 'Android capture', message: 'Automatic capture works on Android. '
            'Copy a receipt and open "From clipboard" to try the analytics.',
      );
    }
    if (!controller.accessGranted.value) {
      return AppNotice(
        icon: Icons.notifications_active_outlined,
        prominent: true,
        title: 'Track payments automatically',
        message: 'Allow notification access once. Daftari then records every '
            'incoming M-Pesa payment in the background, even after a restart.',
        action: 'Allow access',
        onAction: () => _confirmAccess(context),
      );
    }
    return const _ListeningRow();
  });

  Future<void> _confirmAccess(BuildContext context) async {
    final approved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Allow notification access?'),
        content: const Text('Android grants access to notifications from all apps. '
            'Daftari keeps only incoming M-Pesa receipts, encrypted on this '
            'device. No SMS permission is requested.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Not now')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Continue')),
        ],
      ),
    );
    if (approved == true) await controller.openNotificationSettings();
  }
}

class _ListeningRow extends GetView<DashboardController> {
  const _ListeningRow();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return GestureDetector(
      onTap: controller.openNotificationSettings,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(children: [
          Container(width: 7, height: 7, decoration: BoxDecoration(
            color: colors.positive, shape: BoxShape.circle,
          )),
          const SizedBox(width: 8),
          Text('Listening for M-Pesa payments',
            style: TextStyle(color: colors.secondaryLabel, fontSize: 13)),
        ]),
      ),
    );
  }
}
