import 'dart:async';
import '../../domain/answer_autosaver.dart';
import '../../domain/exam_integrity_tracker.dart';
import '../../../../core/services/analytics_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/models/exam_models.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/models/question.dart';
import '../../../../core/repositories/exam_repository.dart';
import '../../../../core/services/admission_plan_service.dart';
import '../../../../core/services/cache_service.dart';
import '../../../../core/services/exam_countdown_timer.dart';
import '../../../../core/services/offline_storage_service.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/animations/prep_lottie.dart';
import '../../../../core/services/telemetry_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/prep_skeleton.dart';
import '../../../../core/widgets/prep404_primitives.dart';
import '../../providers/exam_answers_provider.dart';
import '../widgets/katex_question_view.dart';
import '../widgets/exam_timer_pill.dart';
import '../widgets/exam_score_card.dart';
import '../widgets/exam_dialogs.dart';
import '../widgets/exam_bottom_action_bar.dart';
import '../widgets/exam_mode_selection_view.dart';
import '../widgets/software_omr_sheet_view.dart';
import '../../../ai_mentor/presentation/widgets/batched_hint_sheet.dart';

/// Premier Dual-Mode (In-App vs OMR) Continuous Scroll Exam Runner
class LiveModelTestScreen extends ConsumerStatefulWidget {
  final String slug;
  final String? title;
  final int? durationMinutes;
  final double? negativeMark;
  final List<Question>? initialQuestions;
  final String? userId;
  final String candidateName;
  final String candidateCollege;
  final bool isPracticeMode;
  final bool startInFocusMode;
  final VoidCallback onExit;

  const LiveModelTestScreen({
    super.key,
    required this.slug,
    this.title,
    this.durationMinutes,
    this.negativeMark,
    this.initialQuestions,
    this.userId,
    this.candidateName = 'Private Uni Candidate',
    this.candidateCollege = 'Notre Dame College',
    this.isPracticeMode = false,
    this.startInFocusMode = false,
    required this.onExit,
  });

  @override
  ConsumerState<LiveModelTestScreen> createState() =>
      _LiveModelTestScreenState();
}

class _LiveModelTestScreenState extends ConsumerState<LiveModelTestScreen> {
  final ExamRepository _repository = ExamRepository();
  final String _submissionIdempotencyKey = const Uuid().v4();
  final ScrollController _scrollController = ScrollController();

  bool _isLoading = true;
  String? _errorMessage;
  bool _attemptUsed = false;
  Duration? _serverTimeLeft;
  final Stopwatch _sinceLoaded = Stopwatch();
  late final AnswerAutosaver _autosaver = AnswerAutosaver(_saveAnswers);
  String? _submissionError;
  String? _examSessionId;
  late String _examTitle;
  late int _durationMinutes;
  late double _negativeMark;
  List<Question> _questions = [];

  ExamFilterType _filterType = ExamFilterType.all;
  late bool _isPractice;

  final Map<String, String> _userAnswers = {}; // questionId -> optionId
  final ExamIntegrityTracker _integrity = ExamIntegrityTracker();
  final Map<String, Stopwatch> _fingerReadTimers = {};
  final Map<String, Stopwatch> _fingerThinkTimers = {};
  final Map<String, int> _readToTouchMicros = {};
  ExamRunnerMode _runnerMode = ExamRunnerMode.inApp;
  bool _showOmrSheet = false;
  bool _hasSelectedRunnerMode = false;
  late final ExamCountdownTimer _remainingSeconds =
      ExamCountdownTimer(onComplete: _submitExam);
  ProviderContainer? _container;
  bool _isSubmitted = false;
  int _timeTakenSeconds = 0;

  // Calculated Results
  int _correctCount = 0;
  int _wrongCount = 0;
  double _finalScore = 0.0;
  int _simulatedRank = 1;
  int _totalCandidates = 1;
  DateTime? _reviewAvailableAt;
  bool _isSubmitting = false;

  /// The server has the answers and is still marking: they are locked, and
  /// trying again only asks for the result.
  bool _markingPending = false;
  bool _earlierSubmission = false;

