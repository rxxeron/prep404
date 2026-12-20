import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/repositories/v2_redesign_repository.dart';
import 'package:prep404/core/routing/app_router.dart';
import 'package:prep404/features/redesign/presentation/screens/ask_bhaiya_redesign_screen.dart';
import 'package:prep404/features/redesign/presentation/screens/live_exam_redesign_screen.dart';
import 'package:prep404/features/redesign/presentation/screens/practice_topics_screen.dart';
import 'package:prep404/features/redesign/presentation/screens/weekly_league_screen.dart';

class _FakeLiveRedesignRepo extends V2RedesignRepository {
  @override
  Future<String> askBhaiya(String prompt, {String? topic}) async =>
      'Live Bhaiya Socratic hint for: $prompt';

  @override
  Future<List<Map<String, dynamic>>> fetchPracticeTopicsRaw() async => const [
        {
          'id': 'live-thermo',
          'subject': 'Physics',
          'title': 'Thermodynamics Live Bank',
          'mastery': 0.64,
          'dueMistakes': 4,
          'questionCount': 32,
        },
      ];

  @override
  Future<List<Map<String, dynamic>>> fetchWeeklyLeagueRaw() async => const [
        {'rank': 1, 'displayName': 'Farhan K.', 'xp': 1820, 'isCurrentUser': true},
      ];

  @override
  Future<int?> submitLiveExamAttempt({
    required String slug,
    required Map<String, int> answers,
    List<int>? answerList,
    List<int>? answerMs,
  }) async =>
      3;
}

void main() {
  test('AppRoutes uses main 6-tab /dashboard shell as entry', () {
    expect(AppRoutes.dashboard, '/dashboard');
    expect(AppRoutes.dashboardHome, '/dashboard/home');
  });

  testWidgets('Phase 6 wires live V2RedesignRepository into Bhaiya, Practice, League, and LiveExam',
      (tester) async {
    final repo = _FakeLiveRedesignRepo();

    await tester.pumpWidget(
      MaterialApp(home: AskBhaiyaRedesignScreen(repository: repo)),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Give me a 1-line exam shortcut'));
    await tester.pumpAndSettle();
    expect(
      find.text('Live Bhaiya Socratic hint for: Give me a 1-line exam shortcut'),
      findsOneWidget,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: RedesignPracticeTopicsScreen(repository: repo)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Thermodynamics Live Bank'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: RedesignWeeklyLeagueScreen(entries: const [], repository: repo),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Farhan K. (You)'), findsOneWidget);
    expect(find.text('1820 XP'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: RedesignLiveExamScreen(
          slug: 'nsu-live-1',
          questions: [RedesignLiveExamScreen.sampleQuestions().first],
          repository: repo,
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Submit exam'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit now'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('#3'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 500));
  });
}
