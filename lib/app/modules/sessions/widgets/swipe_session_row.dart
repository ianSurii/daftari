import '../../../core/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/session_dialogs.dart';
import '../controllers/sessions_controller.dart';
import 'session_row.dart';

/// Swipe right to rename, left to delete (after confirming).
class SwipeSessionRow extends StatelessWidget {
  const SwipeSessionRow({
    super.key,
    required this.entry,
    required this.onTap,
    required this.onRename,
    required this.onDelete,
  });
  final SessionEntry entry;
  final VoidCallback onTap;
  final Future<void> Function(String name) onRename;
  final Future<void> Function() onDelete;

  @override
  Widget build(BuildContext context) {
    final label = entry.session.label;
    return Dismissible(
      key: ValueKey('session-${entry.session.id}'),
      background: _Action(color: AppColors.of(context).secondaryLabel,
          icon: Icons.edit_rounded, label: 'Rename', alignment: Alignment.centerLeft),
      secondaryBackground: _Action(color: Theme.of(context).colorScheme.error,
          icon: Icons.delete_outline_rounded, label: 'Delete',
          alignment: Alignment.centerRight),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.endToStart) {
          final confirmed = await SessionDialogs.confirmDelete(context, label);
          if (confirmed) await onDelete();
          return false;
        }
        final name = await SessionDialogs.rename(context, entry.session.name ?? '');
        if (name != null) await onRename(name);
        return false;
      },
      child: SessionRow(entry: entry, onTap: onTap),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.color, required this.icon,
      required this.label, required this.alignment});
  final Color color;
  final IconData icon;
  final String label;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => Container(
    color: color, alignment: alignment,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 20, color: Colors.white),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
    ]),
  );
}
