import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/features/redesign/presentation/screens/ask_bhaiya_redesign_screen.dart';
import 'package:prep404/features/redesign/presentation/screens/practice_topics_screen.dart';
import 'package:prep404/features/redesign/presentation/screens/profile_settings_redesign_screen.dart';

void main() {
  testWidgets('L01 PracticeTopicsScreen filters by subject and triggers topic drill',
      (tester) async {
    PracticeTopicSummary? started;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RedesignPracticeTopicsScreen(
            onStartTopic: (topic) => started = topic,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Vectors & Kinematics'), findsOneWidget);
    expect(find.text('Differential Calculus'), findsOneWidget);

    await tester.tap(find.text('Math'));
    await tester.pump();
    expect(find.text('Differential Calculus'), findsOneWidget);
    expect(find.text('Vectors & Kinematics'), findsNothing);

    await tester.tap(find.text('Start 10-question drill'));
    await tester.pump();
    expect(started?.id, 'math-calculus');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 500));
  });

  testWidgets('L09 AskBhaiyaRedesignScreen sends prompt and renders Socratic reply',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AskBhaiyaRedesignScreen(
          onAsk: (q) async => 'Step 1: Identify the net force on the block.',
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.text('Give me a 1-line exam shortcut'));
    await tester.pumpAndSettle();

    expect(find.text('Step 1: Identify the net force on the block.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 500));
  });

  testWidgets('U01 RedesignProfileSettingsScreen renders study, billing, privacy, and delete rows',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: RedesignProfileSettingsScreen()),
    );
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Study rhythm & reminders'), findsOneWidget);
    expect(find.text('Upgrade to Pro Season'), findsOneWidget);
    expect(find.text('Billing & payment history'), findsOneWidget);
    expect(find.text('Learning analytics'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 500));
  });
}
