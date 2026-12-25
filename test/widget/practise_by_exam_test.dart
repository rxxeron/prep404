// Practice follows the admission test: one choice per test, with its own subjects and rules.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/repositories/admission_exam_repository.dart';
import 'package:prep404/core/repositories/app_bootstrap_repository.dart';
import 'package:prep404/core/repositories/learning_insights_repository.dart';
import 'package:prep404/core/services/cache_service.dart';
import 'package:prep404/features/redesign/presentation/screens/practice_topics_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_v2_api.dart';

Map<String, dynamic> _subject(int id, String code, String name) => {
  'code': code,
  'name': name,
  'chapters': [
    {
      'id': id,
      'name': '$name chapter',
      'topics': [
        {'id': id, 'name': '$name topic', 'approvedQuestions': 40},
      ],
    },
  ],
};

Map<String, dynamic> _exam(
  String code,
  String name,
  String program,
  List<Map<String, dynamic>> sections, {
  List<String> open = const [],
}) => {
  'code': code,
  'name': name,
  'programs': [program],
  'minutes': 105,
  'questions': null,
  'marks': 320,
  'timedSections': false,
  'negativeMark': null,
  'calculator': false,
  'viva': null,
  'note': null,
  'sections': sections,
  'openPoints': open,
  'source': 'Guide',
  'checkedOn': '2026-12-25',
};

final _aust = _exam(
  'aust-eng',
  'AUST Engineering',
  'AUST_cse',
  [
    {
      'name': 'Physics',
      'kind': 'mcq',
      'subjects': ['physics'],
      'marks': 100,
    },
    {
      'name': 'English',
      'kind': 'mcq',
      'subjects': ['english'],
      'marks': 20,
    },
  ],
  open: ['Question counts are not published.'],
);
final _aiub = _exam('aiub-bba', 'AIUB Business', 'AIUB_bba', [
  {
    'name': 'Paragraph',
    'kind': 'written',
    'subjects': ['english'],
    'questions': 1,
  },
  {
    'name': 'General Knowledge',
    'kind': 'mcq',
    'subjects': ['gk'],
    'questions': 10,
  },
]);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    CacheService().clearAccountData();
    AppBootstrapRepository().cacheFallbackUniversities([
      {
        'id': 'aiub',
        'code': 'AIUB',
        'slug': 'aiub',
        'full_name': 'AIUB',
        'programs': [
          {'slug': 'cis', 'name': 'Computer Information Systems'},
        ],
      },
    ]);
  });

  FakeV2Api api({bool rules = true}) => FakeV2Api({
    'GET /api/v2/curriculum/tree': (_) => (
      200,
      {
        'tree': [
          _subject(1, 'physics', 'Physics'),
          _subject(2, 'english', 'English'),
          _subject(3, 'gk', 'General Knowledge'),
          _subject(4, 'biology', 'Biology'),
        ],
      },
    ),
    'GET /api/v2/me/practice-map': (_) => (200, {'nodes': []}),
    if (rules)
      'GET /api/v2/catalog/admission-exams': (_) => (
        200,
        {
          'exams': [_aust, _aiub],
          'unknown': ['AIUB_cis', 'old_id'],
        },
      ),
  });

  Future<void> show(
    WidgetTester tester,
    FakeV2Api client, {
    double width = 360,
    Key? key,
  }) async {
    tester.view.physicalSize = Size(width, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RedesignPracticeTopicsScreen(
            key: key,
            insights: LearningInsightsRepository(client: client),
            exams: AdmissionExamRepository(client: client),
            programs: const ['AUST_cse', 'AIUB_bba', 'AIUB_cis', 'old_id'],
            onStartCustomPractice: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final width in [360.0, 1100.0]) {
    testWidgets('at $width, only the subjects of the chosen exam are shown', (
      tester,
    ) async {
      await show(tester, api(), width: width);
      expect(find.text('Physics'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      expect(find.text('Biology'), findsNothing);
      expect(
        find.text('1 h 45 min · 320 marks · Not fully confirmed'),
        findsOneWidget,
      );

      await tester.tap(find.text('AIUB Business'));
      await tester.pumpAndSettle();
      expect(find.text('General Knowledge'), findsOneWidget);
      // Its only English part is a paragraph to write.
      expect(find.text('English'), findsNothing);

      // The choice is still there the next time Practice opens.
      await show(tester, api(), width: width, key: UniqueKey());
      expect(find.text('General Knowledge'), findsOneWidget);
      expect(find.text('Physics'), findsNothing);

      await tester.tap(find.text('All subjects'));
      await tester.pumpAndSettle();
      expect(find.text('Biology'), findsOneWidget);
      expect(find.text('How the exam works'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the rules open, with what is not certain', (tester) async {
    await show(tester, api());
    await tester.tap(find.text('How the exam works'));
    await tester.pumpAndSettle();
    expect(find.text('100 marks'), findsOneWidget);
    expect(find.text('No calculator.'), findsOneWidget);
    expect(find.text('Question counts are not published.'), findsOneWidget);
    expect(find.text('Source: Guide. Checked 2026-12-25.'), findsOneWidget);
    // A program without a test is named; an old id nobody can read is not.
    expect(
      find.text(
        'Exam pattern not confirmed yet: '
        'AIUB: Computer Information Systems.',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('without the rules every subject is there, as before', (
    tester,
  ) async {
    await show(tester, api(rules: false));
    expect(find.text('YOUR EXAM'), findsNothing);
    for (final s in ['Physics', 'English', 'General Knowledge', 'Biology']) {
      expect(find.text(s), findsOneWidget);
    }
  });

  testWidgets('the last known rules are used without a connection', (
    tester,
  ) async {
    await show(tester, api());
    await show(tester, api(rules: false), key: UniqueKey());
    expect(find.text('AUST Engineering'), findsOneWidget);
    expect(find.text('Biology'), findsNothing);
  });
}
