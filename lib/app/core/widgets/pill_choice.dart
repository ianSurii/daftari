import '../material.dart';
import '../theme/app_colors.dart';

class PillChoice extends StatelessWidget {
  const PillChoice({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.live = false,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  /// Marks something still running, such as an open session.
  final bool live;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final foreground = selected ? colors.background : colors.label;
    return Semantics(
      button: true, selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? colors.label : colors.card,
            borderRadius: BorderRadius.circular(100),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (live) ...[
              Container(width: 7, height: 7, decoration: BoxDecoration(
                color: colors.positive, shape: BoxShape.circle,
              )),
              const SizedBox(width: 7),
            ],
            if (icon != null) ...[
              Icon(icon, size: 15, color: foreground),
              const SizedBox(width: 6),
            ],
            Text(label, style: TextStyle(
              color: foreground, fontSize: 14, fontWeight: FontWeight.w600,
            )),
          ]),
        ),
      ),
    );
  }
}
