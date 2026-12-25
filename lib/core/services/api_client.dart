import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';
import '../config/app_config.dart';
import '../models/user_profile.dart';
import '../models/university_target.dart';
import '../network/resilient_api_client.dart';
import '../network/session_renewal.dart';
import '../repositories/university_repository.dart';
import 'cache_service.dart';
import 'supabase_service.dart';

/// Network API Client for Prep404
/// Decouples network I/O from presentation layers
class ApiClient {
  static const Uuid _uuid = Uuid();
  final String baseUrl;
  final http.Client _httpClient;
  final CacheService _cache;
  String? lastOnboardingError;

  /// The status the server refused the last profile with.
  int? lastOnboardingStatus;

  ApiClient({
    String? baseUrl,
    http.Client? httpClient,
    CacheService? cache,
  })  : baseUrl = baseUrl ?? AppConfig.apiBaseUrl,
        _httpClient = httpClient ?? RenewingClient(),
        _cache = cache ?? CacheService();

  /// Headers with JSON content and optional JWT
  Map<String, String> _headers([String? token]) {
    final accessToken = token ?? SupabaseService().currentAccessToken;
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (accessToken != null) 'Authorization': 'Bearer $accessToken',
    };
  }

  /// Submit Onboarding profile through Resilient Core API (with direct Supabase fallback + pending-sync tracking)
  /// With [background], a profile the learner saved while this one was on its
  /// way is left alone, and marked to be sent after it.
  Future<bool> submitOnboarding(UserProfile profile,
      {bool background = false}) async {
    lastOnboardingError = null;
    lastOnboardingStatus = null;
    final before = _cachedJson();
    void keep({required bool pending}) {
      if (background && _cachedJson() != before) {
        _cache.write('profile_needs_cloud_sync', true);
        return;
      }
      _cache.write('profile_needs_cloud_sync', pending);
      _cache.saveProfile(profile);
    }

    final token = _cache.read<String>('auth_token') ??
        SupabaseService().currentAccessToken;
    if ((token != null && token.startsWith('guest-')) ||
        profile.id.startsWith('guest-')) {
      _cache.saveProfile(profile);
      return true;
    }

    try {
      final response = await ResilientApiClient().putWithFallback(
        '/api/v2/me/profile',
        headers: _headers(token),
        body: jsonEncode(profile.toJson()),
        timeout: const Duration(seconds: 7),
      );

      if (response != null) {
        if (response.statusCode >= 200 && response.statusCode < 300) {
          keep(pending: false);
          return true;
        }
        if (response.statusCode >= 400 && response.statusCode < 500) {
          debugPrint('Core API onboarding rejected (${response.statusCode}): ${response.body}');
          lastOnboardingStatus = response.statusCode;
          lastOnboardingError = _extractOnboardingError(response.statusCode, response.body);
          return false;
        }
      }
    } catch (e) {
      debugPrint('Core API onboarding submission failed, checking offline fallback: $e');
    }

    // Fallback to direct Gateway helper only if unreachable / 5xx
    try {
      final saved = await SupabaseService().saveUserProfile(profile);
      if (saved) {
        keep(pending: false);
        return true;
      }
    } catch (_) {}

    // Offline resilience: save locally and flag for automatic cloud sync on next launch
    keep(pending: true);
    return true;
  }

  String? _cachedJson() {
    final cached = _cache.loadProfile();
    return cached == null ? null : jsonEncode(cached.toJson());
  }

  String _extractOnboardingError(int statusCode, String body) {
    if (statusCode == 401) {
      return 'Your session has expired. Please sign out and sign in again.';
    }
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map) {
        final msg = decoded['message']?.toString().trim();
        if (msg != null && msg.isNotEmpty) return msg;
        final issues = decoded['issues'];
        if (issues is List && issues.isNotEmpty && issues.first is Map) {
          final first = issues.first as Map;
          final pathList = first['path'];
          final field = (pathList is List && pathList.isNotEmpty)
              ? pathList.first.toString()
              : '';
          if (field == 'phone') {
            return 'Please enter a valid 11-digit mobile number (e.g., 01712345678).';
          }
          if (field == 'displayName') {
            return 'Please enter a valid full name (1–60 characters).';
          }
          if (field.isNotEmpty) {
            final issueMsg = first['message']?.toString() ?? 'invalid value';
            return 'Invalid $field: $issueMsg';
          }
        }
      }
    } catch (_) {}
    return 'Your profile could not be saved (HTTP $statusCode). Please check your details and try again.';
  }

  /// Automatically syncs any local-only profile (or pending cloud sync) up to Supabase public.users
  Future<void> syncPendingProfileIfNeeded() async {
    final currentUser = SupabaseService().currentUser;
    if (currentUser == null) return;

    final localProfile = _cache.loadProfile();
    if (localProfile == null || localProfile.id.startsWith('guest-')) return;

    final needsSync = _cache.read<bool>('profile_needs_cloud_sync') ?? false;
    final alignedProfile = localProfile.id == currentUser.id
        ? localProfile
        : localProfile.copyWith(id: currentUser.id);

    if (needsSync) {
      await submitOnboarding(alignedProfile, background: true);
      return;
    }

    // Also heal accounts that have a local profile with academics/targets but a sparse DB row
    try {
      final remote = await SupabaseService().fetchUserProfile(currentUser.id);
      if (remote == null ||
          (remote.targetSelections.isEmpty &&
              alignedProfile.targetSelections.isNotEmpty)) {
        await submitOnboarding(alignedProfile, background: true);
      }
    } catch (_) {}
  }

  /// Fetch Private University Catalog dynamically from database
  Future<List<PrivateUniversity>> fetchUniversityCatalog() async {
    return UniversityRepository().getUniversities();
  }

  Future<List<Map<String, dynamic>>> fetchSupportRequests() async {
    final response = await _httpClient
        .get(Uri.parse('$baseUrl/support/requests'), headers: _headers())
        .timeout(const Duration(seconds: 8));
    final body = _decodeOrNull(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError(
          _supportError(body, 'Support requests are unavailable right now.'));
    }
    final requests = body is Map ? (body['items'] ?? body['requests']) : null;
    return requests is List
        ? requests
            .whereType<Map>()
            .map((row) => Map<String, dynamic>.from(row))
            .toList()
        : <Map<String, dynamic>>[];
  }

  Future<void> submitSupportRequest({
    required String category,
    required String subject,
    required String message,
    required String idempotencyKey,
  }) async {
    final response = await _httpClient
        .post(
          Uri.parse('$baseUrl/support/requests'),
          headers: {..._headers(), 'Idempotency-Key': idempotencyKey},
          body: jsonEncode({
            'category': category,
            'subject': subject.trim(),
            'body': message.trim(),
          }),
        )
        .timeout(const Duration(seconds: 8));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError(_supportError(_decodeOrNull(response.body),
          'Your request could not be sent. Please try again.'));
    }
  }

  static dynamic _decodeOrNull(String body) {
    try {
      return jsonDecode(body);
    } catch (_) {
      return null;
    }
  }

  /// Error codes are for developers; learners get a sentence.
  static String _supportError(dynamic body, String fallback) =>
      switch (body is Map ? body['error'] : null) {
        'too_many_open' =>
          'You already have 5 open requests. We will reply to those first.',
        'invalid_request' => 'Please check the subject and details, then try again.',
        'unauthorized' ||
        'unauthenticated' =>
          'Your session has expired. Please sign in again.',
        _ => fallback,
      };

  /// The learner's saved analytics choice, or null if it couldn't be read.
  /// Callers must keep their last known choice on null, never assume "on".
  Future<bool?> fetchAnalyticsConsent() async {
    try {
      final response = await _httpClient
          .get(Uri.parse('$baseUrl/me/analytics-consent'), headers: _headers())
          .timeout(const Duration(seconds: 8));
      if (response.statusCode < 200 || response.statusCode >= 300) return null;
      final body = jsonDecode(response.body);
      if (body is! Map || body['enabled'] is! bool) return null;
      return body['enabled'] as bool;
    } catch (_) {
      return null;
    }
  }

  Future<bool> updateAnalyticsConsent(bool enabled) async {
    final response = await _httpClient
        .put(Uri.parse('$baseUrl/me/analytics-consent'),
            headers: _headers(), body: jsonEncode({'enabled': enabled}))
        .timeout(const Duration(seconds: 8));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      dynamic body;
      try {
        body = jsonDecode(response.body);
      } catch (_) {
        body = null;
      }
      throw StateError(body is Map
          ? '${body['error'] ?? 'Analytics settings could not be saved.'}'
          : 'Analytics settings could not be saved.');
    }
    return true;
  }

  static String _mapReportReason(String category) {
    return switch (category) {
      'incorrect_answer' || 'wrong_key' => 'wrong_key',
      'typo' => 'typo',
      'unclear' => 'unclear',
      'out_of_syllabus' => 'out_of_syllabus',
      'duplicate' => 'duplicate',
      _ => 'other',
    };
  }

  Future<List<Map<String, dynamic>>> fetchLearnerQuestionReports(
      {String? userId}) async {
    try {
      final uri = Uri.parse('$baseUrl/me/question-reports');
      final response = await _httpClient
          .get(uri, headers: _headers())
          .timeout(const Duration(seconds: 8));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final body = jsonDecode(response.body);
        final list =
            body is Map ? (body['items'] ?? body['reports']) : null;
        if (list is List) {
          return list
              .whereType<Map>()
              .map((row) => Map<String, dynamic>.from(row))
              .toList();
        }
      }
    } catch (_) {}
    return const [];
  }

  Future<bool> submitLearnerQuestionReport({
    required String questionId,
    required String category,
    required String description,
    String? userId,
    int? version,
    String? examId,
  }) async {
    try {
      final reason = _mapReportReason(category);
      final rawNote = description.trim();
      final note = (reason == 'other' &&
              category.trim().isNotEmpty &&
              category.trim() != 'other')
          ? (rawNote.isNotEmpty ? '[$category] $rawNote' : '[$category]')
          : rawNote;
      final response = await _httpClient
          .post(
            Uri.parse('$baseUrl/question-reports'),
            headers: _headers(),
            body: jsonEncode({
              'questionId': questionId,
              if (version != null) 'version': version,
              if (examId != null && examId.isNotEmpty) 'examId': examId,
              'reason': reason,
              if (note.isNotEmpty) 'note': note,
            }),
          )
          .timeout(const Duration(seconds: 8));
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  Future<void> recordAppOpen() async {
    try {
      final deviceType = kIsWeb
          ? 'web'
          : switch (defaultTargetPlatform) {
              TargetPlatform.android => 'android',
              TargetPlatform.iOS => 'ios',
              _ => 'other',
            };
      const appVersion =
          String.fromEnvironment('APP_VERSION', defaultValue: '1.0.0+1');
      final locale =
          ui.PlatformDispatcher.instance.locale.toLanguageTag().toLowerCase();
      await _httpClient
          .post(Uri.parse('$baseUrl/me/events/app-open'),
              headers: _headers(),
              body: jsonEncode({
                'deviceType': deviceType,
                'appVersion': appVersion,
                'locale': locale
              }))
          .timeout(const Duration(seconds: 3));
    } catch (_) {
      // Optional analytics must never interrupt the learner experience.
    }
  }

  static int? _resolveOptionPosition(String selectedOptionId) {
    final trimmed = selectedOptionId.trim();
    if (trimmed.isEmpty) return null;
    final asInt = int.tryParse(trimmed);
    if (asInt != null && asInt >= 1 && asInt <= 6) return asInt;
    if (trimmed.length == 1) {
      final code = trimmed.toUpperCase().codeUnitAt(0);
      if (code >= 65 && code <= 70) return code - 64; // A..F -> 1..6
    }
    final optMatch = RegExp(r'^opt[_-]?([a-f1-6])$', caseSensitive: false)
        .firstMatch(trimmed);
    if (optMatch != null) {
      final token = optMatch.group(1)!.toUpperCase();
      final numToken = int.tryParse(token);
      if (numToken != null && numToken >= 1 && numToken <= 6) return numToken;
      return token.codeUnitAt(0) - 64;
    }
    return null;
  }

  Future<Map<String, dynamic>> submitPracticeAttempt({
    required String questionId,
    required String selectedOptionId,
    int? selectedOptionPosition,
    int answerMs = 0,
    String? attemptId,
  }) async {
    final chosen = selectedOptionPosition ??
        _resolveOptionPosition(selectedOptionId) ??
        1;
    final idempotencyKey =
        (attemptId != null && attemptId.length >= 8) ? attemptId : _uuid.v4();
    final headers = {
      ..._headers(),
      'Idempotency-Key': idempotencyKey,
    };

    // 1. Start a single-question v2 practice session (vault mode accepts any approved non-reserved UUID).
    final startRes = await _httpClient
        .post(
          Uri.parse('$baseUrl/practice/sessions'),
          headers: headers,
          body: jsonEncode({
            'mode': 'vault',
            'questionIds': [questionId],
          }),
        )
        .timeout(const Duration(seconds: 12));
    final startBody =
        startRes.body.isNotEmpty ? jsonDecode(startRes.body) : null;
    if (startRes.statusCode < 200 || startRes.statusCode >= 300) {
      final message = startBody is Map
          ? (startBody['message'] ?? startBody['error'])?.toString()
          : null;
      throw StateError(
          message ?? 'Your answer could not be scored. Try again.');
    }
    if (startBody is! Map<String, dynamic> || startBody['id'] == null) {
      throw StateError('The practice service returned an invalid response.');
    }
    final sessionId = startBody['id'].toString();

    // 2. Grade item #1 immediately for instant verdict + explanation.
    final itemRes = await _httpClient
        .put(
          Uri.parse('$baseUrl/practice/sessions/$sessionId/items/1'),
          headers: _headers(),
          body: jsonEncode({
            'chosen': chosen.clamp(1, 6),
            'ms': answerMs.clamp(0, 3600000),
          }),
        )
        .timeout(const Duration(seconds: 12));
    final itemBody = itemRes.body.isNotEmpty ? jsonDecode(itemRes.body) : null;
    if (itemRes.statusCode < 200 || itemRes.statusCode >= 300) {
      final message = itemBody is Map
          ? (itemBody['message'] ?? itemBody['error'])?.toString()
          : null;
      throw StateError(
          message ?? 'Your answer could not be scored. Try again.');
    }

    // 3. Submit session asynchronously so streak/XP/mastery/vault events fire.
    try {
      await _httpClient
          .post(
            Uri.parse('$baseUrl/practice/sessions/$sessionId/submit'),
            headers: _headers(),
            body: jsonEncode({
              'answers': [chosen.clamp(1, 6)],
              'answerMs': [answerMs.clamp(0, 3600000)],
            }),
          )
          .timeout(const Duration(seconds: 6));
    } catch (_) {}

    if (itemBody is! Map<String, dynamic>) {
      throw StateError('The practice service returned an invalid response.');
    }
    final correctPos = (itemBody['correctOption'] as num?)?.toInt();
    return {
      ...itemBody,
      'sessionId': sessionId,
      'isCorrect': itemBody['correct'],
      if (correctPos != null)
        'correctOptionId': itemBody['correctOptionId'] ??
            String.fromCharCode(64 + correctPos), // 1 -> 'A'
    };
  }

  Future<void> deleteAccount({required String reason}) async {
    final response = await _httpClient
        .delete(
          Uri.parse('$baseUrl/me'),
          headers: ResilientApiClient.withoutBody(_headers()),
        )
        .timeout(const Duration(seconds: 12));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      dynamic body;
      try {
        body = jsonDecode(response.body);
      } catch (_) {
        body = null;
      }
      throw StateError(body is Map
          ? '${body['error'] ?? 'Your account could not be deleted.'}'
          : 'Your account could not be deleted.');
    }
  }

  Future<void> reportTutorResponse({
    required String category,
    required String responseText,
    required String questionId,
    int? messageId,
  }) async {
    final reason = '$category: ${responseText.trim()}';
    final trimmedReason =
        reason.length > 500 ? reason.substring(0, 500) : reason;
    if (messageId != null && messageId > 0) {
      final response = await _httpClient
          .post(
            Uri.parse('$baseUrl/ai/messages/$messageId/report'),
            headers: _headers(),
            body: jsonEncode({'reason': trimmedReason}),
          )
          .timeout(const Duration(seconds: 8));
      final body = response.body.isNotEmpty ? jsonDecode(response.body) : null;
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw StateError(body is Map
            ? '${body['error'] ?? 'This response could not be reported.'}'
            : 'This response could not be reported.');
      }
      return;
    }
    if (!RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    ).hasMatch(questionId)) {
      throw StateError('This hint cannot be linked to a saved question.');
    }
    final ok = await submitLearnerQuestionReport(
      questionId: questionId,
      category: 'other',
      description: 'AI hint ($category): ${responseText.trim()}',
    );
    if (!ok) {
      throw StateError('This response could not be reported.');
    }
  }

  /// Submit client-side telemetry and crash logs to the Core API
  Future<bool> submitTelemetryLogs(List<Map<String, dynamic>> logs) async {
    if (logs.isEmpty) return true;
    try {
      final entries = logs
          .map((item) {
            final rawLevel =
                (item['level'] ?? item['severity'] ?? 'info').toString().toLowerCase();
            final level = switch (rawLevel) {
              'debug' || 'info' || 'warn' || 'error' || 'fatal' => rawLevel,
              'warning' => 'warn',
              _ => 'info',
            };
            final msg = (item['message'] ?? item['msg'] ?? item['error'] ?? 'client event')
                .toString()
                .trim();
            final at = item['at'] ?? item['timestamp'];
            return <String, dynamic>{
              'level': level,
              'message': msg.isEmpty ? 'client event' : msg,
              if (item['context'] is Map) 'context': item['context'],
              if (item['appVersion'] is String) 'appVersion': item['appVersion'],
              if (at != null) 'at': at.toString(),
            };
          })
          .take(50)
          .toList();
      final response = await _httpClient
          .post(
            Uri.parse('$baseUrl/telemetry/logs'),
            headers: _headers(),
            body: jsonEncode({'entries': entries}),
          )
          .timeout(const Duration(seconds: 4));
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  /// Submit batched first-party learner behavior & answering-time events.
  Future<bool> submitBehaviorEvents(List<Map<String, dynamic>> events) async {
    if (events.isEmpty) return true;
    try {
      final response = await _httpClient
          .post(
            Uri.parse('$baseUrl/telemetry/events'),
            headers: _headers(),
            body: jsonEncode({'events': events}),
          )
          .timeout(const Duration(seconds: 6));
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  /// Close client
  void dispose() {
    _httpClient.close();
  }
}
