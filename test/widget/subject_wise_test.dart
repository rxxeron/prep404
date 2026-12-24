import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/repositories/learning_insights_repository.dart';
import 'package:prep404/features/question_bank/presentation/screens/question_bank_screen.dart';
import 'package:prep404/features/question_bank/presentation/screens/subject_chapter_directory_screen.dart';
import 'package:prep404/features/redesign/learner_refresh.dart';
import 'package:prep404/features/redesign/presentation/widgets/subject_chapters.dart';

import '../support/fake_v2_api.dart';

Map<String, Object?> _topic(int id, String name, int questions,
        [String bn = '']) =>
    {'id': id, 'name': name, 'nameBn': bn, 'approvedQuestions': questions};

final _tree = {
  'tree': [
    {
      'id': 1,
      'code': 'english',
      'name': 'English',
      'chapters': [
        {
          'id': 11,
          'name': 'Grammar',
          'topics': [_topic(9, 'Tense', 50)]
        }
      ]
    },
    {
      'id': 4,
      'code': 'physics',
      'name': 'Physics',
      'chapters': [
        {
          'id': 41,
          'name': 'Physical World and Measurement',
          'nameBn': 'ভৌত জগৎ ও পরিমাপ',
          'paper': 1,
          'topics': [
            _topic(1, 'Units & Dimensions', 120, 'একক ও মাত্রা'),
            _topic(2, 'Error Analysis', 12),
            _topic(7, 'Nothing here yet', 0),
          ]
        },
        {
          'id': 42,
          'name': 'Vectors',
          'nameBn': 'ভেক্টর',
          'paper': 1,
          'topics': [_topic(3, 'Dot Product', 30)]
        },
      ]
    },
  ]
};

FakeV2Api _api() => FakeV2Api({
      'GET /api/v2/curriculum/tree': (_) => (200, _tree),
      'GET /api/v2/me/practice-map': (_) => (200, {'nodes': []}),
    });

/// The page keeps small animations running, so it never settles by itself.
Future<void> _wait(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
}

Future<void> _open(WidgetTester tester, Widget page,
    [Size size = const Size(400, 1800)]) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: page));
  await _wait(tester);
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text).hitTestable().first);
  await _wait(tester);
}

