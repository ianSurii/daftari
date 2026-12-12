import '../material.dart';
import '../theme/app_colors.dart';
import 'surface_card.dart';

/// An inset grouped list: an optional caption header and rows separated by
/// hairlines that start after the leading content.
class GroupedSection extends StatelessWidget {
  const GroupedSection({
    super.key,
    required this.children,
    this.header,
    this.trailing,
    this.dividerIndent = 16,
  });
  final List<Widget> children;
  final String? header;
  final String? trailing;
  final double dividerIndent;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final caption = Theme.of(context).textTheme.bodySmall?.copyWith(
      fontSize: 13, letterSpacing: 0.2,
    );
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (header != null) Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: Row(children: [
          Text(header!.toUpperCase(), style: caption),
          const Spacer(),
          if (trailing != null) Text(trailing!, style: caption),
        ]),
      ),
      SurfaceCard(
        padding: EdgeInsets.zero,
        child: Column(children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(indent: dividerIndent, color: colors.separator),
            children[i],
          ],
        ]),
      ),
    ]);
  }
}
