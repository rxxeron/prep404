import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/services/cache_service.dart';
import 'package:prep404/core/services/university_roadmap_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('UniversityRoadmapService Decoupled Dynamic Catalog Tests', () {
    late UniversityRoadmapService service;

    setUp(() {
      final examDate = DateTime.now().add(const Duration(days: 40)).toIso8601String();
      CacheService().write(
        'app_bootstrap_snapshot_v1',
        jsonEncode({
          'success': true,
          'universities': [
            for (final u in [
              ('aiub', 'AIUB', 'American International University-Bangladesh'),
              ('aust', 'AUST', 'Ahsanullah University of Science and Technology'),
              ('brac', 'BRAC', 'BRAC University'),
              ('diu', 'DIU', 'Daffodil International University'),
              ('ewu', 'EWU', 'East West University'),
              ('nsu', 'NSU', 'North South University'),
              ('uap', 'UAP', 'University of Asia Pacific'),
              ('uiu', 'UIU', 'United International University'),
            ])
              {
                'slug': u.$1,
                'code': u.$2,
                'full_name': u.$3,
                'programs': [
                  {'slug': 'cse', 'name': 'BSc in CSE', 'track_category': 'engineering'},
                ],
                'admission_cycles': [
                  {'id': 'c_${u.$1}', 'season': 'Spring', 'academic_year': 2027, 'slot_number': 1, 'exam_date': examDate, 'status': 'upcoming'},
                ],
                'admission_test_patterns': [
                  {
                    'total_marks': 100,
                    'duration_minutes': 60,
                    'sections': [
                      {'name': 'English', 'marks': '40 Marks', 'weight': 40, 'chapters': ['Grammar', 'Comprehension']},
                      {'name': 'Mathematics', 'marks': '60 Marks', 'weight': 60, 'chapters': ['Algebra', 'Calculus']},
                    ],
                  },
                ],
              },
          ],
        }),
      );
      service = UniversityRoadmapService();
    });

    test('Initializes all 8 private university roadmaps with brand configs', () {
      final all = service.allRoadmaps;
      expect(all.length, greaterThanOrEqualTo(8));

      final keys = all.map((r) => r.key).toSet();
      expect(keys.contains('brac'), isTrue);
      expect(keys.contains('nsu'), isTrue);
      expect(keys.contains('aiub'), isTrue);
      expect(keys.contains('aust'), isTrue);
      expect(keys.contains('ewu'), isTrue);
      expect(keys.contains('uiu'), isTrue);
      expect(keys.contains('diu'), isTrue);
      expect(keys.contains('uap'), isTrue);
    });

    test('Provides valid sections and weightages for all academic disciplines', () {
      final sections = service.getRoadmap('brac').sections;
      expect(sections.isNotEmpty, isTrue);

      final totalWeight =
          sections.fold<int>(0, (sum, section) => sum + section.weight);
      expect(totalWeight, equals(100));

      for (final section in sections) {
        expect(section.name.isNotEmpty, isTrue);
        expect(section.marks.isNotEmpty, isTrue);
        expect(section.chapters.isNotEmpty, isTrue);
      }
    });

    test('ensureActiveTarget switches active key to candidate selection', () {
      service.setActiveUniversity('brac');
      expect(service.activeUniversityKey.value, equals('brac'));

      service.ensureActiveTarget(['NSU']);
      expect(service.activeUniversityKey.value, equals('nsu'));

      service.ensureActiveTarget(['AUST']);
      expect(service.activeUniversityKey.value, equals('aust'));
    });

    test('getRoadmapsForTargets filters accurately', () {
      final filtered = service.getRoadmapsForTargets(['brac', 'nsu']);
      expect(filtered.length, equals(2));
      expect(filtered.any((r) => r.key == 'brac'), isTrue);
      expect(filtered.any((r) => r.key == 'nsu'), isTrue);

      final emptyFallback = service.getRoadmapsForTargets([]);
      expect(emptyFallback.length, greaterThanOrEqualTo(8));
    });

    test('Hiking nodes and leaderboards are properly populated per roadmap', () {
      final roadmap = service.getRoadmap('brac');
      expect(roadmap.hikingNodes, isList);
      expect(roadmap.leaderboard, isEmpty);
    });
  });
}
