import '../../../core/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/display_format.dart';
import '../../../core/widgets/receipt_tile.dart';
import '../../../data/models/mpesa_transaction.dart';

class SwipeReceipt extends StatelessWidget {
  const SwipeReceipt({
    super.key,
    required this.transaction,
    required this.onStatusChanged,
    required this.onTap,
  });

  final MpesaTransaction transaction;
  final Future<void> Function(PaymentStatus) onStatusChanged;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final removed = transaction.status == PaymentStatus.removed;
    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      alignment: Alignment.topCenter,
      child: Dismissible(
        key: ValueKey('${transaction.id}-${transaction.status.name}'),
        direction: DismissDirection.horizontal,
        background: _SwipeAction(
          color: colors.positive,
          icon: Icons.check_rounded,
          label: removed ? 'Restore & check' : 'Check',
          alignment: Alignment.centerLeft,
        ),
        secondaryBackground: _SwipeAction(
          color: Theme.of(context).colorScheme.error,
          icon: Icons.remove_circle_outline,
          label: 'Remove',
          alignment: Alignment.centerRight,
        ),
        confirmDismiss: (direction) async {
          await onStatusChanged(
            direction == DismissDirection.startToEnd
                ? PaymentStatus.checked
                : PaymentStatus.removed,
          );
          // Retain the receipt, even when excluded from the totals.
          return false;
        },
        child: removed
            ? _RemovedReceipt(transaction: transaction, onTap: onTap)
            : ReceiptTile(transaction: transaction, onTap: onTap),
      ),
    );
  }
}

class _RemovedReceipt extends StatelessWidget {
  const _RemovedReceipt({required this.transaction, required this.onTap});
  final MpesaTransaction transaction;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            Icon(
              Icons.remove_circle_outline,
              size: 18,
              color: colors.secondaryLabel,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                transaction.senderName ??
                    transaction.senderPhone ??
                    'Received payment',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: colors.secondaryLabel, fontSize: 13),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'Removed · ${DisplayFormat.money(transaction.amountMinor)}',
              style: TextStyle(color: colors.secondaryLabel, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _SwipeAction extends StatelessWidget {
  const _SwipeAction({
    required this.color,
    required this.icon,
    required this.label,
    required this.alignment,
  });
  final Color color;
  final IconData icon;
  final String label;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => Container(
    color: color,
    alignment: alignment,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 20, color: Colors.white),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}
