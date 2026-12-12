import '../../../core/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/display_format.dart';
import '../../../data/services/transaction_analytics.dart';
import 'activity_bars.dart';

/// The hero card: what came in, when it came in, and how it breaks down.
class PaymentSummary extends StatelessWidget {
  const PaymentSummary({
    super.key,
    required this.summary,
    required this.periodLabel,
    this.activity = const [],
    this.footer,
  });
  final TransactionSummary summary;
  final String periodLabel;
  final List<int> activity;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final muted = colors.onHero.withValues(alpha: 0.6);
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
      decoration: BoxDecoration(
        color: colors.hero, borderRadius: BorderRadius.circular(22),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text('Total received', style: TextStyle(color: muted, fontSize: 14)),
          const Spacer(),
          Text(periodLabel, style: TextStyle(color: muted, fontSize: 14)),
        ]),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
          child: Text(DisplayFormat.money(summary.totalMinor), style: TextStyle(
            color: colors.onHero, fontSize: 38, fontWeight: FontWeight.w700,
            letterSpacing: -1.2, fontFeatures: const [FontFeature.tabularFigures()],
          )),
        ),
        const SizedBox(height: 18),
        if (activity.isNotEmpty) ActivityBars(values: activity, color: colors.positive),
        const SizedBox(height: 16),
        Divider(color: colors.onHero.withValues(alpha: 0.12)),
        const SizedBox(height: 14),
        Row(children: [
          _Figure(label: 'Payments', value: '${summary.count}'),
          _Figure(label: 'Average', value: DisplayFormat.moneyCompact(summary.averageMinor)),
          _Figure(label: 'Largest', value: DisplayFormat.moneyCompact(summary.largestMinor)),
        ]),
        ?footer,
      ]),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final onHero = AppColors.of(context).onHero;
    return Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: TextStyle(color: onHero.withValues(alpha: 0.6), fontSize: 13)),
      const SizedBox(height: 3),
      FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: TextStyle(
        color: onHero, fontSize: 17, fontWeight: FontWeight.w600,
      ))),
    ]));
  }
}
