import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/repositories/learning_insights_repository.dart';
import 'package:prep404/core/repositories/translation_repository.dart';
import 'package:prep404/core/repositories/v2_redesign_repository.dart';
import 'package:prep404/core/utils/question_language.dart';
import 'package:prep404/core/widgets/translated_question.dart';
import 'package:prep404/features/redesign/presentation/screens/practice_session_screen.dart';

import '../support/fake_v2_api.dart';

const _route = 'POST /api/v2/ai/translations';

(int, Object) translated(dynamic body) => (
      200,
      {
        'to': body['to'],
        'stem': 'অনুবাদ ${body['stem']}',
        'options': [for (final o in body['options'] as List) 'বিকল্প $o'],
      }
    );

void main() {
  late FakeV2Api api;
  setUp(() {
    api = learnerApi();
    TranslationRepository.instance = TranslationRepository(client: api);
    api.routes[_route] = translated;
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

  testWidgets('the Bangla a question was written in is not called a translation',
      (tester) async {
    api.routes[_route] =
        (body) => (200, {...translated(body).$2 as Map, 'original': true});
    await practice(tester);
    await tester.tap(find.text('বাংলা').first);
    await tester.pumpAndSettle();
    expect(find.text('অনুবাদ Question stem 1'), findsOneWidget);
    expect(find.text('This is the question as it was written.'),
        findsOneWidget);
    expect(find.textContaining('Translated by AI'), findsNothing);
    await tester.tap(find.text('English').first);
    await tester.pumpAndSettle();
    expect(find.text('Question stem 1'), findsOneWidget);
  });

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

  testWidgets('one that is still being made appears when it is done',
      (tester) async {
    await practice(tester);
    var ready = false;
    api.routes[_route] = (body) => ready
        ? translated(body)
        : (202, {'status': 'working', 'retryAfterMs': 4000});
    await tester.tap(find.text('বাংলা').first);
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(find.textContaining('it will appear here'), findsOneWidget);
    // The learner goes on: the question can be answered while it is made.
    await tester.tap(find.text('wrong 1'));
    await tester.pump(const Duration(seconds: 2));
    expect(calls().length, 2);
    ready = true;
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.text('অনুবাদ Question stem 1'), findsOneWidget);
    expect(find.textContaining('it will appear here'), findsNothing);
    final asked = calls().length;
    await tester.pump(const Duration(seconds: 20));
    expect(calls(), hasLength(asked));
  });

  testWidgets('a lost connection does not end what the server goes on with',
      (tester) async {
    final repo = TranslationRepository.instance;
    var turn = 0;
    api.routes[_route] = (body) => switch (turn++) {
          0 => (202, {'status': 'working'}),
          1 => throw Exception('no connection'),
          _ => translated(body),
        };
    unawaited(repo.show('What is force?', ['Mass'], to: 'bn'));
    await tester.pump(const Duration(seconds: 12));
    expect(
        repo.shown('What is force?', ['Mass'])?.stem, 'অনুবাদ What is force?');
    // At the first request it means that there is no connection at all.
    turn = 1;
    unawaited(repo.show('What is work?', ['Force'], to: 'bn'));
    await tester.pump(const Duration(seconds: 1));
    expect(repo.problem('What is work?', ['Force']),
        TranslationProblem.unavailable);
  });

  test('formulas are sent with their marks', () async {
    await TranslationRepository.instance
        .show(r'Find \int \frac{dx}{x} quickly', ['It is zero'], to: 'bn');
    expect(calls().single.body['stem'], r'Find $\int \frac{dx}{x}$ quickly');
  });

  test('the words decide which language a question is in', () {
    String? other(String stem, [List<String> options = const ['৫', '৬']]) =>
        QuestionLanguage.other(stem, options);
    expect(other('What is the unit of force?'), 'bn');
    expect(other('বলের একক কোনটি?'), 'en');
    // English terms and chemical signs do not make it an English question.
    expect(
        other('সরল ছন্দিত স্পন্দন (Simple Harmonic Motion) এর শর্ত কী?'), 'en');
    expect(other('NaOH + HCl → NaCl বিক্রিয়াটি কী ধরনের?'), 'en');
    expect(other(r'$\text{NaOH}$ ও $HCl$ এর বিক্রিয়ায় কী হয়?'), 'en');
    // A title in English, a sentence in Bangla.
    expect(other("'The Fall of Hyperion' কাব্যটি কার লেখা?"), 'en');
    expect(other("What's the unit of force in the 'বলের একক' system?"), 'bn');
    expect(other('cos198° + sin432° + tan168° এর মান কত?'), 'en');
    // Both languages are there already.
    expect(
        other('For a wavefront the phase of all points is '
            '[তরঙ্গমুখের জন্য সকল বিন্দুর দশা]'),
        isNull);
    // A term in brackets is no translation, however long it is.
    expect(
        other('সরল ছন্দিত স্পন্দন (Simple Harmonic Motion or SHM) এর শর্ত কী?'),
        'en');
    // In both languages, but the options are not.
    expect(
        other(
            'Which statement about force is correct? '
            '[বল সম্পর্কে নিচের কোন বক্তব্যটি সঠিক?]',
            [
              'It changes the momentum of an object.',
              'It is a scalar quantity.'
            ]),
        'bn');
    // Nothing but a formula and one word.
    expect(other(r'$\int x\,dx$ = কত?', [r'$x$', r'$x^2$']), isNull);
    // The words may all be in the options.
    expect(other(r'$F = ma$', ['ভর গুণ ত্বরণ', 'বলের একক']), 'en');
  });

  test('letters of the options follow the language of the question', () {
    expect(QuestionLanguage.isBangla('বলের একক কোনটি?'), isTrue);
    expect(QuestionLanguage.isBangla('What is the unit of force?'), isFalse);
    expect(
        QuestionLanguage.isBangla('For a wavefront the phase of all points is '
            '[তরঙ্গমুখের জন্য সকল বিন্দুর দশা সমান থাকে]'),
        isFalse);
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
