import 'package:flutter/material.dart';

import '../../../../core/algorithms/fsrs.dart';
import '../../../../core/models/question.dart';
import '../../../../core/repositories/exam_repository.dart';
import '../../../../core/services/api_client.dart';
import '../../../../core/services/fsrs_review_queue.dart';
import '../../../../core/services/fsrs_storage_service.dart';
import '../../../../core/services/daily_goal_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../exam/presentation/widgets/katex_question_view.dart';

typedef ReviewQuestionLoader = Future<List<Question>> Function(
    List<String> ids);

/// Grades [optionId] for [questionId]; returns at least `isCorrect`,
/// `correctOptionId` and `explanation` (same contract as
/// `POST /api/v1/practice/attempts`).
typedef ReviewAnswerGrader = Future<Map<String, dynamic>> Function(
    String questionId, String optionId);

/// Spaced-repetition review session over the FSRS cards that are due.
///
/// Question content is fetched by id without the answer key; answers are
/// graded server-side through the same practice-attempt endpoint the practice
/// view uses. Each rating updates and reschedules the card via FSRS-4.5.
class FsrsReviewSessionScreen extends StatefulWidget {
  final List<String> questionIds;
  final FsrsStorageService? storage;
  final ReviewQuestionLoader? questionLoader;
  final ReviewAnswerGrader? grader;

  const FsrsReviewSessionScreen({
    super.key,
    required this.questionIds,
    this.storage,
    this.questionLoader,
    this.grader,
  });

  @override
  State<FsrsReviewSessionScreen> createState() =>
      _FsrsReviewSessionScreenState();
}

class _FsrsReviewSessionScreenState extends State<FsrsReviewSessionScreen> {
  static const FSRSAlgorithm _fsrs = FSRSAlgorithm();
  late final FsrsStorageService _storage =
      widget.storage ?? FsrsStorageService();
  ApiClient? _ownedApi;

