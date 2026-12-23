import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';
import '../network/resilient_api_client.dart';
import '../network/session_renewal.dart';
import '../services/supabase_service.dart';

class AiChatSessionItem {
  final String id;
  final String title;
  final String contextType;
  final String detectedLanguage;
  final int messageCount;
  final DateTime? lastMessageAt;

  const AiChatSessionItem({
    required this.id,
    required this.title,
    required this.contextType,
    required this.detectedLanguage,
    required this.messageCount,
    this.lastMessageAt,
  });

  factory AiChatSessionItem.fromJson(Map<String, dynamic> json) {
    final preview = json['preview'] is Map ? Map<String, dynamic>.from(json['preview'] as Map) : null;
    return AiChatSessionItem(
      id: (json['id'] ?? json['conversationId'])?.toString() ?? '',
      title: json['title']?.toString() ??
          preview?['text']?.toString() ??
          (json['persona'] == 'bhaiya_mentor' ? 'Chat with Bhaiya' : 'Socratic AI Tutor'),
      contextType: (json['contextType'] ?? json['persona'])?.toString() ?? 'tutor',
      detectedLanguage: json['detectedLanguage']?.toString() ?? 'en',
      messageCount: ((json['messageCount'] ?? json['messages']) as num?)?.toInt() ?? 0,
      lastMessageAt: (json['lastMessageAt'] ?? json['lastAt'] ?? json['createdAt']) != null
          ? DateTime.tryParse((json['lastMessageAt'] ?? json['lastAt'] ?? json['createdAt']).toString())
          : null,
    );
  }
}

class AiChatMessageItem {
  final String id;
  final String role; // 'user' | 'assistant'
  final String content;
  final String? modelUsed;
  final String? nodeName;
  final int? latencyMs;
  final String? feedback; // 'up' | 'down' | null
  final bool isStreaming;

  const AiChatMessageItem({
    required this.id,
    required this.role,
    required this.content,
    this.modelUsed,
    this.nodeName,
    this.latencyMs,
    this.feedback,
    this.isStreaming = false,
  });

  AiChatMessageItem copyWith({
    String? id,
    String? content,
    String? modelUsed,
    String? nodeName,
    int? latencyMs,
    String? feedback,
    bool? isStreaming,
  }) {
    return AiChatMessageItem(
      id: id ?? this.id,
      role: role,
      content: content ?? this.content,
      modelUsed: modelUsed ?? this.modelUsed,
      nodeName: nodeName ?? this.nodeName,
      latencyMs: latencyMs ?? this.latencyMs,
      feedback: feedback ?? this.feedback,
      isStreaming: isStreaming ?? this.isStreaming,
    );
  }

  factory AiChatMessageItem.fromJson(Map<String, dynamic> json) {
    return AiChatMessageItem(
      id: json['id']?.toString() ?? '',
      role: json['role']?.toString() ?? 'assistant',
      content: (json['content'] ?? json['body'] ?? json['reply'])?.toString() ?? '',
      modelUsed: (json['modelUsed'] ?? json['model'])?.toString(),
      nodeName: (json['nodeName'] ?? json['node_id'])?.toString(),
      latencyMs: ((json['latencyMs'] ?? json['latency_ms']) as num?)?.toInt(),
      feedback: json['feedback']?.toString(),
    );
  }
}

class AiHandoverSuggestion {
  final bool recommended;
  final String reason;
  final String priority;
  final String targetRoute;
  final String prefillSummary;

  const AiHandoverSuggestion({
    required this.recommended,
    required this.reason,
    required this.priority,
    required this.targetRoute,
    required this.prefillSummary,
  });

  factory AiHandoverSuggestion.fromJson(Map<String, dynamic> json) {
    return AiHandoverSuggestion(
      recommended: json['recommended'] == true,
      reason: json['reason']?.toString() ?? 'none',
      priority: json['priority']?.toString() ?? 'normal',
      targetRoute: json['targetRoute']?.toString() ?? '/mentors',
      prefillSummary: json['prefillSummary']?.toString() ?? '',
    );
  }
}

/// What a learner waits for while there is no answer yet.
class AiProgress {
  /// `waiting`, `waking`, `thinking` or `reconnecting`.
  final String state;

  /// Questions before this one, while it waits in line.
  final int ahead;

