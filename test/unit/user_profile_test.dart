import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/models/university_target.dart';
import 'package:prep404/core/models/user_profile.dart';
import 'package:prep404/core/repositories/app_bootstrap_repository.dart';
import 'package:prep404/core/services/cache_service.dart';
import 'package:prep404/features/onboarding/presentation/controllers/onboarding_controller.dart';

void main() {
  group('UserProfile & UniversityCatalog Tests', () {
    setUp(() {
      final examDate = DateTime.now().add(const Duration(days: 45)).toIso8601String();
      CacheService().write(
        'app_bootstrap_snapshot_v1',
        jsonEncode({
          'success': true,
          'universities': [
            {
              'slug': 'brac',
              'code': 'brac',
              'full_name': 'BRAC University',
              'programs': [
                {'slug': 'cse', 'name': 'BSc in CSE', 'track_category': 'engineering'},
              ],
              'admission_cycles': [
                {'id': 'c1', 'season': 'Spring', 'academic_year': 2027, 'slot_number': 1, 'exam_date': examDate, 'status': 'upcoming'},
              ],
            },
            {
              'slug': 'iub',
              'code': 'iub',
              'full_name': 'Independent University, Bangladesh',
              'programs': [
                {'slug': 'cse', 'name': 'BSc in CSE', 'track_category': 'engineering'},
              ],
            },
            {
              'slug': 'nsu',
              'code': 'NSU',
              'full_name': 'North South University',
              'programs': [
                {'slug': 'cse', 'name': 'BSc in CSE', 'track_category': 'engineering'},
                {'slug': 'bba', 'name': 'BBA', 'track_category': 'business'},
              ],
              'admission_cycles': [
                {'id': 'c2', 'season': 'Spring', 'academic_year': 2027, 'slot_number': 1, 'exam_date': examDate, 'status': 'upcoming'},
              ],
            },
          ],
        }),
      );
    });
    test('UniversityCatalog has expected universities and disciplines in alphabetical order', () {
      expect(UniversityCatalog.universities, isNotEmpty);
      final names = UniversityCatalog.universities.map((u) => u.fullName).toList();
      final sortedNames = List<String>.from(names)
        ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
      expect(names, equals(sortedNames), reason: 'Universities must be arranged in alphabetical order A-Z');

      final nsu = UniversityCatalog.universities.firstWhere((u) => u.id == 'nsu');
      expect(nsu.code, 'NSU');
      expect(nsu.disciplines.any((d) => d.id == 'NSU_cse' || d.id == 'nsu_cse'), isTrue);
    });

    test('UserProfile computes totalTargetedPrograms and daysUntilEarliestExam correctly', () {
      const profile = UserProfile(
        id: 'u_101',
        name: 'Sadik Rahman',
        phone: '01712345678',
        medium: StudentMedium.bangla,
        academicBatch: "HSC '24",
        institutionName: 'Dhaka College',
        targetSelections: {
          'nsu': ['nsu_cse', 'nsu_bba'],
          'brac': ['brac_cse'],
        },
      );

      expect(profile.isOnboarded, isTrue);
      expect(profile.totalTargetedPrograms, 3);
      expect(profile.daysUntilEarliestExam, isPositive);

      final json = profile.toJson();
      expect(json['id'], 'u_101');
      expect(json['targetSelections']['nsu'].length, 2);

      final restored = UserProfile.fromJson(json);
      expect(restored.name, 'Sadik Rahman');
      expect(restored.medium, StudentMedium.bangla);
      expect(restored.nctbVersion, NctbVersion.bangla);
      expect(restored.targetSelections['brac']?.first, 'brac_cse');
    });

    test('Bangla medium with English Version correctly serializes and deserializes', () {
      const profile = UserProfile(
        id: 'u_103',
        name: 'Rafiqul Islam',
        phone: '01912345678',
        medium: StudentMedium.bangla,
        nctbVersion: NctbVersion.english,
        academicBatch: "HSC '24",
        institutionName: 'Notre Dame College',
        targetSelections: {
          'nsu': ['nsu_cse'],
        },
      );

      expect(profile.medium.displayName, 'Bangla Medium (NCTB)');
      expect(profile.nctbVersion?.displayName, 'NCTB English Version');

      final json = profile.toJson();
      expect(json['nctbVersion'], 'english');

      final restored = UserProfile.fromJson(json);
      expect(restored.nctbVersion, NctbVersion.english);
    });

    test('English medium profile correctly parses curriculum', () {
      const profile = UserProfile(
        id: 'u_102',
        name: 'Ayesha Khan',
        phone: '01812345678',
        medium: StudentMedium.english,
        englishCurriculum: EnglishCurriculum.cambridge,
        academicBatch: "A-Level '24",
        institutionName: 'Mastermind',
        targetSelections: {
          'iub': ['iub_cse'],
        },
      );

      expect(profile.medium.displayName, 'English Medium');
      expect(profile.englishCurriculum?.displayName, 'Cambridge (CAIE)');

      final json = profile.toJson();
      final restored = UserProfile.fromJson(json);
      expect(restored.englishCurriculum, EnglishCurriculum.cambridge);
    });

    test('UserProfile.fromJson restores v2 /api/v2/me snake_case payloads', () {
      final restored = UserProfile.fromJson({
        'user_id': 'usr-v2-1',
        'display_name': 'Nadia Rahman',
        'phone_e164': '+8801712345678',
        'curriculum': 'nctb_english_version',
        'hsc_batch': 2026,
        'district': 'Dhaka',
        'hscInstitution': 'NOTRE DAME COLLEGE',
        'target_selections': {
          'brac': ['BRACU_cse'],
        },
      });
      expect(restored.id, 'usr-v2-1');
      expect(restored.name, 'Nadia Rahman');
      expect(restored.phone, '+8801712345678');
      expect(restored.medium, StudentMedium.bangla);
      expect(restored.nctbVersion, NctbVersion.english);
      expect(restored.hscBatch, "HSC '26");
      expect(restored.targetSelections['brac'], ['BRACU_cse']);
    });

    test('PrivateUniversity.fromJson provides safe fallback discipline when programs list is empty', () {
      final uni = PrivateUniversity.fromJson({
        'id': 'u-nsu',
        'code': 'NSU',
        'name': 'North South University',
        'campus': 'Bashundhara R/A, Dhaka',
        'programs': const [],
      });
      expect(uni.fullName, 'North South University');
      expect(uni.location, 'Bashundhara R/A, Dhaka');
      expect(uni.disciplines, isNotEmpty);
    });

    test('OnboardingController validates optional mobile number cleanly', () {
      final ctrl = OnboardingController(initialName: 'Nadia');
      expect(ctrl.validateStep2Error(), isNull);

      for (final valid in ['01712345678', '1712345678', '+880 017-1234-5678', '০১৭১২৩৪৫৬৭৮', '+1 415 555 1234']) {
        ctrl.setStudentDetails(name: 'Nadia', phone: valid);
        expect(ctrl.validateStep2Error(), isNull, reason: 'expected valid: $valid');
      }

      ctrl.setStudentDetails(name: 'Nadia', phone: '12345');
      expect(ctrl.validateStep2Error(), isNotNull);
      expect(ctrl.jumpToStep(2), isFalse);
      expect(ctrl.currentStep, 0);

      ctrl.setStudentDetails(name: 'Nadia', phone: '01712345678');
      expect(ctrl.jumpToStep(2), isTrue);
      expect(ctrl.currentStep, 2);

      ctrl.setStudentDetails(name: 'Nadia', phone: '12345');
      expect(ctrl.jumpToStep(1), isTrue);
      expect(ctrl.currentStep, 1);
    });

    test('exam days are counted in Bangladesh, not on the device', () {
      AppBootstrapRepository().cacheFallbackUniversities([
        {
          'id': 'near',
          'code': 'NEAR',
          'name': 'Near University',
          'admissionCycles': [
            {'id': 'c', 'examDate': '2026-12-22', 'examTime': '10:00 AM'}
          ],
        }
      ]);
      const profile = UserProfile(
        id: '1',
        name: 'Learner',
        phone: '',
        medium: StudentMedium.bangla,
        academicBatch: "HSC '25",
        institutionName: 'College',
        targetSelections: {'near': []},
      );
      int? days(int utcHour) => profile
          .announcedExamsAt(DateTime.utc(2026, 12, 21, utcHour))
          .firstOrNull
          ?.days;
      expect(days(12), 1); // 18:00 on the 21st in Dhaka
      expect(days(20), 0); // 02:00 on the 22nd in Dhaka
    });
  });
}
