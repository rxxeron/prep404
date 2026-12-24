import 'package:flutter/widgets.dart';

/// Opens an item of a [JumpList].
class JumpListController {
  void Function(int index)? _jump;

  void jumpTo(int index) => _jump?.call(index);
}

/// A scrolling list that can open any item exactly, also when the items have
/// different heights and most of them were never laid out.
///
/// The list grows both ways from one item. Opening another one makes that the
/// middle, so nobody has to guess how tall the items above it are.
class JumpList extends StatefulWidget {
  final JumpListController controller;
  final int itemCount;
  final int initialIndex;
  final double gap;
  final EdgeInsets padding;
  final IndexedWidgetBuilder itemBuilder;

  const JumpList({
    super.key,
    required this.controller,
    required this.itemCount,
    this.initialIndex = 0,
    this.gap = 16,
    this.padding = const EdgeInsets.all(16),
    required this.itemBuilder,
  });

  @override
  State<JumpList> createState() => _JumpListState();
}

class _JumpListState extends State<JumpList> {
  static const _middle = ValueKey('jump-list-middle');
  final _scroll = ScrollController();
  late int _anchor = widget.initialIndex;

  @override
  void initState() {
    super.initState();
    widget.controller._jump = _jumpTo;
  }

  @override
  void didUpdateWidget(JumpList old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      if (old.controller._jump == _jumpTo) old.controller._jump = null;
      widget.controller._jump = _jumpTo;
    }
  }

  @override
  void dispose() {
    if (widget.controller._jump == _jumpTo) widget.controller._jump = null;
    _scroll.dispose();
    super.dispose();
  }

  void _jumpTo(int index) {
    if (!mounted) return;
    setState(() => _anchor = index);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.itemCount;
    final anchor = count == 0 ? 0 : _anchor.clamp(0, count - 1);
    final p = widget.padding;
    Widget item(BuildContext context, int i) => Padding(
          key: ValueKey(i),
          padding: EdgeInsets.only(bottom: i == count - 1 ? 0 : widget.gap),
          child: widget.itemBuilder(context, i),
        );
    return CustomScrollView(
      controller: _scroll,
      center: _middle,
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(p.left, p.top, p.right, 0),
          sliver: SliverList.builder(
            itemCount: anchor,
            itemBuilder: (context, i) => item(context, anchor - 1 - i),
          ),
        ),
        SliverPadding(
          key: _middle,
          // The item that was opened gets a little air above it as well.
          padding: EdgeInsets.fromLTRB(
              p.left, anchor == 0 ? p.top : 8, p.right, p.bottom),
          sliver: SliverList.builder(
            itemCount: count - anchor,
            itemBuilder: (context, i) => item(context, anchor + i),
          ),
        ),
      ],
    );
  }
}
