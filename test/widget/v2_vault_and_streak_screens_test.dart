import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:prep404/core/repositories/exam_repository.dart';
import 'package:prep404/features/analytics/presentation/screens/mistake_vault_screen.dart';
import 'package:prep404/features/analytics/presentation/screens/study_streak_detail_screen.dart';
import 'package:prep404/features/dashboard/presentation/screens/main_dashboard_screen.dart';

/// The screens against answers in the shape the v2 services really send.
bool _allReserved = false;

/// What the study-days address answers; null = not available.
List<Map<String, dynamic>>? _studyDays;

String _day(int ago) {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day - ago).toIso8601String().substring(0, 10);
}

Map<String, dynamic> _reply(Uri uri) {
  switch (uri.path) {
    case '/api/v2/me/vault/summary':
      return {
        'totals': {'open': 3, 'resolved': 0},
        'locked': {'questions': 176, 'until': '2027-01-14T14:06:00.000Z'},
        'topics': [
          {'topic_id': 42, 'open': 3, 'wrong': 2, 'skipped': 1, 'resolved': 0},
        ],
      };
    case '/api/v2/me/vault':
      final wrong = uri.queryParameters['kind'] != 'skipped';
      return {
        'items': [
          {
            'question_id': wrong ? 'q1' : 'q2',
            'topic_id': 42,
            'kind': wrong ? 'wrong' : 'skipped',
            'times': 1,
            'last_at': '2026-12-21T09:00:00.000Z',
          },
        ],
      };
    case '/api/v2/questions/review-cards':
      return {
        'cards': [
          if (uri.queryParameters['ids'] == 'q1' && !_allReserved)
            {
              'questionId': 'q1',
              'status': 'ok',
              'version': 1,
              'topicId': 42,
              'stem': 'paint is to brush as',
              'options': [
                {'pos': 1, 'body': 'ink'},
                {'pos': 2, 'body': 'cement'},
              ],
              'correctOption': 2,
              'explanation': 'why',
            }
          else
            {'questionId': 'q2', 'status': 'reserved'},
        ],
      };
    case '/api/v2/curriculum/tree':
      return {
        'tree': [
          {
            'code': 'english',
            'name': 'English',
            'chapters': [
              {
                'topics': [
                  {'id': 42, 'name': 'Analogy', 'approvedQuestions': 9},
                ],
              },
            ],
          },
        ],
      };
    case '/api/v2/me/progress/days' when _studyDays != null:
      return {'days': _studyDays};
    case '/api/v2/me/progress':
      return {
        'xp': 40,
        'streak': {
          'current': 2,
          'longest': 5,
          'freezes': 0,
          'lastActiveDay': '${_day(0)}T00:00:00.000Z',
        },
        'totals': {'attempts': 1, 'answered': 23, 'correct': 9},
        'last7Days': [
          {'day': _day(1), 'questions': 3, 'correct': 1, 'xp': 2},
          {'day': _day(0), 'questions': 5, 'correct': 1, 'xp': 2},
        ],
        'weakestTopics': [],
      };
  }
  return {'error': 'not_found'};
}

Future<void> _open(WidgetTester tester, Widget home) async {
  tester.view.physicalSize = const Size(900, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: home));
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  // The API client keeps the http client it is first created with.
  setUpAll(() => http.runWithClient(
      () => ExamRepository().fetchUserStreakDetails(),
      () => MockClient((req) async {
            final body = _reply(req.url);
            return http.Response(
                jsonEncode(body), body.containsKey('error') ? 404 : 200);
          })));

  testWidgets('the vault lists topics by name and the missed questions',
      (tester) async {
    await _open(tester, const Scaffold(body: MistakeVaultScreen()));
    expect(find.text('Analogy'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('3 to fix'), findsOneWidget);
    expect(find.text('Practise New Questions (3)'), findsOneWidget);
    expect(
        find.text('176 more questions are in an exam that is still open. '
            'The first comes here on 14 Jan, 8:06 PM.'),
        findsOneWidget);

    // Every one is still held back by a running exam: say so.
    _allReserved = true;
    addTearDown(() => _allReserved = false);
    await tester.tap(find.text('Practise New Questions (3)'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('These questions open when the live exam closes.'),
        findsOneWidget);

    await tester.tap(find.textContaining('Mistakes (').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('paint is to brush as', findRichText: true),
        findsWidgets);
    await tester.tap(find.textContaining('Skipped (').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('1 question opens here when the live exam closes'),
        findsOneWidget);
  });

  testWidgets('the streak page shows the server\'s days and no invented boost',
      (tester) async {
    await _open(
        tester, const Scaffold(body: StudyStreakDetailScreen(userId: 'u')));
    expect(find.text('0 Freezes'), findsOneWidget);
    expect(find.textContaining('23 Questions Practiced'), findsOneWidget);
    expect(find.textContaining('1.5x'), findsNothing);
    // Only seven days are known, so no month that looks unstudied.
    expect(find.text('Last 7 days'), findsOneWidget);
    expect(find.byTooltip('Previous month'), findsNothing);
  });

  testWidgets('with the study days known, the streak page has the calendar',
      (tester) async {
    _studyDays = [
      {'day': _day(0), 'questions': 5, 'correct': 1, 'xp': 2},
      {'day': _day(1), 'questions': 3, 'correct': 1, 'xp': 2},
    ];
    addTearDown(() => _studyDays = null);
    await _open(
        tester, const Scaffold(body: StudyStreakDetailScreen(userId: 'u')));
    expect(find.byTooltip('Previous month'), findsOneWidget);
    expect(find.textContaining('studied'), findsOneWidget);
    expect(find.text('Last 7 days'), findsNothing);
  });

  testWidgets('the streak sheet lights today and yesterday, whatever weekday',
      (tester) async {
    await _open(tester,
        const Scaffold(body: StudyStreakModalContent(streakDays: 2)));
    final handle = tester.ensureSemantics();
    await tester.pump();
    expect(find.bySemanticsLabel(RegExp(r', studied$')), findsNWidgets(2));
    expect(find.text('Today'), findsOneWidget);
    expect(find.textContaining('1.5x'), findsNothing);
    expect(find.textContaining('No streak freeze'), findsOneWidget);
    handle.dispose();
  });
}
