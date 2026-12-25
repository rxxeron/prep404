// The live exam page on a day without an exam, and when nothing answers.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/services/university_roadmap_service.dart';
import 'package:prep404/features/exam/presentation/widgets/daily_exam_live_card.dart';

const _uni = UniversityRoadmapData(
  key: 'aust',
  shortCode: 'AUST',
  fullName: 'Ahsanullah University',
  department: 'CSE',
  summitScore: 0,
  totalMarksInfo: '',
  durationInfo: '',
  gradient: LinearGradient(colors: [Color(0xFF542747), Color(0xFFFF7A36)]),
  dailyExamTitle: 'AUST Daily',
  dailyExamDesc: '',
  dailyExamParticipants: '',
  userRank: '',
  sections: [],
  hikingNodes: [],
  leaderboard: [],
);

void main() {
  Future<void> show(WidgetTester tester, Future<Map<String, dynamic>?> exam,
      {VoidCallback? onRetry}) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: DailyExamLiveCard(
            activeUni: _uni,
            dailyTestFuture: exam,
            slotState: DailySlotState.live,
            slotBadgeText: 'LIVE NOW',
            remainingTime: '01:00:00',
            onRetry: onRetry ?? () {},
            onLaunchExam: (
                {required title,
                required slug,
                required durationMinutes,
                required negativeMark,
                initialQuestions,
                isPracticeMode = false}) {},
          ),
        ),
      ),
    ));
    await tester.pump();
  }

  testWidgets('a day without an exam says so', (tester) async {
    await show(tester, Future.value(null));
    expect(find.textContaining('No live exam for'), findsOneWidget);
    expect(find.textContaining('ffline'), findsNothing);
    expect(find.textContaining('01:00:00'), findsNothing);
    expect(find.textContaining('from Practice'), findsOneWidget);
  });

  testWidgets('no answer is another thing, and can be tried again',
      (tester) async {
    var tried = 0;
    final exam = Completer<Map<String, dynamic>?>();
    await show(tester, exam.future, onRetry: () => tried++);
    expect(find.text('LOADING'), findsOneWidget);
    exam.completeError(StateError('no answer'));
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('could not be loaded'), findsOneWidget);
    expect(find.textContaining('No live exam'), findsNothing);
    await tester.tap(find.text('Try again'));
    expect(tried, 1);
  });

  testWidgets('an exam is shown as before', (tester) async {
    await show(
        tester,
        Future.value({
          'title': 'Daily 12',
          'examId': 'daily-12',
          'totalQuestions': 40,
          'durationMinutes': 45,
        }));
    expect(find.text('Daily 12'), findsOneWidget);
    expect(find.text('Start Exam'), findsOneWidget);
  });
}