  bool _loading = true;
  List<Question> _questions = [];
  int _index = 0;
  String? _selected;
  bool _scoring = false;
  bool? _wasCorrect;
  final Map<FSRSRating, int> _ratings = {};
  final Stopwatch _studyClock = Stopwatch()..start();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    DailyGoalService.instance
        .addStudySeconds(_studyClock.elapsed.inSeconds);
    _ownedApi?.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    await _storage.ensureInitialized();
    final loader =
        widget.questionLoader ?? ExamRepository().fetchQuestionsByIds;
    List<Question> loaded = [];
    try {
      loaded = await loader(widget.questionIds);
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      // No option shuffling: grading uses the original option keys.
      _questions = List.of(loaded);
      _loading = false;
    });
  }

  Future<Map<String, dynamic>> _grade(String questionId, String optionId) {
    final grader = widget.grader;
    if (grader != null) return grader(questionId, optionId);
    final api = _ownedApi ??= ApiClient();
    return api.submitPracticeAttempt(
        questionId: questionId, selectedOptionId: optionId);
  }

  Future<void> _answer(String optionId) async {
    if (_scoring || _wasCorrect != null) return;
    final question = _questions[_index];
    setState(() {
      _scoring = true;
      _selected = optionId;
    });
    try {
      final result = await _grade(question.id, optionId);
      if (!mounted) return;
      final correctId = result['correctOptionId']?.toString() ?? '';
      setState(() {
        _questions[_index] = question.copyWith(
          correctOptionId: correctId,
          explanation: result['explanation']?.toString() ?? '',
        );
        _wasCorrect = result['isCorrect'] == true ||
            (result['isCorrect'] == null &&
                correctId.isNotEmpty &&
                correctId == optionId);
        _scoring = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _scoring = false;
        _selected = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(error is StateError
            ? error.message.toString()
            : 'Could not score this answer. Check your connection and try again.'),
      ));
    }
  }

  Future<void> _rate(FSRSRating rating) async {
    final question = _questions[_index];
    await _storage.recordReview(question.id, rating);
    if (!mounted) return;
    setState(() {
      _ratings[rating] = (_ratings[rating] ?? 0) + 1;
      _index++;
      _selected = null;
      _wasCorrect = null;
    });
  }

  String _previewInterval(String questionId, FSRSRating rating) {
    final now = DateTime.now();
    final preview =
        _fsrs.review(_storage.getCardState(questionId), rating, now);
    final gap = FsrsReviewQueue.dueAt(preview).difference(now);
    if (gap.inHours < 24) return '< 1d';
    final days = (gap.inHours / 24).round();
    return '${days}d';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: colors.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          _loading || _questions.isEmpty || _index >= _questions.length
              ? 'Spaced Review'
              : 'Spaced Review  ${_index + 1}/${_questions.length}',
          style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: colors.textPrimary),
        ),
      ),
      body: _buildBody(colors),
    );
  }

  Widget _buildBody(AppColors colors) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_questions.isEmpty) {
      return _message(
        colors,
        Icons.cloud_off_rounded,
        'Could not load the questions due for review. Check your connection and try again.',
      );
    }
    if (_index >= _questions.length) return _buildSummary(colors);

    final question = _questions[_index];
    final answered = _wasCorrect != null;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        KaTeXQuestionView(
          question: question,
          questionNumber: _index + 1,
          selectedOptionId: _selected,
          onOptionSelected: answered ? null : _answer,
          showExplanation: answered,
        ),
        if (_scoring) const LinearProgressIndicator(minHeight: 2),
        if (answered) ...[
          const SizedBox(height: 16),
          Text(
            _wasCorrect!
                ? 'Correct. How easy was it to recall?'
                : 'Not quite. This card will come back soon.',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: _wasCorrect! ? colors.accentEmerald : colors.dangerRed,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: _wasCorrect!
                ? [
                    _ratingButton(question.id, 'Again', FSRSRating.again,
                        colors.dangerRed),
                    const SizedBox(width: 8),
                    _ratingButton(question.id, 'Hard', FSRSRating.hard,
                        colors.accentAmber),
                    const SizedBox(width: 8),
                    _ratingButton(
                        question.id, 'Good', FSRSRating.good, colors.primary),
                    const SizedBox(width: 8),
                    _ratingButton(question.id, 'Easy', FSRSRating.easy,
                        colors.accentEmerald),
                  ]
                : [
                    _ratingButton(question.id, 'Again', FSRSRating.again,
                        colors.dangerRed),
                  ],
          ),
        ],
      ],
    );
  }

  Widget _ratingButton(
      String questionId, String label, FSRSRating rating, Color color) {
    return Expanded(
      child: OutlinedButton(
        key: ValueKey('fsrs_rate_${rating.name}'),
        onPressed: () => _rate(rating),
        style: OutlinedButton.styleFrom(
          foregroundColor: color,
          side: BorderSide(color: color.withValues(alpha: 0.5)),
          padding: const EdgeInsets.symmetric(vertical: 8),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
            Text(_previewInterval(questionId, rating),
                style: const TextStyle(fontSize: 10)),
          ],
        ),
      ),
    );
  }

  Widget _buildSummary(AppColors colors) {
    final reviewed = _ratings.values.fold<int>(0, (a, b) => a + b);
    final again = _ratings[FSRSRating.again] ?? 0;
    final missing = widget.questionIds.length - _questions.length;
    return _message(
      colors,
      Icons.task_alt_rounded,
      'Reviewed $reviewed card${reviewed == 1 ? '' : 's'}. '
      '${reviewed - again} rescheduled further out, $again coming back soon.'
      '${missing > 0 ? '\n$missing question${missing == 1 ? ' is' : 's are'} no longer available and stay in your queue.' : ''}',
      action: ElevatedButton(
        onPressed: () => Navigator.of(context).pop(true),
        child: const Text('Done'),
      ),
    );
  }

  Widget _message(AppColors colors, IconData icon, String text,
      {Widget? action}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 44, color: colors.textSecondary),
            const SizedBox(height: 12),
            Text(text,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: colors.textSecondary)),
            if (action != null) ...[const SizedBox(height: 16), action],
          ],
        ),
      ),
    );
  }
}
