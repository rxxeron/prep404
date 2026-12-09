import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/algorithms/fsrs.dart';
import 'package:prep404/core/models/question.dart';
import 'package:prep404/core/services/fsrs_review_queue.dart';
import 'package:prep404/core/services/fsrs_storage_service.dart';
import 'package:prep404/features/analytics/presentation/screens/fsrs_review_session_screen.dart';
import 'package:prep404/features/analytics/presentation/widgets/fsrs_due_review_section.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _q1 = '11111111-1111-4111-8111-111111111111';
const _q2 = '22222222-2222-4222-8222-222222222222';

Question _question(String id, String text) => Question(
      id: id,
      subjectId: 'physics',
      topicId: 'optics',
      text: text,
      options: const [
        QuestionOption(id: 'A', text: 'Alpha'),
        QuestionOption(id: 'B', text: 'Beta'),
      ],
      correctOptionId: '',
      explanation: '',
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<FsrsStorageService> seededStorage() async {
    final prefs = await SharedPreferences.getInstance();
    final storage = FsrsStorageService.testable(prefs: prefs);
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    await storage.recordMistakes([_q1, _q2], at: yesterday);
    return storage;
  }

  testWidgets('due section shows count and opens review with due ids',
      (tester) async {
    final storage = await seededStorage();
    List<String>? opened;

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: FsrsDueReviewSection(
          storage: storage,
          onStartReview: (ids) async => opened = ids,
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Due for review today (2)'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('fsrs_start_review_button')));
    await tester.pumpAndSettle();
    expect(opened, isNotNull);
    expect(opened!.toSet(), {_q1, _q2});
  });

  testWidgets('due section shows zero state without a review button',
      (tester) async {
    final prefs = await SharedPreferences.getInstance();
    final storage = FsrsStorageService.testable(prefs: prefs);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: FsrsDueReviewSection(
          storage: storage,
          onStartReview: (_) async {},
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Due for review today (0)'), findsOneWidget);
    expect(
        find.byKey(const ValueKey('fsrs_start_review_button')), findsNothing);
  });

  testWidgets('review session grades answers and reschedules cards',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final storage = await seededStorage();
    final graded = <String>[];

    await tester.pumpWidget(MaterialApp(
      home: FsrsReviewSessionScreen(
        questionIds: const [_q1, _q2],
        storage: storage,
        questionLoader: (ids) async => [
          _question(_q1, 'First due question'),
          _question(_q2, 'Second due question'),
        ],
        grader: (questionId, optionId) async {
          graded.add('$questionId:$optionId');
          return {
            'isCorrect': optionId == 'A',
            'correctOptionId': 'A',
            'explanation': 'Because alpha.',
          };
        },
      ),
    ));
    await tester.pumpAndSettle();

    // Q1: answer correctly, rate Good -> rescheduled into the future.
    expect(find.textContaining('First due question'), findsWidgets);
    await tester.tap(find.text('Alpha').first);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('fsrs_rate_good')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('fsrs_rate_good')));
    await tester.pumpAndSettle();

    // Q2: answer wrong -> only "Again" is offered.
    expect(find.textContaining('Second due question'), findsWidgets);
    await tester.tap(find.text('Beta').first);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('fsrs_rate_good')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('fsrs_rate_again')));
    await tester.pumpAndSettle();

    expect(graded, ['$_q1:A', '$_q2:B']);
    expect(find.textContaining('Reviewed 2 cards'), findsOneWidget);

    final now = DateTime.now();
    expect(storage.getCardState(_q1).reps, 2);
    expect(FsrsReviewQueue.isDue(storage.getCardState(_q1), now), isFalse);
    expect(storage.getCardState(_q2).lapses, 2);
    expect(storage.getCardState(_q2).reps, 2);
    expect(storage.dueQuestionIds(now: now), isNot(contains(_q1)));
    expect(storage.getCardState(_q2).stability, lessThan(1.0));
    expect(FSRSRating.again.value, 1);
  });
}
