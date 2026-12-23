import 'dart:async';
import 'dart:convert';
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

class AiMentorRepository {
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
    if (res == null) {
      throw Exception('Cannot reach Prep404 server. Please check your connection.');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 200 && res.statusCode < 300) {
      final raw = data['session'] ?? data['conversation'] ?? data;
      return AiChatSessionItem.fromJson(Map<String, dynamic>.from(raw as Map));
    }
    throw Exception(data['error']?.toString() ?? 'Could not start chat session.');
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

  /// Sends a chat turn to `/api/v2/ai/conversations/:id/messages` and yields
  /// normalized (`token`, `done`) events for both JSON and SSE responses.
  Stream<Map<String, dynamic>> streamMessage({
    required String sessionId,
    required String content,
  }) async* {
    final client = RenewingClient();
    try {
      http.StreamedResponse? streamed;
      String? lastError;

      for (final host in AppConfig.candidateApiHosts) {
        try {
          final uri = Uri.parse('$host/api/v2/ai/conversations/$sessionId/messages');
          final req = http.Request('POST', uri);
          req.headers.addAll({
            ..._authHeaders(),
            'Accept': 'application/json, text/event-stream',
          });
          req.body = jsonEncode({'body': content});

          final res = await client.send(req).timeout(const Duration(seconds: 75));
          if (res.statusCode == 200) {
            streamed = res;
            break;
          }
          final errBody = await res.stream.bytesToString();
          try {
            final parsed = jsonDecode(errBody) as Map<String, dynamic>;
            lastError = parsed['message']?.toString() ?? parsed['error']?.toString() ?? 'HTTP ${res.statusCode}';
          } catch (_) {
            lastError = 'HTTP ${res.statusCode}';
          }
          if (res.statusCode >= 400 && res.statusCode < 500) break;
        } catch (e) {
          lastError = e.toString();
        }
      }

      if (streamed == null) {
        throw Exception(
          lastError ?? 'Prep404 AI server is currently unavailable. Please try again.',
        );
      }

      final startedAt = DateTime.now();
      final contentType = (streamed.headers['content-type'] ?? '').toLowerCase();
      if (!contentType.contains('text/event-stream')) {
        final rawBody = await streamed.stream
            .bytesToString()
            .timeout(const Duration(seconds: 70));
        final data = jsonDecode(rawBody) as Map<String, dynamic>;
        final reply = data['reply']?.toString() ?? '';
        if (reply.isNotEmpty) {
          yield {'type': 'token', 'token': reply};
        }
        final msgId = data['messageId']?.toString();
        yield {
          'type': 'done',
          'assistantMessageId': msgId,
          'messageId': msgId,
          'latencyMs': (data['latencyMs'] as num?)?.toInt() ??
              DateTime.now().difference(startedAt).inMilliseconds,
          'remainingToday': data['remainingToday'],
          if (data['handover'] is Map) 'handover': Map<String, dynamic>.from(data['handover'] as Map),
        };
        return;
      }

      String buffer = '';
      await for (final chunk in streamed.stream
          .transform(utf8.decoder)
          .timeout(const Duration(seconds: 70))) {
        buffer += chunk;
        final parts = buffer.split('\n\n');
        buffer = parts.removeLast();

        for (final part in parts) {
          for (final line in part.split('\n')) {
            final trimmed = line.trim();
            if (!trimmed.startsWith('data:')) continue;
            final jsonStr = trimmed.substring(5).trim();
            if (jsonStr.isEmpty) continue;
            try {
              final event = jsonDecode(jsonStr);
              if (event is Map<String, dynamic>) {
                yield event;
              }
            } catch (_) {}
          }
        }
      }
    } finally {
      client.close();
    }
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
