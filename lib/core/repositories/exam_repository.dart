import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';
import '../errors/app_logger.dart';
import '../models/question.dart';
import '../models/attempt_result.dart';
import '../models/exam_models.dart';
import '../models/mistake_vault.dart';
import '../models/study_streak.dart';
import '../models/notification_model.dart';
import '../services/cache_service.dart';
import '../services/supabase_service.dart';
import '../network/resilient_api_client.dart';
import 'app_bootstrap_repository.dart';
import '../models/negative_marking.dart';
import '../utils/dhaka_time.dart';

/// Central Exam & Question Bank Repository
/// Connected exclusively to the Prep404 Microservices API Gateway (:4040) with local cache resilience.
/// Zero hardcoded question fallback lists and zero direct client-to-Supabase table queries.
class ExamRepository {
  static final ExamRepository _instance = ExamRepository._internal();
  factory ExamRepository() => _instance;
  ExamRepository._internal();

  /// Default API URL (Backend Engine with dynamic host configuration)
  String get baseUrl => AppConfig.apiHost;

  final CacheService _cache = CacheService();
  final Map<String, String> _subjectSlugCache = {};

  Map<String, String> get _appAuthHeaders => {
        'X-Prep404-App-Client': AppConfig.appClientHeader,
        'Accept': 'application/json',
        if (SupabaseService().currentAccessToken != null)
          'Authorization': 'Bearer ${SupabaseService().currentAccessToken}',
      };

  /// Resolve human-readable subject slug to database UUID via Gateway bootstrap catalog
  Future<String?> resolveSubjectId(String slugOrId) async {
    if (slugOrId.contains('-') && slugOrId.length >= 32) return slugOrId;
    final lower = slugOrId.toLowerCase().trim();
    if (_subjectSlugCache.containsKey(lower)) return _subjectSlugCache[lower];

    await AppBootstrapRepository().fetchBootstrap();
    final subjects = AppBootstrapRepository().rawAcademicSubjects;
    for (final s in subjects) {
      final id = s['id']?.toString() ?? '';
      final slug = (s['slug'] ?? '').toString().toLowerCase();
      final name = (s['name'] ?? '').toString().toLowerCase();
      if (id.isNotEmpty && (slug.contains(lower) || name.contains(lower))) {
        _subjectSlugCache[lower] = id;
        _cache.write('subject_slug_$lower', id);
        return id;
      }
    }

    final cachedSub = _cache.read<String>('subject_slug_$lower');
    if (cachedSub != null) return cachedSub;

    return null;
  }

  /// Fetch questions dynamically from backend API with offline caching
  Future<List<Question>> fetchQuestions({
    String? subjectId,
    String? topicId,
    String? targetUni,
    int limit = 20,
  }) async {
    final cacheKey =
        'questions_${subjectId ?? 'all'}_${topicId ?? 'all'}_$limit';

    String? resolvedSubjectId = subjectId;
    if (subjectId != null && subjectId.isNotEmpty) {
      resolvedSubjectId = await resolveSubjectId(subjectId) ?? subjectId;
    }

    // 1. Backend server API endpoint
    try {
      final queryParams = <String, String>{
        if (resolvedSubjectId != null && resolvedSubjectId.isNotEmpty)
          'subjectId': resolvedSubjectId,
        if (topicId != null && topicId.isNotEmpty) 'topicId': topicId,
        if (targetUni != null && targetUni.isNotEmpty) 'targetUni': targetUni,
        'limit': limit.toString(),
      };
      final uri =
          Uri.parse('/api/v2/questions').replace(queryParameters: queryParams);
      final response = await _getWithFallback(uri.toString());

      if (response != null && response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final list = (data['questions'] as List? ?? [])
            .map((q) => Question.fromJson(q as Map<String, dynamic>))
            .where((q) => q.options.length >= 2)
            .toList();

        if (list.isNotEmpty) {
          _cache.write(cacheKey, response.body);
          return list;
        }
      }
    } catch (e) {
      AppLogger.warn('Failed to fetch questions for subject: $subjectId, topic: $topicId', e);
    }

    // 2. Local Cache (Previously fetched data - instant view with 0 network)
    final cachedRaw = _cache.read<String>(cacheKey);
    if (cachedRaw != null) {
      try {
        final decoded = jsonDecode(cachedRaw);
        final listRaw =
            decoded is List ? decoded : (decoded['questions'] as List? ?? []);
        final parsed = listRaw
            .map((q) => Question.fromJson(q as Map<String, dynamic>))
            .toList();
        if (parsed.isNotEmpty) return parsed;
      } catch (e) {
        AppLogger.warn('Failed to parse cached questions for $cacheKey', e);
      }
    }

    return [];
  }

  Future<http.Response?> _getWithFallback(String path) =>
      ResilientApiClient().getWithFallback(path, headers: _appAuthHeaders);

  /// Fetch full model test by exam ID or slug using Edge Pre-Materialized Snapshots
  /// 1 single HTTP request, 0 complex SQL joins, automatically cached on device.
  Future<DailyExamDetails?> fetchExamBySlug(String slug) async {
    final cacheKey = 'exam_slug_$slug';

    // 1. Local Runtime Cache (Fastest - 0 network, 0 database queries)
    final cachedRaw = _cache.read<String>(cacheKey);
    if (cachedRaw != null) {
      try {
        final json = jsonDecode(cachedRaw) as Map<String, dynamic>;
        return DailyExamDetails.fromJson(json);
      } catch (_) {}
    }

    // 0. If it's a daily test request, query the single pre-cached endpoint instantly
    if (slug.contains('daily')) {
      final uni = slug.replaceAll('_daily_slot', '').replaceAll('_daily', '');
      final dailyTest = await fetchTodayDailyTest(university: uni);
      if (dailyTest != null) return dailyTest;
    }

    // 2. Pre-Materialized Question Set Snapshot API from local Fastify engine
    final res = await _getWithFallback('/api/v2/public/exams/$slug');
    if (res != null && res.statusCode == 200) {
      try {
        final json = jsonDecode(res.body) as Map<String, dynamic>;
        final details = DailyExamDetails.fromJson(json);
        _cache.write(cacheKey, res.body);
        if (details.id.isNotEmpty && details.id != slug) {
          _cache.write('exam_slug_${details.id}', res.body);
        }
        return details;
      } catch (_) {}
    }

    return null;
  }

