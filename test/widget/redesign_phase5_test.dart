import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/features/redesign/presentation/screens/live_exam_redesign_screen.dart';
import 'package:prep404/features/redesign/presentation/screens/weekly_league_screen.dart';

void main() {
  testWidgets('L05–L07 LiveExamScreen navigates questions, confirms submit, and shows result',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: RedesignLiveExamScreen(
          questions: RedesignLiveExamScreen.sampleQuestions(),
          onSubmitToServer: (_) async => 7,
        ),
      ),
    );
    await tester.pump();

    expect(find.textContaining('Q1 OF 3'), findsOneWidget);
    await tester.tap(find.text('10 N'));
    await tester.pump();

    await tester.tap(find.text('Next'));
    await tester.pump();
    expect(find.textContaining('Q2 OF 3'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pump();
    expect(find.textContaining('Q3 OF 3'), findsOneWidget);

    await tester.tap(find.text('Submit exam'));
    await tester.pumpAndSettle();
    expect(find.text('Submit your exam?'), findsOneWidget);

    await tester.tap(find.text('Submit now'));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('EXAM SUBMITTED'), findsOneWidget);
    expect(find.text('#7'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 500));
  });

  testWidgets('L10 WeeklyLeagueScreen displays tier, promotion cutoff, and highlighted user',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: RedesignWeeklyLeagueScreen(
          tierName: 'Gold League',
          promotionCutoff: 2,
          entries: [
            LeagueEntry(rank: 1, displayName: 'Amina', xp: 1500),
            LeagueEntry(
              rank: 2,
              displayName: 'Sadia',
              xp: 1410,
              isCurrentUser: true,
            ),
          ],
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('GOLD LEAGUE'), findsOneWidget);
    expect(find.text('Sadia (You)'), findsOneWidget);
    expect(find.text('1410 XP'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 500));
  });
}
