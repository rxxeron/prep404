import 'package:flutter/widgets.dart';

/// Prep404 motion tokens. New animations should pick a named duration and
/// curve from here instead of hand-tuning values per widget.
///
/// Rules: entrances decelerate ([enter]), exits accelerate ([exit]) and run one
/// step shorter, [emphasized] is reserved for brand moments (streak, personal
/// best, badge unlock), and linear is only for continuous loops.
abstract final class PrepMotion {
  /// Tap/press feedback, toggles.
  static const Duration instant = Duration(milliseconds: 100);

  /// Chips, OMR bubble selection, tab label changes.
  static const Duration fast = Duration(milliseconds: 150);

  /// Default transition, tab switch, exits.
  static const Duration base = Duration(milliseconds: 250);

  /// Page push, bottom sheets, result entry.
  static const Duration slow = Duration(milliseconds: 400);

  /// Streak milestone, score reveal, progress ring sweep.
  static const Duration slower = Duration(milliseconds: 600);

  /// Delay between items in a staggered list.
  static const Duration stagger = Duration(milliseconds: 40);

  static const Curve enter = Curves.easeOutCubic;
  static const Curve exit = Curves.easeInCubic;
  static const Curve standard = Curves.easeInOutCubic;
  static const Curve emphasized = Curves.easeOutBack;

  /// Whether the user asked the OS to reduce motion.
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// [d], or a short fade-length duration when motion is reduced.
  static Duration of(BuildContext context, Duration d) =>
      reduced(context) ? fast : d;
}
