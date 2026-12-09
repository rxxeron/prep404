import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/algorithms/fsrs.dart';
import 'package:prep404/core/services/fsrs_storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('FSRSAlgorithm Unit Tests', () {
    const fsrs = FSRSAlgorithm(requestRetention: 0.90);

    test('Initial review initializes stability and difficulty correctly', () {
      final initial = FSRSCardState.initial();
      expect(initial.stability, 0.0);
      expect(initial.reps, 0);

      final reviewedAgain = fsrs.review(initial, FSRSRating.again);
      expect(reviewedAgain.stability, FSRSAlgorithm.w[0]);
      expect(reviewedAgain.reps, 1);
      expect(reviewedAgain.lapses, 1);

      final reviewedGood = fsrs.review(initial, FSRSRating.good);
      expect(reviewedGood.stability, FSRSAlgorithm.w[2]);
      expect(reviewedGood.reps, 1);
      expect(reviewedGood.lapses, 0);

      final reviewedEasy = fsrs.review(initial, FSRSRating.easy);
      expect(reviewedEasy.stability, FSRSAlgorithm.w[3]);
      expect(reviewedEasy.reps, 1);
      expect(reviewedEasy.lapses, 0);
    });

    test('calculateRetrievability decays over time', () {
      final now = DateTime.now();
      final state = FSRSCardState(
        stability: 5.0, // 5 days stability
        difficulty: 4.0,
        lastReviewed: now,
        reps: 1,
        lapses: 0,
      );

      // At t=0, retrievability should be 1.0 (100%)
      final r0 = state.calculateRetrievability(now);
      expect(r0, closeTo(1.0, 0.001));

      // After 5 days (t = S), R should be around 0.9
      final in5Days = now.add(const Duration(days: 5));
      final r5 = state.calculateRetrievability(in5Days);
      expect(r5, closeTo(0.9, 0.05));

      // After 20 days, R should be significantly lower
      final in20Days = now.add(const Duration(days: 20));
      final r20 = state.calculateRetrievability(in20Days);
      expect(r20, lessThan(r5));
    });

    test('Repeated successful reviews grow stability', () {
      final t0 = DateTime(2026, 1, 1);
      var state = fsrs.review(FSRSCardState.initial(), FSRSRating.good, t0);
      final s1 = state.stability;

      final t1 = t0.add(Duration(days: fsrs.calculateNextInterval(state.stability)));
      state = fsrs.review(state, FSRSRating.good, t1);
      expect(state.stability, greaterThan(s1));

      final t2 = t1.add(Duration(days: fsrs.calculateNextInterval(state.stability)));
      state = fsrs.review(state, FSRSRating.easy, t2);
      expect(state.stability, greaterThan(s1 * 1.5));
    });

    test('Lapses on review increment lapse counter and clamp difficulty', () {
      final t0 = DateTime(2026, 1, 1);
      var state = fsrs.review(FSRSCardState.initial(), FSRSRating.good, t0);
      expect(state.lapses, 0);

      final t1 = t0.add(const Duration(days: 3));
      state = fsrs.review(state, FSRSRating.again, t1);
      expect(state.lapses, 1);
      expect(state.difficulty, inInclusiveRange(1.0, 10.0));
    });

    test('FSRSCardState serializes and deserializes cleanly via JSON', () {
      final reviewedAt = DateTime.utc(2026, 12, 9, 10, 30);
      final original = FSRSCardState(
        stability: 4.75,
        difficulty: 5.2,
        lastReviewed: reviewedAt,
        reps: 3,
        lapses: 1,
      );

      final restored = FSRSCardState.fromJson(original.toJson());
      expect(restored.stability, closeTo(original.stability, 0.0001));
      expect(restored.difficulty, closeTo(original.difficulty, 0.0001));
      expect(restored.lastReviewed.toUtc(), reviewedAt);
      expect(restored.reps, 3);
      expect(restored.lapses, 1);
    });

    test('FsrsStorageService persists card states per question ID in SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final storage1 = FsrsStorageService.testable(prefs: prefs);
      await storage1.init();
      expect(storage1.getCardState('q_42').reps, 0);

      final t0 = DateTime.utc(2026, 12, 1);
      final updated = fsrs.review(storage1.getCardState('q_42'), FSRSRating.good, t0);
      await storage1.saveCardState('q_42', updated);

      // Re-initialize a fresh service instance from the same SharedPreferences
      final storage2 = FsrsStorageService.testable(prefs: prefs);
      await storage2.init();
      final loaded = storage2.getCardState('q_42');
      expect(loaded.reps, 1);
      expect(loaded.stability, closeTo(updated.stability, 0.0001));
      expect(loaded.difficulty, closeTo(updated.difficulty, 0.0001));

      // Second review should grow stability using the persisted state
      final t1 = t0.add(Duration(days: fsrs.calculateNextInterval(loaded.stability)));
      final updated2 = fsrs.review(loaded, FSRSRating.good, t1);
      await storage2.saveCardState('q_42', updated2);
      expect(storage2.getCardState('q_42').reps, 2);
      expect(storage2.getCardState('q_42').stability, greaterThan(updated.stability));
    });
  });
}
