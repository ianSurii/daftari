import '../material.dart';

import '../../data/models/mpesa_transaction.dart';
import '../theme/app_colors.dart';
import '../utils/display_format.dart';

class ReceiptTile extends StatelessWidget {
  const ReceiptTile({super.key, required this.transaction, this.onTap});
  final MpesaTransaction transaction;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final name = transaction.senderName ?? transaction.senderPhone ?? 'Received payment';
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(children: [
          CircleAvatar(
            radius: 19,
            backgroundColor: colors.fill,
            child: Text(DisplayFormat.initials(name), style: TextStyle(
              color: colors.secondaryLabel, fontSize: 14, fontWeight: FontWeight.w600,
            )),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
            const SizedBox(height: 2),
            Text(DisplayFormat.dateTime(transaction.receivedAt),
              style: Theme.of(context).textTheme.bodySmall),
          ])),
          const SizedBox(width: 12),
          if (transaction.status == PaymentStatus.checked) ...[
            Tooltip(message: 'Checked', child: Icon(
              Icons.check_circle_rounded, color: colors.positive, size: 18,
            )),
            const SizedBox(width: 6),
          ],
          Text('+${DisplayFormat.money(transaction.amountMinor)}', style: TextStyle(
            color: colors.positive, fontSize: 15, fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          )),
        ]),
      ),
    );
  }
}
