import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../core/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/display_format.dart';
import '../controllers/dashboard_controller.dart';

class GreetingLine extends GetView<DashboardController> {
  const GreetingLine({super.key});

  @override
  Widget build(BuildContext context) => Obx(() {
    final now = controller.now.value;
    return Text.rich(
      TextSpan(children: [
        TextSpan(
          text: DisplayFormat.greeting(now),
          style: TextStyle(color: AppColors.of(context).label, fontWeight: FontWeight.w600),
        ),
        TextSpan(text: '  ${DateFormat('EEE d MMM, h:mm a').format(now)}'),
      ]),
      maxLines: 1, overflow: TextOverflow.ellipsis,
    );
  });
}