  @override
  void initState() {
    super.initState();
    _isPractice = widget.isPracticeMode;
    if (widget.startInFocusMode) {
      _runnerMode = ExamRunnerMode.inApp;
      _hasSelectedRunnerMode = true;
    }
    _examTitle = widget.title ?? 'Daily Model Test';
    _durationMinutes = widget.durationMinutes ?? 30;
    _negativeMark = widget.negativeMark ?? 0.0;

    if (SupabaseService().currentUser != null && !widget.isPracticeMode) {
      _loadDynamicExam();
    } else if (widget.initialQuestions != null &&
        widget.initialQuestions!.isNotEmpty) {
      _questions =
          widget.initialQuestions!.map((q) => q.withShuffledOptions()).toList();
      _remainingSeconds.reset(Duration(minutes: _durationMinutes));
      _isLoading = false;
      if (widget.startInFocusMode) _startTimer();
    } else {
      _loadDynamicExam();
    }
  }

  Future<void> _loadDynamicExam() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _attemptUsed = false;
    });

    try {
      final authenticated =
          SupabaseService().currentUser != null && !widget.isPracticeMode;
      final startedSession = authenticated
          ? await _repository.startDynamicExamSession(widget.slug)
          : null;
      final exam = startedSession?.exam ??
          await _repository.fetchExamBySlug(widget.slug);
      if (mounted && exam != null) {
        // Authoritative questions loaded directly from exam blueprint (scrambling is handled server-side per session)
        final readyQuestions = exam.questions;

        setState(() {
          _examSessionId = startedSession?.sessionId;
          _questions = readyQuestions;
          if (startedSession == null || startedSession.hasExamDetails) {
            _examTitle = exam.title;
            _durationMinutes = exam.durationMinutes;
            _negativeMark = exam.negativeMark;
          }
          _serverTimeLeft = startedSession?.timeLeft;
          _sinceLoaded
            ..reset()
            ..start();
          _restoreAnswers(startedSession?.savedAnswers ?? const {});
          _remainingSeconds.reset(_timeAllowed);
          _isLoading = false;
        });
        if (widget.startInFocusMode) _startTimer();
      } else if (mounted) {
        setState(() {
          _errorMessage = 'Failed to load examination questions.';
          _isLoading = false;
        });
      }
    } on ExamAttemptUsedException {
      if (mounted) {
        setState(() {
          _attemptUsed = true;
          _errorMessage = ExamAttemptUsedException.message;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e is StateError
              ? e.message.toString()
              : 'Network error: Unable to load exam.';
          _isLoading = false;
        });
      }
    }
  }

  /// The server's deadline wins over the planned length: a resumed exam
  /// continues with the time that is left, not a fresh clock.
  Duration get _timeAllowed {
    final server = _serverTimeLeft;
    if (server == null) return Duration(minutes: _durationMinutes);
    final left = server - _sinceLoaded.elapsed;
    return left.isNegative ? Duration.zero : left;
  }

  void _restoreAnswers(Map<String, String> saved) {
    if (saved.isEmpty) return;
    _userAnswers.addAll(saved);
    // After the build: a provider can't change while widgets are building.
    Future.microtask(() {
      if (!mounted) return;
      final answers =
          ref.read(examAnswersProvider(_submissionIdempotencyKey).notifier);
      answers.state = {...answers.state, ...saved};
    });
  }

  void _scheduleAutosave() {
    if (_examSessionId == null || widget.isPracticeMode) return;
    _autosaver.changed();
  }

  Future<bool> _saveAnswers() async {
    final attemptId = _examSessionId;
    if (attemptId == null || _isSubmitted || _markingPending) return true;
    // Tried again later, in case the submission fails.
    if (_isSubmitting) return false;
    return _repository.saveAttemptAnswers(
      attemptId: attemptId,
      questions: _questions,
      answers: Map.of(_userAnswers),
      answerTiming: _integrity.answerTimingJson(),
    );
  }

  void _selectRunnerMode(ExamRunnerMode mode) {
    setState(() {
      _runnerMode = mode;
      _hasSelectedRunnerMode = true;
      // In OMR simulation mode, grant extra 15 minutes buffer
      if (mode == ExamRunnerMode.omrBubble) {
        // A ranked attempt ends at the server's deadline, so no extra there.
        if (_serverTimeLeft == null) _durationMinutes += 15;
        _remainingSeconds.reset(_timeAllowed);
        _showOmrSheet = true;
      }
    });
    _startTimer();
  }

  void _startTimer() {
    _remainingSeconds.start(_timeAllowed);
    _integrity.start();
    AnalyticsService().track('exam_started', {
      'exam_id': widget.slug,
      'mode': _runnerMode.name,
      'practice': _isPractice,
      'questions': _questions.length,
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _container = ProviderScope.containerOf(context, listen: false);
  }

  @override
  void dispose() {
    _autosaver.close();
    _integrity.stop();
    _remainingSeconds.dispose();
    _scrollController.dispose();
    final container = _container;
    final key = _submissionIdempotencyKey;
    if (container != null) {
      Future.microtask(() => container.invalidate(examAnswersProvider(key)));
    }
    super.dispose();
  }

  void _selectOption(String questionId, String optionId) {
    if (_isSubmitted) return;
    // OMR answers behave like physical pencil marks: once selected, the answer
    // stays locked for this attempt. Digital mode remains editable.
    if (_runnerMode == ExamRunnerMode.omrBubble &&
        _userAnswers.containsKey(questionId)) {
      return;
    }
    _integrity.onAnswer(questionId);
    if (_runnerMode == ExamRunnerMode.omrBubble) {
      _recordFingerLock(questionId);
      _userAnswers[questionId] = optionId;
      final answerState =
          ref.read(examAnswersProvider(_submissionIdempotencyKey).notifier);
      answerState.state = {...answerState.state, questionId: optionId};
      _scheduleAutosave();
      return;
    }
    setState(() {
      if (_userAnswers[questionId] == optionId) {
        _userAnswers.remove(questionId); // Unselect if tapped again
      } else {
        _userAnswers[questionId] = optionId;
      }
    });
    _scheduleAutosave();
  }

  void _recordFingerRead(String questionId) {
    _fingerReadTimers.putIfAbsent(questionId, () => Stopwatch()..start());
  }

  void _recordFingerThinkStart(String questionId) {
    _recordFingerRead(questionId);
    _readToTouchMicros.putIfAbsent(
      questionId,
      () => _fingerReadTimers[questionId]!.elapsedMicroseconds,
    );
    _fingerThinkTimers.putIfAbsent(questionId, () => Stopwatch()..start());
  }

  void _recordFingerLock(String questionId) {
    _recordFingerThinkStart(questionId);
    final readToTouchMicros = _readToTouchMicros[questionId] ?? 0;
    final touchToLockMicros =
        _fingerThinkTimers[questionId]?.elapsedMicroseconds ?? 0;
    TelemetryService().logInfo(
      'exam_finger_phase',
      metadata: {
        'read_to_touch_ms': readToTouchMicros ~/ 1000,
        'touch_to_lock_ms': touchToLockMicros ~/ 1000,
        'phase_order': 'read_think_lock',
      },
    );
    _fingerReadTimers.remove(questionId)?.stop();
    _fingerThinkTimers.remove(questionId)?.stop();
    _readToTouchMicros.remove(questionId);
  }

  void _confirmSubmit() {
    showDialog(
      context: context,
      builder: (ctx) => ExamSubmitConfirmDialog(
        totalQuestions: _questions.length,
        answeredCount: _userAnswers.length,
        onConfirmSubmit: _submitExam,
      ),
    );
  }

  void _openQuestionPalette() {
    final colors = context.colors;
    showPrep404BottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Question Navigator',
                    style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: colors.textSecondary),
                    tooltip: 'Close question navigator',
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _buildPaletteLegend(colors.accentEmerald,
                      'Answered (${_userAnswers.length})', colors),
                  const SizedBox(width: 16),
                  _buildPaletteLegend(
                      colors.surfaceElevated,
                      'Unanswered (${_questions.length - _userAnswers.length})',
                      colors),
                ],
              ),
              const SizedBox(height: 16),
              Flexible(
                child: SingleChildScrollView(
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: List.generate(_questions.length, (index) {
                      final q = _questions[index];
                      final isAnswered = _userAnswers.containsKey(q.id);
                      void openQuestion() {
                        Navigator.pop(ctx);
                        setState(() => _filterType = ExamFilterType.all);
                        // Smooth scroll jump
                        if (_scrollController.hasClients) {
                          _scrollController.animateTo(
                            index * 320.0,
                            duration: const Duration(milliseconds: 350),
                            curve: Curves.easeInOut,
                          );
                        }
                      }

                      return Semantics(
                        container: true,
                        button: true,
                        label: 'Question ${index + 1}',
                        value: isAnswered ? 'Answered' : 'Not answered',
                        onTap: openQuestion,
                        child: ExcludeSemantics(
                          child: InkWell(
                            onTap: openQuestion,
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              width: 48,
                              height: 48,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: isAnswered
                                    ? colors.accentEmerald
                                    : colors.surfaceElevated,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isAnswered
                                      ? colors.accentEmerald
                                      : colors.border,
                                ),
                              ),
                              child: Text(
                                '${index + 1}',
                                style: TextStyle(
                                  color: isAnswered
                                      ? Colors.white
                                      : colors.textPrimary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14.5,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPaletteLegend(Color color, String label, AppColors colors) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label,
            style: TextStyle(color: colors.textSecondary, fontSize: 13)),
      ],
    );
  }

  /// The server did not take the submission: the learner can go on editing, so
  /// the clock and the tracking go on too.
  void _backToExam(String error) {
    if (!mounted) return;
    setState(() {
      _submissionError = error;
      _isSubmitting = false;
    });
    _remainingSeconds.resume();
    _integrity.resume();
  }

  Widget _buildMarkingPending(AppColors colors) => Scaffold(
        backgroundColor: colors.background,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.task_alt_rounded,
                    size: 64, color: colors.accentEmerald),
                const SizedBox(height: 16),
                Text(
                  'Your answers are in',
                  style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  'Marking is taking longer than usual. Your answers are saved '
                  'and can no longer be changed. Your result will also be in '
                  'History.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: colors.textSecondary, fontSize: 14.5, height: 1.4),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: _submitExam,
                  icon: const Icon(Icons.refresh),
                  label: const Text('See my result'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.primary,
                    foregroundColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                    onPressed: widget.onExit, child: const Text('Leave')),
              ],
            ),
          ),
        ),
      );

  Future<void> _submitExam() async {
    if (_isSubmitting || _isSubmitted) return;
    _remainingSeconds.stop();
    _integrity.stop();
    // While marking is pending, the time is the accepted submission's.
    final timeTaken = _markingPending
        ? _timeTakenSeconds
        : ((_durationMinutes * 60) - _remainingSeconds.value)
            .clamp(0, 24 * 3600)
            .toInt();

    setState(() {
      _isSubmitting = true;
      _submissionError = null;
      _timeTakenSeconds = timeTaken;
    });

    try {
      final result = await _repository.submitExam(
        slug: widget.slug,
        candidateName: widget.candidateName,
        candidateInstitution: widget.candidateCollege,
        sessionId: _examSessionId,
        userId: widget.userId,
        isPractice: widget.isPracticeMode,
        answers: _userAnswers,
        timeTakenSeconds: timeTaken,
        idempotencyKey: _submissionIdempotencyKey,
        questionsSnapshot: _questions,
        integrity: _integrity.integrityJson(),
        answerTiming: _integrity.answerTimingJson(),
      );

      if (!widget.isPracticeMode) _repository.markAttemptUsed(widget.slug);
      // Only count a submission once the server has accepted it.
      AnalyticsService().track('exam_submitted', {
        'exam_id': widget.slug,
        'practice': widget.isPracticeMode || result.isPractice,
        'answered': _userAnswers.length,
        'questions': _questions.length,
        'left_exam_count': _integrity.awayCount,
      });
      if (mounted) {
        AdmissionPlanService().markItemCompleted(widget.slug);

        // Enrich questions with authoritative correct answers and predefined explanations from feedback
        final feedbackMap = {for (final f in result.feedback) f.questionId: f};
        final enrichedQuestions = _questions.map((q) {
          final fb = feedbackMap[q.id];
          if (fb == null) return q;
          return q.copyWith(
            correctOptionId: fb.correctOption.isNotEmpty
                ? fb.correctOption
                : q.correctOptionId,
            explanation:
                fb.explanation.isNotEmpty ? fb.explanation : q.explanation,
          );
        }).toList();
        // An earlier submission counted, not what is on the screen now.
        final earlier = result.earlierAnswers;
        if (earlier != null) {
          _userAnswers
            ..clear()
            ..addAll(earlier);
        }

        CacheService().saveExamScript({
          'id': result.submissionId ??
              'sub_${DateTime.now().millisecondsSinceEpoch}',
          'examId': widget.slug,
          'examSlug': widget.slug,
          'examTitle': _examTitle,
          'date': DateTime.now().toIso8601String(),
          'score': result.score,
          'totalMarks': result.totalMarks,
          'totalQuestions': enrichedQuestions.length,
          'correctCount': result.correctCount,
          'wrongCount': result.wrongCount,
          'skippedCount': result.unansweredCount,
          'negativeMark': (result.wrongCount * _negativeMark),
          'timeTakenSeconds': result.timeTakenSeconds,
          'rank': result.rank,
          'totalCandidates': result.totalParticipants,
          'isPassed': result.score >= (result.totalMarks * 0.40),
          'isPractice': widget.isPracticeMode || result.isPractice,
          'submissionPersisted': result.submissionPersisted,
          'userAnswers': _userAnswers,
          'questions': enrichedQuestions.map((q) => q.toJson()).toList(),
        });
        setState(() {
          _questions = enrichedQuestions;
          _isPractice = widget.isPracticeMode || result.isPractice;
          _timeTakenSeconds = result.timeTakenSeconds;
          _correctCount = result.correctCount;
          _wrongCount = result.wrongCount;
          _finalScore = result.score;
          _simulatedRank = result.rank;
          _totalCandidates = result.totalParticipants;
          _reviewAvailableAt = result.reviewAvailableAt;
          _earlierSubmission = earlier != null;
          _markingPending = false;
          _isSubmitted = true;
          _isSubmitting = false;
        });
      }
    } on ExamMarkingPendingException {
      if (!widget.isPracticeMode) _repository.markAttemptUsed(widget.slug);
      if (mounted) {
        setState(() {
          _markingPending = true;
          _isSubmitting = false;
        });
      }
    } catch (e) {
      // Strictly block local fallback for all live/ranked exams (!widget.isPracticeMode).
      // Local fallback scoring is allowed ONLY for offline practice packs.
      if (!widget.isPracticeMode) {
        final msg = e.toString().replaceFirst('Bad state: ', '').trim();
        _backToExam(msg.isNotEmpty && msg.length < 140
            ? msg
            : 'Submission was not confirmed by the exam server. Retry to safely verify your ranked attempt.');
        return;
      }

      // Queue for background sync via OfflineStorageService when backend is unreachable
      OfflineStorageService().enqueuePendingSubmission({
        'idempotencyKey': _submissionIdempotencyKey,
        'slug': widget.slug,
        'title': _examTitle,
        'userId': SupabaseService().currentUser?.id ?? widget.userId,
        'answers': _userAnswers,
        'timeTakenSeconds': _timeTakenSeconds,
        'isPractice': true,
        'queuedAt': DateTime.now().toIso8601String(),
      });

      // Fallback local scoring
      List<Question> readyQuestions = _questions;
      if (readyQuestions.any((q) => q.correctOptionId.isEmpty)) {
        try {
          final reviewQs = (await _repository.fetchSubmissionReview(
            widget.slug,
            examId: widget.slug,
          ))
              .questions;
          if (reviewQs.isNotEmpty) {
            final revMap = {for (final r in reviewQs) r.id: r};
            readyQuestions = readyQuestions.map((q) {
              final r = revMap[q.id];
              if (r == null) return q;
              return q.copyWith(
                correctOptionId: r.correctOptionId.isNotEmpty
                    ? r.correctOptionId
                    : q.correctOptionId,
                explanation:
                    r.explanation.isNotEmpty ? r.explanation : q.explanation,
              );
            }).toList();
          }
        } catch (_) {}
      }

      // Without the right answers every answer would count as wrong.
      if (readyQuestions.any((q) => q.effectiveCorrectOptionId.isEmpty)) {
        final msg = e.toString().replaceFirst('Bad state: ', '').trim();
        _backToExam(e is StateError && msg.length < 140
            ? msg
            : 'Your answers could not be marked. Check your connection and tap Retry.');
        return;
      }

      int correct = 0;
      int wrong = 0;
      for (final q in readyQuestions) {
        final chosen = _userAnswers[q.id];
        if (chosen != null) {
          if (chosen == q.correctOptionId) {
            correct++;
          } else {
            wrong++;
          }
        }
      }
      final rawScore = correct - (wrong * _negativeMark);
      final calcScore = rawScore < 0 ? 0.0 : rawScore;
      final totalMarks = readyQuestions.length.toDouble();
      final skipped = readyQuestions.length - (correct + wrong);

      if (mounted) {
        AdmissionPlanService().markItemCompleted(widget.slug);
        CacheService().saveExamScript({
          'id': 'sub_${DateTime.now().millisecondsSinceEpoch}',
          'examSlug': widget.slug,
          'examTitle': _examTitle,
          'date': DateTime.now().toIso8601String(),
          'score': calcScore,
          'totalMarks': totalMarks,
          'totalQuestions': readyQuestions.length,
          'correctCount': correct,
          'wrongCount': wrong,
          'skippedCount': skipped,
          'negativeMark': (wrong * _negativeMark),
          'timeTakenSeconds': timeTaken,
          'rank': 1,
          'totalCandidates': 1,
          'isPassed': calcScore >= (totalMarks * 0.40),
          'isPractice': true,
          'submissionPersisted': false,
          'userAnswers': _userAnswers,
          'questions': readyQuestions.map((q) => q.toJson()).toList(),
        });
        setState(() {
          _questions = readyQuestions;
          _isPractice = true;
          _correctCount = correct;
          _wrongCount = wrong;
          _finalScore = calcScore;
          _simulatedRank = 1;
          _totalCandidates = 1;
          _isSubmitted = true;
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    if (_isLoading) {
      return Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(
          backgroundColor: colors.surface,
          title: Text(_examTitle,
              style: TextStyle(color: colors.textPrimary, fontSize: 16)),
          leading: IconButton(
              icon: Icon(Icons.arrow_back, color: colors.textPrimary),
              onPressed: widget.onExit),
        ),
        body: const PrepPageSkeleton(cardCount: 2),
      );
    }

    if (_errorMessage != null || _questions.isEmpty) {
      return Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(
          backgroundColor: colors.surface,
          title: Text(_examTitle, style: TextStyle(color: colors.textPrimary)),
          leading: IconButton(
              icon: Icon(Icons.arrow_back, color: colors.textPrimary),
              onPressed: widget.onExit),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                    _attemptUsed
                        ? Icons.task_alt_rounded
                        : Icons.wifi_off_rounded,
                    size: 64,
                    color: _attemptUsed
                        ? colors.accentEmerald
                        : colors.dangerRed),
                const SizedBox(height: 16),
                Text(
                  _errorMessage ?? 'No questions found.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors.textPrimary, fontSize: 16),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: _attemptUsed
                      ? () => context.push(AppRoutes.examHistory)
                      : _loadDynamicExam,
                  icon: Icon(_attemptUsed
                      ? Icons.assignment_turned_in_outlined
                      : Icons.refresh),
                  label: Text(_attemptUsed ? 'See my result' : 'Try Again'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.primary,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (!_hasSelectedRunnerMode) {
      return ExamModeSelectionView(
        examTitle: _examTitle,
        questionCount: _questions.length,
        negativeMark: _negativeMark,
        durationMinutes: _durationMinutes,
        isPracticeMode: _isPractice,
        onExit: widget.onExit,
        onSelectMode: _selectRunnerMode,
      );
    }

    if (_isSubmitting) {
      return Scaffold(
        backgroundColor: colors.background,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              PrepLottie.loading(size: 96),
              const SizedBox(height: 16),
              Text(
                'Calculating score and rank...',
                style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      );
    }

    if (_markingPending) return _buildMarkingPending(colors);

    if (_isSubmitted) {
      return ExamScoreCard(
        title: _examTitle,
        slug: widget.slug,
        score: _finalScore,
        totalQuestions: _questions.length,
        correctCount: _correctCount,
        wrongCount: _wrongCount,
        timeTakenSeconds: _timeTakenSeconds,
        nationalRank: _simulatedRank,
        totalCandidates: _totalCandidates,
        questions: _questions,
        userAnswers: _userAnswers,
        isPractice: _isPractice,
        negativeMark: _negativeMark,
        reviewAvailableAt: _reviewAvailableAt,
        earlierSubmission: _earlierSubmission,
        onExit: widget.onExit,
      );
    }

    // Filter questions based on candidate selection
    final displayQuestions = _filterType == ExamFilterType.all
        ? _questions
        : (_filterType == ExamFilterType.answered
            ? _questions.where((q) => _userAnswers.containsKey(q.id)).toList()
            : _questions
                .where((q) => !_userAnswers.containsKey(q.id))
                .toList());

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.surface,
        elevation: 0.5,
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: colors.textPrimary),
          tooltip: 'Exit exam',
          onPressed: () {
            showDialog(
              context: context,
              builder: (ctx) => ExamQuitConfirmDialog(
                onQuit: widget.onExit,
                answersAreSaved:
                    _examSessionId != null && !widget.isPracticeMode,
                hasUnsavedAnswers: _autosaver.hasUnsaved,
              ),
            );
          },
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _examTitle,
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: colors.textPrimary),
            ),
            Text(
              widget.isPracticeMode ? 'Practice Mode • Unranked' : 'Live Exam',
              style: TextStyle(
                fontSize: 13,
                color:
                    widget.isPracticeMode ? colors.accentAmber : colors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        actions: [
          ValueListenableBuilder<int>(
            valueListenable: _remainingSeconds,
            builder: (context, remainingSeconds, child) =>
                ExamTimerPill(remainingSeconds: remainingSeconds),
          ),
          IconButton(
            icon: Icon(Icons.grid_view_rounded, color: colors.primary),
            onPressed: _openQuestionPalette,
            tooltip: 'Question Navigator Grid',
          ),
          const SizedBox(width: 4),
        ],
        bottom: _submissionError == null
            ? null
            : PreferredSize(
                preferredSize: const Size.fromHeight(56),
                child: Semantics(
                  liveRegion: true,
                  child: Container(
                    height: 56,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    color: colors.dangerRed.withValues(alpha: 0.12),
                    child: Row(
                      children: [
                        Icon(Icons.error_outline, color: colors.dangerRed),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _submissionError!,
                            style: TextStyle(
                                color: colors.textPrimary, fontSize: 13),
                          ),
                        ),
                        TextButton(
                          onPressed: _isSubmitting ? null : _submitExam,
                          child: Text('Retry',
                              style: TextStyle(color: colors.dangerRed)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
      ),
      body: _showOmrSheet
          ? SoftwareOmrSheetView(
              title: _examTitle,
              candidateName: widget.candidateName,
              candidateCollege: widget.candidateCollege,
              questions: _questions,
              userAnswers: _userAnswers,
              answerStateKey: _submissionIdempotencyKey,
              onQuestionRead: _recordFingerRead,
              onFingerThinkStart: _recordFingerThinkStart,
              onOptionSelected: _selectOption,
              onSubmit: _confirmSubmit,
              onQuestionTap: (index) {
                setState(() {
                  _showOmrSheet = false;
                  _filterType = ExamFilterType.all;
                });
                if (_scrollController.hasClients) {
                  _scrollController.animateTo(
                    index * 320.0,
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeInOut,
                  );
                }
              },
            )
          : Column(
              children: [
                // Filter Chips Row (All, Answered, Unanswered)
                ExamFilterBar(
                  totalCount: _questions.length,
                  answeredCount: _userAnswers.length,
                  currentFilter: _filterType,
                  onFilterChanged: (filter) =>
                      setState(() => _filterType = filter),
                ),
                // Continuous Scroll Question List
                Expanded(
                  child: displayQuestions.isEmpty
                      ? Center(
                          child: Text(
                            _filterType == ExamFilterType.unanswered
                                ? 'All questions have been answered! 🎉'
                                : 'No questions found.',
                            style: TextStyle(
                                color: colors.textSecondary, fontSize: 15),
                          ),
                        )
                      : ListView.separated(
                          controller: _scrollController,
                          padding: const EdgeInsets.all(16),
                          itemCount: displayQuestions.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 16),
                          itemBuilder: (context, index) {
                            final q = displayQuestions[index];
                            final realQuestionNumber =
                                _questions.indexOf(q) + 1;

                            return KaTeXQuestionView(
                              question: q,
                              questionNumber: realQuestionNumber,
                              isOmrMode: false,
                              selectedOptionId: _userAnswers[q.id],
                              onOptionSelected: (optId) =>
                                  _selectOption(q.id, optId),
                              // No help in an exam that counts.
                              onRequestHint: !_isPractice
                                  ? null
                                  : () => BatchedHintSheet.show(
                                        context,
                                        cacheKey: 'exam_${q.id}',
                                        questionStem: q.text,
                                        options: q.options
                                            .map((o) => o.text)
                                            .toList(),
                                        preloadedHints: q.hints,
                                        topic: q.subjectId.isNotEmpty
                                            ? q.subjectId
                                            : _examTitle,
                                      ),
                            );
                          },
                        ),
                ),

                // Floating Sticky Submit Bar
                ExamBottomActionBar(
                  totalCount: _questions.length,
                  answeredCount: _userAnswers.length,
                  onSubmit: _confirmSubmit,
                ),
              ],
            ),
    );
  }
}
