import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/models/question.dart';
import 'package:prep404/features/exam/presentation/widgets/software_omr_sheet_view.dart';

/// The live server numbers options from 1; the bubbles are only labelled A, B…
Question question(int options) => Question(
      id: 'q1',
      subjectId: 'physics',
      topicId: 'units',
      text: 'Which one?',
      options: [
        for (var i = 1; i <= options; i++)
          QuestionOption(id: '$i', text: 'Option $i'),
      ],
      correctOptionId: '',
      explanation: '',
    );

Widget sheet(Question q, Map<String, String> answers,
        void Function(String, String) onPick) =>
    ProviderScope(
      child: MaterialApp(
        home: Scaffold(
          body: SoftwareOmrSheetView(
            title: 'Test',
            questions: [q],
            userAnswers: answers,
            onOptionSelected: onPick,
            onSubmit: () {},
          ),
        ),
      ),
    );

void main() {
  testWidgets('a bubble records the option id, not its letter',
      (tester) async {
    final picked = <String>[];
    await tester.pumpWidget(
        sheet(question(4), const {}, (_, option) => picked.add(option)));
    await tester.tap(find.text('C'));
    await tester.pumpAndSettle();
    expect(picked, ['3']);
  });

  testWidgets('a saved answer shows as filled and locked', (tester) async {
    final picked = <String>[];
    await tester.pumpWidget(sheet(
        question(4), const {'q1': '2'}, (_, option) => picked.add(option)));
    expect(tester.widget<Text>(find.text('B')).style?.color, Colors.white);
    expect(
        tester.widget<Text>(find.text('A')).style?.color, isNot(Colors.white));
    await tester.tap(find.text('A'));
    await tester.pumpAndSettle();
    expect(picked, isEmpty);
  });

  testWidgets('every option has a bubble on a small phone', (tester) async {
    tester.view.physicalSize = const Size(360, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final picked = <String>[];
    await tester.pumpWidget(
        sheet(question(6), const {}, (_, option) => picked.add(option)));
    await tester.tap(find.text('F'));
    await tester.pumpAndSettle();
    expect(picked, ['6']);
    expect(tester.takeException(), isNull);
  });
}
