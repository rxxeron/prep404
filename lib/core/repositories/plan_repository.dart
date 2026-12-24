import 'dart:convert';

import '../network/resilient_api_client.dart';
import '../services/supabase_service.dart';

/// How far someone is from the target in a subject, as the server says it.
enum PlanLevel {
  far,
  building,
  close,
  ready;

  static PlanLevel parse(Object? v) =>
      values.where((l) => l.name == v).firstOrNull ?? building;
}

/// An exam a starting test can be taken for.
class StartExam {
  final String code;
  final String name;
  final String institution;
  final int questions;
  final int minutes;
  final List<String> subjects;

  const StartExam({
    required this.code,
    required this.name,
    required this.institution,
    required this.questions,
    required this.minutes,
    required this.subjects,
  });

  factory StartExam.fromJson(Map<String, dynamic> j) => StartExam(
        code: j['blueprintCode'] as String,
        name: j['name'] as String? ?? '',
        institution: j['institutionCode'] as String? ?? '',
        questions: (j['questions'] as num?)?.toInt() ?? 0,
        minutes: (j['minutes'] as num?)?.toInt() ?? 0,
        subjects: [
          for (final s in (j['subjects'] as List? ?? const []).whereType<Map>())
            if (((s['questions'] as num?) ?? 0) > 0) s['subjectCode'] as String,
        ],
      );
}

class StartQuestion {
  final int position;
  final String subjectCode;
  final String stem;
  final List<({int pos, String body})> options;

  const StartQuestion({
    required this.position,
    required this.subjectCode,
    required this.stem,
    required this.options,
  });

  factory StartQuestion.fromJson(Map<String, dynamic> j) => StartQuestion(
        position: (j['position'] as num).toInt(),
        subjectCode: j['subjectCode'] as String? ?? '',
        stem: j['stem'] as String? ?? '',
        options: [
          for (final o in (j['options'] as List? ?? const []).whereType<Map>())
            (pos: (o['pos'] as num).toInt(), body: o['body'] as String? ?? ''),
        ],
      );
}

class SubjectResult {
  final String subjectCode;
  final int asked;
  final int right;

  /// 0–1: the share of new questions they would get right.
  final double share;
  final PlanLevel level;

  const SubjectResult({
    required this.subjectCode,
    required this.asked,
    required this.right,
    required this.share,
    required this.level,
  });

  factory SubjectResult.fromJson(Map<String, dynamic> j) => SubjectResult(
        subjectCode: j['subjectCode'] as String? ?? '',
        asked: (j['asked'] as num?)?.toInt() ?? 0,
        right: (j['right'] as num?)?.toInt() ?? 0,
        share: (j['share'] as num?)?.toDouble() ?? 0,
        level: PlanLevel.parse(j['level']),
      );
}

class StartResult {
  final double target;
  final int asked;
  final int right;
  final List<SubjectResult> subjects;
  final List<({int topicId, int asked, int right})> weakTopics;

  const StartResult({
    required this.target,
    required this.asked,
    required this.right,
    required this.subjects,
    required this.weakTopics,
  });

  factory StartResult.fromJson(Map<String, dynamic> j) => StartResult(
        target: (j['target'] as num?)?.toDouble() ?? 0,
        asked: (j['asked'] as num?)?.toInt() ?? 0,
        right: (j['right'] as num?)?.toInt() ?? 0,
        subjects: [
          for (final s in (j['subjects'] as List? ?? const []).whereType<Map>())
            SubjectResult.fromJson(Map<String, dynamic>.from(s)),
        ],
        weakTopics: [
          for (final t
              in (j['weakTopics'] as List? ?? const []).whereType<Map>())
            (
              topicId: (t['topicId'] as num).toInt(),
              asked: (t['asked'] as num?)?.toInt() ?? 0,
              right: (t['right'] as num?)?.toInt() ?? 0,
            ),
        ],
      );
}

/// A starting test as it stands: a question to answer, or the result.
class StartTest {
  final String id;
  final String examCode;
  final String name;
  final String institution;
  final int questions;
  final int minutes;
  final int answered;
  final StartQuestion? question;
  final StartResult? result;

  const StartTest({
    required this.id,
    required this.examCode,
    required this.name,
    required this.institution,
    required this.questions,
    required this.minutes,
    required this.answered,
    this.question,
    this.result,
  });

  factory StartTest.fromJson(Map<String, dynamic> j) => StartTest(
        id: j['testId'] as String,
        examCode: j['blueprintCode'] as String? ?? '',
        name: j['name'] as String? ?? '',
        institution: j['institutionCode'] as String? ?? '',
        questions: (j['questions'] as num?)?.toInt() ?? 0,
        minutes: (j['minutes'] as num?)?.toInt() ?? 0,
        answered: (j['answered'] as num?)?.toInt() ?? 0,
        question: j['question'] is Map
            ? StartQuestion.fromJson(Map<String, dynamic>.from(j['question']))
            : null,
        result: j['result'] is Map
            ? StartResult.fromJson(Map<String, dynamic>.from(j['result']))
            : null,
      );
}

enum MilestoneState { toDo, building, toProve, onTarget }

class PlanMilestone {
  final int place;
  final int topicId;
  final String subjectCode;
  final double share;
  final MilestoneState state;
  final int? movedFrom;

