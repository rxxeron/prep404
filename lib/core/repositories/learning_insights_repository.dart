import 'dart:convert';
import '../network/resilient_api_client.dart';
import '../services/supabase_service.dart';

/// Subject/topic standing for the learner (GET /api/v2/me/insights).
class SubjectStanding {
  final String subjectCode;
  final int seen;
  final int? accuracy;
  final int mastery;
  final int topicsPractised;
  final List<int> weakTopicIds;
  final int openMistakes;

  const SubjectStanding({
    required this.subjectCode,
    required this.seen,
    required this.accuracy,
    required this.mastery,
    required this.topicsPractised,
    required this.weakTopicIds,
    required this.openMistakes,
  });

  factory SubjectStanding.fromJson(Map<String, dynamic> j) => SubjectStanding(
        subjectCode: j['subjectCode'] as String? ?? 'unknown',
        seen: (j['seen'] as num?)?.toInt() ?? 0,
        accuracy: (j['accuracy'] as num?)?.toInt(),
        mastery: (j['mastery'] as num?)?.toInt() ?? 0,
        topicsPractised: (j['topicsPractised'] as num?)?.toInt() ?? 0,
        weakTopicIds: ((j['weakTopicIds'] as List?) ?? const [])
            .map((e) => (e as num).toInt())
            .toList(),
        openMistakes: (j['openMistakes'] as num?)?.toInt() ?? 0,
      );
}

class TopicStanding {
  final int topicId;
  final String subjectCode;
  final int seen;
  final int? accuracy;
  final int mastery;
  final String level; // new | weak | learning | strong | mastered
  final int openMistakes;

  const TopicStanding({
    required this.topicId,
    required this.subjectCode,
    required this.seen,
    required this.accuracy,
    required this.mastery,
    required this.level,
    required this.openMistakes,
  });

  factory TopicStanding.fromJson(Map<String, dynamic> j) => TopicStanding(
        topicId: (j['topicId'] as num).toInt(),
        subjectCode: j['subjectCode'] as String? ?? 'unknown',
        seen: (j['seen'] as num?)?.toInt() ?? 0,
        accuracy: (j['accuracy'] as num?)?.toInt(),
        mastery: (j['mastery'] as num?)?.toInt() ?? 0,
        level: j['level'] as String? ?? 'new',
        openMistakes: (j['openMistakes'] as num?)?.toInt() ?? 0,
      );
}

class Recommendation {
  final String kind; // review_mistakes | practice_topic | practice_subject | build_baseline
  final String reason;
  final int? topicId;
  final String? subjectCode;

  /// Ready body for POST /api/v2/practice/sessions (null = open the mistake vault).
  final Map<String, dynamic>? practice;

  const Recommendation({
    required this.kind,
    required this.reason,
    this.topicId,
    this.subjectCode,
    this.practice,
  });

  factory Recommendation.fromJson(Map<String, dynamic> j) => Recommendation(
        kind: j['kind'] as String? ?? '',
        reason: j['reason'] as String? ?? '',
        topicId: (j['topicId'] as num?)?.toInt(),
        subjectCode: j['subjectCode'] as String?,
        practice: j['practice'] is Map
            ? Map<String, dynamic>.from(j['practice'] as Map)
            : null,
      );
}

class LearnerInsights {
  final List<SubjectStanding> subjects;
  final List<TopicStanding> weakTopics;
  final List<TopicStanding> strengths;
  final List<Recommendation> recommendations;

  const LearnerInsights({
    required this.subjects,
    required this.weakTopics,
    required this.strengths,
    required this.recommendations,
  });

  bool get isEmpty => subjects.isEmpty && recommendations.isEmpty;

  factory LearnerInsights.fromJson(Map<String, dynamic> j) {
    List<Map<String, dynamic>> list(String k) => ((j[k] as List?) ?? const [])
        .whereType<Map>()
        .map((m) => Map<String, dynamic>.from(m))
        .toList();
    return LearnerInsights(
      subjects: list('subjects').map(SubjectStanding.fromJson).toList(),
      weakTopics: list('weakTopics').map(TopicStanding.fromJson).toList(),
      strengths: list('strengths').map(TopicStanding.fromJson).toList(),
      recommendations:
          list('recommendations').map(Recommendation.fromJson).toList(),
    );
  }
}

class CurriculumSubject {
  final int id;
  final String code;
  final String name;
  const CurriculumSubject(
      {required this.id, required this.code, required this.name});
}

/// One question in a v2 practice session (options come without the key).
class PracticeItem {
  final int position;
  final String questionId;
  final int topicId;
  final String stem;
  final List<({int pos, String body})> options;

  const PracticeItem({
    required this.position,
    required this.questionId,
    required this.topicId,
    required this.stem,
    required this.options,
  });

