import 'dart:convert';

import '../network/resilient_api_client.dart';
import '../services/supabase_service.dart';

/// What the AI found in the learner's wrong answers of one topic.
class MistakeCheck {
  final String id;
  final int topicId;

  /// waiting, found or unsure.
  final String status;

  /// How many wrong answers it read.
  final int mistakes;
  final String? textEn;
  final String? textBn;

  /// The questions that show the cause, and those put right since.
  final List<String> evidence;
  final List<String> closed;
  final DateTime? fixedAt;

  const MistakeCheck({
    required this.id,
    required this.topicId,
    required this.status,
    this.mistakes = 0,
    this.textEn,
    this.textBn,
    this.evidence = const [],
    this.closed = const [],
    this.fixedAt,
  });

  bool get isWaiting => status == 'waiting';
  bool get isFound => status == 'found' && (textEn ?? '').isNotEmpty;
  List<String> get open => [
        for (final id in evidence)
          if (!closed.contains(id)) id
      ];

  String text({required bool bangla}) =>
      bangla && (textBn ?? '').isNotEmpty ? textBn! : textEn ?? '';

  factory MistakeCheck.fromJson(Map<String, dynamic> j) {
    final text = j['text'];
    List<String> ids(Object? v) => [for (final i in v as List? ?? const []) '$i'];
    return MistakeCheck(
      id: j['id'] as String,
      topicId: (j['topicId'] as num).toInt(),
      status: j['status'] as String? ?? 'unsure',
      mistakes: (j['mistakes'] as num?)?.toInt() ?? 0,
      textEn: text is Map ? text['en'] as String? : null,
      textBn: text is Map ? text['bn'] as String? : null,
      evidence: ids(j['evidence']),
      closed: ids(j['closed']),
      fixedAt: DateTime.tryParse('${j['fixedAt']}')?.toLocal(),
    );
  }
}

/// /api/v2/ai/mistake-checks.
class MistakeCheckRepository {
  MistakeCheckRepository({ResilientApiClient? client})
      : _client = client ?? ResilientApiClient();
  final ResilientApiClient _client;
  static const _path = '/api/v2/ai/mistake-checks';

  Map<String, String> _headers() {
    final token = SupabaseService().currentAccessToken;
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  /// Null when the server gave no answer.
  Future<List<MistakeCheck>?> fetch() async {
    try {
      final res = await _client.getWithFallback(_path, headers: _headers());
      if (res == null || res.statusCode != 200) return null;
      return [
        for (final m in ((jsonDecode(res.body) as Map)['items'] as List)
            .whereType<Map>())
          MistakeCheck.fromJson(Map<String, dynamic>.from(m))
      ];
    } catch (_) {
      return null;
    }
  }

  /// "This is not my problem".
  Future<bool> deny(String id) async {
    try {
      final res = await _client.postWithFallback('$_path/$id/not-mine',
          headers: _headers(), body: '{}');
      return res != null && res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