  const AiProgress(this.state, {this.ahead = 0});

  factory AiProgress.fromJson(Map<String, dynamic> j) => AiProgress(
        j['state']?.toString() ?? 'thinking',
        ahead: (j['ahead'] as num?)?.toInt() ?? 0,
      );
}

/// Why there is no answer. A learner reads words, never the code.
class AiNoReply implements Exception {
  final String code;
  const AiNoReply(this.code);

  /// Asking again right away can help.
  bool get canRetry => code != 'quota_exceeded' && code != 'exam_running';

  @override
  String toString() => 'AiNoReply($code)';
}

class AiMentorRepository {
  /// Tests give their own.
  @visibleForTesting
  static http.Client Function()? clientForTests;
  http.Client _newClient() => clientForTests?.call() ?? RenewingClient();

  static final AiMentorRepository _instance = AiMentorRepository._internal();
  factory AiMentorRepository() => _instance;
  AiMentorRepository._internal();

  Map<String, String> _authHeaders() {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'X-Prep404-App-Client': AppConfig.appClientHeader,
    };
    final token = SupabaseService().currentAccessToken;
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  /// Whether Bhaiya can answer now. The v2 server sends only `available`.
  static bool isFleetAvailable(Object? body) =>
      body is Map && body['available'] == true;

  Future<bool> fetchFleetAvailable() async {
    final res = await ResilientApiClient().getWithFallback(
      '/api/v2/ai/fleet/status',
      headers: _authHeaders(),
      timeout: const Duration(seconds: 6),
    );
    if (res == null || res.statusCode != 200) {
      return false;
    }
    try {
      return isFleetAvailable(jsonDecode(res.body));
    } on FormatException {
      return false;
    }
  }

