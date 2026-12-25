// "Real exam": a full mock with the server's clock, nothing given away before it is handed in.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/repositories/admission_exam_repository.dart';
import 'package:prep404/core/repositories/real_exam_repository.dart';
import 'package:prep404/features/redesign/presentation/screens/real_exam_screen.dart';

import '../support/fake_v2_api.dart';

const _nsu = AdmissionExam(
  code: 'nsu',
  name: 'NSU Admission Test',
  programs: ['NSU_bba'],
  minutes: 45,
  timedSections: true,
  sections: [
    ExamSection(name: 'Grammar', kind: 'mcq', questions: 2, minutes: 25),
    ExamSection(name: 'Essay', kind: 'written', questions: 1, minutes: 20),
  ],
);

const _ewu = AdmissionExam(
  code: 'ewu',
  name: 'EWU Pharmacy',
  programs: ['EWU_pharm'],
  minutes: 60,
  sections: [
    ExamSection(name: 'Biology', kind: 'mcq', questions: 2),
    ExamSection(
        name: 'Two sciences',
        kind: 'mcq',
        questions: 2,
        subjects: ['physics', 'chemistry', 'higher_mathematics'],
        choose: 2),
  ],
);

Map<String, dynamic> _q(int position, {bool key = false, int chosen = 0}) => {
      'position': position,
      'questionId': 'q$position',
      'topicId': 1,
      'stem': 'Question text $position',
      'options': [
        for (var o = 1; o <= 4; o++) {'pos': o, 'body': 'Q$position option $o'}
      ],
      if (key) ...{
        'chosen': chosen,
        'correctOption': 1,
        'explanation': 'Because of $position'
      },
    };

final _start = DateTime.utc(2026, 12, 26, 4);
String _at(int minutes) =>
    _start.add(Duration(minutes: minutes)).toIso8601String();

/// The server's side of one NSU mock.
class _Server {
  int section = 0;
  bool graded = false;
  bool running = false;
  bool deaf = false;
  int minute = 0;
  List<int> answers = [0, 0];

  Map<String, dynamic> get clocks => {
        'status': graded ? 'graded' : 'open',
        'now': _at(minute),
        'section': graded ? null : section,
        'sectionDeadlineAt': graded ? null : _at(section == 0 ? 25 : 45),
        'deadlineAt': _at(45),
      };

  Map<String, dynamic> get view => {
        ...clocks,
        'mockId': 'm1',
        'examCode': 'nsu',
        'name': 'NSU Admission Test',
        'timed': true,
        'timeEstimated': false,
        'sections': [
          {
            'name': 'Grammar',
            'kind': 'mcq',
            'from': 1,
            'to': 2,
            'questions': 2,
            'marks': null,
            'minutes': 25
          },
          {
            'name': 'Essay',
            'kind': 'written',
            'from': 0,
            'to': 0,
            'questions': 0,
            'marks': null,
            'minutes': 20,
            'task': 'Write an essay: What makes a good leader?'
          },
        ],
        'items': graded
            ? [
                _q(1, key: true, chosen: answers[0]),
                _q(2, key: true, chosen: answers[1])
              ]
            : section == 0
                ? [_q(1), _q(2)]
                : [],
        'answers': answers,
        'result': graded
            ? {
                'marks': 1,
                'outOf': 2,
                'sections': [
                  {
                    'name': 'Grammar',
                    'questions': 2,
                    'right': 1,
                    'wrong': 1,
                    'skipped': 0,
                    'marks': 1,
                    'outOf': 2
                  },
                  {
                    'name': 'Essay',
                    'questions': 0,
                    'right': 0,
                    'wrong': 0,
                    'skipped': 0,
                    'marks': null,
                    'outOf': null
                  },
                ]
              }
            : null,
      };

  late final api = FakeV2Api({
    'GET /api/v2/mocks/open': (_) =>
        (200, {'mock': running && !graded ? view : null}),
    'POST /api/v2/mocks': (_) {
      running = true;
      return (201, view);
    },
    'GET /api/v2/mocks/m1': (_) => (200, view),
    'PUT /api/v2/mocks/m1/answers': (b) {
      if (deaf) return (503, {});
      if (section == 0) answers = List<int>.from(b['answers'] as List);
      return (200, clocks);
    },
    'POST /api/v2/mocks/m1/next': (b) {
      answers = List<int>.from(b['answers'] as List);
      section = 1;
      return (200, view);
    },
    'POST /api/v2/mocks/m1/submit': (_) {
      if (deaf) return (503, {});
      graded = true;
      return (200, view);
    },
  });
}

