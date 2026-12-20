import 'dart:math' as math;

/// Side padding that keeps a page's content at most 760 wide and centred,
/// while the whole window still scrolls.
double readableGutter(double width) => math.max(16, (width - 760) / 2);
