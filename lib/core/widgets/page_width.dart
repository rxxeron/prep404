import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// Keeps a page readable on a wide screen: the content stays in the middle, at
/// most [maxWidth] wide. On a phone it changes nothing.
///
/// Scrolling works over the empty sides as well.
class PageWidth extends StatefulWidget {
  /// Text, forms and lists.
  static const double reading = 760;

  /// Cards and numbers side by side.
  static const double cards = 960;

  /// Grids that fill a PC page, as wide as the pages behind the menu.
  static const double grid = 1080;

  final double maxWidth;
  final Widget child;

  const PageWidth({super.key, this.maxWidth = reading, required this.child});

  @override
  State<PageWidth> createState() => _PageWidthState();
}

class _PageWidthState extends State<PageWidth> {
  /// The list the page is made of, not one inside a card.
  ScrollableState? _list;

  bool _remember(ScrollMetricsNotification n) {
    if (n.depth == 0 && n.metrics.axis == Axis.vertical) {
      _list = Scrollable.maybeOf(n.context);
    }
    return false;
  }

  void _scroll(PointerScrollEvent event) {
    final list = _list;
    if (list == null || !list.mounted) return;
    list.position.pointerScroll(event.scrollDelta.dy);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) {
          final side = box.maxWidth.isFinite
              ? math.max(0.0, (box.maxWidth - widget.maxWidth) / 2)
              : 0.0;
          return Listener(
            behavior: HitTestBehavior.translucent,
            onPointerSignal: (event) {
              final x = event.localPosition.dx;
              if (event is PointerScrollEvent &&
                  (x < side || x > box.maxWidth - side)) {
                _scroll(event);
              }
            },
            child: NotificationListener<ScrollMetricsNotification>(
              onNotification: _remember,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: side),
                child: widget.child,
              ),
            ),
          );
        },
      );
}
