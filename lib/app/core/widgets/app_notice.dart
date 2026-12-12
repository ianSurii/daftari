import '../material.dart';
import '../theme/app_colors.dart';
import 'icon_tile.dart';
import 'surface_card.dart';

class AppNotice extends StatelessWidget {
  const AppNotice({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.info_outline_rounded,
    this.action,
    this.onAction,
    this.prominent = false,
  });
  final String title;
  final String message;
  final IconData icon;
  final String? action;
  final VoidCallback? onAction;
  final bool prominent;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SurfaceCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          IconTile(icon: icon),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: text.titleMedium),
            const SizedBox(height: 4),
            Text(message, style: text.bodyMedium?.copyWith(
              color: AppColors.of(context).secondaryLabel, height: 1.35,
            )),
          ])),
        ]),
        if (action != null) ...[
          const SizedBox(height: 16),
          prominent
              ? SizedBox(width: double.infinity,
                  child: FilledButton(onPressed: onAction, child: Text(action!)))
              : Padding(
                  padding: const EdgeInsets.only(left: 50),
                  child: TextButton(
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    onPressed: onAction, child: Text(action!),
                  ),
                ),
        ],
      ]),
    );
  }
}
