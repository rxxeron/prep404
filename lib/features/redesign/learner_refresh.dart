import 'package:flutter/foundation.dart';

/// Tells the open learner screens that their numbers changed (a practice
/// session was graded, a goal was saved, cards were reviewed), so tabs kept
/// alive in the background do not show old values.
class LearnerRefresh {
  LearnerRefresh._();

  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  static bool _changed = false;

  static void bump() {
    _changed = false;
    revision.value++;
  }

  /// Something changed, but the learner is still in the middle of it: the
  /// other pages load again at the next [flush], not after every card.
  static void markChanged() => _changed = true;

  static void flush() {
    if (_changed) bump();
  }
}
