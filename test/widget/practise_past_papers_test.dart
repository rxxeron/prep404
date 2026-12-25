import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:prep404/core/repositories/exam_repository.dart';
import 'package:prep404/core/services/cache_service.dart';
import 'package:prep404/core/services/university_roadmap_service.dart';
import 'package:prep404/core/theme/app_theme.dart';
import 'package:prep404/core/utils/dhaka_time.dart';
import 'package:prep404/features/exam/presentation/screens/model_test_catalog_screen.dart';
import 'package:prep404/features/exam/presentation/widgets/past_exams_view.dart';
import 'package:prep404/features/question_bank/presentation/screens/university_detail_question_bank_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 24 Dec, live: 69 papers had closed and none of them could be practised. The
/// university page said there were none, and "Practice" ended in an error.
Map<String, dynamic> _listed(String id, String title, String category,
        {String state = 'closed',
        String? university = 'BRACU',
        num negative = 0,
        Object? mine,
        List<Map<String, dynamic>>? subjects,
        List<Map<String, dynamic>>? sections,
        String? note}) =>
    {
      if (sections != null) 'sections': sections,
      if (note != null) 'note': note,
      if (subjects != null) 'subjects': subjects,
      'id': id,
      'slug': 'slug-$id',
      'title': title,
      'category_slug': category,
      'institution_code': university,
      'state': state,
      'opens_at': DateTime.now()
          .add(Duration(days: state == 'upcoming' ? 1 : -9))
          .toUtc()
          .toIso8601String(),
      'closes_at': DateTime.now()
          .add(Duration(days: state == 'closed' ? -8 : 20))
          .toUtc()
          .toIso8601String(),
      'questionCount': 45,
      'durationMinutes': 56,
      'totalMarks': 45,
      'negativeMark': negative,
      'mine': mine,
    };

final _past = [
  _listed('p1', 'BRACU Test Fall 2024', 'uni_exam',
      negative: 0.25,
      mine: {'attemptId': 'a', 'score': 28.5},
      subjects: [
        {'subjectCode': 'english', 'count': 25},
        {'subjectCode': 'higher_mathematics', 'count': 20},
      ]),
  _listed('m1', 'BRACU Model Test 20', 'model_test', subjects: [
    {'subjectCode': 'english', 'count': 45},
  ]),
];
final _printed = [
  _listed('e1', 'EWU admission test, Spring 2025, FBS', 'uni_exam',
      university: 'EWU',
      subjects: [
        {'subjectCode': 'english', 'count': 40},
        {'subjectCode': 'general_mathematics', 'count': 42},
        {'subjectCode': 'higher_mathematics', 'count': 6},
      ],
      sections: [
        {'section': 1, 'title': 'English', 'count': 40, 'printed': 40},
        {'section': 2, 'title': 'Mathematics', 'count': 48, 'printed': 50},
      ]),
  _listed('e2', 'EWU admission test, Fall 2024, FBS', 'uni_exam',
      university: 'EWU',
      note: 'Our copy has only the maths part.',
      sections: [
        {'section': 1, 'title': 'Mathematics', 'count': 50, 'printed': 50},
      ]),
];
final _daily = [
  _listed('d1', 'Daily 23 Dec', 'daily_live', university: null),
];
final _current = [
  _listed('m2', 'BRACU Official Model Test', 'model_test', state: 'live'),
  _listed('m3', 'BRACU Model Test 21', 'model_test', state: 'upcoming'),
];

/// Bodies sent to start a practice session.
final _started = <dynamic>[];
bool _pastFails = false;

http.Response _reply(http.Request req) {
  Object? body;
  if (req.url.path == '/api/v2/exams/feed') {
    final q = req.url.queryParameters;
    if (q['view'] != 'past') {
      body = {'exams': _current};
    } else if (!_pastFails) {
      body = {
        'exams': switch ((q['category'], q['institutionCode'])) {
          ('daily_live', _) => _daily,
          (_, 'BRACU') => _past,
          (_, 'EWU') => _printed,
          (_, null) => [..._past, ..._daily],
          _ => [],
        }
      };
    }
  } else if (req.url.path == '/api/v2/practice/sessions') {
    _started.add(jsonDecode(req.body));
    body = {
      'sessionId': 's1',
      'items': [
        {
          'position': 1,
          'questionId': 'q1',
          'topicId': 1,
          'stem': 'First question of the paper',
          'options': [
            {'pos': 1, 'body': 'one'},
            {'pos': 2, 'body': 'two'},
          ],
        },
      ],
    };
  }
  return http.Response(
      jsonEncode(body ?? {'error': 'not_found'}), body == null ? 503 : 200);
}

Future<void> _open(WidgetTester tester, Widget home, {double width = 400}) async {
  tester.view.physicalSize = Size(width, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: home));
  await _settle(tester);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

