// "Why you get it wrong": the AI reads, says one cause, new questions fix it.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/repositories/learning_insights_repository.dart';
import 'package:prep404/core/repositories/mistake_check_repository.dart';
import 'package:prep404/features/redesign/learner_refresh.dart';
import 'package:prep404/features/redesign/presentation/widgets/mistake_causes.dart';

import '../support/fake_v2_api.dart';

Map<String, dynamic> _check(String status,
        {List<String> closed = const [], String? fixedAt, int topicId = 7}) =>
    {
      'id': 'c$topicId',
      'topicId': topicId,
      'status': status,
      'mistakes': 3,
      'text': status == 'found'
          ? {'en': 'You leave out friction.', 'bn': 'তুমি ঘর্ষণ বাদ দিচ্ছ।'}
          : null,
      'evidence': status == 'found' ? ['q1', 'q2', 'q3'] : [],
      'closed': closed,
      'fixedAt': fixedAt,
    };

const _tree = {
  'tree': [
    {
      'code': 'physics',
      'name': 'Physics',
      'chapters': [
        {
          'id': 1,
          'name': 'Dynamics',
          'topics': [
            {'id': 7, 'name': 'Newton’s laws', 'approvedQuestions': 40}
          ]
        }
      ]
    }
  ]
};

void main() {
  late List<Map<String, dynamic>> items;
  late FakeV2Api api;
  late List<(List<String>, String)> fixed;
  setUp(() {
    items = [];
    fixed = [];
    api = FakeV2Api({
      'GET /api/v2/ai/mistake-checks': (_) => (200, {'items': items}),
      'GET /api/v2/curriculum/tree': (_) => (200, _tree),
      'POST /api/v2/ai/mistake-checks/c7/not-mine': (_) =>
          (200, {'id': 'c7', 'denied': true}),
    });
  });

  Future<void> open(WidgetTester tester,
      {Set<int>? topics, bool bangla = false}) async {
    await tester.pumpWidget(MaterialApp(
      locale: Locale(bangla ? 'bn' : 'en'),
      supportedLocales: const [Locale('en'), Locale('bn')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Scaffold(
        body: SingleChildScrollView(
          child: MistakeCauses(
            topicIds: topics,
            onFix: (ids, title) => fixed.add((ids, title)),
            repository: MistakeCheckRepository(client: api),
            insights: LearningInsightsRepository(client: api),
          ),
        ),
      ),
    ));
    await tester.pump();
    await tester.pump();
  }

  Future<void> close(WidgetTester tester) =>
      tester.pumpWidget(const SizedBox.shrink());

  testWidgets('it reads, then says the cause and gives new questions',
      (tester) async {
    items = [_check('waiting')];
    await open(tester);
    expect(find.text('Newton’s laws'), findsOneWidget);
    expect(find.textContaining('is reading your 3 mistakes', findRichText: true),
        findsOneWidget);
    expect(find.textContaining('Fix it'), findsNothing);

    items = [_check('found', closed: ['q2'])];
    await tester.pump(MistakeCauses.every);
    await tester.pump();
    expect(find.text('You leave out friction.'), findsOneWidget);
    expect(find.text('1 of 3 fixed'), findsOneWidget);
    await tester.tap(find.text('Fix it: 2 new questions'));
    expect(fixed.single.$1, ['q1', 'q3']);
    expect(fixed.single.$2, 'Newton’s laws');

    final asked = api.of('GET', '/api/v2/ai/mistake-checks').length;
    await tester.pump(MistakeCauses.every * 3);
    expect(api.of('GET', '/api/v2/ai/mistake-checks').length, asked,
        reason: 'nothing more to wait for');
    await close(tester);
  });

  testWidgets('no clear cause, another topic or no answer: nothing is shown',
      (tester) async {
    items = [_check('unsure')];
    await open(tester);
    expect(find.byType(AiTag), findsNothing);
    await close(tester);

    items = [_check('found')];
    await open(tester, topics: {9});
    expect(find.byType(AiTag), findsNothing);
    await close(tester);

    api.routes.remove('GET /api/v2/ai/mistake-checks');
    await open(tester);
    expect(find.byType(AiTag), findsNothing);
    await close(tester);
  });

  testWidgets('a page after a practice waits for a check that comes later',
      (tester) async {
    await open(tester, topics: {7});
    expect(find.byType(AiTag), findsNothing);
    items = [_check('waiting')];
    await tester.pump(MistakeCauses.every);
    await tester.pump();
    await tester.pump();
    expect(find.byType(AiTag), findsOneWidget);
    await close(tester);
  });

  testWidgets('not my problem takes it away; a fixed one says so',
      (tester) async {
    items = [_check('found')];
    await open(tester);
    await tester.tap(find.text('This is not my problem'));
    await tester.pump();
    await tester.pump();
    expect(find.byType(AiTag), findsNothing);
    expect(api.of('POST', '/api/v2/ai/mistake-checks/c7/not-mine').length, 1);
    await close(tester);

    items = [
      _check('found',
          closed: ['q1', 'q2', 'q3'],
          fixedAt: DateTime.now().toUtc().toIso8601String())
    ];
    await open(tester);
    expect(find.text('Fixed. You got new questions on it right.'),
        findsOneWidget);
    expect(find.textContaining('Fix it'), findsNothing);
    await close(tester);
  });

  testWidgets('an answer that was on its way neither brings back nor hides',
      (tester) async {
    items = [_check('found')];
    await open(tester);
    final slow = Completer<void>();
    api.holds['GET /api/v2/ai/mistake-checks'] = [slow];
    LearnerRefresh.markChanged();
    LearnerRefresh.flush();
    await tester.pump();
    await tester.tap(find.text('This is not my problem'));
    await tester.pump();
    await tester.pump();
    // asked again while the first answer is still on its way
    items = [_check('found', topicId: 8)];
    LearnerRefresh.markChanged();
    LearnerRefresh.flush();
    slow.complete();
    for (var i = 0; i < 6; i++) {
      await tester.pump();
    }
    expect(find.text('Newton’s laws'), findsNothing);
    expect(find.text('This topic'), findsOneWidget);
    await close(tester);
  });

  testWidgets('it fits a small phone with large text, in Bangla too',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    items = [_check('found', closed: ['q1'])];
    await open(tester);
    expect(tester.takeException(), isNull);
    await close(tester);
    await open(tester, bangla: true);
    expect(find.text('তুমি ঘর্ষণ বাদ দিচ্ছ।'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await close(tester);
  });
}
