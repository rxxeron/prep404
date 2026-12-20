// QA, 21 Dec 2026: BRAC tests showed -0.25 because a missing negativeMark was read as 0.25.
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/models/exam_models.dart';
import 'package:prep404/core/models/generated_contracts.dart';
import 'package:prep404/core/models/negative_marking.dart';

final catalog = <Map<String, dynamic>>[
  {
    'code': 'BRACU',
    'academic_units': [
      {
        'code': 'SDS',
        'examFormat': {'negative_marking': 0}
      }
    ]
  },
  {
    'code': 'DU',
    'academic_units': [
      {
        'code': 'KA',
        'examFormat': {'negative_marking': -0.25}
      }
    ]
  },
  {
    'code': 'XYZ',
    'academic_units': [
      {'code': 'A', 'examFormat': {}}
    ]
  },
];

void main() {
  test('an exam that states no negative mark is not read as 0.25', () {
    final exam = DailyExamDetails.fromJson(
        {'id': 'e1', 'slug': 'bracu-1', 'title': 'BRACU', 'questions': []});
    expect(exam.negativeMark, 0.0);
  });

  test('a stated value is used as is', () {
    expect(
        DailyExamDetails.fromJson(
            {'id': 'e', 'negativeMark': 0.5, 'questions': []}).negativeMark,
        0.5);
    expect(NegativeMarking.resolve({'negative_mark': 0}), 0.0);
  });

  test('not stated falls back to the university catalog value', () {
    expect(
        NegativeMarking.resolve({'institutionCode': 'BRACU'},
            universities: catalog),
        0.0);
    expect(
        NegativeMarking.resolve({'institutionCode': 'DU'},
            universities: catalog),
        0.25);
    expect(NegativeMarking.catalog('XYZ', universities: catalog), isNull);
    expect(
        NegativeMarking.resolve({'institutionCode': 'XYZ'},
            universities: catalog),
        0.0);
  });

  test(
      'an admission pattern without negative marking fields does not assume it is on',
      () {
    final p = AdmissionPatternContract.fromJson(
        {'universityCode': 'BRACU', 'sections': []});
    expect(p.hasNegativeMarking, isFalse);
    expect(p.negativeMarkingPenalty, 0.0);
    final on = AdmissionPatternContract.fromJson({
      'hasNegativeMarking': true,
      'negativeMarkingPenalty': 0.25,
      'sections': []
    });
    expect(on.negativeMarkingPenalty, 0.25);
  });
}
