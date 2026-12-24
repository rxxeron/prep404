import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/models/locked_questions.dart';
import 'package:prep404/core/repositories/v2_redesign_repository.dart';
import 'package:prep404/core/theme/redesign_tokens.dart';
import 'package:prep404/core/widgets/prep404_logo.dart';
import 'package:prep404/core/widgets/redesign_components.dart';
import 'package:prep404/features/redesign/presentation/screens/review_screen.dart';
import 'package:prep404/features/redesign/presentation/screens/today_screen.dart';

void main() {
  group('Figma Redesign Core Components & Journey Tests', () {
    testWidgets('RedesignButton uses plum on orange and locks when loading',
        (tester) async {
      int taps = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                RedesignButton(
                  label: 'Start session',
                  onPressed: () => taps++,
                ),
                RedesignButton(
                  label: 'Start session',
                  loadingLabel: 'Saving…',
                  isLoading: true,
                  onPressed: () => taps++,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Start session'), findsOneWidget);
      expect(find.text('Saving…'), findsOneWidget);

      await tester.tap(find.text('Start session'));
      await tester.tap(find.text('Saving…'));
      expect(taps, equals(1));

      final textWidget = tester.widget<Text>(find.text('Start session'));
      expect(textWidget.style?.color, equals(RedesignColors.light.textOnPrimary));
    });

    testWidgets('RedesignBottomNav has six tabs, and only the open one looks selected',
        (tester) async {
      int selected = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: StatefulBuilder(
              builder: (context, setState) => RedesignBottomNav(
                selectedIndex: selected,
                onItemSelected: (i) => setState(() => selected = i),
              ),
            ),
          ),
        ),
      );

      for (final label in [
        'Home',
        'Practice',
        'Plan',
        'Universities',
        'Live',
        'History'
      ]) {
        expect(find.text(label), findsOneWidget);
      }

      List<String> bold() => [
            for (final t in tester.widgetList<Text>(find.descendant(
                of: find.byType(RedesignBottomNav),
                matching: find.byType(Text))))
              if (t.style?.fontWeight == FontWeight.w700) t.data!
          ];
      expect(bold(), ['Home']);
      await tester.tap(find.text('Universities'));
      await tester.pump();
      expect(selected, equals(3));
      expect(bold(), ['Universities']);
      await tester.tap(find.text('Live'));
      await tester.pump();
      expect(bold(), ['Live']);
    });

    testWidgets('RedesignBottomNav grows with large text', (tester) async {
      for (final scale in [1.25, 2.0]) {
        await tester.pumpWidget(MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: Scaffold(
              bottomNavigationBar:
                  RedesignBottomNav(selectedIndex: 0, onItemSelected: (_) {}),
            ),
          ),
        ));
        expect(tester.takeException(), isNull, reason: '$scale');
      }
    });

    testWidgets('TodayScreen renders brand logo, next step, goal, review, and offline banner',
        (tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final snapshot = TodaySnapshot(
        day: '2026-12-12',
        goal: const TodayGoal(
          dailyMinutes: 20,
          doneMinutes: 12,
          met: false,
          isSet: true,
        ),
        streak: const TodayStreak(current: 12, activeToday: true),
        review: const TodayReviewSummary(due: 8, minutes: 4),
        nextStep: const TodayNextStep(
          mode: 'vault',
          topicId: 1,
          questions: 10,
          minutes: 8,
          reason: 'last_mistakes',
          title: 'Vectors: resultant forces',
        ),
        isOfflineFallback: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TodayScreen(initialSnapshot: snapshot),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(Prep404Logo), findsOneWidget);
      expect(
        find.text('Couldn’t refresh just now. This is what we last loaded for you.'),
        findsOneWidget,
      );
      expect(find.text('12'), findsOneWidget);
      expect(find.byTooltip('Study streak: 12 days'), findsOneWidget);
      expect(find.text('Vectors: resultant forces'), findsOneWidget);
      expect(find.text('Start session'), findsOneWidget);
      expect(find.text('12 of 20 min'), findsOneWidget);
      expect(find.text('8 cards to review'), findsOneWidget);
    });

    testWidgets('the next card shows its text, also after one was folded away',
        (tester) async {
      DueReviewCard card(int n) => DueReviewCard(
            questionId: '00000000-0000-0000-0000-00000000000$n',
            stem: 'Question $n',
            answerText: 'Answer $n',
            explanation: 'Because',
            sourceLabel: 'FROM YOUR MISTAKES',
            nextInDays: const {'forgot': 0, 'hard': 2, 'good': 5, 'easy': 12},
            passage: 'Text number $n',
          );
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: ReviewScreen(
            initialCards: [card(1), card(2)],
            repository: _FakeReviewRepo(),
          ),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Text number 1'), findsOneWidget);

      await tester.tap(find.text('Read this first'));
      await tester.pump();
      await tester.tap(find.text('Show answer'));
      await tester.pump();
      expect(find.text('Text number 1'), findsNothing,
          reason: 'it stays folded while the answer is read');

      await tester.tap(find.text('Got it'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Text number 2'), findsOneWidget);
    });

    testWidgets('ReviewScreen reveals answer and transitions to caught-up state',
        (tester) async {
      const cards = [
        DueReviewCard(
          questionId: '00000000-0000-0000-0000-000000000001',
          stem: '3 N ও 4 N মানের দুটি লম্ব বলের লব্ধি কত?',
          answerText: 'উত্তর: 5 N',
          explanation: 'লব্ধি = √(3² + 4²) = 5 N',
          sourceLabel: 'FROM YOUR MISTAKES · 2 DAYS AGO',
          nextInDays: {'forgot': 0, 'hard': 2, 'good': 5, 'easy': 12},
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ReviewScreen(
              initialCards: cards,
              repository: _FakeReviewRepo(),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Review · 1 of 1'), findsOneWidget);
      expect(find.text('Show answer'), findsOneWidget);

      await tester.tap(find.text('Show answer'));
      await tester.pump();

      expect(find.text('উত্তর: 5 N'), findsOneWidget);
      expect(find.text('Forgot'), findsOneWidget);
      expect(find.text('Hard'), findsOneWidget);
      expect(find.text('Got it'), findsOneWidget);
      expect(find.text('Easy'), findsOneWidget);

      await tester.tap(find.text('Got it'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('You’re all caught up'), findsOneWidget);
      expect(find.text('Review'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 500));
    });
  });
}

class _FakeReviewRepo extends V2RedesignRepository {
  @override
  Future<({List<DueReviewCard> cards, LockedQuestions locked})?>
      fetchDueReviews({int limit = 20}) async =>
          (cards: const <DueReviewCard>[], locked: LockedQuestions.none);

  @override
  Future<bool> submitReviewRating({
    required String questionId,
    required String rating,
  }) async =>
      true;
}
