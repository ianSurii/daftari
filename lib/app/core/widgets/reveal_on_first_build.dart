import '../material.dart';

/// Scrolls its child into view once, e.g. a preselected chip in a
/// horizontal row, without moving scroll views where it is already visible.
class RevealOnFirstBuild extends StatefulWidget {
  const RevealOnFirstBuild({super.key, required this.enabled, required this.child});
  final bool enabled;
  final Widget child;

  @override
  State<RevealOnFirstBuild> createState() => _RevealOnFirstBuildState();
}

class _RevealOnFirstBuildState extends State<RevealOnFirstBuild> {
  @override
  void initState() {
    super.initState();
    if (!widget.enabled) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Scrollable.ensureVisible(context,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd);
      }
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
