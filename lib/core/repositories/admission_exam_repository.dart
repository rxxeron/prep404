import 'dart:convert';

import '../network/resilient_api_client.dart';
import '../services/cache_service.dart';

/// One part of an admission test. A figure the university does not publish is
/// null, never a guess.
class ExamSection {
  final String name;

  /// 'mcq', 'written', 'drawing' or 'mixed' (the source does not say).
  final String kind;
  final List<String> subjects;

  /// The learner takes this many of [subjects]; null for all of them.
  final int? choose;
  final int? questions;
  final num? marks;
  final int? minutes;

  const ExamSection({
    required this.name,
    required this.kind,
    this.subjects = const [],
    this.choose,
    this.questions,
    this.marks,
    this.minutes,
  });

  factory ExamSection.fromJson(Map<String, dynamic> j) => ExamSection(
    name: j['name'] as String,
    kind: j['kind'] as String,
    subjects: [for (final s in j['subjects'] as List? ?? const []) '$s'],
    choose: (j['choose'] as num?)?.toInt(),
    questions: (j['questions'] as num?)?.toInt(),
    marks: j['marks'] as num?,
    minutes: (j['minutes'] as num?)?.toInt(),
  );
}

/// An admission test and the programs that sit it.
class AdmissionExam {
  final String code;
  final String name;

  /// Ids as in the learner's targets, such as 'AUST_cse'.
  final List<String> programs;
  final int? minutes;
  final int? questions;
  final num? marks;

  /// Every section has its own clock.
  final bool timedSections;
  final num? negativeMark;
  final bool? calculator;
  final String? viva;
  final String? note;
  final List<ExamSection> sections;

  /// What the sources leave open; empty when the test is confirmed.
  final List<String> openPoints;
  final String source;
  final String checkedOn;

  const AdmissionExam({
    required this.code,
    required this.name,
    required this.programs,
    required this.sections,
    this.minutes,
    this.questions,
    this.marks,
    this.timedSections = false,
    this.negativeMark,
    this.calculator,
    this.viva,
    this.note,
    this.openPoints = const [],
    this.source = '',
    this.checkedOn = '',
  });

  bool get confirmed => openPoints.isEmpty;

  /// Codes of the subjects that can be practised, without essays and drawing.
  Set<String> get subjects => {
    for (final s in sections)
      if (s.kind == 'mcq' || s.kind == 'mixed') ...s.subjects,
  };

  factory AdmissionExam.fromJson(Map<String, dynamic> j) => AdmissionExam(
    code: j['code'] as String,
    name: j['name'] as String,
    programs: [for (final p in j['programs'] as List) '$p'],
    minutes: (j['minutes'] as num?)?.toInt(),
    questions: (j['questions'] as num?)?.toInt(),
    marks: j['marks'] as num?,
    timedSections: j['timedSections'] == true,
    negativeMark: j['negativeMark'] as num?,
    calculator: j['calculator'] as bool?,
    viva: j['viva'] as String?,
    note: j['note'] as String?,
    sections: [
      for (final s in (j['sections'] as List).whereType<Map>())
        ExamSection.fromJson(Map<String, dynamic>.from(s)),
    ],
    openPoints: [for (final o in j['openPoints'] as List? ?? const []) '$o'],
    source: j['source'] as String? ?? '',
    checkedOn: j['checkedOn'] as String? ?? '',
  );
}

/// The learner's tests, and the target programs nobody has a test for yet.
typedef LearnerExams = ({List<AdmissionExam> exams, List<String> unknown});

/// GET /api/v2/catalog/admission-exams. The last answer is kept on the device.
class AdmissionExamRepository {
  AdmissionExamRepository({ResilientApiClient? client, CacheService? cache})
    : _client = client ?? ResilientApiClient(),
      _cache = cache ?? CacheService();

  final ResilientApiClient _client;
  final CacheService _cache;

  static const _keptKey = 'admission_exams';
  static const _chosenKey = 'chosen_admission_exam';

  /// Which of [exams] the learner is preparing for: the one they chose, the
  /// first when they chose none, or null for all subjects.
  AdmissionExam? chosenOf(List<AdmissionExam> exams) {
    final code = _cache.read<String>(_chosenKey);
    if (code == '') return null;
    return exams.where((e) => e.code == code).firstOrNull ?? exams.firstOrNull;
  }

  /// Null for all subjects.
  void choose(AdmissionExam? exam) =>
      _cache.write(_chosenKey, exam?.code ?? '');

  /// The tests of [programs]; null when they are not known, so that the app
  /// goes on without them.
  Future<LearnerExams?> fetchFor(Iterable<String> programs) async {
    final asked = programs.join(',');
    if (asked.isEmpty) return (exams: <AdmissionExam>[], unknown: <String>[]);
    try {
      final res = await _client.getWithFallback(
        '/api/v2/catalog/admission-exams?programs=${Uri.encodeQueryComponent(asked)}',
      );
      if (res != null && res.statusCode == 200) {
        final read = _read(res.body);
        _cache.write(_keptKey, jsonEncode({'for': asked, 'body': res.body}));
        return read;
      }
    } catch (_) {}
    try {
      final kept = _cache.read<String>(_keptKey);
      final j = kept == null ? null : jsonDecode(kept) as Map;
      if (j != null && j['for'] == asked) return _read(j['body'] as String);
    } catch (_) {}
    return null;
  }

  LearnerExams _read(String body) {
    final j = jsonDecode(body) as Map<String, dynamic>;
    return (
      exams: [
        for (final e in (j['exams'] as List).whereType<Map>())
          AdmissionExam.fromJson(Map<String, dynamic>.from(e)),
      ],
      unknown: [for (final u in j['unknown'] as List? ?? const []) '$u'],
    );
  }
}
