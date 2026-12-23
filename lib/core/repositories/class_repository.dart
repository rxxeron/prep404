import 'dart:convert';

import '../network/resilient_api_client.dart';
import '../services/supabase_service.dart';

/// Work a teacher set for the class: an exam to sit, or topics to practise.
class ClassAssignment {
  final String id;
  final String title;

  /// The exam to sit, or null for topic practice.
  final String? examId;
  final List<int> topicIds;
  final int target;
  final int answered;
  final DateTime? opensAt;
  final DateTime? dueAt;
  final bool completed;

  const ClassAssignment({
    required this.id,
    required this.title,
    this.examId,
    this.topicIds = const [],
    this.target = 0,
    this.answered = 0,
    this.opensAt,
    this.dueAt,
    this.completed = false,
  });

  bool get isExam => examId != null;

  factory ClassAssignment.fromJson(Map<String, dynamic> json) =>
      ClassAssignment(
        id: '${json['id']}',
        title: json['title']?.toString() ?? '',
        examId: json['exam_id']?.toString(),
        topicIds: [
          for (final t in (json['topic_ids'] as List?) ?? const [])
            if (t is num) t.toInt(),
        ],
        target: (json['question_target'] as num?)?.toInt() ?? 0,
        answered: (json['answered'] as num?)?.toInt() ?? 0,
        opensAt: DateTime.tryParse('${json['opens_at']}'),
        dueAt: DateTime.tryParse('${json['due_at']}'),
        completed: json['completed_at'] != null,
      );
}

class LearnerClass {
  final String id;
  final String name;
  final String teacher;
  final List<ClassAssignment> assignments;

  const LearnerClass({
    required this.id,
    required this.name,
    required this.teacher,
    this.assignments = const [],
  });

  factory LearnerClass.fromJson(Map<String, dynamic> json) => LearnerClass(
        id: '${json['id']}',
        name: json['name']?.toString() ?? '',
        teacher: json['teacher']?.toString() ?? '',
        assignments: [
          for (final a in (json['assignments'] as List?) ?? const [])
            if (a is Map)
              ClassAssignment.fromJson(Map<String, dynamic>.from(a)),
        ],
      );
}

enum JoinClassOutcome {
  joined,
  notFound,
  ownClass,
  full,
  removed,
  signInNeeded,
  failed
}

/// The learner's classes (`/api/v2/classes`).
class ClassRepository {
  final ResilientApiClient _client;

  ClassRepository({ResilientApiClient? client})
      : _client = client ?? ResilientApiClient();

  /// Teachers' codes never use I, O, 0 or 1, which are easy to mix up.
  static final RegExp codePattern = RegExp(r'^[A-HJ-NP-Z2-9]{8}$');

  /// What the learner typed or pasted, as the server reads it.
  static String cleanCode(String input) =>
      input.toUpperCase().replaceAll(RegExp(r'[\s-]'), '');

  Map<String, String> _headers() {
    final token = SupabaseService().currentAccessToken;
    return {
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  /// Null when the request failed, which is not the same as "no classes".
  Future<List<LearnerClass>?> fetchMine() async {
    try {
      final res =
          await _client.getWithFallback('/api/v2/classes', headers: _headers());
      if (res == null || res.statusCode != 200) return null;
      final list = (jsonDecode(res.body) as Map)['classes'];
      if (list is! List) return null;
      return [
        for (final c in list)
          if (c is Map) LearnerClass.fromJson(Map<String, dynamic>.from(c)),
      ];
    } catch (_) {
      return null;
    }
  }

  /// Call only after the learner agreed to share their results with the teacher.
  Future<JoinClassOutcome> join(String code) async {
    try {
      final res = await _client.postWithFallback('/api/v2/classes/join',
          headers: _headers(),
          body: jsonEncode(
              {'code': cleanCode(code), 'agreeToShareResults': true}));
      if (res == null) return JoinClassOutcome.failed;
      if (res.statusCode == 200) return JoinClassOutcome.joined;
      final body = jsonDecode(res.body);
      final error = body is Map ? '${body['error']}' : '';
      final message = body is Map ? '${body['message']}' : '';
      return switch (res.statusCode) {
        404 || 400 => JoinClassOutcome.notFound,
        409 when error == 'own_class' => JoinClassOutcome.ownClass,
        409 when error == 'class_full' => JoinClassOutcome.full,
        403 when message.contains('removed') => JoinClassOutcome.removed,
        401 || 403 => JoinClassOutcome.signInNeeded,
        _ => JoinClassOutcome.failed,
      };
    } catch (_) {
      return JoinClassOutcome.failed;
    }
  }

  Future<bool> leave(String classId) async {
    try {
      final res = await _client.postWithFallback(
          '/api/v2/classes/${Uri.encodeComponent(classId)}/leave',
          headers: _headers(),
          body: '{}');
      return res != null && res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
