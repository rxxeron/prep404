import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/repositories/learning_insights_repository.dart';
import 'package:prep404/features/redesign/presentation/widgets/topic_blocks.dart';

void main() {
  testWidgets('TopicBlocks organizes topics by HSC Subject -> Paper -> Chapter and filters by paper', (tester) async {
    CurriculumTopic? tapped;
    const topics = [
      CurriculumTopic(
        id: 1,
        name: 'Vector Addition',
        subjectCode: 'physics',
        subjectName: 'Physics',
        questions: 45,
        chapterId: 16,
        chapterName: 'Ch 1 & 2: Physical World, Measurement & Vectors',
        paper: 1,
      ),
      CurriculumTopic(
        id: 2,
        name: 'Laws of Thermodynamics',
        subjectCode: 'physics',
        subjectName: 'Physics',
        questions: 38,
        chapterId: 19,
        chapterName: 'Ch 1: Thermodynamics',
        paper: 2,
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: TopicBlocks(
              topics: topics,
              practice: const {},
              wide: true,
              onStartTopic: (t) => tapped = t,
            ),
          ),
        ),
      ),
    );

    // Paper filter chips appear for multi-paper HSC subjects
    expect(find.text('All Papers'), findsOneWidget);
    expect(find.text('1st Paper'), findsWidgets);
    expect(find.text('2nd Paper'), findsWidgets);

    // Chapter headers appear
    expect(find.text('Ch 1 & 2: Physical World, Measurement & Vectors'), findsOneWidget);
    expect(find.text('Ch 1: Thermodynamics'), findsOneWidget);

    // Filter to 2nd Paper only
    await tester.tap(find.text('2nd Paper').first);
    await tester.pumpAndSettle();

    expect(find.text('Ch 1 & 2: Physical World, Measurement & Vectors'), findsNothing);
    expect(find.text('Ch 1: Thermodynamics'), findsOneWidget);

    // Tap topic inside 2nd Paper chapter
    await tester.tap(find.text('Laws of Thermodynamics'));
    await tester.pumpAndSettle();
    expect(tapped?.id, 2);
  });
}
