import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/algorithms/fsrs.dart';
import 'package:prep404/core/services/fsrs_review_queue.dart';
import 'package:prep404/core/services/fsrs_storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const fsrs = FSRSAlgorithm();
  final t0 = DateTime(2026, 12, 1, 9);

  group('FsrsReviewQueue.dueAt', () {
    test('first "Again" (S=0.4d) is due after ~9.6 hours, not same instant',
        () {
      final card = fsrs.review(FSRSCardState.initial(), FSRSRating.again, t0);
      final due = FsrsReviewQueue.dueAt(card);
      expect(due.difference(t0), const Duration(minutes: 576)); // 0.4 * 1440
      expect(FsrsReviewQueue.isDue(card, t0), isFalse);
      expect(FsrsReviewQueue.isDue(card, t0.add(const Duration(hours: 10))),
          isTrue);
    });

    test('stable cards use the FSRS whole-day interval', () {
      final card = fsrs.review(FSRSCardState.initial(), FSRSRating.easy, t0);
      final days = fsrs.calculateNextInterval(card.stability);
      expect(FsrsReviewQueue.dueAt(card), t0.add(Duration(days: days)));
      expect(FsrsReviewQueue.isDue(card, t0.add(Duration(days: days - 1))),
          isFalse);
      expect(FsrsReviewQueue.isDue(card, t0.add(Duration(days: days))), isTrue);
    });

    test('unreviewed cards are never due', () {
      expect(FsrsReviewQueue.isDue(FSRSCardState.initial(), t0), isFalse);
    });
  });

  group('FsrsReviewQueue.dueQuestionIds', () {
    test('returns only due cards, most overdue first', () {
      final states = <String, FSRSCardState>{
        'old-mistake': fsrs.review(FSRSCardState.initial(), FSRSRating.again,
            t0.subtract(const Duration(days: 3))),
        'recent-mistake': fsrs.review(FSRSCardState.initial(), FSRSRating.again,
            t0.subtract(const Duration(hours: 12))),
        'fresh-mistake':
            fsrs.review(FSRSCardState.initial(), FSRSRating.again, t0),
        'easy-card': fsrs.review(FSRSCardState.initial(), FSRSRating.easy,
            t0.subtract(const Duration(days: 1))),
        'never-seen': FSRSCardState.initial(),
      };
      expect(FsrsReviewQueue.dueQuestionIds(states, now: t0),
          ['old-mistake', 'recent-mistake']);
    });

    test('a successful review reschedules the card out of the queue', () {
      var card = fsrs.review(FSRSCardState.initial(), FSRSRating.again,
          t0.subtract(const Duration(days: 1)));
      expect(FsrsReviewQueue.dueQuestionIds({'q': card}, now: t0), ['q']);
      card = fsrs.review(card, FSRSRating.good, t0);
      expect(FsrsReviewQueue.dueQuestionIds({'q': card}, now: t0), isEmpty);
      expect(FsrsReviewQueue.dueAt(card).isAfter(t0), isTrue);
    });
  });

  group('FsrsStorageService mistake recording', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('recordMistake creates an Again card that becomes due and persists',
        () async {
      final prefs = await SharedPreferences.getInstance();
      final storage = FsrsStorageService.testable(prefs: prefs);
      final at = t0.subtract(const Duration(days: 1));

      await storage.recordMistakes(['q1', 'q2', 'q1'], at: at);
      expect(storage.getCardState('q1').reps, 1);
      expect(storage.getCardState('q1').lapses, 1);
      expect(storage.dueQuestionIds(now: t0), containsAll(['q1', 'q2']));

      // Reload from SharedPreferences.
      final reloaded = FsrsStorageService.testable(prefs: prefs);
      await reloaded.init();
      expect(reloaded.dueQuestionIds(now: t0).toSet(), {'q1', 'q2'});

      // Rating Good during review reschedules q1 into the future.
      await reloaded.recordReview('q1', FSRSRating.good, at: t0);
      expect(reloaded.dueQuestionIds(now: t0), ['q2']);
    });

    test('a second mistake on an existing card increments lapses', () async {
      final prefs = await SharedPreferences.getInstance();
      final storage = FsrsStorageService.testable(prefs: prefs);
      await storage.recordMistake('q', at: t0);
      await storage.recordMistake('q', at: t0.add(const Duration(days: 1)));
      expect(storage.getCardState('q').lapses, 2);
      expect(storage.getCardState('q').reps, 2);
    });
  });
}