  /// Why it stands here, written by the server in both languages.
  final String reason;
  final String reasonBn;

  const PlanMilestone({
    required this.place,
    required this.topicId,
    required this.subjectCode,
    required this.share,
    required this.state,
    this.movedFrom,
    required this.reason,
    required this.reasonBn,
  });

  factory PlanMilestone.fromJson(Map<String, dynamic> j) {
    final reason = j['reason'] is Map ? j['reason'] as Map : const {};
    return PlanMilestone(
      place: (j['place'] as num).toInt(),
      topicId: (j['topicId'] as num).toInt(),
      subjectCode: j['subjectCode'] as String? ?? '',
      share: (j['share'] as num?)?.toDouble() ?? 0,
      state: switch (j['state']) {
        'building' => MilestoneState.building,
        'to_prove' => MilestoneState.toProve,
        'on_target' => MilestoneState.onTarget,
        _ => MilestoneState.toDo,
      },
      movedFrom: (j['movedFrom'] as num?)?.toInt(),
      reason: reason['en'] as String? ?? '',
      reasonBn: reason['bn'] as String? ?? '',
    );
  }
}

/// What to work on for one exam, most to win first (GET /api/v2/me/plan).
class LearnerPlan {
  final String examCode;
  final String name;
  final String institution;
  final double target;
  final List<SubjectResult> subjects;
  final List<PlanMilestone> milestones;

  /// Topics that come after the ones listed.
  final int later;

  const LearnerPlan({
    required this.examCode,
    required this.name,
    required this.institution,
    required this.target,
    required this.subjects,
    required this.milestones,
    required this.later,
  });

  factory LearnerPlan.fromJson(Map<String, dynamic> j) => LearnerPlan(
        examCode: j['blueprintCode'] as String? ?? '',
        name: j['name'] as String? ?? '',
        institution: j['institutionCode'] as String? ?? '',
        target: (j['target'] as num?)?.toDouble() ?? 0,
        subjects: [
          for (final s in (j['subjects'] as List? ?? const []).whereType<Map>())
            SubjectResult.fromJson(Map<String, dynamic>.from(s)),
        ],
        milestones: [
          for (final m
              in (j['milestones'] as List? ?? const []).whereType<Map>())
            PlanMilestone.fromJson(Map<String, dynamic>.from(m)),
        ],
        later: (j['later'] as num?)?.toInt() ?? 0,
      );
}

/// The starting test and the plan it makes. A null answer means the request
/// failed: it is never taken for "there is none".
class PlanRepository {
  final ResilientApiClient _client;

  PlanRepository({ResilientApiClient? client})
      : _client = client ?? ResilientApiClient();

  static const _patience = Duration(seconds: 15);

  Map<String, String> _headers() {
    final token = SupabaseService().currentAccessToken;
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Map<String, dynamic>? _json(dynamic res) {
    if (res == null || res.statusCode < 200 || res.statusCode > 299) return null;
    final d = jsonDecode(res.body);
    return d is Map<String, dynamic> ? d : null;
  }

  Future<Map<String, dynamic>?> _get(String path) async {
    try {
      return _json(await _client.getWithFallback(path,
          headers: _headers(), timeout: _patience));
    } catch (_) {
      return null;
    }
  }

  /// [institutions]: the universities the learner aims at, first choice first.
  Future<List<StartExam>?> fetchExams(Iterable<String> institutions) async {
    final j = await _get(Uri(
        path: '/api/v2/start-test/options',
        queryParameters: {'institutions': institutions.join(',')}).toString());
    return j == null
        ? null
        : [
            for (final e in (j['exams'] as List? ?? const []).whereType<Map>())
              StartExam.fromJson(Map<String, dynamic>.from(e)),
          ];
  }

  /// The open test, otherwise the last finished one.
  Future<({StartTest? test})?> fetchTest() async {
    final j = await _get('/api/v2/start-test');
    if (j == null) return null;
    final t = j['test'];
    return (
      test: t is Map ? StartTest.fromJson(Map<String, dynamic>.from(t)) : null
    );
  }

  Future<StartTest?> start(String examCode) async {
    try {
      final j = _json(await _client.postWithFallback('/api/v2/start-test',
          headers: _headers(),
          body: jsonEncode({'blueprintCode': examCode}),
          timeout: _patience));
      return j == null ? null : StartTest.fromJson(j);
    } catch (_) {
      return null;
    }
  }

  /// [chosen] 0 is "I don't know". Sending the same answer again is safe.
  Future<StartTest?> answer(
      String testId, int position, int chosen, int ms) async {
    try {
      final j = _json(await _client.putWithFallback(
          '/api/v2/start-test/$testId/answers/$position',
          headers: _headers(),
          body: jsonEncode({'chosen': chosen, 'ms': ms}),
          timeout: _patience));
      return j == null ? null : StartTest.fromJson(j);
    } catch (_) {
      return null;
    }
  }

  Future<({LearnerPlan? plan})?> fetchPlan() async {
    final j = await _get('/api/v2/me/plan');
    if (j == null) return null;
    final p = j['plan'];
    return (
      plan: p is Map ? LearnerPlan.fromJson(Map<String, dynamic>.from(p)) : null
    );
  }
}
