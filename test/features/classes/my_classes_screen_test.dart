import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/repositories/class_repository.dart';
import 'package:prep404/features/classes/presentation/screens/my_classes_screen.dart';
import 'package:prep404/features/redesign/presentation/screens/practice_session_screen.dart';

import '../../support/fake_v2_api.dart';

void main() {
  final soon = DateTime.now().add(const Duration(days: 2)).toIso8601String();
  final past =
      DateTime.now().subtract(const Duration(days: 1)).toIso8601String();
  Map<String, dynamic> cls({List<Object> work = const []}) => {
        'classes': [
          {
            'id': 'c1',
            'name': 'Physics batch A',
            'teacher': 'Nadia',
            'assignments': work
          }
        ]
      };

  Future<void> pump(WidgetTester tester, FakeV2Api api,
      {ValueChanged<PracticeRequest>? onStart}) async {
    tester.view.physicalSize = const Size(400, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
        home: MyClassesScreen(
            repository: ClassRepository(client: api),
            onStartPractice: onStart)));
    await tester.pumpAndSettle();
  }

  testWidgets('joins with a pasted code, only after agreeing to share results',
      (tester) async {
    var joined = false;
    final api = FakeV2Api({
      'GET /api/v2/classes': (_) => (200, joined ? cls() : {'classes': []}),
      'POST /api/v2/classes/join': (_) {
        joined = true;
        return (200, {'classId': 'c1', 'name': 'Physics batch A'});
      },
    });
    await pump(tester, api);
    expect(find.textContaining('not in a class yet'), findsOneWidget);

    await tester.enterText(
        find.byKey(const ValueKey('class_code')), 'abcd-efg2');
    await tester.tap(find.text('Join class'));
    await tester.pumpAndSettle();
    expect(api.of('POST', '/api/v2/classes/join'), isEmpty,
        reason: 'no consent yet');

    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await tester.tap(find.text('Join class'));
    await tester.pumpAndSettle();
    expect(api.of('POST', '/api/v2/classes/join').single.body,
        {'code': 'ABCDEFG2', 'agreeToShareResults': true});
    expect(find.text('Physics batch A'), findsOneWidget);
    expect(find.text('Teacher: Nadia'), findsOneWidget);
  });

  testWidgets('says why a class could not be joined', (tester) async {
    (int, Object?) answer = (404, {'error': 'not_found'});
    final api = FakeV2Api({
      'GET /api/v2/classes': (_) => (200, {'classes': []}),
      'POST /api/v2/classes/join': (_) => answer,
    });
    await pump(tester, api);
    await tester.tap(find.byType(Checkbox));
    await tester.enterText(find.byKey(const ValueKey('class_code')), 'ABC');
    await tester.pump();
    await tester.tap(find.text('Join class'));
    await tester.pumpAndSettle();
    expect(find.textContaining('has 8 letters'), findsOneWidget);
    expect(api.of('POST', '/api/v2/classes/join'), isEmpty);

    for (final (reply, words) in [
      ((404, {'error': 'not_found'}), 'No class has this code'),
      ((409, {'error': 'own_class'}), 'You teach this class'),
      ((409, {'error': 'class_full'}), 'This class is full'),
      (
        (403, {'error': 'forbidden', 'message': 'the teacher removed you'}),
        'The teacher removed you'
      ),
      ((403, {'error': 'forbidden', 'message': 'sign in'}), 'Sign in with'),
      ((429, {'error': 'rate_limited'}), 'Couldn’t join'),
    ]) {
      answer = reply;
      await tester.enterText(
          find.byKey(const ValueKey('class_code')), 'ABCDEFG2');
      await tester.pump();
      await tester.tap(find.text('Join class'));
      await tester.pumpAndSettle();
      expect(find.textContaining(words), findsOneWidget, reason: words);
    }
  });

  testWidgets(
      'class work: open practice starts, closed work does not; leaving asks first',
      (tester) async {
    final api = FakeV2Api({
      'GET /api/v2/classes': (_) => (
            200,
            cls(work: [
              {
                'id': 'a1',
                'title': 'Vectors',
                'topic_ids': [4, 5],
                'question_target': 12,
                'answered': 3,
                'due_at': soon
              },
              {
                'id': 'a2',
                'title': 'Old exam',
                'exam_id': 'e1',
                'due_at': past
              },
            ])
          ),
      'POST /api/v2/classes/c1/leave': (_) => (200, {'left': true}),
    });
    PracticeRequest? started;
    await pump(tester, api, onStart: (r) => started = r);
    expect(find.textContaining('3/12'), findsOneWidget);
    await tester.tap(find.text('Old exam'));
    await tester.tap(find.text('Vectors'));
    expect(started?.body, {
      'mode': 'mixed',
      'topicIds': [4, 5],
      'size': 9
    });

    await tester.tap(find.text('Leave class'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Stay'));
    await tester.pumpAndSettle();
    expect(api.of('POST', '/api/v2/classes/c1/leave'), isEmpty);
    await tester.tap(find.text('Leave class'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Leave class').last);
    await tester.pumpAndSettle();
    expect(api.of('POST', '/api/v2/classes/c1/leave'), hasLength(1));
  });

  testWidgets('a failed load offers a retry instead of "no classes"',
      (tester) async {
    await pump(tester, FakeV2Api());
    expect(find.text('Couldn’t load your classes'), findsOneWidget);
    expect(find.textContaining('not in a class yet'), findsNothing);
  });
}
