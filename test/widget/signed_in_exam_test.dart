import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:prep404/core/models/question.dart';
import 'package:prep404/core/repositories/exam_repository.dart';
import 'package:prep404/core/services/cache_service.dart';
import 'package:prep404/core/services/offline_storage_service.dart';
import 'package:prep404/core/services/supabase_service.dart';
import 'package:prep404/features/analytics/data/models/exam_history_item.dart';
import 'package:prep404/features/analytics/presentation/screens/exam_history_screen.dart';
import 'package:prep404/features/analytics/presentation/screens/exam_script_review_screen.dart';
import 'package:prep404/core/utils/dhaka_time.dart';
import 'package:prep404/features/exam/presentation/screens/live_model_test_screen.dart';
import 'package:prep404/features/exam/presentation/screens/model_test_catalog_screen.dart';
import 'package:prep404/features/exam/presentation/widgets/exam_dialogs.dart';
import 'package:prep404/features/exam/presentation/widgets/exam_timer_pill.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A signed-in learner's exam against a server that is slow or says no.
const _attempt = '11111111-1111-4111-8111-111111111111';
const _q1 = '22222222-2222-4222-8222-222222222222';

FutureOr<http.Response> Function(http.Request req) _server =
    (_) => _json({'error': 'not_found'}, 404);

http.Response _json(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status);

String _token(String id) {
  String part(Object o) =>
      base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
  final exp = DateTime.now().add(const Duration(days: 1));
  return '${part({'alg': 'HS256', 'typ': 'JWT'})}.'
      '${part({'sub': id, 'exp': exp.millisecondsSinceEpoch ~/ 1000})}.c2ln';
}

Future<void> _signIn(String id) =>
    SupabaseService().client.auth.recoverSession(jsonEncode({
          'access_token': _token(id),
          'refresh_token': 'r',
          'token_type': 'bearer',
          'expires_in': 86400,
          'user': {
            'id': id,
            'aud': 'authenticated',
            'created_at': '2026-01-01T00:00:00Z',
            'app_metadata': <String, dynamic>{},
            'user_metadata': <String, dynamic>{},
          },
        }));

Map<String, dynamic> _started({Duration left = const Duration(minutes: 30)}) =>
    {
      'attemptId': _attempt,
      'deadlineAt': DateTime.now().add(left).toUtc().toIso8601String(),
      'exam': {'id': 'e1', 'title': 'Sprint', 'durationMinutes': 30},
      'items': [
        {
          'questionId': _q1,
          'id': _q1,
          'stem': 'paint is to brush as',
          'options': [
            {'pos': 1, 'body': 'ink'},
            {'pos': 2, 'body': 'cement'},
          ],
        },
      ],
    };

Map<String, dynamic> _graded() => {
      'attemptId': _attempt,
      'status': 'graded',
      'isRanked': true,
      'score': 1,
      'correct': 1,
      'wrong': 0,
      'skipped': 0,
      'rank': 3,
      'reviewAvailableAt': '2030-12-21T16:00:00.000Z',
    };

Future<void> _open(WidgetTester tester, Widget home) async {
  tester.view.physicalSize = const Size(900, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(child: MaterialApp(home: home)));
  await _settle(tester);
}