  Future<List<AiChatSessionItem>> fetchSessions() async {
    final res = await ResilientApiClient().getWithFallback(
      '/api/v2/ai/conversations',
      headers: _authHeaders(),
      timeout: const Duration(seconds: 8),
    );
    if (res == null || res.statusCode != 200) return [];
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final list = (data['items'] as List? ?? data['conversations'] as List? ?? data['sessions'] as List? ?? []);
    return list
        .whereType<Map>()
        .map((e) => AiChatSessionItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<AiChatSessionItem> createSession({
    String? title,
    String contextType = 'general',
    String? contextRefId,
    Map<String, dynamic>? contextPayload,
  }) async {
    final v2Persona = (contextType == 'bhaiya_mentor' || contextType == 'general')
        ? 'bhaiya_mentor'
        : 'tutor';
    final res = await ResilientApiClient().postWithFallback(
      '/api/v2/ai/conversations',
      headers: _authHeaders(),
      body: jsonEncode({
        'persona': v2Persona,
        if (contextRefId != null) 'questionId': contextRefId,
      }),
      timeout: const Duration(seconds: 8),
    );
    if (res == null) throw const AiNoReply('offline');
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 200 && res.statusCode < 300) {
      final raw = data['session'] ?? data['conversation'] ?? data;
      return AiChatSessionItem.fromJson(Map<String, dynamic>.from(raw as Map));
    }
    throw AiNoReply(data['error']?.toString() ?? 'error');
  }

  Future<List<AiChatMessageItem>> fetchMessages(String sessionId) async {
    final res = await ResilientApiClient().getWithFallback(
      '/api/v2/ai/conversations/$sessionId',
      headers: _authHeaders(),
      timeout: const Duration(seconds: 8),
    );
    if (res == null || res.statusCode != 200) return [];
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final list = (data['messages'] as List? ?? []);
    return list
        .whereType<Map>()
        .map((e) => AiChatMessageItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  /// Sends one message and yields what happens: `status` while the learner
  /// waits (see [AiProgress]), `token` with the answer, then `done`. A server
  /// that is just restarting is tried again; a line that breaks half way is
  /// followed up, because the server still finishes and keeps the answer.
  /// Throws [AiNoReply] when there is none.
  Stream<Map<String, dynamic>> streamMessage({
    required String sessionId,
    required String content,
  }) async* {
    final client = _newClient();
    try {
      http.StreamedResponse? res;
      for (var attempt = 0; res == null; attempt++) {
        String? code;
        try {
          final req = http.Request(
              'POST',
              Uri.parse(
                  '${AppConfig.candidateApiHosts.first}/api/v2/ai/conversations/$sessionId/messages'))
            ..headers.addAll({
              ..._authHeaders(),
              'Accept': 'application/json, text/event-stream',
            })
            ..body = jsonEncode({'body': content});
          final answer = await client.send(req).timeout(_answerLimit);
          if (answer.statusCode == 200) {
            res = answer;
            break;
          }
          final body = _map(await answer.stream.bytesToString());
          code = body?['error']?.toString();
          // Refused for a reason the learner can read, or already tried hard.
          if (code != null || answer.statusCode < 500) {
            throw AiNoReply(code ?? 'error');
          }
        } on AiNoReply {
          rethrow;
        } on TimeoutException {
          throw const AiNoReply('ai_unavailable');
        } catch (_) {
          code = 'offline';
        }
        if (attempt >= _pauses.length) throw AiNoReply(code ?? 'restarting');
        yield {'type': 'status', 'state': 'reconnecting'};
        await Future<void>.delayed(_pauses[attempt]);
      }

      final startedAt = DateTime.now();
      if (!(res.headers['content-type'] ?? '').contains('text/event-stream')) {
        final data = _map(
            await res.stream.bytesToString().timeout(_answerLimit));
        yield* Stream.fromIterable(_whole(data, startedAt));
        return;
      }

      // The server sends a sign of life every ten seconds.
      final lines = StreamIterator(res.stream
          .timeout(const Duration(seconds: 35))
          .transform(utf8.decoder)
          .transform(const LineSplitter()));
      try {
        while (await lines.moveNext()) {
          if (!lines.current.startsWith('data:')) continue;
          final event = _map(lines.current.substring(5));
          if (event == null) continue;
          if (event['type'] == 'error') {
            throw AiNoReply(event['code']?.toString() ?? 'ai_unavailable');
          }
          yield event;
          if (event['type'] == 'done') return;
        }
      } on AiNoReply {
        rethrow;
      } catch (_) {
        // Looked up below.
      } finally {
        // Not waited for: the answer is in, or there is none.
        lines.cancel().ignore();
      }
      yield {'type': 'status', 'state': 'reconnecting'};
      final late = await _storedAnswer(sessionId, content);
      if (late == null) throw const AiNoReply('offline');
      yield {'type': 'token', 'token': late.content};
      yield {'type': 'done', 'assistantMessageId': late.id};
    } finally {
      client.close();
    }
  }

  static const _answerLimit = Duration(seconds: 75);

  /// A deploy restarts the server in well under a minute.
  @visibleForTesting
  static List<Duration> pauses = const [
    Duration(seconds: 2),
    Duration(seconds: 6),
    Duration(seconds: 15),
  ];
  List<Duration> get _pauses => pauses;

  static Map<String, dynamic>? _map(String raw) {
    try {
      final v = jsonDecode(raw);
      return v is Map<String, dynamic> ? v : null;
    } on FormatException {
      return null;
    }
  }

  /// The same events from one JSON answer.
  static List<Map<String, dynamic>> _whole(
      Map<String, dynamic>? data, DateTime startedAt) {
    final reply = data?['reply']?.toString() ?? '';
    if (reply.isEmpty) throw const AiNoReply('ai_unavailable');
    return [
      {'type': 'token', 'token': reply},
      {
        'type': 'done',
        'assistantMessageId': data!['messageId']?.toString(),
        'latencyMs': (data['latencyMs'] as num?)?.toInt() ??
            DateTime.now().difference(startedAt).inMilliseconds,
        'remainingToday': data['remainingToday'],
        if (data['handover'] is Map) 'handover': data['handover'],
      },
    ];
  }

  /// The answer to [question] once the server has stored it.
  Future<AiChatMessageItem?> _storedAnswer(
      String sessionId, String question) async {
    for (var i = 0; i < 8; i++) {
      await Future<void>.delayed(followUpEvery);
      final messages = await fetchMessages(sessionId);
      if (messages.length < 2) continue;
      final [..., asked, answer] = messages;
      if (answer.role == 'assistant' && asked.content == question) return answer;
    }
    return null;
  }

  @visibleForTesting
  static Duration followUpEvery = const Duration(seconds: 6);

  /// One question outside the chat, such as a hint. The answer as text.
  Future<String> ask(String prompt,
      {String contextType = 'general',
      void Function(AiProgress progress)? onProgress}) async {
    final session = await createSession(contextType: contextType);
    final text = StringBuffer();
    await for (final event
        in streamMessage(sessionId: session.id, content: prompt)) {
      if (event['type'] == 'status') {
        onProgress?.call(AiProgress.fromJson(event));
      } else if (event['type'] == 'token') {
        text.write(event['token'] ?? '');
      }
    }
    return text.toString();
  }

  /// Escalates an AI conversation to a human mentor or support ticket (1-tap handover).
  Future<Map<String, dynamic>> escalateToHumanMentor({
    required String sessionId,
    String reason = 'explicit_human_request',
    String priority = 'high',
    String targetRoute = '/mentors',
    String? note,
  }) async {
    final res = await ResilientApiClient().postWithFallback(
      '/api/v2/ai/conversations/$sessionId/handover',
      headers: _authHeaders(),
      body: jsonEncode({
        'reason': reason,
        'priority': priority,
        'targetRoute': targetRoute,
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      }),
      timeout: const Duration(seconds: 10),
    );
    if (res == null || res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('Could not create human mentor handover ticket.');
    }
    return Map<String, dynamic>.from(jsonDecode(res.body) as Map);
  }

  /// Fetches official university subject marking distributions & 7-day no-repeat config.
  Future<Map<String, dynamic>> fetchAiBlueprints() async {
    final res = await ResilientApiClient().getWithFallback(
      '/api/v2/ai/blueprints',
      headers: _authHeaders(),
      timeout: const Duration(seconds: 8),
    );
    if (res == null || res.statusCode != 200) {
      return {'noRepeatWindowDays': 7, 'blueprints': []};
    }
    return Map<String, dynamic>.from(jsonDecode(res.body) as Map);
  }

  /// Records a learner mistake/exposure so AI personalizes future drills and enforces 7-day no-repeat.
  Future<bool> recordMistakeSignal({
    required String universityCode,
    required String subjectName,
    required String topicName,
    String? questionRef,
    String? stem,
    bool isWrong = true,
  }) async {
    final res = await ResilientApiClient().postWithFallback(
      '/api/v2/ai/mistakes/record',
      headers: _authHeaders(),
      body: jsonEncode({
        'universityCode': universityCode,
        'subjectName': subjectName,
        'topicName': topicName,
        if (questionRef != null) 'questionRef': questionRef,
        if (stem != null && stem.trim().length >= 5) 'stem': stem.trim(),
        'isWrong': isWrong,
      }),
      timeout: const Duration(seconds: 8),
    );
    return res != null && res.statusCode >= 200 && res.statusCode < 300;
  }

  /// Generates a personalized drill/exam from Mistake Vault + Graph RAG prerequisites (7-day no-repeat).
  Future<Map<String, dynamic>> generatePersonalizedExam({
    String universityCode = 'BUET',
    int totalQuestions = 6,
    String difficulty = 'medium',
    String language = 'mixed',
  }) async {
    final res = await ResilientApiClient().postWithFallback(
      '/api/v2/ai/personalized-exam',
      headers: _authHeaders(),
      body: jsonEncode({
        'universityCode': universityCode,
        'totalQuestions': totalQuestions,
        'difficulty': difficulty,
        'language': language,
      }),
      timeout: const Duration(seconds: 70),
    );
    if (res == null || res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('Could not generate personalized exam right now.');
    }
    return Map<String, dynamic>.from(jsonDecode(res.body) as Map);
  }

  Future<void> sendFeedback(String messageId, String feedback) async {
    await ResilientApiClient().postWithFallback(
      '/api/v2/ai/messages/$messageId/feedback',
      headers: _authHeaders(),
      body: jsonEncode({'feedback': feedback}),
      timeout: const Duration(seconds: 6),
    );
  }

  /// False when the server did not delete the chat, so it must stay listed.
  Future<bool> archiveSession(String sessionId) async {
    final res = await ResilientApiClient().deleteWithFallback(
      '/api/v2/ai/conversations/$sessionId',
      headers: _authHeaders(),
      timeout: const Duration(seconds: 6),
    );
    // 404: it is already gone.
    return res != null &&
        ((res.statusCode >= 200 && res.statusCode < 300) ||
            res.statusCode == 404);
  }
}
