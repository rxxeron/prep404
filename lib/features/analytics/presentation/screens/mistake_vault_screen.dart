import 'package:flutter/material.dart';
import '../../../../core/models/locked_questions.dart';
import '../../../../core/models/mistake_vault.dart';
import '../../../../core/repositories/exam_repository.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/redesign_components.dart';
import '../../../../core/widgets/prep_skeleton.dart';
import '../../../exam/presentation/widgets/katex_question_view.dart';
import '../../../insights/presentation/screens/focused_practice_screen.dart';
import '../../../../core/widgets/feature_gate.dart';
import '../../../../core/widgets/page_width.dart';

class MistakeVaultScreen extends StatefulWidget {
  final String? userId;

  const MistakeVaultScreen({super.key, this.userId});

  @override
  State<MistakeVaultScreen> createState() => _MistakeVaultScreenState();
}

class _MistakeVaultScreenState extends State<MistakeVaultScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  String? _errorMessage;

  int _totalMistakes = 0;
  int _totalSkipped = 0;
  List<Map<String, dynamic>> _weakTopics = [];
  VaultQuestions? _mistakes;
  VaultQuestions? _skipped;
  LockedQuestions _locked = LockedQuestions.none;

  static const _practiceSize = 15;
  Object? _openingTopicId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadVaultData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadVaultData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final currentUserId = widget.userId ?? SupabaseService().currentUser?.id;
    final summary =
        await ExamRepository().fetchUserVaultSummary(userId: currentUserId);

    if (!mounted) return;

    if (summary == null) {
      setState(() {
        _isLoading = false;
        _errorMessage =
            'Unable to load your personal vault. Please check your connection and retry.';
      });
      return;
    }

    final lists = await Future.wait([
      ExamRepository().fetchVaultQuestions(kind: 'wrong'),
      ExamRepository().fetchVaultQuestions(kind: 'skipped'),
    ]);
    if (!mounted) return;

    setState(() {
      _totalMistakes = summary['totalMistakes'] as int;
      _totalSkipped = summary['totalSkipped'] as int;
      _locked = summary['locked'] as LockedQuestions;
      _weakTopics = (summary['weakTopics'] as List).cast<Map<String, dynamic>>();
      _mistakes = lists[0];
      _skipped = lists[1];
      _isLoading = false;
    });
  }

  /// Practises the topic with new questions, one for each missed one, so that
  /// remembering an answer is not enough. A right answer clears a mistake.
  Future<void> _practiseTopic(Map<String, dynamic> topic) async {
    final topicId = topic['topicId'];
    if (topicId == null) return;
    setState(() => _openingTopicId = topicId);
    VaultQuestions? found;
    try {
      found = await ExamRepository().fetchVaultQuestions(topicId: topicId);
    } catch (_) {}
    if (!mounted) return;
    setState(() => _openingTopicId = null);
    // Questions of a running exam can't be practised yet, so they must not
    // take the places of ones that can.
    final ids = [for (final q in found?.questions ?? const []) q.id as String];
    if (ids.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text((found?.locked ?? 0) > 0
                ? 'These questions open when the live exam closes.'
                : "Couldn't load these questions. Try again.")),
      );
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FocusedPracticeScreen(
          title: 'Mistakes: ${topic['topicName']}',
          request: {
            'mode': 'vault',
            'questionIds': ids.take(_practiceSize).toList(),
            'newQuestions': true,
          },
        ),
      ),
    );
    if (mounted) _loadVaultData();
  }

  @override
  Widget build(BuildContext context) =>
      FeatureGate(feature: 'mistakeVault', builder: _page);

  Widget _page(BuildContext context) {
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
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Mistake & Skipped Vault',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: colors.textPrimary,
              ),
            ),
            Text(
              'Questions to fix, topic by topic',
              style: TextStyle(fontSize: 12, color: colors.textSecondary),
            ),
          ],
        ),
      ),
      body: PageWidth(maxWidth: PageWidth.cards, child: _isLoading
          ? const PrepPageSkeleton()
          : _errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.error_outline,
                            size: 44, color: colors.dangerRed),
                        const SizedBox(height: 12),
                        Text(
                          _errorMessage!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 13.5, color: colors.textSecondary),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _loadVaultData,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Try Again'),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    // Overview Summary Banner
                    Container(
                      padding: const EdgeInsets.all(16),
                      color: colors.surface,
                      child: Row(
                        children: [
                          Expanded(
                            child: _buildMetricTile(
                              title: 'Mistakes',
                              value: '$_totalMistakes',
                              icon: Icons.cancel_outlined,
                              color: const Color(0xFFDC2626),
                              bgColor: const Color(0xFFFEF2F2),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildMetricTile(
                              title: 'Skipped',
                              value: '$_totalSkipped',
                              icon: Icons.skip_next_outlined,
                              color: const Color(0xFFD97706),
                              bgColor: const Color(0xFFFFFBEB),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildMetricTile(
                              title: 'Weak Topics',
                              value: '${_weakTopics.length}',
                              icon: Icons.trending_down_outlined,
                              color: const Color(0xFF7C3AED),
                              bgColor: const Color(0xFFF5F3FF),
                            ),
                          ),
                        ],
                      ),
                    ),

                    if (_locked.count > 0)
                      Container(
                        color: colors.surface,
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: RedesignBanner(
                          tone: RedesignBannerTone.locked,
                          message:
                              '${_locked.count == 1 ? '1 more question is' : '${_locked.count} more questions are'} in an exam that is still open.'
                              '${_locked.opens == null ? '' : ' The first comes here on ${_locked.opens}.'}',
                        ),
                      ),

                    // Navigation Tabs
                    Container(
                      color: colors.surface,
                      child: TabBar(
                        controller: _tabController,
                        labelPadding:
                            const EdgeInsets.symmetric(horizontal: 6),
                        indicatorColor: colors.tangerine,
                        indicatorWeight: 3,
                        labelColor: colors.tangerine,
                        unselectedLabelColor: colors.textSecondary,
                        labelStyle: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                        ),
                        tabs: [
                          Tab(text: 'Topics (${_weakTopics.length})'),
                          Tab(text: 'Mistakes ($_totalMistakes)'),
                          Tab(text: 'Skipped ($_totalSkipped)'),
                        ],
                      ),
                    ),
                    const Divider(height: 1),

                    // Tab Views
                    Expanded(
                      child: TabBarView(
                        controller: _tabController,
                        children: [
                          _buildWeakTopicsTab(colors),
                          _buildQuestionsList(_mistakes, 'No mistakes recorded yet. Keep taking exams to track weak points!', colors),
                          _buildQuestionsList(_skipped, 'No skipped questions found in your history.', colors),
                        ],
                      ),
                    ),
                  ],
                )),
    );
  }

  Widget _buildMetricTile({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required Color bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // TAB 1: Ranked Weak Topics with Live DB Re-Test Action
  Widget _buildWeakTopicsTab(AppColors colors) {
    if (_weakTopics.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.stars, size: 52, color: colors.accentEmerald),
              const SizedBox(height: 12),
              Text(
                'No Weak Topics Detected!',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'You have not made significant mistakes or skips yet. Your performance across topics is well-balanced.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: colors.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      itemCount: _weakTopics.length,
      itemBuilder: (context, idx) {
        final t = _weakTopics[idx];
        final rank = t['rank'] ?? (idx + 1);
        final topicTitle = t['topicName']?.toString() ?? 'Topic';
        final subjectTitle = t['subjectName']?.toString() ?? '';
        final wrongCount = (t['wrongCount'] as num?)?.toInt() ?? 0;
        final skippedCount = (t['skippedCount'] as num?)?.toInt() ?? 0;
        final isOptimizing = _openingTopicId == t['topicId'];

        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colors.surfaceElevated,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: rank == 1
                  ? const Color(0xFFFCA5A5)
                  : colors.borderSubtle,
              width: rank == 1 ? 1.6 : 1.0,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: Rank badge & Subject
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: rank == 1
                              ? const Color(0xFFDC2626)
                              : colors.surface,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '#$rank to fix',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: rank == 1 ? Colors.white : colors.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        subjectTitle,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: colors.primary,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${wrongCount + skippedCount} to fix',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFDC2626),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Topic Name
              Text(
                topicTitle,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),

              // Badges: Mistakes & Skipped breakdown
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '$wrongCount Mistakes',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFB91C1C),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '$skippedCount Skipped',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFB45309),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Recommendation Prompt
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: colors.borderSubtle),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.psychology, size: 16, color: Color(0xFFF97316)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'You made $wrongCount mistakes and skipped $skippedCount questions here. You will get new questions on this topic: each one you get right clears one of these.',
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.4,
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Action CTA: Optimize & Re-Test Live DB
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: isOptimizing ? null : () => _practiseTopic(t),
                  icon: isOptimizing
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.bolt, size: 18),
                  label: Text(
                    isOptimizing
                        ? 'Opening…'
                        : 'Practise New Questions (${(wrongCount + skippedCount).clamp(1, _practiceSize)})',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13.5,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.tangerine,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // TAB 2 & 3: Questions List with Green Highlight & Predefined Solutions
  Widget _buildQuestionsList(
    VaultQuestions? vault,
    String emptyMessage,
    AppColors colors,
  ) {
    final questions = vault?.questions ?? const [];
    final locked = vault?.locked ?? 0;
    final lockedMessage =
        '$locked ${locked == 1 ? 'question opens' : 'questions open'} here when the live exam closes.';
    if (questions.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                  vault == null
                      ? Icons.cloud_off_rounded
                      : locked > 0
                          ? Icons.lock_clock_outlined
                          : Icons.check_circle_outline,
                  size: 48,
                  color: colors.textSecondary),
              const SizedBox(height: 10),
              Text(
                vault == null
                    ? "Couldn't load these questions. Go back and try again."
                    : locked > 0
                        ? lockedMessage
                        : emptyMessage,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, color: colors.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      itemCount: questions.length + (locked > 0 ? 1 : 0),
      itemBuilder: (context, idx) {
        if (idx == questions.length) {
          return Text(lockedMessage,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, color: colors.textSecondary));
        }
        final q = questions[idx];
        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Badge header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Question #${idx + 1}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Render KaTeX stem, green correct answer & predefined explanation
              KaTeXQuestionView(
                question: q,
                questionNumber: idx + 1,
                selectedOptionId: null,
                showExplanation: true,
              ),
            ],
          ),
        );
      },
    );
  }
}
