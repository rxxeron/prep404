import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/models/question.dart';
import 'package:prep404/core/widgets/jump_list.dart';
import 'package:prep404/features/exam/presentation/screens/live_model_test_screen.dart';
import 'package:prep404/features/exam/presentation/widgets/question_navigator.dart';

/// Questions of very different heights, as in a real paper.
Question _question(int i) => Question(
      id: 'q$i',
      subjectId: i <= 20 ? 'physics' : 'higher_math',
      topicId: '1',
      text: List.filled(i % 7 == 0 ? 90 : 4, 'word').join(' '),
      options: [
        for (final o in ['A', 'B'])
          QuestionOption(id: o, text: 'Option $o of $i'),
      ],
      correctOptionId: 'A',
      explanation: '',
    );

void main() {
  test('blank before the last answer is skipped, after it not yet', () {
    expect(
        blankMarks([null, QuestionMark.right, null, QuestionMark.wrong, null]),
        [
          QuestionMark.skipped,
          QuestionMark.right,
          QuestionMark.skipped,
          QuestionMark.wrong,
          QuestionMark.notYet,
        ]);
    expect(blankMarks([null, null]),
        [QuestionMark.notYet, QuestionMark.notYet]);
  });

  testWidgets('any item opens at the top, whatever is above it',
      (tester) async {
    final list = JumpListController();
    await tester.pumpWidget(MaterialApp(
      home: JumpList(
        controller: list,
        itemCount: 60,
        itemBuilder: (_, i) =>
            SizedBox(height: 40.0 + (i * 37) % 400, child: Text('item $i')),
      ),
    ));
    for (final i in [47, 3, 59, 0]) {
      list.jumpTo(i);
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('item $i')).dy, inInclusiveRange(0, 20),
          reason: 'item $i');
    }
    // And the ones above can be scrolled to.
    list.jumpTo(30);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(find.text('item 29'), findsOneWidget);
  });

  Future<void> exam(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        home: LiveModelTestScreen(
          slug: 's',
          title: 'Paper',
          durationMinutes: 30,
          isPracticeMode: true,
          startInFocusMode: true,
          initialQuestions: [for (var i = 1; i <= 40; i++) _question(i)],
          onExit: () {},
        ),
      ),
    ));
    await tester.pump();
  }

  testWidgets('the exam opens exactly the question that was picked',
      (tester) async {
    await exam(tester, const Size(400, 900));
    await tester.tap(find.byTooltip('All questions'));
    await tester.pumpAndSettle();
    expect(find.text('Physics'), findsOneWidget);
    expect(find.text('20 left'), findsNWidgets(2));
    await tester.tap(find.text('33'));
    await tester.pumpAndSettle();
    final top = tester.getTopLeft(find.text('QUESTION #33')).dy;
    expect(top, lessThan(200));
  });

  testWidgets('a wide screen shows the list beside the questions',
      (tester) async {
    await exam(tester, const Size(1400, 900));
    expect(find.byType(QuestionNavigator), findsOneWidget);
    await tester.ensureVisible(find.text('20 left').last);
    await tester.tap(find.text('20 left').last);
    await tester.pumpAndSettle();
    expect(find.text('QUESTION #21'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an answered question stays while the learner looks at the left ones',
      (tester) async {
    await exam(tester, const Size(400, 900));
    await tester.tap(find.text('Left (40)'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('of 1', findRichText: true).first);
    await tester.pumpAndSettle();
    expect(find.text('Answered (1)'), findsOneWidget);
    expect(find.text('QUESTION #1'), findsOneWidget);
  });
}
