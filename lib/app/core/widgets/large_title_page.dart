import '../material.dart';
import 'collapsing_title_header.dart';

/// Page scaffold shared by every screen: collapsing large title plus a
/// padded list of content sections.
class LargeTitlePage extends StatefulWidget {
  const LargeTitlePage({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
    this.actions = const [],
    this.onRefresh,
  });
  final String title;
  final Widget? subtitle;
  final List<Widget> actions;
  final List<Widget> children;
  final Future<void> Function()? onRefresh;

  @override
  State<LargeTitlePage> createState() => _LargeTitlePageState();
}

class _LargeTitlePageState extends State<LargeTitlePage> {
  final _scroll = ScrollController();

  double get _range =>
      CollapsingTitleHeader.collapseRange(hasSubtitle: widget.subtitle != null);

  // Like iOS, never leave the large title half collapsed.
  bool _snap(ScrollEndNotification notification) {
    if (notification.depth != 0 || !_scroll.hasClients) return false;
    final offset = _scroll.offset;
    if (offset > 0 && offset < _range) {
      final target = offset < _range / 2 ? 0.0 : _range;
      Future.microtask(() => _scroll.animateTo(target,
        duration: const Duration(milliseconds: 220), curve: Curves.easeOut));
    }
    return false;
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scroll = NotificationListener<ScrollEndNotification>(
      onNotification: _snap,
      child: CustomScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          CollapsingTitleHeader(
            title: widget.title, subtitle: widget.subtitle, actions: widget.actions,
          ),
          SliverSafeArea(
            top: false,
            sliver: SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
              sliver: SliverList.list(children: widget.children),
            ),
          ),
          // Short pages still scroll far enough to collapse the title.
          SliverLayoutBuilder(builder: (context, constraints) {
            final needed = constraints.viewportMainAxisExtent + _range -
                constraints.precedingScrollExtent;
            return SliverToBoxAdapter(
              child: SizedBox(height: needed > 0 ? needed : 0),
            );
          }),
        ],
      ),
    );
    return Scaffold(
      body: widget.onRefresh == null
          ? scroll
          : RefreshIndicator(onRefresh: widget.onRefresh!, child: scroll),
    );
  }
}
