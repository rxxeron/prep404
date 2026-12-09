import 'dart:math';

import '../algorithms/fsrs.dart';

/// Pure scheduling helpers that turn persisted FSRS-4.5 card states into a
/// "due for review" queue. Kept free of storage/UI so it can be unit tested.
class FsrsReviewQueue {
  const FsrsReviewQueue._();

  /// Shortest gap before a freshly-failed card resurfaces.
  static const Duration minimumGap = Duration(minutes: 10);

  /// When the card with [state] should next be reviewed.
  ///
  /// Cards whose stability is below one day (e.g. a first "Again" rating,
  /// S = 0.4d) are scheduled after `stability` days as a fractional duration,
  /// matching the "< 1d" preview shown on the practice rating buttons. Longer
  /// stabilities use [FSRSAlgorithm.calculateNextInterval] (whole days).
  static DateTime dueAt(
    FSRSCardState state, {
    FSRSAlgorithm algorithm = const FSRSAlgorithm(),
  }) {
    if (state.reps == 0) return state.lastReviewed;
    if (state.stability < 1.0) {
      final minutes = max(
        minimumGap.inMinutes,
        (state.stability * Duration.minutesPerDay).round(),
      );
      return state.lastReviewed.add(Duration(minutes: minutes));
    }
    final days = algorithm.calculateNextInterval(state.stability);
    return state.lastReviewed.add(Duration(days: days));
  }

  /// Whether [state] has been scheduled (reviewed at least once) and is due at [now].
  static bool isDue(
    FSRSCardState state,
    DateTime now, {
    FSRSAlgorithm algorithm = const FSRSAlgorithm(),
  }) {
    if (state.reps == 0) return false;
    return !dueAt(state, algorithm: algorithm).isAfter(now);
  }

  /// Question ids whose cards are due at [now], most overdue first.
  static List<String> dueQuestionIds(
    Map<String, FSRSCardState> states, {
    DateTime? now,
    FSRSAlgorithm algorithm = const FSRSAlgorithm(),
  }) {
    final asOf = now ?? DateTime.now();
    final due = <MapEntry<String, DateTime>>[];
    states.forEach((id, state) {
      if (isDue(state, asOf, algorithm: algorithm)) {
        due.add(MapEntry(id, dueAt(state, algorithm: algorithm)));
      }
    });
    due.sort((a, b) {
      final byDate = a.value.compareTo(b.value);
      return byDate != 0 ? byDate : a.key.compareTo(b.key);
    });
    return due.map((e) => e.key).toList();
  }
}