  factory PracticeItem.fromJson(Map<String, dynamic> j) => PracticeItem(
        position: (j['position'] as num).toInt(),
        questionId: j['questionId'] as String,
        topicId: (j['topicId'] as num?)?.toInt() ?? 0,
        stem: j['stem'] as String? ?? '',
        options: ((j['options'] as List?) ?? const [])
            .whereType<Map>()
            .map((o) => (
                  pos: (o['pos'] as num).toInt(),
                  body: o['body'] as String? ?? '',
                ))
            .toList(),
      );
}

class PracticeReview {
  final int position;
  final int chosen;
  final int? correctOption;
  final String? explanation;
  const PracticeReview(
      {required this.position,
      required this.chosen,
      this.correctOption,
      this.explanation});
}

class PracticeSession {
  final String id;
  final List<PracticeItem> items;
  final int? correct;
  final int? wrong;
  final int? skipped;
  final List<PracticeReview> review;

  const PracticeSession({
    required this.id,
    required this.items,
    this.correct,
    this.wrong,
    this.skipped,
    this.review = const [],
  });

  factory PracticeSession.fromJson(Map<String, dynamic> j) => PracticeSession(
        id: j['sessionId'] as String,
        items: ((j['items'] as List?) ?? const [])
            .whereType<Map>()
            .map((m) => PracticeItem.fromJson(Map<String, dynamic>.from(m)))
            .toList(),
        correct: (j['correct'] as num?)?.toInt(),
        wrong: (j['wrong'] as num?)?.toInt(),
        skipped: (j['skipped'] as num?)?.toInt(),
        review: ((j['review'] as List?) ?? const [])
            .whereType<Map>()
            .map((r) => PracticeReview(
                  position: (r['position'] as num).toInt(),
                  chosen: (r['chosen'] as num?)?.toInt() ?? 0,
                  correctOption: (r['correctOption'] as num?)?.toInt(),
                  explanation: r['explanation'] as String?,
                ))
            .toList(),
      );
}

/// Learner-side v2 calls for insights and subject/topic practice.
class LearningInsightsRepository {
  final ResilientApiClient _client;
  LearningInsightsRepository({ResilientApiClient? client})
      : _client = client ?? ResilientApiClient();

  Map<String, String> _headers() {
    final token = SupabaseService().currentAccessToken;
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Map<String, dynamic>? _json(dynamic res, {Set<int> ok = const {200}}) {
    if (res == null || !ok.contains(res.statusCode)) return null;
    final d = jsonDecode(res.body);
    return d is Map<String, dynamic> ? d : null;
  }

  Future<LearnerInsights?> fetchInsights() async {
    try {
      final j = _json(await _client.getWithFallback('/api/v2/me/insights',
          headers: _headers()));
      return j == null ? null : LearnerInsights.fromJson(j);
    } catch (_) {
      return null;
    }
  }

  Future<List<CurriculumSubject>> fetchSubjects() async {
    try {
      final j = _json(await _client.getWithFallback(
          '/api/v2/curriculum/subjects',
          headers: _headers()));
      return ((j?['subjects'] as List?) ?? const [])
          .whereType<Map>()
          .map((s) => CurriculumSubject(
                id: (s['id'] as num).toInt(),
                code: s['code'] as String,
                name: s['name'] as String,
              ))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  /// topicId -> name for one subject.
  Future<Map<int, String>> fetchTopicNames(int subjectId) async {
    try {
      final j = _json(await _client.getWithFallback(
          '/api/v2/curriculum/subjects/$subjectId/chapters',
          headers: _headers()));
      final out = <int, String>{};
      for (final c in ((j?['chapters'] as List?) ?? const []).whereType<Map>()) {
        for (final t in ((c['topics'] as List?) ?? const []).whereType<Map>()) {
          out[(t['id'] as num).toInt()] = t['name'] as String;
        }
      }
      return out;
    } catch (_) {
      return const {};
    }
  }

  /// [request] is a POST /api/v2/practice/sessions body, e.g. a recommendation's `practice`.
  Future<PracticeSession?> startPractice(Map<String, dynamic> request) async {
    try {
      final j = _json(
          await _client.postWithFallback('/api/v2/practice/sessions',
              headers: _headers(), body: jsonEncode(request)),
          ok: {200, 201});
      return j == null ? null : PracticeSession.fromJson(j);
    } catch (_) {
      return null;
    }
  }

  /// answers: chosen option pos per item, 0 = skipped.
  Future<PracticeSession?> submitPractice(
      String sessionId, List<int> answers, List<int> answerMs) async {
    try {
      final j = _json(await _client.postWithFallback(
          '/api/v2/practice/sessions/$sessionId/submit',
          headers: _headers(),
          body: jsonEncode({'answers': answers, 'answerMs': answerMs})));
      return j == null ? null : PracticeSession.fromJson(j);
    } catch (_) {
      return null;
    }
  }
}
