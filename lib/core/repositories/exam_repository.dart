import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';
import '../errors/app_logger.dart';
import '../models/question.dart';
import '../models/exam_models.dart';
import '../models/notification_model.dart';
import '../services/cache_service.dart';
import '../services/supabase_service.dart';
import '../network/resilient_api_client.dart';
import 'app_bootstrap_repository.dart';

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
        'X-Prep404-App-Client': 'prep404-mobile-app',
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
    String? subtopicId,
    String? targetUni,
    int limit = 20,
  }) async {
    final subtopicKey =
        (subtopicId != null && subtopicId.isNotEmpty) ? '_$subtopicId' : '';
    final cacheKey =
        'questions_${subjectId ?? 'all'}_${topicId ?? 'all'}${subtopicKey}_$limit';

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
        if (subtopicId != null && subtopicId.isNotEmpty)
          'subtopicId': subtopicId,
        if (targetUni != null && targetUni.isNotEmpty) 'targetUni': targetUni,
        'limit': limit.toString(),
      };
      final uri =
          Uri.parse('/api/v1/questions').replace(queryParameters: queryParams);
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

  /// Fetch specific questions (sanitized, no answer key) by id, e.g. for the
  /// FSRS review queue. Answers are graded via the practice attempts endpoint.
  Future<List<Question>> fetchQuestionsByIds(List<String> ids) async {
    final validIds = ids
        .where((id) => id.contains('-') && id.length >= 32)
        .toSet()
        .take(100)
        .toList();
    if (validIds.isEmpty) return [];
    try {
      final uri = Uri.parse('/api/v1/questions').replace(queryParameters: {
        'ids': validIds.join(','),
        'limit': validIds.length.toString(),
      });
      final response = await _getWithFallback(uri.toString());
      if (response != null && response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final byId = <String, Question>{};
        for (final raw in (data['questions'] as List? ?? [])) {
          final q = Question.fromJson(raw as Map<String, dynamic>);
          if (q.options.length >= 2) byId[q.id] = q;
        }
        // Preserve the caller's (due-date) order.
        return [
          for (final id in validIds)
            if (byId[id] != null) byId[id]!,
        ];
      }
    } catch (e) {
      AppLogger.warn('Failed to fetch questions by ids', e);
    }
    return [];
  }

  /// Fetch the subject -> chapter -> topic directory with live question counts.
  /// Returns null when the directory could not be loaded (network/server error).
  Future<Map<String, dynamic>?> fetchSubjectChapters(String subjectSlugOrId) async {
    final key = subjectSlugOrId.trim();
    if (key.isEmpty) return null;
    final cacheKey = 'subject_chapters_${key.toLowerCase()}';
    try {
      final res = await _getWithFallback(
        '/api/v1/curriculum/subjects/${Uri.encodeComponent(key)}/chapters',
      );
      if (res != null && res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        if (data['success'] == true) {
          _cache.write(cacheKey, res.body);
          return data;
        }
      }
      if (res != null && res.statusCode == 404) {
        return {'success': true, 'chapters': <dynamic>[], 'totalQuestions': 0};
      }
    } catch (e) {
      AppLogger.warn('Failed to fetch chapter directory for $key', e);
    }
    final cachedRaw = _cache.read<String>(cacheKey);
    if (cachedRaw != null) {
      try {
        return jsonDecode(cachedRaw) as Map<String, dynamic>;
      } catch (_) {}
    }
    return null;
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
    final res = await _getWithFallback('/api/v1/qu/$slug');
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

  /// Start a backend-owned attempt. This request is deliberately not retried
  /// through host fallbacks because starting a session writes telemetry rows.
  Future<StartedExamSession> startDynamicExamSession(String slug) async {
    final auth = SupabaseService();
    if (auth.currentUser == null || auth.currentAccessToken == null) {
      throw StateError('Sign in again before starting a ranked exam.');
    }

    final response = await ResilientApiClient().getWithFallback(
      '/api/v1/exam/${Uri.encodeComponent(slug)}/dynamic-session',
      headers: _appAuthHeaders,
      timeout: const Duration(seconds: 10),
    );
    if (response == null) {
      throw StateError('Unable to reach exam server.');
    }
    final data = _tryDecodeResponse(response.body);
    if (response.statusCode != 200 || data == null) {
      throw StateError(
          (data?['error'] as String?) ?? 'Unable to start this exam session.');
    }

    final sessionId = (data['sessionId'] ?? '').toString();
    if (!RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
            caseSensitive: false)
        .hasMatch(sessionId)) {
      throw StateError('The server returned an invalid exam session.');
    }
    final examData = data['exam'];
    final rawQuestions = data['questions'];
    if (examData is! Map || rawQuestions is! List || rawQuestions.isEmpty) {
      throw StateError('This exam does not have a ready question set.');
    }

    final examJson = <String, dynamic>{
      ...Map<String, dynamic>.from(examData),
      'id': data['examId'] ?? examData['id'],
      'slug': slug,
      'negativeMark': examData['negativeMarking'],
      'shareableUrl': '${AppConfig.webBaseUrl}/m/$slug',
      'questions': rawQuestions,
    };
    return StartedExamSession(
      sessionId: sessionId,
      exam: DailyExamDetails.fromJson(examJson),
    );
  }

  /// Fetch today's daily test from backend single-endpoint or Supabase snapshot
  Future<DailyExamDetails?> fetchTodayDailyTest({String? university}) async {
    final uniParam = (university ?? 'all').toLowerCase();
    final cacheKey = 'daily_test_today_$uniParam';

    // 1. Try single-endpoint Fastify backend (<2ms, 0 DB joins)
    final res =
        await _getWithFallback('/api/v1/daily-test/today?university=$uniParam');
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
            negativeMark: (data['negativeMark'] as num?)?.toDouble() ?? 0.25,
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

  /// Fetch active and scheduled live exams for private universities via Gateway `/api/v1/exam/live`
  Future<List<Map<String, dynamic>>> fetchLiveExams({
    String? universityCode,
    String? examType,
    int limit = 100,
  }) async {
    final cleanUni = universityCode?.trim().toUpperCase();
    final cacheKey =
        'live_exams_${cleanUni ?? 'all'}_${examType ?? 'all'}_$limit';

    try {
      final uri = Uri.parse('/api/v1/exam/live').replace(
        queryParameters: {
          if (cleanUni != null && cleanUni != 'ALL')
            'universityCode': cleanUni,
          if (examType != null && examType != 'all') 'examType': examType,
          'limit': limit.toString(),
        },
      );
      final res = await _getWithFallback(uri.toString());
      if (res != null && res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final examList =
            (data['exams'] as List? ?? []).cast<Map<String, dynamic>>();
        if (examList.isNotEmpty) {
          _cache.write(cacheKey, jsonEncode(examList));
          return examList;
        }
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

  /// Fetch university specific exams breakdown via Gateway `/api/v1/exam/university/:code/breakdown`
  Future<Map<String, dynamic>> fetchUniversityExamBreakdown(
      String universityCode) async {
    final cleanCode = universityCode.trim().toUpperCase();
    final cacheKey = 'uni_exam_breakdown_$cleanCode';

    try {
      final res =
          await _getWithFallback('/api/v1/exam/university/$cleanCode/breakdown');
      if (res != null && res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        _cache.write(cacheKey, res.body);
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
      'universityCode': cleanCode,
      'modelTests': <Map<String, dynamic>>[],
      'pastPapers': <Map<String, dynamic>>[],
      'sectionExams': <Map<String, dynamic>>[],
      'totalCount': 0,
    };
  }

  /// Fetch full directory metadata (universities, exam counts, subjects) via Gateway bootstrap & live exams
  Future<Map<String, dynamic>> fetchDirectoryMetadata() async {
    const cacheKey = 'directory_metadata_cache';

    try {
      await AppBootstrapRepository().fetchBootstrap();
      final unis = AppBootstrapRepository().rawUniversities;
      final subjects = AppBootstrapRepository().rawAcademicSubjects;
      final liveExams = await fetchLiveExams(limit: 500);
      final examRows = liveExams
          .map((e) => {
                'track': e['track'] ?? e['universityCode'] ?? '',
                'exam_type': e['examType'] ?? e['exam_type'] ?? 'model_test',
              })
          .toList();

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
        final endpoint = hasSessionId ? 'submit-session' : 'submit';
        final path = '/api/v1/exam/${Uri.encodeComponent(slug)}/$endpoint';
        final requestBody = jsonEncode({
          if (hasSessionId) 'sessionId': sessionId,
          'userId': effectiveUserId,
          'candidateName': candidateName,
          'candidateInstitution': candidateInstitution,
          'universityCode': universityCode,
          'isPractice': isPractice,
          'answers': answers,
          'timeTakenSeconds': timeTakenSeconds,
          if (questionsSnapshot != null && questionsSnapshot.isNotEmpty)
            'questionsSnapshot': questionsSnapshot.map((q) => q.toJson()).toList(),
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

          if (response.statusCode == 200) {
            final data = jsonDecode(response.body) as Map<String, dynamic>;
            return ExamSubmissionResult.fromJson(data);
          }

          final responseBody = _tryDecodeResponse(response.body);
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
              (responseBody?['error'] as String?) ??
                  'The server could not save your exam. Please retry.',
            );
          }

          if (response.statusCode >= 400 && response.statusCode < 500) {
            throw StateError(
              (responseBody?['error'] as String?) ??
                  'The exam submission was rejected.',
            );
          }
          break;
        }
        if (response == null || response.statusCode != 200) {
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
            Uri.parse('$baseUrl/api/v1/exam/$slug/submit'),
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
    throw StateError((guestError?['error'] as String?) ??
        'Your answers could not be scored. Tap Retry to try again.');
  }

  Map<String, dynamic>? _tryDecodeResponse(String body) {
    try {
      return jsonDecode(body) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> fetchPastDailyTests({
    required String universityCode,
  }) async {
    final queryParams = {
      'university': universityCode.toLowerCase(),
    };
    final uri = Uri.parse('$baseUrl/api/v1/daily-test/past')
        .replace(queryParameters: queryParams);
    try {
      final res = await http
          .get(uri, headers: _appAuthHeaders)
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        if (data['success'] == true && data['pastExams'] is List) {
          return List<Map<String, dynamic>>.from(data['pastExams'] as List);
        }
      }
    } catch (_) {}
    return [];
  }

  Future<List<Map<String, dynamic>>> fetchOverallLeaderboard() async {
    final uri = Uri.parse('$baseUrl/api/v1/leaderboard/overall');
    try {
      final res = await http
          .get(uri, headers: _appAuthHeaders)
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        if (data['success'] == true && data['rankings'] is List) {
          return List<Map<String, dynamic>>.from(data['rankings'] as List);
        }
      }
    } catch (_) {}
    return [];
  }

  /// Fetch complete submission review with verified answers and predefined explanations
  Future<List<Question>> fetchSubmissionReview(
    String submissionId, {
    String? examId,
  }) async {
    final cacheKey = 'submission_review_$submissionId';
    final cached = _cache.read<String>(cacheKey);
    if (cached != null) {
      try {
        final decoded = jsonDecode(cached) as Map<String, dynamic>;
        final rawQuestions = decoded['questions'] as List? ?? [];
        final questions = rawQuestions
            .map((q) => Question.fromJson(q as Map<String, dynamic>))
            .toList();
        if (questions.isNotEmpty) return questions;
      } catch (_) {}
    }

    try {
      final uri = (examId != null && examId.isNotEmpty)
          ? '/api/v1/exam/submission/$submissionId/review?examId=$examId'
          : '/api/v1/exam/submission/$submissionId/review';
      final res = await _getWithFallback(uri);
      if (res != null && res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final rawQuestions = data['questions'] as List? ?? [];
        final questions = rawQuestions
            .map((q) => Question.fromJson(q as Map<String, dynamic>))
            .toList();
        if (questions.isNotEmpty) {
          _cache.write(cacheKey, res.body);
          return questions;
        }
      }
    } catch (e) {
      AppLogger.warn('Failed to fetch submission review for $submissionId', e);
    }
    return [];
  }

  /// Record wrong answers from custom/adaptive/local-fallback practice exams into Mistake Vault
  Future<void> recordVaultMistakes({
    required List<String> questionIds,
    String? universityCode,
  }) async {
    final validIds = questionIds.where((id) => id.contains('-') && id.length >= 32).toSet().toList();
    if (validIds.isEmpty) return;

    for (final host in AppConfig.candidateApiHosts) {
      try {
        final res = await http
            .post(
              Uri.parse('$host/api/v1/user/vault/mistakes'),
              headers: {
                ..._appAuthHeaders,
                'Content-Type': 'application/json',
              },
              body: jsonEncode({
                'questionIds': validIds,
                if (universityCode != null && universityCode.isNotEmpty)
                  'universityCode': universityCode,
              }),
            )
            .timeout(const Duration(seconds: 6));
        if (res.statusCode == 200 || res.statusCode == 201) return;
      } catch (e) {
        AppLogger.warn('Failed to record vault mistakes on $host', e);
      }
    }
  }

  /// Fetch user-specific mistake & skipped questions vault with topic weakness rankings
  Future<Map<String, dynamic>?> fetchUserVaultSummary({String? userId}) async {
    final effectiveUserId = userId ?? SupabaseService().currentUser?.id;
    final path = (effectiveUserId != null && effectiveUserId.isNotEmpty)
        ? '/api/v1/user/vault/summary?userId=$effectiveUserId'
        : '/api/v1/user/vault/summary';

    try {
      final res = await _getWithFallback(path);
      if (res != null && res.statusCode == 200) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
    } catch (e) {
      AppLogger.warn('Failed to fetch user vault summary', e);
    }
    return null;
  }

  static Map<String, dynamic>? _cachedStreakDetails;
  static Map<String, dynamic>? get cachedStreak => _cachedStreakDetails;

  /// Fetch user-specific study streak details, timeline, and scoreboard from PostgreSQL live database
  Future<Map<String, dynamic>?> fetchUserStreakDetails({String? userId}) async {
    final effectiveUserId = userId ??
        SupabaseService().currentUser?.id ??
        CacheService().loadProfile()?.id;
    final path = (effectiveUserId != null && effectiveUserId.isNotEmpty)
        ? '/api/v1/user/streak?userId=$effectiveUserId'
        : '/api/v1/user/streak';

    try {
      final res = await _getWithFallback(path);
      if (res != null && res.statusCode == 200) {
        final parsed = jsonDecode(res.body) as Map<String, dynamic>;
        _cachedStreakDetails = parsed;
        return parsed;
      }
    } catch (e) {
      AppLogger.warn('Failed to fetch user streak details from database', e);
    }
    return _cachedStreakDetails;
  }

  /// Fetch live database questions for a specific topic for adaptive re-test & weakness optimization
  Future<List<Question>> fetchTopicPracticeQuestions(
    String topicId, {
    int limit = 15,
  }) async {
    final cacheKey = 'vault_practice_${topicId}_$limit';
    try {
      final res = await _getWithFallback(
        '/api/v1/user/vault/topic-practice/$topicId?limit=$limit',
      );
      if (res != null && res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final rawList = data['questions'] as List? ?? [];
        final list = rawList
            .map((q) => Question.fromJson(q as Map<String, dynamic>))
            .where((q) => q.options.length >= 2)
            .toList();
        if (list.isNotEmpty) {
          _cache.write(cacheKey, res.body);
          return list;
        }
      }
    } catch (e) {
      AppLogger.warn('Failed to fetch topic practice for $topicId', e);
    }
    return fetchQuestions(topicId: topicId, limit: limit);
  }

  /// Fetch user notifications for in-app notification center / inbox
  Future<List<AppNotification>> fetchUserNotifications({
    String? userId,
    int limit = 30,
  }) async {
    final effectiveUserId = userId ?? SupabaseService().currentUser?.id;
    final path = (effectiveUserId != null && effectiveUserId.isNotEmpty)
        ? '/api/v1/user/notifications?userId=$effectiveUserId&limit=$limit'
        : '/api/v1/user/notifications?limit=$limit';

    try {
      final res = await _getWithFallback(path);
      if (res != null && res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final rawList = data['notifications'] as List? ?? [];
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
          Uri.parse('$baseUrl/api/v1/user/notifications/$notificationId/read');
      final res = await http
          .patch(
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
      return res.statusCode == 200;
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
      final uri = Uri.parse('$baseUrl/api/v1/telemetry/notifications/event');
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
      return res.statusCode == 200;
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
      final uri = Uri.parse('$baseUrl/api/v1/user/device-token');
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
