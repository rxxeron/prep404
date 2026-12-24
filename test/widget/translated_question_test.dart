import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/repositories/learning_insights_repository.dart';
import 'package:prep404/core/repositories/translation_repository.dart';
import 'package:prep404/core/repositories/v2_redesign_repository.dart';
import 'package:prep404/core/widgets/translated_question.dart';
import 'package:prep404/features/redesign/presentation/screens/practice_session_screen.dart';

import '../support/fake_v2_api.dart';

const _route = 'POST /api/v2/ai/translations';

void main() {
  late FakeV2Api api;
  setUp(() {
    api = learnerApi();
    TranslationRepository.instance = TranslationRepository(client: api);
    api.routes[_route] = (body) => (
          200,
          {
            'to': body['to'],
            'stem': 'অনুবাদ ${body['stem']}',
            'options': [for (final o in body['options'] as List) 'বিকল্প $o'],
          }
        );
  });

  Iterable<FakeCall> calls() => api.of('POST', '/api/v2/ai/translations');

  Future<void> practice(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: PracticeSessionScreen(
        request: PracticeRequest.topic(11, 'Vectors'),
        insights: LearningInsightsRepository(client: api),
        repository: V2RedesignRepository(client: api),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('a practice question is read in Bangla, answered, and put back',
      (tester) async {
    await practice(tester);
    await tester.tap(find.text('বাংলা').first);
    await tester.pumpAndSettle();
    expect(calls().single.body, {
      'to': 'bn',
      'stem': 'Question stem 1',
      'options': ['wrong 1', 'right 1'],
    });
    expect(find.text('অনুবাদ Question stem 1'), findsOneWidget);
    expect(find.textContaining('Translated by AI'), findsOneWidget);
    // The second question stays as it was.
    expect(find.text('Question stem 2'), findsOneWidget);

    await tester.tap(find.text('বিকল্প wrong 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check answer'));
    await tester.pumpAndSettle();
    expect(find.text('Not quite. The answer is B) বিকল্প right 1'),
        findsOneWidget);

    await tester.tap(find.text('Original'));
    await tester.pumpAndSettle();
    expect(find.text('Question stem 1'), findsOneWidget);
    // Shown again without asking the server again.
    await tester.tap(find.text('বাংলা').first);
    await tester.pumpAndSettle();
    expect(find.text('অনুবাদ Question stem 1'), findsOneWidget);
    expect(calls(), hasLength(1));
  });

  testWidgets('when it does not work the original stays, with the reason',
      (tester) async {
    await practice(tester);
    for (final (status, says) in [
      (422, 'can’t be translated well enough'),
      (429, 'today’s last translation'),
      (409, 'after your ranked exam'),
      (503, 'Try again in a minute'),
    ]) {
      api.routes[_route] = (_) => (status, {'error': 'x'});
      await tester.tap(find.text('বাংলা').first);
      await tester.pumpAndSettle();
      expect(find.textContaining(says), findsOneWidget, reason: '$status');
      expect(find.text('Question stem 1'), findsOneWidget);
    }
  });

  testWidgets('Bangla goes to English; language questions have no button',
      (tester) async {
    Future<void> show(String stem, String subject) =>
        tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: TranslatedQuestion(
              key: ValueKey(subject),
              stem: stem,
              options: const ['১', '২'],
              subject: subject,
              builder: (_, text, button, note) => Column(children: [
                Text(text.stem),
                if (button != null) button,
                if (note != null) note,
              ]),
            ),
          ),
        ));
    await show('বল কাকে বলে?', 'physics');
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(calls().single.body['to'], 'en');
    await show('Pick the right preposition.', 'english');
    expect(find.byType(TextButton), findsNothing);
    await show('সন্ধি বিচ্ছেদ করো।', 'bangla_1st');
    expect(find.byType(TextButton), findsNothing);
  });
}
