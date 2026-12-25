import 'dart:convert';
import '../network/resilient_api_client.dart';
import '../services/supabase_service.dart';
import '../utils/question_clean.dart';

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

  factory TopicStanding.fromJson(Map<String, dynamic> j) {
    final seen = (j['seen'] as num?)?.toInt() ?? 0;
    final correct = (j['correct'] as num?)?.toInt();
    final rawMastery = (j['mastery'] as num?)?.toInt();
    final ewma = (j['ewma'] as num?)?.toDouble();
    final mastery = rawMastery ?? (ewma != null ? (ewma * 100).round().clamp(0, 100) : 0);
    final rawAccuracy = (j['accuracy'] as num?)?.toInt();
    final accuracy = rawAccuracy ?? (correct != null && seen > 0 ? ((correct / seen) * 100).round() : null);
    final level = (j['level'] as String?) ??
        (seen == 0
            ? 'new'
            : mastery >= 80
                ? 'mastered'
                : mastery >= 65
                    ? 'strong'
                    : mastery >= 40
                        ? 'learning'
                        : 'weak');
    return TopicStanding(
      topicId: ((j['topicId'] ?? j['topic_id']) as num).toInt(),
      subjectCode: (j['subjectCode'] ?? j['subject_code']) as String? ?? 'general',
      seen: seen,
      accuracy: accuracy,
      mastery: mastery,
      level: level,
      openMistakes: ((j['openMistakes'] ?? j['open_mistakes']) as num?)?.toInt() ?? 0,
    );
  }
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

  bool get isEmpty =>
      subjects.isEmpty &&
      weakTopics.isEmpty &&
      strengths.isEmpty &&
      recommendations.isEmpty;

  factory LearnerInsights.fromJson(Map<String, dynamic> j) {
    List<Map<String, dynamic>> list(String k) => ((j[k] as List?) ?? const [])
        .whereType<Map>()
        .map((m) => Map<String, dynamic>.from(m))
        .toList();

    final rawSubjects = list('subjects').map(SubjectStanding.fromJson).toList();
    final rawWeak = (list('weakTopics').isNotEmpty
            ? list('weakTopics')
            : list('weakestTopics'))
        .map(TopicStanding.fromJson)
        .toList();
    final rawStrengths = (list('strengths').isNotEmpty
            ? list('strengths')
            : list('strongestTopics'))
        .map(TopicStanding.fromJson)
        .toList();
    var recs = list('recommendations').map(Recommendation.fromJson).toList();

    // Synthesize actionable recommendations from weakest topics when v2 /me/insights omits them.
    if (recs.isEmpty && rawWeak.isNotEmpty) {
      recs = rawWeak
          .take(3)
          .map(
            (t) => Recommendation(
              kind: 'practice_topic',
              reason:
                  'Mastery is ${t.mastery}% (${t.seen} answered) — drill this topic to lift your score.',
              topicId: t.topicId,
              subjectCode: t.subjectCode == 'general' ? null : t.subjectCode,
              practice: {'topicId': t.topicId, 'count': 10},
            ),
          )
          .toList();
    }

    return LearnerInsights(
      subjects: rawSubjects,
      weakTopics: rawWeak,
      strengths: rawStrengths,
      recommendations: recs,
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

/// A topic from the public curriculum, with its live question count and HSC paper/chapter.
class CurriculumTopic {
  final int id;
  final String name;
  final String nameBn;
  final String subjectCode;
  final String subjectName;
  final int questions;
  final int? chapterId;
  final String chapterName;
  final String chapterNameBn;
  final int? paper;
  final int? chapterNumber;
  const CurriculumTopic({
    required this.id,
    required this.name,
    this.nameBn = '',
    required this.subjectCode,
    required this.subjectName,
    required this.questions,
    this.chapterId,
    this.chapterName = '',
    this.chapterNameBn = '',
    this.paper,
    this.chapterNumber,
  });

  String label({required bool bangla}) =>
      bangla && nameBn.isNotEmpty ? nameBn : name;

  String chapterLabel({required bool bangla}) =>
      bangla && chapterNameBn.isNotEmpty ? chapterNameBn : chapterName;
}

/// What this learner has done in one topic (GET /api/v2/me/practice-map).
class TopicPractice {
  final int topicId;
  final int seen;
  final int correct;

  /// 0-100 (the server sends 0-1).
  final int mastery;
  final String level; // new | weak | learning | strong | mastered
  final int openMistakes;

  const TopicPractice({
    required this.topicId,
    required this.seen,
    required this.correct,
    required this.mastery,
    required this.level,
    required this.openMistakes,
  });

  int get accuracy => seen > 0 ? (correct / seen * 100).round() : 0;

  factory TopicPractice.fromJson(Map<String, dynamic> j) => TopicPractice(
        topicId: (j['topicId'] as num).toInt(),
        seen: (j['seen'] as num?)?.toInt() ?? 0,
        correct: (j['correct'] as num?)?.toInt() ?? 0,
        mastery: (((j['mastery'] as num?) ?? 0) * 100).round(),
        level: j['level'] as String? ?? 'new',
        openMistakes: (j['openMistakes'] as num?)?.toInt() ?? 0,
      );
}

/// The learner's own place in this week's league.
class LeagueStanding {
  final int rank;
  final int size;
  final int weeklyXp;

  /// XP needed to reach the learner above; null for first place.
  final int? xpToNext;
  const LeagueStanding({
    required this.rank,
    required this.size,
    required this.weeklyXp,
    this.xpToNext,
  });
}

/// The server's verdict on one answer
/// (PUT /api/v2/practice/sessions/:id/items/:position).
class PracticeVerdict {
  final int position;
  final int chosen;

  /// null when the question is in an exam that is still open.
  final bool? correct;
  final int? correctOption;
  final String? explanation;

  const PracticeVerdict({
    required this.position,
    required this.chosen,
    this.correct,
    this.correctOption,
    this.explanation,
  });

  factory PracticeVerdict.fromJson(Map<String, dynamic> j) => PracticeVerdict(
        position: (j['position'] as num).toInt(),
        chosen: (j['chosen'] as num).toInt(),
        correct: j['correct'] as bool?,
        correctOption: (j['correctOption'] as num?)?.toInt(),
        explanation: j['explanation'] as String?,
      );
}

/// One question in a v2 practice session (options come without the key).
class PracticeItem {
  final int position;
  final String questionId;
  final int topicId;
  final String stem;

  /// The text the question is about, when it has one.
  final String? passage;
  final List<({int pos, String body})> options;

  const PracticeItem({
    required this.position,
    required this.questionId,
    required this.topicId,
    required this.stem,
    this.passage,
    required this.options,
  });

  factory PracticeItem.fromJson(Map<String, dynamic> j) => PracticeItem(
        position: (j['position'] as num).toInt(),
        questionId: j['questionId'] as String,
        topicId: (j['topicId'] as num?)?.toInt() ?? 0,
        stem: QuestionClean.stem(j['stem'] as String? ?? ''),
        passage: j['passage'] as String?,
        options: ((j['options'] as List?) ?? const [])
            .whereType<Map>()
            .map((o) => (
                  pos: (o['pos'] as num).toInt(),
                  body: QuestionClean.option(o['body'] as String? ?? ''),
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

  /// Answers checked earlier, when a paper that was left is picked up again.
  final List<PracticeVerdict> answered;

  const PracticeSession({
    required this.id,
    required this.items,
    this.correct,
    this.wrong,
    this.skipped,
    this.review = const [],
    this.answered = const [],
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
        answered: ((j['answered'] as List?) ?? const [])
            .whereType<Map>()
            .map((m) => PracticeVerdict.fromJson(Map<String, dynamic>.from(m)))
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

  /// The chapters of a practice path, such as the private universities'
  /// syllabus; empty when the server has no such path, null when the request
  /// failed.
  Future<List<PathChapter>?> fetchPath(String path) async {
    try {
      final res = await _client.getWithFallback('/api/v2/practice/paths/$path',
          headers: _headers());
      if (res?.statusCode == 404) return const [];
      final list = _json(res)?['chapters'];
      if (list is! List) return null;
      return [for (final c in list.whereType<Map>()) PathChapter.fromJson(c)];
    } catch (_) {
      return null;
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

  static List<CurriculumTopic>? _curriculum;

  /// Every topic that has questions; null when the request failed. The list is
  /// kept while the app is open; [refresh] asks the server again.
  Future<List<CurriculumTopic>?> fetchCurriculum({bool refresh = false}) async {
    final shared = identical(_client, ResilientApiClient());
    if (shared && !refresh && _curriculum != null) return _curriculum;
    try {
      final j = _json(await _client.getWithFallback('/api/v2/curriculum/tree',
          headers: _headers()));
      if (j == null || j['tree'] is! List) return null;
      final out = <CurriculumTopic>[];
      for (final s in (j['tree'] as List).whereType<Map>()) {
        for (final c in ((s['chapters'] as List?) ?? const []).whereType<Map>()) {
          for (final t in ((c['topics'] as List?) ?? const []).whereType<Map>()) {
            final questions = (t['approvedQuestions'] as num?)?.toInt() ?? 0;
            if (questions == 0) continue;
            out.add(CurriculumTopic(
              id: (t['id'] as num).toInt(),
              name: t['name'] as String,
              nameBn: t['nameBn'] as String? ?? '',
              subjectCode: s['code'] as String,
              subjectName: s['name'] as String,
              questions: questions,
              chapterId: (c['id'] as num?)?.toInt(),
              chapterName: c['name'] as String? ?? '',
              chapterNameBn: c['nameBn'] as String? ?? '',
              paper: (c['paper'] as num?)?.toInt(),
              chapterNumber: (c['chapterNumber'] as num?)?.toInt(),
            ));
          }
        }
      }
      if (shared && out.isNotEmpty) _curriculum = out;
      return out;
    } catch (_) {
      return null;
    }
  }

  /// Topics this learner has practised; null when the request failed.
  Future<List<TopicPractice>?> fetchPracticeMap() async {
    try {
      final j = _json(await _client.getWithFallback('/api/v2/me/practice-map',
          headers: _headers()));
      if (j == null || j['nodes'] is! List) return null;
      return (j['nodes'] as List)
          .whereType<Map>()
          .map((m) => TopicPractice.fromJson(Map<String, dynamic>.from(m)))
          .toList();
    } catch (_) {
      return null;
    }
  }

  /// Question ids of the learner's open mistakes, most missed first; null when
  /// the request failed.
  Future<List<String>?> fetchMistakeIds({int? topicId, int limit = 10}) async {
    try {
      final j = _json(await _client.getWithFallback(
          '/api/v2/me/vault${topicId == null ? '' : '?topicId=$topicId'}',
          headers: _headers()));
      if (j == null || j['items'] is! List) return null;
      return (j['items'] as List)
          .whereType<Map>()
          .map((m) => m['question_id'] as String)
          .take(limit)
          .toList();
    } catch (_) {
      return null;
    }
  }

  /// null when the learner has no league this week or the request failed.
  Future<LeagueStanding?> fetchLeague({String? userId}) async {
    final me = userId ?? SupabaseService().currentUser?.id;
    if (me == null) return null;
    try {
      final j = _json(await _client.getWithFallback('/api/v2/me/league',
          headers: _headers()));
      final league = j?['league'];
      if (league is! Map) return null;
      final rows =
          ((league['standings'] as List?) ?? const []).whereType<Map>().toList();
      int xp(Map r) => (num.tryParse('${r['weekly_xp']}') ?? 0).toInt();
      final at = rows.indexWhere((r) => r['user_id'] == me);
      if (at < 0) return null;
      return LeagueStanding(
        rank: at + 1,
        size: rows.length,
        weeklyXp: xp(rows[at]),
        xpToNext: at == 0 ? null : xp(rows[at - 1]) - xp(rows[at]),
      );
    } catch (_) {
      return null;
    }
  }

  /// Opens a session. [key] makes a repeated request return the same session.
  /// `noQuestions` is the server saying this selection has none.
  Future<({PracticeSession? session, bool noQuestions})> openPractice(
      Map<String, dynamic> request, String key) async {
    try {
      final res = await _client.postWithFallback('/api/v2/practice/sessions',
          headers: {..._headers(), 'Idempotency-Key': key},
          body: jsonEncode(request),
          timeout: const Duration(seconds: 12));
      final j = _json(res, ok: {200, 201});
      return (
        session: j == null ? null : PracticeSession.fromJson(j),
        noQuestions: res?.statusCode == 409,
      );
    } catch (_) {
      return (session: null, noQuestions: false);
    }
  }

  /// Sends one answer and returns the verdict. If an earlier try did reach the
  /// server, that answer stands and its verdict is returned.
  Future<PracticeVerdict?> answerPractice(
      String sessionId, int position, int chosen, int ms) async {
    try {
      final res = await _client.putWithFallback(
          '/api/v2/practice/sessions/$sessionId/items/$position',
          headers: _headers(),
          body: jsonEncode({'chosen': chosen, 'ms': ms}));
      if (res?.statusCode == 409) {
        final s = _json(await _client.getWithFallback(
            '/api/v2/practice/sessions/$sessionId',
            headers: _headers()));
        for (final a in ((s?['answered'] as List?) ?? const []).whereType<Map>()) {
          if (a['position'] == position) {
            return PracticeVerdict.fromJson(Map<String, dynamic>.from(a));
          }
        }
        return null;
      }
      final j = _json(res);
      return j == null ? null : PracticeVerdict.fromJson(j);
    } catch (_) {
      return null;
    }
  }
}

/// One chapter of a practice path (GET /api/v2/practice/paths/:path).
class PathChapter {
  final String code;
  final String subjectCode;
  final int number;
  final String name;
  final String nameBn;
  final String about;
  final int questions;

  /// Questions this learner has answered.
  final int done;

  const PathChapter({
    required this.code,
    required this.subjectCode,
    required this.number,
    required this.name,
    this.nameBn = '',
    this.about = '',
    this.questions = 0,
    this.done = 0,
  });

  factory PathChapter.fromJson(Map<dynamic, dynamic> j) => PathChapter(
        code: '${j['code']}',
        subjectCode: '${j['subjectCode']}',
        number: (j['number'] as num?)?.toInt() ?? 0,
        name: '${j['name'] ?? ''}',
        nameBn: '${j['nameBn'] ?? ''}',
        about: '${j['about'] ?? ''}',
        questions: (j['questions'] as num?)?.toInt() ?? 0,
        done: (j['done'] as num?)?.toInt() ?? 0,
      );
}