  /// Today's exam for a university together with its ranking entries.
  Future<Map<String, dynamic>> fetchUniversityStandings(String uniCode) async {
    try {
      final activeExam = await fetchActiveExamForUniversity(uniCode);
      if (activeExam == null) return <String, dynamic>{};
      final examId = activeExam['id']?.toString() ?? '';
      if (examId.isEmpty) return activeExam;
      final res = await ResilientApiClient().getWithFallback(
        '/api/v2/exams/${Uri.encodeComponent(examId)}/leaderboard',
        headers: _appAuthHeaders,
      );
      final data = res?.statusCode == 200 ? _tryDecodeResponse(res!.body) : null;
      if (data == null) return activeExam;
      final entries = data['entries'] ?? data['leaderboard'] ?? const [];
      final me = SupabaseService().currentUser?.id;
      final mine = ownEntry(entries, me);
      return {
        ...activeExam,
        ...data,
        if (mine != null) 'userRank': 'Your rank: #${mine['rank']}',
        'leaderboard': entries,
      };
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  /// The learner's own row on a ranking, when it is there.
  static Map? ownEntry(dynamic entries, String? userId) {
    if (entries is! List || userId == null) return null;
    for (final e in entries.whereType<Map>()) {
      if (e['userId'] == userId) return e;
    }
    return null;
  }

  String _attemptKey(String slug) =>
      'exam_attempt_used_${SupabaseService().currentUser?.id ?? ''}_$slug';

  void markAttemptUsed(String slug) => _cache.write(_attemptKey(slug), true);

  bool hasUsedAttempt(String slug) =>
      _cache.read<bool>(_attemptKey(slug)) ?? false;

  /// Uses the server's own clock when it is sent, so a wrong device clock
  /// cannot lengthen or shorten the exam.
  static Duration? timeLeftUntil(dynamic deadlineAt, String? serverDate) {
    final deadline = DateTime.tryParse(deadlineAt?.toString() ?? '');
    if (deadline == null) return null;
    DateTime now = DateTime.now();
    final match = RegExp(r'(\d{2}) (\w{3}) (\d{4}) (\d{2}):(\d{2}):(\d{2}) GMT')
        .firstMatch(serverDate ?? '');
    if (match != null) {
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
      ];
      int part(int i) => int.parse(match.group(i)!);
      now = DateTime.utc(part(3), months.indexOf(match.group(2)!) + 1, part(1),
          part(4), part(5), part(6));
    }
    final left = deadline.difference(now);
    return left.isNegative ? Duration.zero : left;
  }

  /// The server keeps answers by position: 0 is unanswered, else the option.
  static Map<String, String> savedAnswersFor(
      List<Question> questions, dynamic saved) {
    final answers = saved is Map ? saved['answers'] : null;
    if (answers is! List) return const {};
    return {
      for (final (i, q) in questions.indexed)
        if (i < answers.length && answers[i] != 0)
          // An option whose id is the number wins, so it is written last.
          for (final exact in const [false, true])
            for (final o in q.options)
              if ((o.id == '${answers[i]}') == exact &&
                  _answerNumber(q, o.id) == answers[i])
                q.id: o.id,
    };
  }

  /// The number the server stores for an option. Saving and resuming both use
  /// it, so an answer always comes back as the option that was picked.
  static int _answerNumber(Question q, String? optionId) {
    if (optionId == null || optionId.isEmpty) return 0;
    final parsed = int.tryParse(optionId);
    if (parsed != null && parsed >= 0 && parsed <= 6) return parsed;
    return q.options.indexWhere((o) => o.id == optionId) + 1;
  }

  static List<int> _orderedAnswers(
          List<Question> questions, Map<String, String> answers) =>
      [for (final q in questions) _answerNumber(q, answers[q.id])];

  static List<int> _orderedMs(
          List<Question> questions, Map<String, Map<String, int>>? timing) =>
      questions.map((q) {
        final ms = timing?[q.id]?['ms'] ??
            timing?[q.id]?['timeSpentMs'] ??
            timing?[q.id]?['durationMs'] ??
            0;
        return ms < 0 ? 0 : ms;
      }).toList();

  /// Saves a running attempt, so leaving the exam does not lose the answers.
  Future<bool> saveAttemptAnswers({
    required String attemptId,
    required List<Question> questions,
    required Map<String, String> answers,
    Map<String, Map<String, int>>? answerTiming,
  }) async {
    try {
      // Same host selection as starting and submitting the attempt.
      final res = await ResilientApiClient().putWithFallback(
        '/api/v2/attempts/${Uri.encodeComponent(attemptId)}/answers',
        headers: _appAuthHeaders,
        body: jsonEncode({
          'answers': _orderedAnswers(questions, answers),
          'answerMs': _orderedMs(questions, answerTiming),
        }),
        timeout: const Duration(seconds: 8),
      );
      return res != null && res.statusCode >= 200 && res.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  /// Error codes are for developers; learners get a sentence.
  static String _examError(Map<String, dynamic>? body, String fallback) {
    final error = body?['error']?.toString() ?? '';
    final known = switch (error) {
      'exam_not_open' => 'This exam is not open right now.',
      'not_enough_questions' ||
      'exam_version_missing' ||
      'paper_missing' =>
        'This exam is not ready yet. Please try again later.',
      'deadline_passed' =>
        'Time is up. The answers saved so far will be marked.',
      'already_submitted' => 'You have already submitted this exam.',
      'attempt_closed' => 'This attempt is already closed.',
      'attempt_voided' => 'This exam was cancelled.',
      'unauthenticated' ||
      'unauthorized' =>
        'Your sign-in expired. Please sign in again.',
      _ => null,
    };
    if (known != null) return known;
    // Anything else shaped like a code stays hidden.
    return error.contains(' ') ? error : fallback;
  }

  /// When an exam that has not started yet opens, or null if it isn't listed.
  Future<String?> _opensAt(String slug) async {
    final exams = await fetchLiveExams(limit: 200);
    for (final e in exams) {
      if (e['slug'] != slug && e['id'] != slug) continue;
      final at = DateTime.tryParse(e['opens_at']?.toString() ?? '');
      if (at == null || !at.isAfter(DateTime.now())) return null;
      return DhakaTime.label(e['opens_at']);
    }
    return null;
  }

  /// Start a backend-owned attempt. This request is deliberately not retried
  /// through host fallbacks because starting a session writes telemetry rows.
  Future<StartedExamSession> startDynamicExamSession(String slug) async {
    final auth = SupabaseService();
    if (auth.currentUser == null || auth.currentAccessToken == null) {
      throw StateError('Sign in again before starting a ranked exam.');
    }

    final response = await ResilientApiClient().postWithFallback(
      '/api/v2/exams/${Uri.encodeComponent(slug)}/attempts',
      headers: _appAuthHeaders,
      body: '{}',
      timeout: const Duration(seconds: 10),
    );
    if (response == null) {
      throw StateError('Unable to reach exam server.');
    }
    final data = _tryDecodeResponse(response.body);
    if ((response.statusCode != 200 && response.statusCode != 201) || data == null) {
      if (data?['error'] == 'attempt_limit') {
        markAttemptUsed(slug);
        throw const ExamAttemptUsedException();
      }
      if (data?['error'] == 'exam_not_open') {
        final opens = await _opensAt(slug);
        if (opens != null) throw StateError('This exam opens on $opens.');
      }
      throw StateError(_examError(
          data, 'This exam could not be started. Please try again.'));
    }

    final sessionId = (data['attemptId'] ?? data['sessionId'] ?? '').toString();
    if (!RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
            caseSensitive: false)
        .hasMatch(sessionId)) {
      throw StateError('The server returned an invalid exam session.');
    }
    final examData = data['exam'] is Map
        ? Map<String, dynamic>.from(data['exam'] as Map)
        : <String, dynamic>{
            'id': data['examId'] ?? slug,
            'title': slug,
          };
    final rawQuestions = data['items'] ?? data['questions'];
    if (rawQuestions is! List || rawQuestions.isEmpty) {
      throw StateError('This exam does not have a ready question set.');
    }

    final examJson = <String, dynamic>{
      ...examData,
      'id': data['examId'] ?? examData['id'],
      'slug': slug,
      'negativeMark': examData['negativeMarking'] ?? examData['negativeMark'],
      'shareableUrl': '${AppConfig.webBaseUrl}/m/$slug',
      'questions': rawQuestions,
    };
    final exam = DailyExamDetails.fromJson(examJson);
    return StartedExamSession(
      sessionId: sessionId,
      exam: exam,
      hasExamDetails: data['exam'] is Map,
      timeLeft: timeLeftUntil(data['deadlineAt'], response.headers['date']),
      savedAnswers: savedAnswersFor(exam.questions, data['saved']),
    );
  }

  /// Fetch today's daily test from backend single-endpoint or Supabase snapshot
  Future<DailyExamDetails?> fetchTodayDailyTest({String? university}) async {
    final uniParam = (university ?? 'all').toLowerCase();
    final cacheKey = 'daily_test_today_$uniParam';

    // 1. Try single-endpoint Fastify backend (<2ms, 0 DB joins)
    final res =
        await _getWithFallback('/api/v2/exams/feed?institutionCode=${uniParam.toUpperCase()}&category=daily_live');
    if (res != null && res.statusCode == 200) {
      try {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final qListRaw = data['questions'] as List? ?? [];
        final questions = qListRaw
            .map((q) => Question.fromJson(q as Map<String, dynamic>))
            .toList();

        if (questions.isNotEmpty) {
          final details = DailyExamDetails(
            id: data['examId'] as String? ?? 'today_daily',
            slug: data['examId'] as String? ?? 'today_daily',
            title: data['title'] as String? ?? 'Today\'s Daily Live Test',
            track: data['track'] as String? ?? 'private_uni',
            durationMinutes: (data['durationMinutes'] as num? ?? 30).toInt(),
            totalMarks: (data['totalMarks'] as num?)?.toDouble() ?? 50.0,
            negativeMark: NegativeMarking.resolve(data),
            questionCount: questions.length,
            shareableUrl: '${AppConfig.webBaseUrl}/m/${data['examId']}',
            questions: questions,
          );

          _cache.write(cacheKey, res.body);
          return details;
        }
      } catch (_) {}
    }

    return null;
  }

  /// Fetch the best active or upcoming `daily_live` exam for a university from `/api/v2/exams/feed`.
  /// Falls back to global `daily_live` when the university has no dedicated daily exam.
  /// Null when there is none; with [strict] it throws when no server answered,
  /// so that a lost connection does not look like a day without an exam.
  Future<Map<String, dynamic>?> fetchActiveExamForUniversity(String uniCode,
      {bool strict = false}) async {
    var answered = false;
    final cleanCode = uniCode.trim().toUpperCase();
    final queries = <String>[
      if (cleanCode.isNotEmpty && cleanCode != 'ALL')
        '/api/v2/exams/feed?institutionCode=$cleanCode&category=daily_live',
      '/api/v2/exams/feed?category=daily_live',
    ];

    for (final path in queries) {
      try {
        final res = await _getWithFallback(path);
        if (res == null || res.statusCode != 200) continue;
        final data = jsonDecode(res.body);
        if (data is! Map<String, dynamic>) continue;
        answered = true;
        final rawExams = (data['exams'] as List? ?? const [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        if (rawExams.isEmpty) continue;
        final nowDhaka = DhakaTime.now();
        DateTime? parseStartDhaka(Map<String, dynamic> e) {
          final raw = e['starts_at']?.toString() ??
              e['startsAt']?.toString() ??
              e['opens_at']?.toString() ??
              e['opensAt']?.toString();
          if (raw == null || raw.isEmpty) return null;
          final parsed = DateTime.tryParse(raw);
          if (parsed == null) return null;
          return parsed.toUtc().add(const Duration(hours: 6));
        }

        bool isSameDhakaDay(DateTime a, DateTime b) =>
            a.year == b.year && a.month == b.month && a.day == b.day;

        final liveExam = rawExams.cast<Map<String, dynamic>?>().firstWhere(
              (e) => e?['state'] == 'live',
              orElse: () => null,
            );
        final todayExam = liveExam ??
            rawExams.cast<Map<String, dynamic>?>().firstWhere(
              (e) {
                final dt = e == null ? null : parseStartDhaka(e);
                return dt != null && isSameDhakaDay(dt, nowDhaka);
              },
              orElse: () => null,
            );

        Map<String, dynamic> chosen;
        bool isUpcomingFutureDay = false;
        if (todayExam != null) {
          chosen = todayExam;
        } else {
          final sortedUpcoming = List<Map<String, dynamic>>.from(rawExams)
            ..sort((a, b) {
              final da = parseStartDhaka(a);
              final db = parseStartDhaka(b);
              if (da == null && db == null) return 0;
              if (da == null) return 1;
              if (db == null) return -1;
              return da.compareTo(db);
            });
          chosen = sortedUpcoming.first;
          final dt = parseStartDhaka(chosen);
          isUpcomingFutureDay = dt != null &&
              DateTime(dt.year, dt.month, dt.day).isAfter(
                DateTime(nowDhaka.year, nowDhaka.month, nowDhaka.day),
              );
        }
        final chosenStart = parseStartDhaka(chosen);
        final questionCount = (chosen['questionCount'] as num?)?.toInt() ??
            (chosen['item_count'] as num?)?.toInt() ??
            0;
        final durationSec = (chosen['duration_sec'] as num?)?.toInt() ?? 0;
        final durationMinutes = (chosen['durationMinutes'] as num?)?.toInt() ??
            (durationSec > 0 ? (durationSec / 60).round() : 30);
        return {
          ...chosen,
          'examId': chosen['slug']?.toString() ?? chosen['id']?.toString(),
          'id': chosen['id']?.toString(),
          'slug': chosen['slug']?.toString(),
          'totalQuestions': questionCount,
          'questionCount': questionCount,
          'durationMinutes': durationMinutes,
          'totalMarks': (chosen['totalMarks'] as num?)?.toDouble() ??
              questionCount.toDouble(),
          'negativeMark': (chosen['negativeMark'] as num?)?.toDouble() ??
              (chosen['negative_mark'] as num?)?.toDouble() ??
              0.0,
          'isUpcomingFutureDay': isUpcomingFutureDay,
          'startsAtDhaka': chosenStart?.toIso8601String(),
          'exams': rawExams,
        };
      } catch (_) {}
    }
    if (strict && !answered) throw StateError('no answer');
    return null;
  }

  /// Fetch active and scheduled live exams for private universities via Gateway `/api/v2/exams/feed`
  Future<List<Map<String, dynamic>>> fetchLiveExams({
    String? universityCode,
    String? examType,
    int limit = 100,
  }) async {
    final cleanUni = universityCode?.trim().toUpperCase();
    final cacheKey =
        'live_exams_${cleanUni ?? 'all'}_${examType ?? 'all'}_$limit';

    try {
      final uri = Uri.parse('/api/v2/exams/feed').replace(
        queryParameters: {
          if (cleanUni != null && cleanUni != 'ALL')
            'institutionCode': cleanUni,
          if (examType != null && examType != 'all') 'category': examType,
        },
      );
      final res = await _getWithFallback(uri.toString());
      if (res != null && res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final examList = (data['exams'] as List? ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .take(limit)
            .toList();
        // No open exam is an answer too: the saved list is only for when
        // there is none, or exams that are gone keep being counted.
        _cache.write(cacheKey, jsonEncode(examList));
        return examList;
      }
    } catch (_) {}

    final cachedRaw = _cache.read<String>(cacheKey);
    if (cachedRaw != null) {
      try {
        return List<Map<String, dynamic>>.from(jsonDecode(cachedRaw) as List);
      } catch (_) {}
    }

    return [];
  }

  /// Fetch university specific exams breakdown via Gateway `/api/v2/exams/feed`
  Future<Map<String, dynamic>> fetchUniversityExamBreakdown(
      String universityCode) async {
    final cleanCode = universityCode.trim().toUpperCase();
    final cacheKey = 'uni_exam_breakdown_$cleanCode';

    try {
      final answers = await Future.wait([
        _getWithFallback('/api/v2/exams/feed?institutionCode=$cleanCode'),
        _getWithFallback(
            '/api/v2/exams/feed?view=past&institutionCode=$cleanCode'),
      ]);
      final res = answers[0];
      final closed = _closedExams(answers[1]);
      if (res != null && res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final exams = (data['exams'] as List? ?? const [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        final modelTests = data['modelTests'] is List
            ? List<Map<String, dynamic>>.from(data['modelTests'] as List)
            : exams
                .where((e) =>
                    e['categorySlug'] == 'model_test' ||
                    e['category_slug'] == 'model_test' ||
                    e['categorySlug'] == 'uni_exam' ||
                    e['category_slug'] == 'uni_exam')
                .toList();
        final pastPapers = data['pastPapers'] is List
            ? List<Map<String, dynamic>>.from(data['pastPapers'] as List)
            : exams
                .where((e) =>
                    e['categorySlug'] == 'past_paper' ||
                    e['category_slug'] == 'past_paper')
                .toList();
        final sectionExams = data['sectionExams'] is List
            ? List<Map<String, dynamic>>.from(data['sectionExams'] as List)
            : exams
                .where((e) =>
                    !modelTests.contains(e) && !pastPapers.contains(e))
                .toList();
        // The closed ones can still be practised.
        bool isPaper(Map<String, dynamic> e) =>
            const {'uni_exam', 'past_paper'}.contains(e['category_slug']);
        final normalized = <String, dynamic>{
          ...data,
          'universityCode': cleanCode,
          'exams': exams,
          'modelTests': [
            ...modelTests,
            ...?closed?.where((e) => e['category_slug'] == 'model_test'),
          ],
          'pastPapers': [...pastPapers, ...?closed?.where(isPaper)],
          'sectionExams': sectionExams,
          'totalCount': (data['totalCount'] as num?)?.toInt() ?? exams.length,
        };
        _cache.write(cacheKey, jsonEncode(normalized));
        return normalized;
      }
    } catch (_) {}

    final cachedRaw = _cache.read<String>(cacheKey);
    if (cachedRaw != null) {
      try {
        return jsonDecode(cachedRaw) as Map<String, dynamic>;
      } catch (_) {}
    }

    return {
      'universityCode': cleanCode,
      'modelTests': <Map<String, dynamic>>[],
      'pastPapers': <Map<String, dynamic>>[],
      'sectionExams': <Map<String, dynamic>>[],
      'totalCount': 0,
      'loaded': false,
    };
  }

  /// Fetch full directory metadata (universities, exam counts, subjects) via Gateway bootstrap & live exams
  /// One exam from /api/v2/exams/feed, as the Question Bank directory counts it. The feed names the university
  /// `institutionCode` and the kind `categorySlug`; reading `track` / `examType` alone counted every exam under no
  /// university, so every card said "0 Exams" (second QA pass, 21 Dec).
  static Map<String, String> directoryExamRow(Map<String, dynamic> e) {
    final code = (e['institutionCode'] ?? e['institution_code'] ?? e['universityCode'] ?? e['track'] ?? '')
        .toString()
        .toUpperCase();
    final cat = (e['examType'] ?? e['exam_type'] ?? e['categorySlug'] ?? e['category_slug'] ?? '')
        .toString()
        .toLowerCase();
    final isModel = cat.contains('model') || cat.contains('mock') || cat.contains('live');
    return {'track': code, 'exam_type': isModel ? 'model_test' : (cat.isEmpty ? 'exam' : cat)};
  }

  Future<Map<String, dynamic>> fetchDirectoryMetadata() async {
    const cacheKey = 'directory_metadata_cache';

    try {
      await AppBootstrapRepository().fetchBootstrap();
      final unis = AppBootstrapRepository().rawUniversities;
      final subjects = AppBootstrapRepository().rawAcademicSubjects;
      // The closed ones count too: they can be practised.
      final (open, closed) = await (
        fetchLiveExams(limit: 500),
        fetchClosedExams(),
      ).wait;
      final examRows = [...open, ...?closed].map(directoryExamRow).toList();

      if (unis.isNotEmpty || subjects.isNotEmpty) {
        final allUnits = <Map<String, dynamic>>[];
        for (final u in unis) {
          final rawUnits = u['academic_units'] as List? ?? [];
          for (final un in rawUnits) {
            if (un is Map) {
              allUnits.add({
                ...Map<String, dynamic>.from(un),
                'university_id': u['id'],
              });
            }
          }
        }
        final data = {
          'universities': unis
              .map((u) => {
                    ...u,
                    'full_name': u['fullName'] ?? u['full_name'],
                    'short_name': u['shortName'] ?? u['short_name'],
                    'campus_location':
                        u['campusLocation'] ?? u['campus_location'],
                    'logo_url': u['logoUrl'] ?? u['logo_url'],
                  })
              .toList(),
          'exams': examRows,
          'academic_subjects': subjects,
          'academic_units': allUnits,
        };
        _cache.write(cacheKey, jsonEncode(data));
        return data;
      }
    } catch (_) {}

    final cachedRaw = _cache.read<String>(cacheKey);
    if (cachedRaw != null) {
      try {
        return jsonDecode(cachedRaw) as Map<String, dynamic>;
      } catch (_) {}
    }

    return {
      'universities': [],
      'exams': [],
      'academic_subjects': [],
      'academic_units': [],
    };
  }

  /// Fetch subject filters for dynamic practice view via Gateway bootstrap
  Future<List<Map<String, String>>> fetchSubjectFilters() async {
    const cacheKey = 'academic_subject_filters_cache';

    try {
      await AppBootstrapRepository().fetchBootstrap();
      final res = AppBootstrapRepository().rawAcademicSubjects;
      if (res.isNotEmpty) {
        final filters = <Map<String, String>>[
          {'id': 'all', 'label': 'All Topics'},
        ];
        for (final row in res) {
          filters.add({
            'id': row['id'].toString(),
            'label': (row['name'] ?? '').toString(),
          });
        }
        filters.add({'id': 'bookmarked', 'label': 'Bookmarked ★'});

        _cache.write(cacheKey, jsonEncode(filters));
        return filters;
      }
    } catch (_) {}

    final cachedRaw = _cache.read<String>(cacheKey);
    if (cachedRaw != null) {
      try {
        final decoded = jsonDecode(cachedRaw) as List;
        return decoded.map((e) => Map<String, String>.from(e as Map)).toList();
      } catch (_) {}
    }

    return [
      {'id': 'all', 'label': 'All Topics'},
      {'id': 'bookmarked', 'label': 'Bookmarked ★'},
    ];
  }

  /// Submit candidate answers and record in Supabase / Redis, with offline local scoring fallback
  Future<ExamSubmissionResult> submitExam({
    required String slug,
    required String candidateName,
    required String candidateInstitution,
    String? sessionId,
    String? userId,
    String? universityCode,
    bool isPractice = false,
    required Map<String, String> answers,
    required int timeTakenSeconds,
    required String idempotencyKey,
    List<Question>? questionsSnapshot,
    Map<String, dynamic>? integrity,
    Map<String, Map<String, int>>? answerTiming,
  }) async {
    // 1. Try submitting to backend server for live Redis ZSET ranking
    final authenticatedUser = SupabaseService().currentUser;
    final effectiveUserId = authenticatedUser?.id ?? '';

    if (authenticatedUser != null) {
      if (SupabaseService().currentAccessToken == null) {
        throw StateError(
            'Your sign-in expired. Sign in again before submitting this exam.');
      }
      final hasSessionId = sessionId != null &&
          RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
                  caseSensitive: false)
              .hasMatch(sessionId);
      if (sessionId != null && !hasSessionId) {
        throw StateError(
            'The secure exam session is invalid. Restart the exam before submitting.');
      }
      if (!hasSessionId && !isPractice) {
        throw StateError(
            'The secure exam session is missing. Restart the exam before submitting.');
      }
      try {
        final attemptKey = hasSessionId ? sessionId : slug;
        final path = '/api/v2/attempts/${Uri.encodeComponent(attemptKey)}/submit';
        final hasSnapshot = questionsSnapshot != null && questionsSnapshot.isNotEmpty;
        final orderedAnswers = hasSnapshot
            ? _orderedAnswers(questionsSnapshot, answers)
            : null;
        final orderedMs =
            hasSnapshot ? _orderedMs(questionsSnapshot, answerTiming) : null;
        final requestBody = jsonEncode({
          if (hasSessionId) 'sessionId': sessionId,
          'userId': effectiveUserId,
          'candidateName': candidateName,
          'candidateInstitution': candidateInstitution,
          'universityCode': universityCode,
          'isPractice': isPractice,
          'answers': orderedAnswers ?? answers,
          if (orderedMs != null) 'answerMs': orderedMs,
          'timeTakenSeconds': timeTakenSeconds,
          if (hasSnapshot)
            'questionsSnapshot': questionsSnapshot.map((q) => q.toJson()).toList(),
          if (integrity != null) 'integrity': integrity,
          if (answerTiming != null && answerTiming.isNotEmpty)
            'answerTiming': answerTiming,
        });
        http.Response? response;
        for (var attempt = 0; attempt < 3; attempt++) {
          response = await ResilientApiClient().postWithFallback(
            path,
            headers: {
              ..._appAuthHeaders,
              'Content-Type': 'application/json',
              'Idempotency-Key': idempotencyKey,
            },
            body: requestBody,
            timeout: const Duration(seconds: 8),
          );
          if (response == null) {
            if (attempt == 2) {
              throw StateError(
                  'The server did not confirm your submission. Tap Retry to try again.');
            }
            await Future<void>.delayed(
                Duration(milliseconds: 250 * (attempt + 1)));
            continue;
          }

          final responseBody = _tryDecodeResponse(response.body);
          final accepted =
              response.statusCode == 200 || response.statusCode == 202;
          // A retry after an accepted submission: that one counts, so its
          // result is the answer here.
          final alreadyIn = hasSessionId &&
              response.statusCode == 409 &&
              const {'already_submitted', 'payload_mismatch'}
                  .contains(responseBody?['error']);
          if (accepted || alreadyIn) {
            // 202 means accepted, not marked yet: there is no score in it.
            final graded = responseBody != null && isGradedAttempt(responseBody)
                ? responseBody
                : await waitForGradedAttempt(() => _getWithFallback(
                    '/api/v2/attempts/${Uri.encodeComponent(attemptKey)}'));
            if (graded == null) {
              throw ExamMarkingPendingException();
            }
            return submissionResultFromAttempt(
              graded,
              candidateName: candidateName,
              totalMarks: (questionsSnapshot ?? const [])
                  .fold(0.0, (sum, q) => sum + q.marks),
              timeTakenSeconds: timeTakenSeconds,
              earlierSubmission: alreadyIn,
            );
          }

          if (response.statusCode == 409 &&
              responseBody?['code'] == 'IDEMPOTENCY_IN_PROGRESS' &&
              attempt < 4) {
            await Future<void>.delayed(
                Duration(milliseconds: 250 * (attempt + 1)));
            continue;
          }

          if (response.statusCode == 503) {
            if (attempt < 4) {
              await Future<void>.delayed(
                  Duration(milliseconds: 250 * (attempt + 1)));
              continue;
            }
            throw StateError(
              _examError(responseBody,
                  'The server could not save your exam. Please retry.'),
            );
          }

          if (response.statusCode >= 400 && response.statusCode < 500) {
            throw StateError(
              _examError(responseBody,
                  'Your exam could not be submitted. Please retry.'),
            );
          }
          break;
        }
        if (response == null || (response.statusCode != 200 && response.statusCode != 202)) {
          throw StateError(
              'The server did not confirm your submission. Tap Retry to try again.');
        }
      } on StateError {
        rethrow;
      } catch (_) {
        throw StateError(
            'The server could not confirm your submission. Tap Retry to try again.');
      }
    }

    // Guests (no signed-in learner) are scored by the server as an unranked
    // practice attempt. The app never receives answer keys, so local scoring
    // marked every answer wrong and showed a near-zero score as real.
    final http.Response guestResponse;
    try {
      guestResponse = await http
          .post(
            Uri.parse('$baseUrl/api/v2/attempts/${Uri.encodeComponent(slug)}/submit'),
            headers: {
              ..._appAuthHeaders,
              'Content-Type': 'application/json',
              'Idempotency-Key': idempotencyKey,
            },
            body: jsonEncode({
              'candidateName': candidateName,
              'candidateInstitution': candidateInstitution,
              if (universityCode != null) 'universityCode': universityCode,
              'isPractice': true,
              'answers': answers,
              'timeTakenSeconds': timeTakenSeconds > 0 ? timeTakenSeconds : 1,
            }),
          )
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      throw StateError(
          'Connect to the internet to see your result, then tap Retry.');
    }
    if (guestResponse.statusCode == 200) {
      return ExamSubmissionResult.fromJson(
          jsonDecode(guestResponse.body) as Map<String, dynamic>);
    }
    final guestError = _tryDecodeResponse(guestResponse.body);
    throw StateError(_examError(guestError,
        'Your answers could not be scored. Tap Retry to try again.'));
  }

  Map<String, dynamic>? _tryDecodeResponse(String body) {
    try {
      return jsonDecode(body) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  /// Exams that are over, newest first, each with the learner's own result.
  /// Null when they could not be loaded.
  Future<List<Map<String, dynamic>>?> fetchClosedExams({
    String? universityCode,
    String? category,
  }) async {
    final code = universityCode?.trim().toUpperCase() ?? '';
    final res = await _getWithFallback(
        Uri(path: '/api/v2/exams/feed', queryParameters: {
      'view': 'past',
      if (code.isNotEmpty && code != 'ALL') 'institutionCode': code,
      if (category != null) 'category': category,
    }).toString());
    return _closedExams(res);
  }

  /// Only the ones that are over: an answer without that state is not a list
  /// of past exams.
  List<Map<String, dynamic>>? _closedExams(http.Response? res) {
    if (res == null || res.statusCode != 200) return null;
    final list = _tryDecodeResponse(res.body)?['exams'];
    if (list is! List) return null;
    return [
      for (final e in list.whereType<Map>())
        if (e['state'] == 'closed') Map<String, dynamic>.from(e),
    ];
  }

  /// What a learner of [universityCode] can practise: its papers and model
  /// tests, then the daily exams everybody shares.
  Future<List<Map<String, dynamic>>?> fetchPastExamsFor(
      String universityCode) async {
    final lists = await Future.wait([
      fetchClosedExams(universityCode: universityCode),
      fetchClosedExams(category: 'daily_live'),
    ]);
    if (lists.contains(null)) return null;
    return {
      for (final exam in [...lists[0]!, ...lists[1]!]) exam['id']: exam,
    }.values.toList();
  }

  Future<List<Map<String, dynamic>>> fetchOverallLeaderboard() async {
    final uri = Uri.parse('$baseUrl/api/v2/leaderboard/overall');
    try {
      final res = await http
          .get(uri, headers: _appAuthHeaders)
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final list = data['entries'] ?? data['rankings'];
        if (list is List) {
          return List<Map<String, dynamic>>.from(list);
        }
      }
    } catch (_) {}
    return [];
  }

  /// The attempt's questions with right answers and explanations. While the
  /// exam still runs there are none, and `opensAt` says when they open.
  Future<({List<Question> questions, DateTime? opensAt})> fetchSubmissionReview(
    String submissionId, {
    String? examId,
  }) async {
    final cacheKey = 'submission_review_$submissionId';
    final cached = _cache.read<String>(cacheKey);
    if (cached != null) {
      try {
        final questions =
            reviewQuestions(jsonDecode(cached) as Map<String, dynamic>);
        if (questions.isNotEmpty) return (questions: questions, opensAt: null);
      } catch (_) {}
    }

    try {
      final uri = '/api/v2/attempts/$submissionId';
      final res = await _getWithFallback(uri);
      if (res != null && res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final questions = reviewQuestions(data);
        if (questions.isNotEmpty) _cache.write(cacheKey, res.body);
        return (questions: questions, opensAt: reviewOpensAt(data));
      }
    } catch (e) {
      AppLogger.warn('Failed to fetch submission review for $submissionId', e);
    }
    return (questions: const <Question>[], opensAt: null);
  }

  /// Open mistakes and skips per topic, with the topics' names.
  Future<Map<String, dynamic>?> fetchUserVaultSummary({String? userId}) async {
    try {
      final responses = await Future.wait([
        _getWithFallback('/api/v2/me/vault/summary'),
        _getWithFallback('/api/v2/curriculum/tree'),
      ]);
      final summary = responses[0];
      if (summary == null || summary.statusCode != 200) return null;
      final tree = responses[1]?.statusCode == 200
          ? _tryDecodeResponse(responses[1]!.body)
          : null;
      return vaultSummaryFromV2(
          jsonDecode(summary.body) as Map<String, dynamic>,
          tree?['tree'] as List? ?? const []);
    } catch (e) {
      AppLogger.warn('Failed to fetch user vault summary', e);
    }
    return null;
  }

  /// Question ids in the vault, most missed first. Null when the request failed.
  Future<List<String>?> fetchVaultQuestionIds({String? kind, Object? topicId}) async {
    final query = [
      if (kind != null) 'kind=$kind',
      if (topicId != null) 'topicId=$topicId',
    ].join('&');
    final res = await _getWithFallback(
        '/api/v2/me/vault${query.isEmpty ? '' : '?$query'}');
    if (res == null || res.statusCode != 200) return null;
    // An answer without the list is a failed request, not an empty vault.
    final items = _tryDecodeResponse(res.body)?['items'];
    if (items is! List) return null;
    return [
      for (final i in items.whereType<Map>())
        if (i['question_id'] != null) '${i['question_id']}',
    ];
  }

  /// The vault's questions of one kind (`wrong` or `skipped`) or topic with
  /// their right answers. Null when they could not be loaded.
  Future<VaultQuestions?> fetchVaultQuestions(
      {String? kind, Object? topicId}) async {
    try {
      final ids = await fetchVaultQuestionIds(kind: kind, topicId: topicId);
      if (ids == null) return null;
      final cards = <dynamic>[];
      // The server takes 50 at a time.
      for (var i = 0; i < ids.length; i += 50) {
        final res = await _getWithFallback(
            '/api/v2/questions/review-cards?ids=${ids.skip(i).take(50).join(',')}');
        if (res == null || res.statusCode != 200) return null;
        final batch = _tryDecodeResponse(res.body)?['cards'];
        if (batch is! List) return null;
        cards.addAll(batch);
      }
      return VaultQuestions.fromCards(cards);
    } catch (e) {
      AppLogger.warn('Failed to load vault questions', e);
      return null;
    }
  }

  static Map<String, dynamic>? _cachedStreakDetails;
  static String? _cachedStreakLearner;

  /// Only the signed-in learner's own; another one may have used the app before.
  static Map<String, dynamic>? get cachedStreak =>
      _cachedStreakLearner == SupabaseService().currentUser?.id
          ? _cachedStreakDetails
          : null;

  /// Fetch user-specific study streak details, timeline, and scoreboard from PostgreSQL live database
  Future<Map<String, dynamic>?> fetchUserStreakDetails({String? userId}) async {
    const path = '/api/v2/me/progress';
    final learner = SupabaseService().currentUser?.id;
    // Both reads as the same learner, even if someone else signs in meanwhile.
    final headers = _appAuthHeaders;

    try {
      final res =
          await ResilientApiClient().getWithFallback(path, headers: headers);
      if (res != null && res.statusCode == 200) {
        final parsed = jsonDecode(res.body) as Map<String, dynamic>;
        final activity = await ResilientApiClient()
            .getWithFallback('/api/v2/me/progress/days', headers: headers);
        final dayBody = activity?.statusCode == 200
            ? _tryDecodeResponse(activity!.body)
            : null;
        final days = dayBody?['days'];
        final normalized = <String, dynamic>{
          ...parsed,
          'success': true,
          // False: only the last seven days are known.
          'fullHistory': days is List,
          'streak': streakFromProgress(
              parsed,
              ((days is List ? days : parsed['last7Days']) as List? ??
                      const [])
                  .whereType<Map>()
                  .toList()),
        };
        if (SupabaseService().currentUser?.id != learner) return null;
        _cachedStreakDetails = normalized;
        _cachedStreakLearner = learner;
        return normalized;
      }
    } catch (e) {
      AppLogger.warn('Failed to fetch user streak details from database', e);
    }
    return SupabaseService().currentUser?.id == learner ? cachedStreak : null;
  }

  /// Fetch user notifications for in-app notification center / inbox
  Future<List<AppNotification>> fetchUserNotifications({
    String? userId,
    int limit = 30,
  }) async {
    final path = '/api/v2/me/notifications?limit=$limit';

    try {
      final res = await _getWithFallback(path);
      if (res != null && res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final rawList = (data['items'] as List?) ?? (data['notifications'] as List?) ?? [];
        return rawList
            .map((n) => AppNotification.fromJson(n as Map<String, dynamic>))
            .toList();
      }
    } catch (e) {
      AppLogger.warn('Failed to fetch user notifications', e);
    }
    return [];
  }

  /// Mark notification as read
  Future<bool> markNotificationAsRead(
    String notificationId, {
    String? userId,
  }) async {
    final effectiveUserId = userId ?? SupabaseService().currentUser?.id;
    try {
      final uri =
          Uri.parse('$baseUrl/api/v2/me/notifications/$notificationId/read');
      final res = await http
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              ..._appAuthHeaders,
            },
            body: jsonEncode({
              if (effectiveUserId != null) 'userId': effectiveUserId,
            }),
          )
          .timeout(const Duration(seconds: 4));
      return res.statusCode >= 200 && res.statusCode < 300;
    } catch (e) {
      AppLogger.warn('Failed to mark notification as read: $notificationId', e);
      return false;
    }
  }

  /// Log telemetry event when notification is viewed, dismissed, or tapped
  Future<bool> recordNotificationTapEvent({
    required String notificationId,
    String? campaignId,
    String? userId,
    required String event,
    String? actionId,
    String appState = 'foreground',
  }) async {
    final effectiveUserId = userId ?? SupabaseService().currentUser?.id;
    try {
      final uri = Uri.parse('$baseUrl/api/v2/me/notifications/$notificationId/events');
      final res = await http
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              ..._appAuthHeaders,
            },
            body: jsonEncode({
              'notificationId': notificationId,
              if (campaignId != null) 'campaignId': campaignId,
              if (effectiveUserId != null) 'userId': effectiveUserId,
              'event': event,
              if (actionId != null) 'actionId': actionId,
              'appState': appState,
              'deviceInfo': {
                'platform': 'flutter',
                'timestamp': DateTime.now().toIso8601String(),
              },
            }),
          )
          .timeout(const Duration(seconds: 4));
      return res.statusCode >= 200 && res.statusCode < 300;
    } catch (e) {
      AppLogger.warn('Failed to record notification tap event', e);
      return false;
    }
  }

  /// Register FCM push device token
  Future<bool> registerDeviceToken({
    required String fcmToken,
    required String deviceId,
    required String platform,
    String? userId,
  }) async {
    final effectiveUserId = userId ?? SupabaseService().currentUser?.id;
    try {
      final uri = Uri.parse('$baseUrl/api/v2/me/device-tokens');
      final res = await http
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              ..._appAuthHeaders,
            },
            body: jsonEncode({
              if (effectiveUserId != null) 'userId': effectiveUserId,
              'deviceId': deviceId,
              'fcmToken': fcmToken,
              'platform': platform,
            }),
          )
          .timeout(const Duration(seconds: 4));
      return res.statusCode == 200;
    } catch (e) {
      AppLogger.warn('Failed to register device token', e);
      return false;
    }
  }
}
