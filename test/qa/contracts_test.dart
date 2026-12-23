import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/models/question.dart';
import 'package:prep404/core/repositories/billing_repository.dart';
import 'package:prep404/core/repositories/exam_repository.dart';
import 'package:prep404/core/utils/dhaka_time.dart';
import 'package:prep404/features/onboarding/presentation/widgets/academic_info_step.dart';

void main() {
  test('a plan is read from what the billing service sends', () {
    final plan = SubscriptionPlanModel.fromJson({
      'code': 'PRO_MONTHLY',
      'name': 'Pro Monthly',
      'price_paisa': '29900',
      'period_days': 30,
      'description': 'Everything in Pro',
      'features': ['ai_tutor'],
    });
    expect(plan.name, 'Pro Monthly');
    expect(plan.priceBdt, 299);
    expect(plan.features, hasLength(1));
    expect(plan.features.single, isNot('ai_tutor'));
  });

  group('resumed exam', () {
    final questions = [
      for (var i = 0; i < 3; i++)
        Question.fromJson({
          'id': 'q$i',
          'body': 'Question $i',
          'options': [
            {'pos': 1, 'body': 'A'},
            {'pos': 2, 'body': 'B'},
          ],
        }),
    ];

    test('saved answers go back to their questions; 0 is unanswered', () {
      expect(
        ExamRepository.savedAnswersFor(questions, {
          'answers': [2, 0, 1],
          'answerMs': [0, 0, 0],
        }),
        {'q0': '2', 'q2': '1'},
      );
      expect(ExamRepository.savedAnswersFor(questions, null), isEmpty);
    });

    test('an answer resumes as the same option when ids are not positions', () {
      final q = Question.fromJson({
        'id': 'q',
        'body': 'Question',
        'options': [
          for (final id in ['v', 'w', 'x', 'y', 'z']) {'id': id, 'body': id},
        ],
      });
      Map<String, String> resume(int saved) =>
          ExamRepository.savedAnswersFor([q], {
            'answers': [saved],
          });
      expect(resume(5), {'q': 'z'});
      expect(resume(0), isEmpty);
      expect(resume(6), isEmpty);
    });

    test('an option whose id is the saved number wins', () {
      final q = Question.fromJson({
        'id': 'q',
        'body': 'Question',
        'options': [
          {'id': '2', 'body': 'two'},
          {'id': 'x', 'body': 'x'},
        ],
      });
      expect(
          ExamRepository.savedAnswersFor([q], {
            'answers': [2],
          }),
          {'q': '2'});
    });

    test('time left follows the server clock, not the device clock', () {
      expect(
        ExamRepository.timeLeftUntil(
            '2030-01-01T10:20:00.000Z', 'Tue, 01 Jan 2030 10:00:00 GMT'),
        const Duration(minutes: 20),
      );
      expect(
        ExamRepository.timeLeftUntil(
            '2030-01-01T10:20:00.000Z', 'Tue, 01 Jan 2030 11:00:00 GMT'),
        Duration.zero,
      );
      expect(ExamRepository.timeLeftUntil(null, null), isNull);
    });
  });

  test('the daily slot is 10 AM to 10 PM in Dhaka on any device', () {
    DailySlot at(String utc) => DailySlot.at(DateTime.parse(utc));
    expect(at('2030-01-01T03:59:00Z').phase, DailySlotPhase.upcoming);
    expect(at('2030-01-01T04:00:00Z').phase, DailySlotPhase.live);
    expect(at('2030-01-01T04:00:00Z').clock, '12:00:00');
    expect(at('2030-01-01T16:00:00Z').phase, DailySlotPhase.closed);
    expect(at('2030-01-01T16:00:00Z').clock, '12:00:00');
    expect(at('2030-01-01T18:30:00Z').phase, DailySlotPhase.upcoming);
  });

  test('the greeting follows the time of day', () {
    expect(DhakaTime.greeting(DateTime(2030, 1, 1, 9)), 'Good morning');
    expect(DhakaTime.greeting(DateTime(2030, 1, 1, 14)), 'Good afternoon');
    expect(DhakaTime.greeting(DateTime(2030, 1, 1, 21)), 'Good evening');
  });

  test('GPA accepts 0 to 5 only', () {
    String type(String text) => const GpaInputFormatter()
        .formatEditUpdate(
            TextEditingValue.empty, TextEditingValue(text: text))
        .text;
    for (final ok in ['5', '5.00', '4.', '4.83', '0']) {
      expect(type(ok), ok);
    }
    for (final bad in ['abc', '5.01', '6', '4.833', '55']) {
      expect(type(bad), '');
    }
  });
}
