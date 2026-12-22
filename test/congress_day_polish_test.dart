import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/repositories/learning_insights_repository.dart';
import 'package:prep404/features/exam/presentation/widgets/exam_mode_selection_view.dart';
import 'package:prep404/features/exam/presentation/widgets/katex_question_view.dart';

void main() {
  test('LearnerInsights.fromJson parses v2 /api/v2/me/insights weakestTopics & strongestTopics', () {
    final insights = LearnerInsights.fromJson({
      'xp': 420,
      'readinessScore': 72,
      'accuracyPct': 78,
      'weakestTopics': [
        {'topic_id': 11, 'seen': 10, 'correct': 3, 'ewma': 0.32},
      ],
      'strongestTopics': [
        {'topic_id': 22, 'seen': 12, 'correct': 11, 'ewma': 0.91},
      ],
    });

    expect(insights.isEmpty, isFalse);
    expect(insights.weakTopics.length, 1);
    expect(insights.weakTopics.first.topicId, 11);
    expect(insights.weakTopics.first.mastery, 32);
    expect(insights.weakTopics.first.accuracy, 30);
    expect(insights.weakTopics.first.level, 'weak');
    expect(insights.strengths.first.topicId, 22);
    expect(insights.strengths.first.level, 'mastered');
    expect(insights.recommendations, isNotEmpty);
    expect(insights.recommendations.first.topicId, 11);
  });

  testWidgets('MathTextSpan renders **bold** without raw asterisks', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MathTextSpan(text: 'Find the **maximum** value of x.'),
        ),
      ),
    );

    expect(find.textContaining('**'), findsNothing);
    expect(find.textContaining('maximum'), findsOneWidget);
  });

  testWidgets('ExamModeSelectionView hides +15m on ranked exams and keeps it on practice', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ExamModeSelectionView(
            examTitle: 'DU Ka Live Mock',
            questionCount: 60,
            durationMinutes: 60,
            negativeMark: 0.25,
            isPracticeMode: false,
            onSelectMode: (_) {},
            onExit: () {},
          ),
        ),
      ),
    );
    expect(find.textContaining('+15m'), findsNothing);
    expect(find.textContaining('60 Mins'), findsAtLeastNWidgets(2));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ExamModeSelectionView(
            examTitle: 'Practice Drill',
            questionCount: 20,
            durationMinutes: 20,
            negativeMark: 0.0,
            isPracticeMode: true,
            onSelectMode: (_) {},
            onExit: () {},
          ),
        ),
      ),
    );
    expect(find.textContaining('35 Mins (+15m)'), findsOneWidget);
  });
}
