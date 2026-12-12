import '../../../core/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/display_format.dart';
import '../controllers/sessions_controller.dart';

class SessionRow extends StatelessWidget {
  const SessionRow({super.key, required this.entry, required this.onTap});
  final SessionEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final session = entry.session;
    final count = entry.summary.count;
    final details = [
      DisplayFormat.day(session.start),
      DisplayFormat.duration(entry.duration),
      count == 1 ? '1 payment' : '$count payments',
    ].join(' · ');
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
        child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              if (session.isRunning) ...[
                Container(width: 8, height: 8, decoration: BoxDecoration(
                  color: colors.positive, shape: BoxShape.circle,
                )),
                const SizedBox(width: 8),
              ],
              Flexible(child: Text(session.label, maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500))),
            ]),
            const SizedBox(height: 2),
            Text(details, style: Theme.of(context).textTheme.bodySmall),
          ])),
          const SizedBox(width: 12),
          Text(DisplayFormat.money(entry.summary.totalMinor), style: TextStyle(
            fontSize: 15, fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          )),
          const SizedBox(width: 4),
          Icon(Icons.chevron_right_rounded, color: colors.secondaryLabel, size: 20),
        ]),
      ),
    );
  }
}