void main() {
  testWidgets('Subject-wise leads from a subject to a chapter to its questions',
      (tester) async {
    final api = _api();
    await _open(tester,
        QuestionBankScreen(insights: LearningInsightsRepository(client: api)));
    await _tap(tester, 'Subject-wise');

    expect(find.text('2 Available'), findsOneWidget);
    expect(find.text('2 chapters · 3 topics'), findsOneWidget);
    expect(find.text('162 questions'), findsOneWidget);
    expect(find.text('1 chapter · 1 topic'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Physics')).dx,
        lessThan(tester.getTopLeft(find.text('English')).dx),
        reason: 'the same order as on Practice');

    await _tap(tester, 'Physics');
    expect(find.byType(SubjectChapterDirectoryScreen), findsOneWidget);
    expect(find.text('Physical World and Measurement'), findsOneWidget);
    expect(find.text('Vectors'), findsOneWidget);
    expect(find.text('Nothing here yet'), findsNothing);
    expect(find.text('Grammar'), findsNothing);

    await _tap(tester, 'Dot Product');
    expect(api.of('POST', '/api/v2/practice/sessions').last.body,
        {'mode': 'topic', 'topicId': 3, 'size': 10});
  });

  testWidgets('a whole chapter can be practised', (tester) async {
    final api = _api();
    await _open(
        tester,
        SubjectChapterDirectoryScreen(
            subjectCode: 'physics',
            insights: LearningInsightsRepository(client: api)));
    await _tap(tester, 'Practice chapter');
    expect(api.of('POST', '/api/v2/practice/sessions').last.body, {
      'mode': 'mixed',
      'topicIds': [1, 2],
      'size': 15,
    });
  });

  testWidgets('a chapter or topic, in Bangla too, finds its subject',
      (tester) async {
    await _open(
        tester,
        QuestionBankScreen(
            insights: LearningInsightsRepository(client: _api())));
    await _tap(tester, 'Subject-wise');
    await tester.enterText(find.byType(TextField), 'ভেক্টর');
    await _wait(tester);
    expect(find.text('1 Available'), findsOneWidget);
    await _tap(tester, 'Physics');
    expect(find.text('Vectors'), findsOneWidget);
    expect(find.text('Physical World and Measurement'), findsNothing,
        reason: 'the subject opens with the chapter already found');

    await tester.enterText(find.byType(TextField), 'zzz');
    await _wait(tester);
    expect(find.text('No chapter or topic matches “zzz”.'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear search'));
    await _wait(tester);
    expect(find.text('Physical World and Measurement'), findsOneWidget);
  });

  testWidgets('a failed request is not called an empty list', (tester) async {
    final api = FakeV2Api();
    await _open(tester,
        QuestionBankScreen(insights: LearningInsightsRepository(client: api)));
    await _tap(tester, 'Subject-wise');
    expect(find.text('Couldn’t load the subjects'), findsOneWidget);
    expect(find.text('No matching items found'), findsNothing);
    expect(find.textContaining('Available'), findsNothing);

    api.routes['GET /api/v2/curriculum/tree'] = (_) => (200, _tree);
    await _tap(tester, 'Try again');
    expect(find.text('Physics'), findsOneWidget);
  });

  testWidgets('a search with the subject in it opens on the chapter',
      (tester) async {
    await _open(
        tester,
        QuestionBankScreen(
            insights: LearningInsightsRepository(client: _api())));
    await _tap(tester, 'Subject-wise');
    await tester.enterText(find.byType(TextField), 'Physics Vectors');
    await _wait(tester);
    await _tap(tester, 'Physics');
    expect(find.text('Vectors'), findsWidgets);
    expect(find.text('Dot Product'), findsOneWidget);
    expect(find.text('Physical World and Measurement'), findsNothing);
  });

  testWidgets('picked topics are all practised, whatever is searched later',
      (tester) async {
    final api = _api();
    await _open(
        tester,
        SubjectChapterDirectoryScreen(
            subjectCode: 'physics',
            insights: LearningInsightsRepository(client: api)));
    await _tap(tester, 'Custom Practice');
    await _tap(tester, 'Units & Dimensions');
    await _tap(tester, 'Error Analysis');
    await tester.enterText(find.byType(TextField), 'Error');
    await _wait(tester);
    expect(find.text('2 of 20 topics selected'), findsOneWidget);
    await _tap(tester, 'Start Practice (20 Qs)');
    expect(
        (api.of('POST', '/api/v2/practice/sessions').last.body
            as Map)['topicIds'],
        [1, 2]);
  });

  testWidgets('a failed refresh keeps the chapters and says so',
      (tester) async {
    final api = _api();
    await _open(
        tester,
        SubjectChapterDirectoryScreen(
            subjectCode: 'physics',
            insights: LearningInsightsRepository(client: api)));
    api.routes.clear();
    await tester.fling(find.text('Vectors'), const Offset(0, 500), 1500);
    await _wait(tester);
    expect(find.text('Vectors'), findsOneWidget);
    expect(find.textContaining('Couldn’t refresh'), findsOneWidget);
  });

  testWidgets('an older answer never replaces a newer one', (tester) async {
    final api = _api();
    Map<String, Object?> seen(int n) => {
          'nodes': [
            {'topicId': 3, 'seen': n, 'correct': n, 'mastery': 1.0}
          ]
        };
    api.routes['GET /api/v2/me/practice-map'] = (_) => (200, seen(1));
    final slow = Completer<void>();
    api.holds['GET /api/v2/me/practice-map'] = [slow];
    await _open(
        tester,
        SubjectChapterDirectoryScreen(
            subjectCode: 'physics',
            insights: LearningInsightsRepository(client: api)));
    api.routes['GET /api/v2/me/practice-map'] = (_) => (200, seen(9));
    LearnerRefresh.revision.value++;
    await _wait(tester);
    SubjectChapters page() => tester.widget(find.byType(SubjectChapters));
    expect(page().practice![3]!.seen, 9);
    slow.complete();
    await _wait(tester);
    expect(page().practice![3]!.seen, 9);
  });
}
