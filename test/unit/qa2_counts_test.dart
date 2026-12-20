// Second QA pass, 21 Dec: every Question Bank university said "0 Exams" / "0 Sets" and Home said "0 Section
// Patterns", although the API lists exams per university and BRACU has 3 patterns. The app read other field names.
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/repositories/exam_repository.dart';
import 'package:prep404/core/services/university_roadmap_service.dart';

void main() {
  test('an exam from the feed is counted under its institutionCode', () {
    final row = ExamRepository.directoryExamRow({'institutionCode': 'bracu', 'categorySlug': 'model-test'});
    expect(row['track'], 'BRACU');
    expect(row['exam_type'], 'model_test');
    expect(ExamRepository.directoryExamRow({'institutionCode': 'AIUB', 'categorySlug': 'past-paper'})['exam_type'], isNot('model_test'));
  });

  test('a blueprint section from the API keeps its subject name and question count', () {
    final s = UniversitySectionPattern.fromJson({'subjectCode': 'english', 'subjectName': 'English', 'count': 30});
    expect(s.name, 'English');
    expect(s.marks, '30 Questions');
  });
}
