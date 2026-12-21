import 'package:flutter/foundation.dart';

/// Tells the open learner screens that their numbers changed (a practice
/// session was graded, a goal was saved, cards were reviewed), so tabs kept
/// alive in the background do not show old values.
class LearnerRefresh {
  LearnerRefresh._();

  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  static void bump() => revision.value++;
}
