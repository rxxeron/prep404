import 'dart:convert';

import '../network/resilient_api_client.dart';
import '../services/supabase_service.dart';
import 'learning_insights_repository.dart';

/// One section of a running or finished real exam.
class RealExamSection {
  final String name;
  final String kind;

  /// Positions of its first and last question; 0 for writing and drawing.
  final int from;
  final int to;
  final int questions;

  /// The number of questions is ours: the university does not publish it.
  final bool estimated;
  final num? marks;
  final int? minutes;

  /// What to write or draw on paper.
  final String? task;

  const RealExamSection({
    required this.name,
    required this.kind,
    this.from = 0,
    this.to = 0,
    this.questions = 0,
    this.estimated = false,
    this.marks,
    this.minutes,
    this.task,
  });

  factory RealExamSection.fromJson(Map<String, dynamic> j) => RealExamSection(
        name: j['name'] as String,
        kind: j['kind'] as String,
        from: (j['from'] as num?)?.toInt() ?? 0,
        to: (j['to'] as num?)?.toInt() ?? 0,
        questions: (j['questions'] as num?)?.toInt() ?? 0,
        estimated: j['estimated'] == true,
        marks: j['marks'] as num?,
        minutes: (j['minutes'] as num?)?.toInt(),
        task: j['task'] as String?,
      );
}

/// How one section went; [marks] is null when nobody marked it.
class RealExamScore {
  final String name;
  final int questions;
  final int right;
  final int wrong;
  final int skipped;
  final num? marks;
  final num? outOf;

  const RealExamScore({
    required this.name,
    required this.questions,
    required this.right,
    required this.wrong,
    required this.skipped,
    this.marks,
    this.outOf,
  });

  factory RealExamScore.fromJson(Map<String, dynamic> j) => RealExamScore(
        name: j['name'] as String,
        questions: (j['questions'] as num).toInt(),
        right: (j['right'] as num).toInt(),
        wrong: (j['wrong'] as num).toInt(),
        skipped: (j['skipped'] as num).toInt(),
        marks: j['marks'] as num?,
        outOf: j['outOf'] as num?,
      );
}

/// Where the clocks stand, counted from when the server said it: a wrong
/// clock on the phone takes no time away.
class RealExamClock {
  final bool isOver;
  final int? section;
  final Duration left;
  final Duration? sectionLeft;

  const RealExamClock({
    required this.isOver,
    this.section,
    required this.left,
    this.sectionLeft,
  });

  factory RealExamClock.fromJson(Map<String, dynamic> j) {
    final now = DateTime.parse('${j['now']}');
    final end = j['sectionDeadlineAt'];
    return RealExamClock(
      isOver: j['status'] == 'graded',
      section: (j['section'] as num?)?.toInt(),
      left: DateTime.parse('${j['deadlineAt']}').difference(now),
      sectionLeft: end == null ? null : DateTime.parse('$end').difference(now),
    );
  }
}

class RealExam {
  final String id;
  final String examCode;
  final String name;
  final RealExamClock clock;

  /// Every section has its own clock, and only the open one is shown.
  final bool timed;
  final bool timeEstimated;
  final List<RealExamSection> sections;

  /// The questions that may be seen now, by position.
  final List<PracticeItem> items;
  final Map<int, PracticeReview> review;
  final List<int> answers;
  final List<RealExamScore> scores;
  final num? marks;
  final num? outOf;

  const RealExam({
    required this.id,
    required this.examCode,
    required this.name,
    required this.clock,
    required this.timed,
    this.timeEstimated = false,
    required this.sections,
    required this.items,
    this.review = const {},
    required this.answers,
    this.scores = const [],
    this.marks,
    this.outOf,
  });

  factory RealExam.fromJson(Map<String, dynamic> j) {
    List<Map<String, dynamic>> maps(Object? v) => [
          for (final m in (v as List? ?? const []).whereType<Map>())
            Map<String, dynamic>.from(m)
        ];
    final clock = RealExamClock.fromJson(j);
    final result = j['result'];
    final items = maps(j['items']);
    return RealExam(
      id: j['mockId'] as String,
      examCode: j['examCode'] as String,
      name: j['name'] as String,
      clock: clock,
      timed: j['timed'] == true,
      timeEstimated: j['timeEstimated'] == true,
      sections: maps(j['sections']).map(RealExamSection.fromJson).toList(),
      items: items.map(PracticeItem.fromJson).toList(),
      review: {
        if (clock.isOver)
          for (final i in items)
            (i['position'] as num).toInt(): PracticeReview(
              position: (i['position'] as num).toInt(),
              chosen: (i['chosen'] as num?)?.toInt() ?? 0,
              correctOption: (i['correctOption'] as num?)?.toInt(),
              explanation: i['explanation'] as String?,
            )
      },
      answers: [for (final a in j['answers'] as List) (a as num).toInt()],
      scores: result is Map
          ? maps(result['sections']).map(RealExamScore.fromJson).toList()
          : const [],
      marks: result is Map ? result['marks'] as num? : null,
      outOf: result is Map ? result['outOf'] as num? : null,
    );
  }
}

