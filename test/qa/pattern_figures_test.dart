import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/services/cache_service.dart';
import 'package:prep404/core/services/university_roadmap_service.dart';

/// Marks and minutes on a target card come only from that university's current exam pattern.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // The service is a singleton that reads this cache once, so every case lives in one snapshot.
  setUpAll(() => CacheService().write(
        'cached_admission_patterns',
        jsonEncode({
          'patterns': [
            {'universitySlug': 'nsu', 'totalMarks': 42.5, 'durationMinutes': 40},
            {'universitySlug': 'brac', 'totalMarks': 80, 'durationMinutes': 90},
            {'universitySlug': 'brac'},
            {'universitySlug': 'ewu', 'totalMarks': '45', 'durationMinutes': '50'},
            {'universitySlug': 'uiu', 'totalMarks': 60, 'durationMinutes': 70},
          ],
        }),
      ));

  (String, String) figures(String key) {
    final uni = UniversityRoadmapService().getRoadmap(key);
    return (uni.totalMarksInfo, uni.durationInfo);
  }

  test('half marks are kept', () => expect(figures('nsu'), ('42.5 Marks', '40 Mins')));

  test('a later pattern without figures does not keep the earlier ones',
      () => expect(figures('brac'), ('', '')));

  test('figures sent as text are read, and later universities still load', () {
    expect(figures('ewu'), ('45 Marks', '50 Mins'));
    expect(figures('uiu'), ('60 Marks', '70 Mins'));
  });
}
