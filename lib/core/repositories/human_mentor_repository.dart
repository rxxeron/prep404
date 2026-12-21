import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../network/resilient_api_client.dart';
import '../services/supabase_service.dart';

/// Status of a learner's question to a human mentor.
enum MentorRequestStatus { open, claimed, answered, closed }

MentorRequestStatus _statusFrom(Object? raw) {
  switch (raw) {
    case 'claimed':
      return MentorRequestStatus.claimed;
    case 'answered':
      return MentorRequestStatus.answered;
    case 'closed':
      return MentorRequestStatus.closed;
    default:
      return MentorRequestStatus.open;
  }
}

DateTime _date(Object? raw) =>
    DateTime.tryParse(raw?.toString() ?? '')?.toLocal() ?? DateTime.now();

/// What learners may see of the mentor who replies.
class MentorCard {
  final String name;
  final String? photoUrl;
  final String? university;
  const MentorCard({required this.name, this.photoUrl, this.university});

  static MentorCard? fromJson(Object? raw) =>
      raw is Map && raw['name'] is String
          ? MentorCard(
              name: raw['name'] as String,
              photoUrl: raw['photoUrl'] as String?,
              university: raw['university'] as String?,
            )
          : null;
}

class MentorRequest {
  final String id;
  final String subject;
  final MentorRequestStatus status;
  final String? mentorName;
  final MentorCard? mentor;
  final int? rating;
  final String? lastMessage;
  final String? questionId;
  final DateTime createdAt;
  final DateTime updatedAt;

  const MentorRequest({
    required this.id,
    required this.subject,
    required this.status,
    this.mentorName,
    this.mentor,
    this.rating,
    this.lastMessage,
    this.questionId,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get canRate =>
      rating == null &&
      (status == MentorRequestStatus.answered ||
          status == MentorRequestStatus.claimed);

  factory MentorRequest.fromJson(Map<String, dynamic> json) => MentorRequest(
        id: json['id']?.toString() ?? '',
        subject: json['subject']?.toString() ?? '',
        status: _statusFrom(json['status']),
        mentorName: json['mentorName'] as String?,
        mentor: MentorCard.fromJson(json['mentor']),
        rating: (json['rating'] as num?)?.toInt(),
        lastMessage: json['lastMessage'] as String?,
        questionId: json['questionId'] as String?,
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt'] ?? json['createdAt']),
      );
}

class MentorMessage {
  final String id;
  final bool fromMentor;
  final String authorName;
  final MentorCard? mentor;
  final String body;
  final DateTime createdAt;

  const MentorMessage({
    required this.id,
    required this.fromMentor,
    required this.authorName,
    this.mentor,
    required this.body,
    required this.createdAt,
  });

  factory MentorMessage.fromJson(Map<String, dynamic> json) => MentorMessage(
        id: json['id']?.toString() ?? '',
        fromMentor: json['authorType'] == 'mentor',
        authorName: json['authorName']?.toString() ?? '',
        mentor: MentorCard.fromJson(json['mentor']),
        body: json['body']?.toString() ?? '',
        createdAt: _date(json['createdAt']),
      );
}

class MentorThread {
  final MentorRequest request;
  final List<MentorMessage> messages;
  const MentorThread(this.request, this.messages);

  factory MentorThread.fromJson(Map<String, dynamic> json) => MentorThread(
        MentorRequest.fromJson(
            Map<String, dynamic>.from(json['request'] as Map? ?? const {})),
        (json['messages'] as List? ?? const [])
            .whereType<Map>()
            .map((e) => MentorMessage.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
      );
}

/// Error carrying the server's own message so the UI can show it as-is.
class MentorApiException implements Exception {
  final String message;
  final int? statusCode;
  const MentorApiException(this.message, [this.statusCode]);

  bool get tooManyOpen => statusCode == 429;

  @override
  String toString() => message;
}

/// Phone numbers (BD, Latin or Bangla digits) and emails aren't allowed in mentor messages.
final RegExp mentorContactPattern = RegExp(
  r'[\w.+-]+@[\w.-]+\.[A-Za-z]{2,}|(?:\+?[8৮][8৮][0০]|[0০])?[1১][3-9৩-৯](?:[\s()-]*[\d০-৯]){8}',
);

List<MentorRequest> parseMentorRequests(String body) {
  final data = jsonDecode(body) as Map<String, dynamic>;
  return (data['requests'] as List? ?? const [])
      .whereType<Map>()
      .map((e) => MentorRequest.fromJson(Map<String, dynamic>.from(e)))
      .toList();
}

class HumanMentorRepository {
  static final HumanMentorRepository _instance = HumanMentorRepository._();
  factory HumanMentorRepository() => _instance;
  HumanMentorRepository._();

  static const _base = '/api/v2/mentor/requests';

  Map<String, String> _headers() {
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

  Map<String, dynamic> _ok(http.Response? res) {
    if (res == null) {
      throw const MentorApiException(
          'You seem to be offline. Check your connection and try again.');
    }
    Map<String, dynamic> data = const {};
    try {
      data = jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {}
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw MentorApiException(
        (data['message'] ?? data['error'])?.toString() ??
            'Something went wrong. Please try again.',
        res.statusCode,
      );
    }
    return data;
  }

  Future<List<MentorRequest>> fetchMyRequests() async {
    final res = await ResilientApiClient().getWithFallback(_base,
        headers: _headers(), timeout: const Duration(seconds: 8));
    final data = _ok(res);
    return parseMentorRequests(jsonEncode(data));
  }

  Future<MentorThread> fetchThread(String id) async {
    final res = await ResilientApiClient().getWithFallback('$_base/$id',
        headers: _headers(), timeout: const Duration(seconds: 8));
    return MentorThread.fromJson(_ok(res));
  }

  Future<String> createRequest({
    required String subject,
    required String message,
    String? questionId,
    String? myAttempt,
    int hintsSeen = 0,
    String language = 'bn',
  }) async {
    final res = await ResilientApiClient().postWithFallback(
      _base,
      headers: _headers(), keepServerError: true,
      timeout: const Duration(seconds: 10),
      body: jsonEncode({
        'subject': subject.trim(),
        'message': message.trim(),
        if (questionId != null && questionId.isNotEmpty) 'questionId': questionId,
        if (myAttempt != null && myAttempt.trim().isNotEmpty)
          'myAttempt': myAttempt.trim(),
        'hintsSeen': hintsSeen.clamp(0, 3),
        'language': language,
      }),
    );
    return _ok(res)['id']?.toString() ?? '';
  }

  Future<void> sendFollowUp(String id, String body) async {
    final res = await ResilientApiClient().postWithFallback('$_base/$id/messages',
        headers: _headers(), keepServerError: true, body: jsonEncode({'body': body.trim()}));
    _ok(res);
  }

  /// Reopens an ended session. True when the same mentor has it again.
  Future<bool> reconnect(String id, String body) async {
    final res = await ResilientApiClient().postWithFallback(
        '$_base/$id/reconnect',
        headers: _headers(), keepServerError: true,
        timeout: const Duration(seconds: 10),
        body: jsonEncode({'body': body.trim()}));
    return _ok(res)['sameMentor'] == true;
  }

  Future<void> rate(String id, int rating, {String? comment}) async {
    final res = await ResilientApiClient().postWithFallback('$_base/$id/rate',
        headers: _headers(), keepServerError: true,
        body: jsonEncode({
          'rating': rating,
          if (comment != null && comment.trim().isNotEmpty)
            'comment': comment.trim(),
        }));
    _ok(res);
  }
}
