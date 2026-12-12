import '../../../core/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/large_title_page.dart';
import 'receipt_details_content.dart';

/// One swipeable receipt, with its position in the list under the title.
class ReceiptPage extends StatelessWidget {
  const ReceiptPage({super.key, required this.page, required this.count});
  final int page;
  final int count;

  @override
  Widget build(BuildContext context) => LargeTitlePage(
    title: 'Receipt',
    subtitle: count > 1
        ? Text('${page + 1} of $count', style: TextStyle(
            color: AppColors.of(context).secondaryLabel, fontSize: 17))
        : null,
    children: [ReceiptDetailsContent(page: page)],
  );
}
