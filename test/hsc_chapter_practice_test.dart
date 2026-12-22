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

  testWidgets('TopicBlocks supports 1-tap Practice chapter and multi-topic Custom Practice Builder', (tester) async {
    List<CurriculumTopic>? customSelected;
    int? customCount;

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
        name: 'Dot & Cross Product',
        subjectCode: 'physics',
        subjectName: 'Physics',
        questions: 30,
        chapterId: 16,
        chapterName: 'Ch 1 & 2: Physical World, Measurement & Vectors',
        paper: 1,
      ),
      CurriculumTopic(
        id: 3,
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
              onStartCustomPractice: (selected, count) {
                customSelected = selected;
                customCount = count;
              },
            ),
          ),
        ),
      ),
    );

    // 1-tap Practice chapter button launches the whole chapter's topics
    await tester.tap(find.text('Practice chapter').first);
    await tester.pumpAndSettle();
    expect(customSelected?.map((t) => t.id).toList(), [1, 2]);
    expect(customCount, 15);

    // Enter Custom Practice Builder mode
    customSelected = null;
    customCount = null;
    await tester.tap(find.text('Custom Practice'));
    await tester.pumpAndSettle();

    // Select one topic from Paper 1 and one from Paper 2
    await tester.ensureVisible(find.text('Vector Addition'));
    await tester.tap(find.text('Vector Addition'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Laws of Thermodynamics'));
    await tester.tap(find.text('Laws of Thermodynamics'));
    await tester.pumpAndSettle();
    expect(find.text('2 of 20 topics selected'), findsOneWidget);

    // Choose 30 questions and start
    await tester.ensureVisible(find.text('30'));
    await tester.tap(find.text('30'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Start Practice (30 Qs)'));
    await tester.tap(find.text('Start Practice (30 Qs)'));
    await tester.pumpAndSettle();

    expect(customSelected?.map((t) => t.id).toList(), [1, 3]);
    expect(customCount, 30);
  });
}