/// A finished one in the list.
typedef PastRealExam = ({
  String id,
  String examCode,
  num marks,
  num outOf,
  DateTime startedAt
});

/// An answer from the server: the exam, or the word it refused with. Both are
/// null when nothing came back.
typedef RealExamReply = ({RealExam? exam, String? refused});

/// "Real exam": /api/v2/mocks.
class RealExamRepository {
  RealExamRepository({ResilientApiClient? client})
      : _client = client ?? ResilientApiClient();
  final ResilientApiClient _client;

  /// Drawing a whole paper takes the server a moment.
  static const _patience = Duration(seconds: 25);
  static const _path = '/api/v2/mocks';

  Map<String, String> _headers() {
    final token = SupabaseService().currentAccessToken;
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Map<String, dynamic>? _ok(dynamic res) =>
      res != null && res.statusCode >= 200 && res.statusCode < 300
          ? jsonDecode(res.body as String) as Map<String, dynamic>
          : null;

  RealExamReply _reply(dynamic res) {
    final j = _ok(res);
    if (j != null) return (exam: RealExam.fromJson(j), refused: null);
    if (res != null && res.statusCode >= 400 && res.statusCode < 500) {
      final e = jsonDecode(res.body as String);
      return (exam: null, refused: e is Map ? '${e['error']}' : 'refused');
    }
    return (exam: null, refused: null);
  }

  Future<RealExamReply> _try(Future<dynamic> Function() ask) async {
    try {
      return _reply(await ask());
    } catch (_) {
      return (exam: null, refused: null);
    }
  }

  /// The one that is running; `known` is false when the server gave no answer.
  Future<({bool known, RealExam? exam})> fetchOpen() async {
    try {
      final j = _ok(
          await _client.getWithFallback('$_path/open', headers: _headers()));
      if (j == null) return (known: false, exam: null);
      final m = j['mock'];
      return (
        known: true,
        exam: m is Map ? RealExam.fromJson(Map<String, dynamic>.from(m)) : null
      );
    } catch (_) {
      return (known: false, exam: null);
    }
  }

  Future<List<PastRealExam>> fetchPast() async {
    try {
      final j = _ok(await _client.getWithFallback(_path, headers: _headers()));
      return [
        for (final m in (j?['items'] as List? ?? const []).whereType<Map>())
          (
            id: m['mockId'] as String,
            examCode: m['examCode'] as String,
            marks: m['marks'] as num,
            outOf: m['outOf'] as num,
            startedAt: DateTime.parse('${m['startedAt']}').toLocal(),
          )
      ];
    } catch (_) {
      return const [];
    }
  }

  /// [choices]: section number → the subjects the learner takes there.
  Future<RealExamReply> start(
          String examCode, Map<int, List<String>> choices) =>
      _try(() => _client.postWithFallback(_path,
          headers: _headers(),
          body: jsonEncode({
            'examCode': examCode,
            'choices': {for (final e in choices.entries) '${e.key}': e.value},
          }),
          timeout: _patience));

  Future<RealExamReply> fetch(String id) =>
      _try(() => _client.getWithFallback('$_path/$id', headers: _headers()));

  /// Null when it could not be saved.
  Future<RealExamClock?> save(
      String id, List<int> answers, List<int> ms) async {
    try {
      final j = _ok(await _client.putWithFallback('$_path/$id/answers',
          headers: _headers(),
          body: jsonEncode({'answers': answers, 'answerMs': ms})));
      return j == null ? null : RealExamClock.fromJson(j);
    } catch (_) {
      return null;
    }
  }

  /// Closes [section] before its time is over.
  Future<RealExamReply> next(
          String id, int section, List<int> answers, List<int> ms) =>
      _try(() => _client.postWithFallback('$_path/$id/next',
          headers: _headers(),
          body: jsonEncode(
              {'answers': answers, 'answerMs': ms, 'section': section})));

  /// Sending it again is safe.
  Future<RealExamReply> submit(String id, List<int> answers, List<int> ms) =>
      _try(() => _client.postWithFallback('$_path/$id/submit',
          headers: _headers(),
          body: jsonEncode({'answers': answers, 'answerMs': ms}),
          timeout: _patience));
}
