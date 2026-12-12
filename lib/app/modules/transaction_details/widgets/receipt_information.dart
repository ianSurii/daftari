import '../../../core/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/display_format.dart';
import '../../../core/widgets/detail_row.dart';
import '../../../core/widgets/grouped_section.dart';
import '../../../core/widgets/surface_card.dart';
import '../../../data/models/mpesa_transaction.dart';

class ReceiptInformation extends StatelessWidget {
  const ReceiptInformation({super.key, required this.transaction});
  final MpesaTransaction transaction;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SurfaceCard(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 18),
        child: Column(children: [
          Text('Received', style: TextStyle(color: colors.secondaryLabel, fontSize: 15)),
          const SizedBox(height: 6),
          Text('+${DisplayFormat.money(transaction.amountMinor)}', style: TextStyle(
            color: colors.positive, fontSize: 34, fontWeight: FontWeight.w700,
            letterSpacing: -0.8,
          )),
          const SizedBox(height: 4),
          Text(DisplayFormat.dateTime(transaction.receivedAt),
            style: Theme.of(context).textTheme.bodySmall),
        ]),
      ),
      const SizedBox(height: 28),
      GroupedSection(header: 'Details', children: [
        DetailRow(label: 'From', value: transaction.senderName ?? 'Not included'),
        DetailRow(label: 'Phone', value: transaction.senderPhone ?? 'Not included'),
        DetailRow(label: 'Receipt', value: transaction.receiptId ?? 'Not included'),
        DetailRow(label: 'Source', value: _source(transaction.sourcePackage)),
      ]),
      const SizedBox(height: 28),
      GroupedSection(header: 'Original receipt', children: [
        Padding(padding: const EdgeInsets.all(16),
          child: SelectableText(transaction.rawText,
            style: const TextStyle(fontSize: 14, height: 1.4))),
      ]),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Text('Parsed on this device. Confirm payments in your official '
            'M-Pesa account.', style: Theme.of(context).textTheme.bodySmall),
      ),
    ]);
  }

  static String _source(String? package) => switch (package) {
    null => 'Unknown',
    'manual-paste' => 'Clipboard',
    _ => 'Notification',
  };
}
