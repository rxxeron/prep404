import 'api_client.dart';
import 'cache_service.dart';
import 'supabase_service.dart';

/// Question Report Service — 100% Gateway API-driven (`/api/v2/question-reports`, `/api/v2/me/question-reports`)
/// with zero direct client-to-Supabase table queries.
class QuestionReportService {
  static const categories = <String, String>{
    'incorrect_answer': 'Incorrect answer',
    'typo': 'Typo or formatting',
    'unclear': 'Unclear question',
    'missing_explanation': 'Missing explanation',
    'other': 'Other issue',
  };

  Future<List<Map<String, dynamic>>> fetchMine({String? userId}) async {
    final effectiveUid = userId ??
        SupabaseService().currentUser?.id ??
        CacheService().read<String>('user_id');

    try {
      final apiReports =
          await ApiClient().fetchLearnerQuestionReports(userId: effectiveUid);
      if (apiReports.isNotEmpty) {
        CacheService().write('cached_question_reports', apiReports);
        return apiReports;
      }
    } catch (_) {}

    final cached = CacheService().read<dynamic>('cached_question_reports');
    if (cached is List) {
      return cached
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }

    return const [];
  }

  Future<void> submit({
    required String questionId,
    required String category,
    required String description,
    String? userId,
  }) async {
    if (!RegExp(r'^[0-9a-fA-F-]{36}$').hasMatch(questionId)) {
      throw StateError('This question cannot be reported from this screen.');
    }

    final effectiveUid = userId ??
        SupabaseService().currentUser?.id ??
        CacheService().read<String>('user_id');

    final apiSuccess = await ApiClient().submitLearnerQuestionReport(
      questionId: questionId,
      category: category,
      description: description,
      userId: effectiveUid,
    );
    if (!apiSuccess) {
      throw StateError('Unable to submit question report. Please check your connection and sign-in status.');
    }
  }
}
