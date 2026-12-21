import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/models/question.dart';
import 'package:prep404/features/analytics/presentation/widgets/streak_calendar.dart';
import 'package:prep404/features/exam/presentation/widgets/exam_score_card.dart';

Question _q({String key = '', String explanation = ''}) => Question(
      id: 'q1',
      subjectId: 'english',
      topicId: '1',
      text: 'paint is to brush as',
      options: const [
        QuestionOption(id: '1', text: 'ink'),
        QuestionOption(id: '2', text: 'cement'),
      ],
      correctOptionId: key,
      explanation: explanation,
    );

Widget _card(Question q, {int rank = 0, DateTime? opens}) => MaterialApp(
      home: ExamScoreCard(
        title: 'Sprint',
        slug: 's',
        score: 1,
        totalQuestions: 1,
        correctCount: 1,
        wrongCount: 0,
        timeTakenSeconds: 65,
        nationalRank: rank,
        totalCandidates: 0,
        questions: [q],
        userAnswers: const {'q1': '2'},
        reviewAvailableAt: opens,
        onExit: () {},
      ),
    );

void main() {
  testWidgets('while the exam runs, answers are locked, not marked wrong',
      (tester) async {
    await tester.pumpWidget(_card(_q(), opens: DateTime(2026, 12, 21, 22)));
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('open when this exam closes, at 10:00 PM'),
        findsOneWidget);
    expect(find.text('AI Explanation & Solution'), findsNothing);
    expect(find.text('Subject-wise Strength Breakdown'), findsNothing);
    expect(find.text('#1'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('with the answers known, the explanation is shown',
      (tester) async {
    await tester.pumpWidget(
        _card(_q(key: '2', explanation: 'Material and tool.'), rank: 2));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('AI Explanation & Solution'), findsOneWidget);
    expect(find.textContaining('open when this exam closes'), findsNothing);
    expect(find.text('#2'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  final studied = {DateTime(2026, 12, 20), DateTime(2026, 12, 21), DateTime(2026, 11, 30)};
  final today = DateTime(2026, 12, 21, 15);

  testWidgets('on a Monday the strip still shows Sunday', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: StreakLastDays(studied: studied, today: today))));
    expect(find.bySemanticsLabel('20 December, studied'), findsOneWidget);
    expect(find.bySemanticsLabel('21 December, studied'), findsOneWidget);
    expect(find.bySemanticsLabel('19 December, no study'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('the calendar shows a month and goes back to the first day',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: StreakCalendar(studied: studied, today: today)))));
    expect(find.text('December 2026'), findsOneWidget);
    expect(find.text('2 days studied'), findsOneWidget);
    expect(find.text('31'), findsOneWidget);
    await tester.tap(find.byTooltip('Previous month'));
    await tester.pump();
    expect(find.text('November 2026'), findsOneWidget);
    expect(find.text('1 day studied'), findsOneWidget);
    expect(find.text('31'), findsNothing);
    final back = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.chevron_left));
    expect(back.onPressed, isNull);
  });
}
