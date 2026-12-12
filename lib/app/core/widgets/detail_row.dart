import '../material.dart';
import '../theme/app_colors.dart';

class DetailRow extends StatelessWidget {
  const DetailRow({super.key, required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 96, child: Text(label, style: TextStyle(
        color: AppColors.of(context).secondaryLabel, fontSize: 15,
      ))),
      Expanded(child: SelectableText(value, textAlign: TextAlign.end,
        style: const TextStyle(fontSize: 15))),
    ]),
  );
}