Future<void> _settle(WidgetTester tester, [int seconds = 1]) async {
  for (var i = 0; i < seconds * 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _submit(WidgetTester tester) async {
  await tester.tap(find.text('Submit Exam'));
  await _settle(tester);
  await tester.tap(find.text('Confirm & Submit'));
}

Widget _exam(String slug, {bool practice = false, List<Question>? questions}) =>
    LiveModelTestScreen(
      slug: slug,
      isPracticeMode: practice,
      initialQuestions: questions,
      startInFocusMode: true,
      onExit: () {},
    );

String _clock(WidgetTester tester) => tester
    .widget<Text>(find.descendant(
        of: find.byType(ExamTimerPill), matching: find.byType(Text)))
    .data!;

/// The countdown reads the real clock, which fake time does not move.
Future<void> _expectClockRuns(WidgetTester tester) async {
  final before = _clock(tester);
  sleep(const Duration(milliseconds: 1200));
  await _settle(tester, 2);
  expect(_clock(tester), isNot(before));
}

Future<void> _leave(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await _settle(tester, 6);
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    dotenv.loadFromString(
        envString: 'SUPABASE_URL=http://auth.test\nSUPABASE_ANON_KEY=test\n'
            'API_HOST=http://api.test');
    await http.runWithClient(() async {
      await SupabaseService().initialize();
      await _signIn('u1');
      // The API client keeps the http client it is first created with.
      await ExamRepository().fetchVaultQuestionIds();
    }, () => MockClient((req) async => _server(req)));
    expect(SupabaseService().currentUser?.id, 'u1');
  });

  Map<String, dynamic> listed(String slug, String title, Duration opensIn) {
    final opens = DateTime.now().toUtc().add(opensIn);
    return {
      'id': 'id-$slug',
      'slug': slug,
      'title': title,
      'state': 'live',
      'institution_code': 'AUST',
      'category_slug': 'model_test',
      'opens_at': opens.toIso8601String(),
      'closes_at': opens.add(const Duration(days: 2)).toIso8601String(),
      'questionCount': 60,
      'durationMinutes': 45,
      'negativeMark': 0.25,
    };
  }

  testWidgets('an exam that has not started says when it opens',
      (tester) => http.runWithClient(() async {
            final exam = listed('later', 'Later', const Duration(hours: 30));
            _server = (req) => req.url.path.endsWith('/attempts')
                ? _json({'error': 'exam_not_open'}, 409)
                : _json({
                    'exams': [exam]
                  });
            await _open(tester, _exam('later'));
            await _settle(tester, 2);
            expect(
                find.textContaining(
                    'opens on ${DhakaTime.label(exam['opens_at'])}'),
                findsOneWidget);
            await _leave(tester);
          }, () => MockClient((req) async => _server(req))));

  testWidgets('the catalog shows the server\'s own numbers and start times',
      (tester) => http.runWithClient(() async {
            final later =
                listed('later', 'Later paper', const Duration(hours: 30));
            var starts = 0;
            _server = (req) {
              if (req.url.path.endsWith('/attempts')) starts++;
              return _json({
                'exams': [
                  listed('now', 'Open paper', const Duration(hours: -1)),
                  later,
                ]
              });
            };
            await _open(tester, const ModelTestCatalogScreen());
            await _settle(tester, 2);
            expect(find.text('60 questions • 45 min • -0.25 per wrong answer'),
                findsNWidgets(2));
            expect(find.text('LIVE NOW'), findsOneWidget);
            expect(find.text('Opens ${DhakaTime.label(later['opens_at'])}'),
                findsOneWidget);
            expect(find.textContaining('Registered'), findsNothing);
            await tester.tap(find.text('Start exam'));
            await _settle(tester);
            expect(find.text('Start this exam now?'), findsOneWidget);
            await tester.tap(find.text('Not yet'));
            await _settle(tester);
            expect(starts, 0);
            await _leave(tester);
          }, () => MockClient((req) async => _server(req))));

  testWidgets('an exam in the open catalog becomes startable when it opens',
      (tester) => http.runWithClient(() async {
            final soon = listed('soon', 'Soon', const Duration(seconds: 4));
            _server = (_) => _json({
                  'exams': [soon]
                });
            await _open(tester, const ModelTestCatalogScreen());
            expect(find.text('Start exam'), findsNothing);
            await tester.runAsync(
                () => Future<void>.delayed(const Duration(seconds: 4)));
            await _settle(tester, 6);
            expect(find.text('Start exam'), findsOneWidget);
            await _leave(tester);
          }, () => MockClient((req) async => _server(req))));

  testWidgets('an exam that closes while the catalog is open leaves the list',
      (tester) => http.runWithClient(() async {
            final ending = listed(
                'ending', 'Ending paper', const Duration(days: -2, seconds: 4));
            _server = (_) => _json({
                  'exams': [ending]
                });
            await _open(tester, const ModelTestCatalogScreen());
            expect(find.text('Start exam'), findsOneWidget);
            await tester.runAsync(
                () => Future<void>.delayed(const Duration(seconds: 4)));
            await _settle(tester, 6);
            expect(find.text('Ending paper'), findsNothing);
            expect(find.text('Upcoming'), findsNothing);
            expect(find.textContaining('No exams are open'), findsOneWidget);
            await _leave(tester);
          }, () => MockClient((req) async => _server(req))));

  testWidgets('leaving an exam tells the truth about saved answers',
      (tester) async {
    await _open(tester,
        ExamQuitConfirmDialog(onQuit: () {}, answersAreSaved: true));
    expect(find.textContaining('Your answers are saved'), findsOneWidget);
    await _open(
        tester,
        ExamQuitConfirmDialog(
            onQuit: () {}, answersAreSaved: true, hasUnsavedAnswers: true));
    expect(find.textContaining('not saved yet'), findsOneWidget);
    expect(find.textContaining('Your answers are saved'), findsNothing);
    await _open(tester, ExamQuitConfirmDialog(onQuit: () {}));
    expect(find.textContaining('will not be saved'), findsOneWidget);
  });

  testWidgets('a hint is offered in practice, never in an exam that counts',
      (tester) async {
    _server = (req) => req.url.path.endsWith('/attempts')
        ? _json(_started(), 201)
        : _json({}, 404);
    await _open(tester, _exam('counts'));
    expect(find.textContaining('paint is to brush', findRichText: true),
        findsWidgets);
    expect(find.text('Hint'), findsNothing);
    await _leave(tester);
    await _open(tester, _exam('practice', practice: true, questions: const [
      Question(
        id: 'p1',
        subjectId: 'english',
        topicId: '1',
        text: 'paint is to brush as',
        options: [
          QuestionOption(id: '1', text: 'ink'),
          QuestionOption(id: '2', text: 'cement'),
        ],
        correctOptionId: '',
        explanation: '',
      ),
    ]));
    expect(find.text('Hint'), findsOneWidget);
    await _leave(tester);
  });

  testWidgets('accepted answers are locked while marking takes long',
      (tester) async {
    var graded = false;
    final sent = <String>[];
    _server = (req) {
      if (req.url.path.endsWith('/attempts')) return _json(_started(), 201);
      if (req.url.path.endsWith('/submit')) {
        sent.add(req.body);
        return _json({'attemptId': _attempt, 'status': 'grading'}, 202);
      }
      if (req.url.path == '/api/v2/attempts/$_attempt') {
        return _json(graded ? _graded() : {'status': 'submitted'});
      }
      return _json({}, 404);
    };
    await _open(tester, _exam('slow-marking'));
    await tester.tap(find.textContaining('cement', findRichText: true).first);
    await _submit(tester);
    await _settle(tester, 14);

    expect(find.text('Your answers are in'), findsOneWidget);
    expect(find.text('Submit Exam'), findsNothing);
    expect(
        find.textContaining('cement', findRichText: true), findsNothing);
    expect(ExamRepository().hasUsedAttempt('slow-marking'), isTrue);

    graded = true;
    sleep(const Duration(milliseconds: 1200));
    await tester.tap(find.text('See my result'));
    await _settle(tester, 2);
    expect(find.text('#3'), findsOneWidget);
    expect(sent, hasLength(2));
    expect(sent[1], sent[0]);
    await _leave(tester);
  });

  testWidgets('a refused submission goes on with the clock and stays editable',
      (tester) async {
    _server = (req) => req.url.path.endsWith('/attempts')
        ? _json(_started(), 201)
        : _json({'error': 'attempt_busy'}, 400);
    await _open(tester, _exam('refused'));
    await _submit(tester);
    await _settle(tester, 2);
    expect(find.text('Retry'), findsOneWidget);
    expect(find.text('Submit Exam'), findsOneWidget);
    await _expectClockRuns(tester);
    await _leave(tester);
  });

  testWidgets('practice that could not be marked goes on with the clock',
      (tester) async {
    _server = (_) => _json({'error': 'nope'}, 400);
    await _open(
        tester,
        _exam('practice', practice: true, questions: const [
          Question(
            id: 'p1',
            subjectId: 'english',
            topicId: '1',
            text: 'paint is to brush as',
            options: [
              QuestionOption(id: '1', text: 'ink'),
              QuestionOption(id: '2', text: 'cement'),
            ],
            correctOptionId: '',
            explanation: '',
          ),
        ]));
    await _submit(tester);
    await _settle(tester, 2);
    expect(find.text('Retry'), findsOneWidget);
    await _expectClockRuns(tester);
    await _leave(tester);
  });

  testWidgets('an earlier submission shows as such, not with today\'s picks',
      (tester) async {
    _server = (req) {
      if (req.url.path.endsWith('/attempts')) return _json(_started(), 201);
      if (req.url.path.endsWith('/submit')) {
        return _json({'error': 'already_submitted'}, 409);
      }
      if (req.url.path == '/api/v2/attempts/$_attempt') return _json(_graded());
      return _json({}, 404);
    };
    await _open(tester, _exam('earlier'));
    await tester.tap(find.textContaining('cement', findRichText: true).first);
    await _submit(tester);
    await _settle(tester, 2);
    expect(find.textContaining('The earlier submission counts'), findsOneWidget);
    expect(find.textContaining('Time Taken'), findsNothing);
    final script = CacheService()
        .loadExamScripts()
        .firstWhere((s) => s['examSlug'] == 'earlier');
    expect(script['userAnswers'], isEmpty);
    await _leave(tester);
  });

  testWidgets('a slow older load does not replace newer history',
      (tester) async {
    final slow = Completer<http.Response>();
    var loads = 0;
    http.Response rows(String title) => _json({
          'items': [
            {
              'attemptId': title,
              'title': title,
              'score': 1,
              'maxScore': 5,
              'correct': 1,
              'wrong': 0,
              'skipped': 4,
              'ranked': true,
              'gradedAt': '2026-12-21T10:00:00.000Z',
            },
          ],
        });
    _server = (req) {
      if (!req.url.path.endsWith('/submissions')) return _json({}, 404);
      if (++loads == 1) return slow.future;
      return rows('Newer exam');
    };
    await _open(
        tester, Scaffold(body: ExamHistoryScreen(onPracticeMistakes: () {})));
    CacheService().examScriptsRevision.value++;
    await _settle(tester);
    await tester.tap(find.text('Exam Scripts'));
    await _settle(tester);
    expect(find.text('Newer exam'), findsWidgets);
    slow.complete(rows('Older exam'));
    await _settle(tester);
    expect(find.text('Newer exam'), findsWidgets);
    expect(find.text('Older exam'), findsNothing);
    await _leave(tester);
  });

  testWidgets('a "result ready" message opens its own attempt', (tester) async {
    _server = (req) => req.url.path.endsWith('/submissions')
        ? _json({
            'items': [
              for (final id in ['other', _attempt])
                {
                  'attemptId': id,
                  'title': 'Exam $id',
                  'score': 1,
                  'maxScore': 5,
                  'correct': 1,
                  'wrong': 0,
                  'skipped': 4,
                  'ranked': true,
                  'gradedAt': '2026-12-21T10:00:00.000Z',
                },
            ],
          })
        : _json({}, 404);
    await _open(
        tester,
        Scaffold(
            body: ExamHistoryScreen(
                openAttemptId: _attempt, onPracticeMistakes: () {})));
    await _settle(tester);
    expect(
        tester
            .widget<ExamScriptReviewScreen>(find.byType(ExamScriptReviewScreen))
            .item
            .id,
        _attempt);
    await _leave(tester);
  });

  testWidgets('a "result ready" message says when its attempt is missing',
      (tester) async {
    _server = (_) => _json({'items': []});
    await _open(
        tester,
        Scaffold(
            body: ExamHistoryScreen(
                openAttemptId: 'not-listed', onPracticeMistakes: () {})));
    await _settle(tester);
    expect(find.textContaining('Couldn’t find that result'), findsOneWidget);
    expect(find.byType(ExamScriptReviewScreen), findsNothing);
    await _leave(tester);
  });

  testWidgets('a locked script says when its answers open', (tester) async {
    final opens = DateTime(2030, 12, 21, 22);
    _server = (req) => req.url.path == '/api/v2/attempts/$_attempt'
        ? _json({
            ..._graded(),
            'reviewAvailableAt': opens.toUtc().toIso8601String(),
          })
        : _json({}, 404);
    await _open(
        tester,
        const ExamScriptReviewScreen(
          item: ExamHistoryItem(
            id: _attempt,
            title: 'Sprint',
            date: 'today',
            score: 1,
            totalMarks: 1,
            totalQuestions: 1,
            correctCount: 1,
            wrongCount: 0,
            negativeMark: 0,
            skippedCount: 0,
            timeTakenSeconds: 60,
            rank: 1,
            totalCandidates: 1,
            isPassed: true,
            questions: [],
            userAnswers: {},
          ),
        ));
    expect(find.textContaining('at 10:00 PM'), findsOneWidget);
  });

  test('a vault answer without its list is a failure, not an empty vault',
      () async {
    final repo = ExamRepository();
    _server = (_) => _json({'unexpected': true});
    expect(await repo.fetchVaultQuestionIds(), isNull);
    _server = (_) => http.Response('<html>', 200);
    expect(await repo.fetchVaultQuestionIds(), isNull);
    _server = (_) => _json({
          'items': [
            {'question_id': null},
            {'question_id': 'q1'},
          ],
        });
    expect(await repo.fetchVaultQuestionIds(), ['q1']);
    _server = (req) => _json(req.url.path.endsWith('/vault')
        ? {
            'items': [
              {'question_id': 'q1'},
            ],
          }
        : {'cards': 'nope'});
    expect(await repo.fetchVaultQuestions(kind: 'wrong'), isNull);
    _server = (_) => _json({'items': <Object>[]});
    expect(await repo.fetchVaultQuestions(kind: 'wrong'), isNotNull);
  });

  testWidgets('practice the server took is not marked or queued on the phone',
      (tester) async {
    _server = (req) => req.url.path.endsWith('/submit')
        ? _json({'attemptId': _attempt, 'status': 'grading'}, 202)
        : _json({'status': 'submitted'});
    final queued = OfflineStorageService().getPendingSubmissions().length;
    await _open(
        tester,
        _exam('practice-slow', practice: true, questions: const [
          Question(
            id: 'p1',
            subjectId: 'english',
            topicId: '1',
            text: 'paint is to brush as',
            options: [
              QuestionOption(id: '1', text: 'ink'),
              QuestionOption(id: '2', text: 'cement'),
            ],
            correctOptionId: '2',
            explanation: '',
          ),
        ]));
    await _submit(tester);
    await _settle(tester, 14);
    expect(find.text('Your answers are in'), findsOneWidget);
    expect(OfflineStorageService().getPendingSubmissions(), hasLength(queued));
    expect(
        CacheService()
            .loadExamScripts()
            .where((s) => s['examSlug'] == 'practice-slow'),
        isEmpty);
    await _leave(tester);
  });

  // Last: it signs in as someone else.
  test('another learner never sees the streak of the one before', () async {
    http.Response progress(http.Request req) =>
        req.url.path == '/api/v2/me/progress'
            ? _json({
                'streak': {'current': 2, 'longest': 2, 'freezes': 0},
                'last7Days': <Object>[],
              })
            : _json({}, 404);
    _server = progress;
    expect(await ExamRepository().fetchUserStreakDetails(), isNotNull);
    expect(ExamRepository.cachedStreak, isNotNull);

    // Signing in during the read: the answer belongs to the first learner.
    final senders = <String?>{};
    _server = (req) async {
      senders.add(req.headers['Authorization'] ?? req.headers['authorization']);
      if (req.url.path == '/api/v2/me/progress') await _signIn('u2');
      return progress(req);
    };
    expect(await ExamRepository().fetchUserStreakDetails(), isNull);
    expect(senders, hasLength(1));

    _server = (_) => _json({}, 404);
    expect(ExamRepository.cachedStreak, isNull);
    expect(await ExamRepository().fetchUserStreakDetails(), isNull);
  });
}