const _bracu = UniversityDetailQuestionBankScreen(
    universityKey: 'bracu',
    universityName: 'BRAC University',
    shortCode: 'BRACU');

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    // The API client keeps the http client it is first created with.
    await http.runWithClient(() => ExamRepository().fetchClosedExams(),
        () => MockClient((req) async => _reply(req)));
  });
  setUp(() {
    _started.clear();
    _pastFails = false;
    CacheService().clear();
  });

  testWidgets('the university page opens on papers that can be practised',
      (tester) async {
    await _open(tester, _bracu);
    expect(find.text('BRACU Test Fall 2024'), findsOneWidget);
    expect(find.text('45 questions · 56 min · -0.25 per wrong answer'),
        findsOneWidget);
    expect(find.text('Your score: 28.5 of 45'), findsOneWidget);
    // Nothing is empty: the tab for sections only shows when there are any.
    expect(find.text('Sections'), findsNothing);
    expect(find.textContaining('in database'), findsNothing);

    await tester.tap(find.text('Practise'));
    await _settle(tester);
    expect(_started, [
      {'mode': 'paper', 'examId': 'p1'}
    ]);
    expect(find.text('First question of the paper'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await _settle(tester);
  });

  testWidgets('one subject of a paper can be practised by itself',
      (tester) async {
    await _open(tester, _bracu);
    expect(find.text('One subject:'), findsOneWidget);
    await tester.tap(find.text('Higher mathematics (20)'));
    await _settle(tester);
    expect(_started, [
      {'mode': 'paper', 'examId': 'p1', 'subjectCode': 'higher_mathematics'}
    ]);
    await tester.pumpWidget(const SizedBox());
    await _settle(tester);
  });

  testWidgets('a past paper shows its printed sections and what is missing',
      (tester) async {
    await _open(
        tester,
        const UniversityDetailQuestionBankScreen(
            universityKey: 'ewu',
            universityName: 'East West University',
            shortCode: 'EWU'));
    expect(find.text('88 of 90 questions'), findsOneWidget);
    expect(find.text('50 questions\nOur copy has only the maths part.'),
        findsOneWidget);
    expect(find.textContaining('min'), findsNothing);
    expect(find.textContaining('negative'), findsNothing);
    expect(find.textContaining('igher mathematics'), findsNothing);
    // Only the paper with two sections offers one of them.
    expect(find.text('One section:'), findsOneWidget);
    await tester.tap(find.text('Mathematics (48)'));
    await _settle(tester);
    expect(_started, [
      {'mode': 'paper', 'examId': 'e1', 'section': 2}
    ]);
    await tester.pumpWidget(const SizedBox());
    await _settle(tester);
  });

  testWidgets('a paper of one subject offers no choice of subject',
      (tester) async {
    await _open(tester, _bracu);
    await tester.tap(find.text('Model tests'));
    await _settle(tester);
    expect(find.text('BRACU Model Test 20'), findsOneWidget);
    expect(find.text('One subject:'), findsNothing);
  });

  testWidgets('model tests: one to start, one that opens later, one to practise',
      (tester) async {
    await _open(tester, _bracu);
    await tester.tap(find.text('Model tests'));
    await _settle(tester);
    expect(find.text('45 questions · 56 min · no negative marks'),
        findsNWidgets(3));
    expect(find.text('Opens ${DhakaTime.label(_current[1]['opens_at'])}'),
        findsOneWidget);
    expect(find.text('Practise'), findsOneWidget);
    // Starting uses the attempt, so it asks first.
    await tester.tap(find.text('Start exam'));
    await _settle(tester);
    expect(find.text('Start this exam now?'), findsOneWidget);
    await tester.tap(find.text('Not yet'));
    await _settle(tester);
    expect(find.byType(UniversityDetailQuestionBankScreen), findsOneWidget);
  });

  testWidgets('the catalogue lists closed papers under the open exams',
      (tester) async {
    await _open(tester, const ModelTestCatalogScreen());
    expect(find.text('To practise (2)'), findsOneWidget);
    expect(find.text('Daily 23 Dec'), findsNothing);
    await tester.ensureVisible(find.text('Past Papers'));
    await tester.tap(find.text('Past Papers'));
    await _settle(tester);
    expect(find.text('To practise (1)'), findsOneWidget);
    expect(find.text('BRACU Test Fall 2024'), findsOneWidget);
  });

  group('past exams on the exam page', () {
    Future<void> show(WidgetTester tester,
        Future<List<Map<String, dynamic>>?> exams,
        {VoidCallback? onRetry, double width = 360}) async {
      await _open(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: PastExamsView(
                pastExamsFuture: exams,
                activeUni: UniversityRoadmapService().getRoadmap('bracu'),
                colors: context.colors,
                onRetry: onRetry ?? () {},
              ),
            ),
          ),
        ),
        width: width,
      );
    }

    testWidgets('its own papers and the daily exams, each with a button',
        (tester) async {
      await show(tester, ExamRepository().fetchPastExamsFor('BRACU'));
      expect(find.textContaining('papers and model tests (2)'), findsOneWidget);
      expect(find.text('Daily exams of the last 30 days (1)'), findsOneWidget);
      expect(find.text('Practise'), findsNWidgets(3));
      // A daily exam has a different paper for everyone: nothing to print.
      expect(find.byTooltip('Print with an answer sheet'), findsNWidgets(2));
    });

    testWidgets('a long list starts short and opens on demand', (tester) async {
      await show(
          tester,
          Future.value([
            for (var i = 0; i < 9; i++) _listed('x$i', 'Paper $i', 'uni_exam')
          ]),
          width: 1200);
      expect(find.text('Practise'), findsNWidgets(5));
      await tester.tap(find.text('Show all 9'));
      await tester.pump();
      expect(find.text('Practise'), findsNWidgets(9));
      expect(find.text('Show all 9'), findsNothing);
    });

    testWidgets('a failed load is not called an empty list', (tester) async {
      _pastFails = true;
      var retried = 0;
      await show(tester, ExamRepository().fetchPastExamsFor('BRACU'),
          onRetry: () => retried++);
      expect(find.textContaining('Couldn’t load the past exams'),
          findsOneWidget);
      await tester.tap(find.text('Try again'));
      expect(retried, 1);
    });
  });
}
