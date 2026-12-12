import 'dart:ui' show lerpDouble;

import '../material.dart';
import '../theme/app_colors.dart';

/// Large-title header that collapses into a compact bar. The optional
/// [subtitle] (greeting, time) below the title fades out first, then the
/// title shrinks and settles into the bar beside the back button.
class CollapsingTitleHeader extends StatelessWidget {
  const CollapsingTitleHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
  });
  final String title;
  final Widget? subtitle;
  final List<Widget> actions;

  /// Scroll distance between the fully expanded and the compact header.
  static double collapseRange({required bool hasSubtitle}) =>
      hasSubtitle ? 86 : 52;

  @override
  Widget build(BuildContext context) => SliverPersistentHeader(
    pinned: true,
    delegate: _HeaderDelegate(
      title: title, subtitle: subtitle, actions: actions,
      topInset: MediaQuery.paddingOf(context).top,
      canPop: ModalRoute.of(context)?.canPop ?? false,
    ),
  );
}

class _HeaderDelegate extends SliverPersistentHeaderDelegate {
  _HeaderDelegate({
    required this.title,
    required this.subtitle,
    required this.actions,
    required this.topInset,
    required this.canPop,
  });
  static const _barHeight = 52.0;
  final String title;
  final Widget? subtitle;
  final List<Widget> actions;
  final double topInset;
  final bool canPop;

  double get _largeArea =>
      CollapsingTitleHeader.collapseRange(hasSubtitle: subtitle != null);
  @override
  double get minExtent => topInset + _barHeight;
  @override
  double get maxExtent => minExtent + _largeArea;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final colors = AppColors.of(context);
    final t = (shrinkOffset / _largeArea).clamp(0.0, 1.0);
    final subtitleOpacity = (1 - t * 2.2).clamp(0.0, 1.0);
    final leftInset = lerpDouble(20, canPop ? 60 : 20, t)!;
    final rightInset = lerpDouble(20, 20 + 48.0 * actions.length, t)!;
    return Container(
      decoration: BoxDecoration(
        color: colors.background,
        border: Border(bottom: BorderSide(
          color: colors.separator.withValues(alpha: t), width: 0.5,
        )),
      ),
      padding: EdgeInsets.only(top: topInset),
      child: Stack(children: [
        Positioned(
          top: 0, left: 4, right: 8, height: _barHeight,
          child: Row(children: [
            if (canPop) const BackButton(),
            const Spacer(),
            ...actions,
          ]),
        ),
        if (subtitle != null && subtitleOpacity > 0) Positioned(
          left: 20, right: 20, bottom: 10,
          child: Opacity(opacity: subtitleOpacity, child: DefaultTextStyle.merge(
            style: TextStyle(color: colors.secondaryLabel, fontSize: 18,
              fontWeight: FontWeight.w500, letterSpacing: -0.2),
            child: subtitle!,
          )),
        ),
        Positioned(
          left: leftInset, right: rightInset, top: 0,
          bottom: lerpDouble(subtitle == null ? 8 : 40, 0, t),
          child: Align(
            alignment: Alignment.lerp(Alignment.bottomLeft, Alignment.centerLeft, t)!,
            child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: colors.label,
                fontSize: lerpDouble(32, 20, t),
                fontWeight: FontWeight.w700,
                letterSpacing: lerpDouble(-0.8, -0.2, t),
              )),
          ),
        ),
      ]),
    );
  }

  @override
  bool shouldRebuild(_HeaderDelegate oldDelegate) =>
      title != oldDelegate.title || subtitle != oldDelegate.subtitle ||
      actions != oldDelegate.actions || topInset != oldDelegate.topInset ||
      canPop != oldDelegate.canPop;
}
