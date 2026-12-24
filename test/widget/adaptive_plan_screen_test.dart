import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/models/university_target.dart';
import 'package:prep404/core/models/user_profile.dart';
import 'package:prep404/core/repositories/app_bootstrap_repository.dart';
import 'package:prep404/core/repositories/learning_insights_repository.dart';
import 'package:prep404/core/repositories/plan_repository.dart';
import 'package:prep404/core/repositories/v2_redesign_repository.dart';
import 'package:prep404/core/widgets/redesign_components.dart';
import 'package:prep404/core/utils/dhaka_time.dart';
import 'package:prep404/features/redesign/adaptive_plan.dart';
import 'package:prep404/features/redesign/presentation/screens/adaptive_plan_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_v2_api.dart';

CurriculumTopic _topic(int id, String subject) => CurriculumTopic(
    id: id,
    name: 'Topic $id',
    nameBn: '',
    subjectCode: subject.toLowerCase(),
    subjectName: subject,
    questions: 20);

Map<String, dynamic> _node(int id, int seen, double mastery, String level) => {
      'topicId': id,
      'seen': seen,
      'correct': 1,
      'mastery': mastery,
      'level': level,
      'openMistakes': 1,
    };

Map<int, TopicPractice> _practice(List<Map<String, dynamic>> nodes) => {
      for (final n in nodes) n['topicId'] as int: TopicPractice.fromJson(n),
    };

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('buildAdaptivePlan', () {
    final topics = [
      _topic(1, 'Biology'),
      _topic(2, 'Biology'),
      _topic(3, 'Physics'),
      _topic(4, 'Physics'),
      _topic(5, 'Biology'),
      _topic(6, 'Physics'),
    ];
    final practice = _practice([
      _node(1, 5, 0.05, 'weak'),
      _node(2, 5, 0.90, 'mastered'),
      _node(3, 5, 0.30, 'weak'),
      _node(4, 5, 0.20, 'weak'),
    ]);

    test('reviews, next step, weakest exam topics, then one new topic', () {
      final steps = buildAdaptivePlan(
        today: TodaySnapshot.fromJson(today(topicId: 2, reason: 'mixed')),
        topics: topics,
        practice: practice,
        examSections: const ['Physics & Chemistry'],
      );
      expect([
        for (final s in steps) (s.kind, s.topic?.id)
      ], [
        (PlanStepKind.review, null),
        (PlanStepKind.nextStep, 2),
        // Physics is in the target exam, so it beats the weaker biology topic.
        (PlanStepKind.weakTopic, 4),
        (PlanStepKind.weakTopic, 3),
        (PlanStepKind.newTopic, 6),
      ]);
    });

    test('never repeats the server\'s topic', () {
      final steps = buildAdaptivePlan(
        today: TodaySnapshot.fromJson(today(topicId: 4)),
        topics: topics,
        practice: practice,
      );
      expect(steps.where((s) => s.topic?.id == 4), hasLength(1));
    });

    test('guesses nothing when practice is unknown', () {
      final steps = buildAdaptivePlan(
          today: TodaySnapshot.fromJson(today()),
          topics: topics,
          practice: null);
      expect([for (final s in steps) s.kind],
          [PlanStepKind.review, PlanStepKind.nextStep]);
    });

    test('the first day is only the check-in', () {
      final json = today(topicId: null, reason: 'getting_started');
      json['review'] = {'due': 0, 'minutes': 0};
      final steps = buildAdaptivePlan(
          today: TodaySnapshot.fromJson(json),
          topics: topics,
          practice: const {});
      expect([for (final s in steps) s.kind], [PlanStepKind.nextStep]);
    });
  });

  Future<List<String>> pump(WidgetTester tester, FakeV2Api api,
      {UserProfile? profile, double textScale = 1}) async {
    tester.view.physicalSize = const Size(390, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final opened = <String>[];
    await tester.pumpWidget(MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(
            size: const Size(390, 3000),
            textScaler: TextScaler.linear(textScale)),
        child: Scaffold(
          body: AdaptivePlanScreen(
            profile: profile,
            repository: V2RedesignRepository(client: api),
            insights: LearningInsightsRepository(client: api),
            plans: PlanRepository(client: api),
            onOpenStartTest: () async => opened.add('start test'),
            onStartNextStep: (s) async => opened.add('next ${s.topicId}'),
            onStartTopic: (t) => opened.add('topic ${t.name}'),
            onOpenReview: () => opened.add('review'),
            onOpenUniversity: (u) => opened.add('uni ${u.code}'),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    return opened;
  }

  testWidgets('milestones stand in the server\'s order, each with its reason',
      (tester) async {
    final api = learnerApi();
    api.routes['GET /api/v2/me/plan'] = (_) => (
          200,
          {
            'plan': {
              'blueprintCode': 'bracu-cse-eng',
              'name': 'BRACU Engineering',
              'institutionCode': 'BRACU',
              'target': 0.7,
              'subjects': [
                {'subjectCode': 'physics', 'asked': 4, 'right': 1, 'share': 0.3, 'level': 'far'}
              ],
              'milestones': [
                {'place': 1, 'topicId': 21, 'subjectCode': 'chemistry', 'share': 0.3, 'state': 'building', 'movedFrom': 2, 'reason': {'en': 'Moved up from 2 to 1.', 'bn': 'উঠেছে'}},
                {'place': 2, 'topicId': 11, 'subjectCode': 'physics', 'share': 0.4, 'state': 'to_do', 'movedFrom': null, 'reason': {'en': 'It carries about 9% of the marks.', 'bn': 'নম্বর'}},
              ],
              'later': 5,
            }
          }
        );
    final opened = await pump(tester, api);
    expect(find.text('MILESTONES FOR BRACU ENGINEERING'), findsOneWidget);
    expect(find.text('Moved up from 2 to 1.'), findsOneWidget);
    expect(
        tester.getTopLeft(find.text('Moved up from 2 to 1.')).dy,
        lessThan(tester
            .getTopLeft(find.text('It carries about 9% of the marks.'))
            .dy));
    expect(find.text('5 more topics come after these.'), findsOneWidget);
    await tester.tap(find.text('Moved up from 2 to 1.'));
    expect(opened, ['topic Chemical bonds']);
  });

  testWidgets('a test paused half way is shown as half done', (tester) async {
    Map<String, dynamic> test(int answered, {bool open = true}) => {
          'test': {
            'testId': 't1',
            'questions': 16,
            'answered': answered,
            if (open)
              'question': {
                'position': answered + 1,
                'subjectCode': 'physics',
                'stem': 'Next?',
                'options': [
                  {'pos': 1, 'body': 'First'}
                ],
              },
          }
        };
    final api = learnerApi();
    var plan = <String, dynamic>{
      'plan': {
        'blueprintCode': 'bracu-cse-eng',
        'name': 'BRACU Engineering',
        'target': 0.7,
        'subjects': [],
        'milestones': [],
        'later': 0,
      }
    };
    api.routes['GET /api/v2/me/plan'] = (_) => (200, plan);
    api.routes['GET /api/v2/start-test'] = (_) => (200, test(16, open: false));
    final opened = await pump(tester, api);
    final again = find.text('Take the starting test again');
    expect(again, findsOneWidget);
    // Eight questions later the learner pauses and is back on this page.
    api.routes['GET /api/v2/start-test'] = (_) => (200, test(8));
    await tester.tap(again);
    await tester.pumpAndSettle();
    expect(opened, ['start test']);
    expect(find.text('Go on with the starting test: 8 of 16 done'),
        findsOneWidget);
    expect(again, findsNothing);
  });

  testWidgets('each step opens what it names', (tester) async {
    final opened = await pump(tester, learnerApi());
    await tester.tap(find.text('Review 2 cards'));
    await tester.tap(find.text('Vectors').first);
    await tester.tap(find.text('Chemical bonds').first);
    expect(opened, ['review', 'next 11', 'topic Chemical bonds']);
    expect(find.text('5 of 20 min'), findsOneWidget);
    expect(find.text('Step 1 · 1 min'), findsOneWidget);
  });

  testWidgets('steps are blocks side by side, and stack for large text',
      (tester) async {
    Offset at(String t) => tester.getTopLeft(find.text(t).first);
    await pump(tester, learnerApi());
    expect(at('Vectors').dy, at('Review 2 cards').dy);
    expect(at('Vectors').dx, greaterThan(at('Review 2 cards').dx));
    await tester.pumpWidget(const SizedBox.shrink());
    await pump(tester, learnerApi(), textScale: 2);
    expect(at('Vectors').dy, greaterThan(at('Review 2 cards').dy));
    expect(tester.takeException(), isNull);
  });

  testWidgets('no announced date is said plainly, not invented',
      (tester) async {
    await pump(tester, learnerApi());
    expect(find.text('No date announced yet'), findsOneWidget);
  });

  testWidgets('counts down to the nearest published exam of the targets',
      (tester) async {
    final now = DhakaTime.now();
    Map<String, dynamic> uni(String code, int? days) => {
          'id': code.toLowerCase(),
          'code': code,
          'name': '$code University',
          'admissionCycles': [
            if (days != null)
              {
                'id': code,
                'examDate': DateTime(now.year, now.month, now.day + days)
                    .toIso8601String(),
                'examTime': '10:00 AM',
              }
          ],
        };
    AppBootstrapRepository().cacheFallbackUniversities(
        [uni('FAR', 40), uni('NEAR', 9), uni('NONE', null)]);
    final opened = await pump(tester, learnerApi(),
        profile: const UserProfile(
          id: '1',
          name: 'L',
          phone: '',
          medium: StudentMedium.bangla,
          academicBatch: '',
          institutionName: '',
          targetSelections: {'far': [], 'near': [], 'none': []},
        ));
    expect(find.text('NEAR ADMISSION TEST'), findsOneWidget);
    expect(find.text('9 days'), findsOneWidget);
    expect(find.textContaining('· 40 days'), findsOneWidget);
    expect(find.text('Date not announced'), findsOneWidget);
    await tester.tap(find.text('FAR').last);
    expect(opened, ['uni FAR']);
  });

  testWidgets('a failed load offers a retry that works', (tester) async {
    final api = FakeV2Api();
    await pump(tester, api);
    expect(find.text('Couldn’t load your plan'), findsOneWidget);
    api.routes.addAll(learnerApi().routes);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.byType(RedesignBlock), findsWidgets);
    expect(find.text('Review 2 cards'), findsOneWidget);
  });
}
