import '../../../core/material.dart';

/// Minimal bar strip showing when money arrived across the period.
class ActivityBars extends StatelessWidget {
  const ActivityBars({super.key, required this.values, required this.color});
  final List<int> values;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final peak = values.fold<int>(0, (max, v) => v > max ? v : max);
    return Container(
      height: 44,
      decoration: BoxDecoration(border: Border(
        bottom: BorderSide(color: color.withValues(alpha: 0.25)),
      )),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (final value in values)
          Expanded(child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 1.5),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              height: peak == 0 || value == 0 ? 0 : 6 + 37 * value / peak,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          )),
      ]),
    );
  }
}