void main() {
  Future<void> open(WidgetTester tester, FakeV2Api api, AdmissionExam exam,
      {double width = 360}) async {
    tester.view.physicalSize = Size(width, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          child: const Text('open'),
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => RealExamScreen(
                  exam: exam, repository: RealExamRepository(client: api)))),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 30));
  }

  for (final width in [360.0, 1200.0]) {
    testWidgets('at $width, from the rules to the marks', (tester) async {
      final server = _Server();
      await open(tester, server.api, _nsu, width: width);
      expect(find.textContaining('Each section has its own time.'),
          findsOneWidget);
      await tester.tap(find.text('Start the exam'));
      await settle(tester);

      expect(find.text('25:00'), findsOneWidget);
      expect(
          find.text('Section 1 of 2 · 2 questions · 25 min'), findsOneWidget);
      expect(find.textContaining('Because'), findsNothing);
      await tester.tap(find.text('Q1 option 1'));
      await tester.tap(find.text('Q2 option 3'));
      await tester.pump();
      expect(find.text('Saving…'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      await tester.pump();
      expect(find.text('Saved'), findsOneWidget);
      expect(server.answers, [1, 3]);

      await tester.tap(find.text('Next section'));
      await settle(tester);
      expect(find.textContaining('You cannot come back to it'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Next section'));
      await settle(tester);
      expect(find.text('Write an essay: What makes a good leader?'),
          findsOneWidget);
      expect(find.text('Q1 option 1'), findsNothing);

      await tester.tap(find.text('Hand in'));
      await settle(tester);
      await tester.tap(find.widgetWithText(TextButton, 'Hand in'));
      await settle(tester);
      expect(find.text('1 / 2'), findsNWidgets(2));
      expect(find.text('Not marked'), findsOneWidget);

      await tester.tap(find.text('See all answers'));
      await settle(tester);
      expect(find.text('Because of 2'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await close(tester);
    });
  }

  testWidgets('one that is running opens where it was, with its answers',
      (tester) async {
    final server = _Server()
      ..running = true
      ..minute = 10
      ..answers = [2, 0];
    await open(tester, server.api, _nsu);
    expect(find.text('Start the exam'), findsNothing);
    expect(find.text('15:00'), findsOneWidget);
    expect(find.text('1 of 2 answered'), findsOneWidget);
    await close(tester);
  });

  testWidgets('answers that did not arrive stay, and are sent again',
      (tester) async {
    final server = _Server()..running = true;
    await open(tester, server.api, _nsu);
    server.deaf = true;
    await tester.tap(find.text('Q1 option 4'));
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    expect(find.text('Saving…'), findsOneWidget);
    server.deaf = false;
    await tester.pump(const Duration(seconds: 11));
    await tester.pump();
    expect(find.text('Saved'), findsOneWidget);
    expect(server.answers, [4, 0]);
    await close(tester);
  });

  testWidgets('leaving says that the clock goes on', (tester) async {
    final server = _Server()..running = true;
    await open(tester, server.api, _nsu);
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(find.textContaining('The clock goes on.'), findsOneWidget);
    await tester.tap(find.text('Leave'));
    await settle(tester);
    await settle(tester);
    expect(find.text('open'), findsOneWidget);
    await close(tester);
  });

  testWidgets('where a choice is asked, the exam waits for it', (tester) async {
    final server = _Server();
    await open(tester, server.api, _ewu);
    await tester.tap(find.text('Start the exam'));
    await tester.pump();
    expect(server.api.of('POST', '/api/v2/mocks'), isEmpty);
    for (final s in ['Physics', 'Chemistry', 'Higher mathematics']) {
      await tester.tap(find.text(s));
      await tester.pump();
    }
    await tester.tap(find.text('Start the exam'));
    await tester.pump();
    expect(server.api.of('POST', '/api/v2/mocks').single.body, {
      'examCode': 'ewu',
      'choices': {
        '2': ['chemistry', 'higher_mathematics']
      }
    });
    await close(tester);
  });

  testWidgets('a refusal is said in words', (tester) async {
    final api = FakeV2Api({
      'GET /api/v2/mocks/open': (_) => (200, {'mock': null}),
      'POST /api/v2/mocks': (_) => (409, {'error': 'not_enough_questions'}),
    });
    await open(tester, api, _nsu);
    await tester.tap(find.text('Start the exam'));
    await settle(tester);
    expect(
        find.textContaining('We do not have enough questions'), findsOneWidget);
    await close(tester);
  });
}
