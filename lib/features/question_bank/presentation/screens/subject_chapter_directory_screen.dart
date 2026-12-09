import 'package:flutter/material.dart';
import '../../../../core/repositories/exam_repository.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/prep_state_views.dart';
import '../../../ai_tutor/services/ai_socratic_tutor.dart';
import '../../../practice/presentation/widgets/dynamic_practice_view.dart';

/// Loads the chapter directory for a subject slug or id. Returns null on failure.
typedef SubjectChaptersLoader = Future<Map<String, dynamic>?> Function(
    String subjectSlugOrId);

/// One chapter (academic_topics) or topic (academic_subtopics) node with a
/// live count of active, approved questions from the exam service.
class QuestionBankNode {
  final String id;
  final String name;
  final int questionCount;
  final List<QuestionBankNode> topics;

  const QuestionBankNode({
    required this.id,
    required this.name,
    required this.questionCount,
    this.topics = const [],
  });

  factory QuestionBankNode.fromJson(Map<String, dynamic> json) {
    return QuestionBankNode(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      questionCount: (json['questionCount'] as num?)?.toInt() ?? 0,
      topics: (json['topics'] as List? ?? const [])
          .whereType<Map>()
          .map((t) => QuestionBankNode.fromJson(Map<String, dynamic>.from(t)))
          .toList(),
    );
  }
}

/// Structured question bank directory: subject -> chapter -> topic, with real
/// question counts from `GET /api/v1/curriculum/subjects/:subjectId/chapters`.
class SubjectChapterDirectoryScreen extends StatefulWidget {
  final String subjectTitle;
  final String subjectSlug;
  final IconData icon;
  final Color themeColor;
  final SubjectChaptersLoader? chaptersLoader;

  const SubjectChapterDirectoryScreen({
    super.key,
    required this.subjectTitle,
    required this.subjectSlug,
    required this.icon,
    required this.themeColor,
    this.chaptersLoader,
  });

  @override
  State<SubjectChapterDirectoryScreen> createState() =>
      _SubjectChapterDirectoryScreenState();
}

class _SubjectChapterDirectoryScreenState
    extends State<SubjectChapterDirectoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  bool _isLoading = true;
  bool _loadFailed = false;
  String? _subjectId;
  List<QuestionBankNode> _chapters = const [];

  @override
  void initState() {
    super.initState();
    _loadChapters();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadChapters() async {
    setState(() {
      _isLoading = true;
      _loadFailed = false;
    });
    final loader =
        widget.chaptersLoader ?? ExamRepository().fetchSubjectChapters;
    Map<String, dynamic>? data;
    try {
      data = await loader(widget.subjectSlug);
    } catch (_) {
      data = null;
    }
    if (!mounted) return;
    if (data == null) {
      setState(() {
        _isLoading = false;
        _loadFailed = true;
      });
      return;
    }
    final subject = data['subject'];
    setState(() {
      _subjectId = subject is Map ? subject['id']?.toString() : null;
      _chapters = (data!['chapters'] as List? ?? const [])
          .whereType<Map>()
          .map((c) => QuestionBankNode.fromJson(Map<String, dynamic>.from(c)))
          .where((c) => c.id.isNotEmpty)
          .toList();
      _isLoading = false;
    });
  }

  void _startPractice(
    BuildContext context, {
    required String label,
    required String chapterId,
    String? topicId,
  }) {
    final subjectId = _subjectId ?? widget.subjectSlug;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (routeContext) => Scaffold(
          appBar: AppBar(
            title: Text(
              '${widget.subjectTitle} • $label',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => Navigator.of(routeContext).pop(),
            ),
          ),
          body: DynamicPracticeView(
            studyHintService: SocraticStudyHintService(),
            initialSubjectId: subjectId,
            initialTopicId: chapterId,
            initialSubtopicId: topicId,
          ),
        ),
      ),
    );
  }

  List<QuestionBankNode> _filteredChapters() {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return _chapters;
    return _chapters.where((ch) {
      return ch.name.toLowerCase().contains(query) ||
          ch.topics.any((t) => t.name.toLowerCase().contains(query));
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.surface,
        elevation: 0.5,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: colors.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: widget.themeColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(widget.icon, color: widget.themeColor, size: 20),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                widget.subjectTitle,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: colors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Search Input Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: colors.surface,
            child: TextField(
              controller: _searchController,
              enabled: !_isLoading && _chapters.isNotEmpty,
              onChanged: (val) => setState(() => _searchQuery = val),
              style: TextStyle(fontSize: 13, color: colors.textPrimary),
              decoration: InputDecoration(
                hintText: 'Search chapters or topics...',
                hintStyle: TextStyle(fontSize: 13, color: colors.textMuted),
                prefixIcon: Icon(Icons.search_rounded,
                    size: 20, color: colors.textSecondary),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: colors.inputFill,
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: colors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: colors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: colors.tangerine, width: 1.5),
                ),
              ),
            ),
          ),
          Divider(height: 1, color: colors.borderSubtle),
          Expanded(child: _buildContent(context, colors)),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context, AppColors colors) {
    if (_isLoading) {
      return const PrepLoadingStateView(message: 'Loading chapters...');
    }
    if (_loadFailed) {
      return PrepErrorStateView(
        title: 'Unable to load chapters',
        message:
            'We could not load the chapter directory for this subject. Check your connection and try again.',
        onRetry: _loadChapters,
      );
    }
    if (_chapters.isEmpty) {
      return const PrepEmptyStateView(
        icon: Icons.menu_book_outlined,
        title: 'No chapters published yet',
        subtitle:
            'Chapters and topics for this subject will appear here once questions are added to the bank.',
      );
    }

    final filteredChapters = _filteredChapters();
    if (filteredChapters.isEmpty) {
      return PrepNoSearchResultsView(
        query: _searchQuery,
        onClearSearch: () {
          _searchController.clear();
          setState(() => _searchQuery = '');
        },
      );
    }

    return RefreshIndicator(
      onRefresh: _loadChapters,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: filteredChapters.length,
        separatorBuilder: (_, __) => const SizedBox(height: 14),
        itemBuilder: (context, index) =>
            _buildChapterCard(context, colors, filteredChapters[index]),
      ),
    );
  }

  Widget _countBadge(int count) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: widget.themeColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$count ${count == 1 ? 'Question' : 'Questions'}',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: widget.themeColor,
        ),
      ),
    );
  }

  Widget _buildChapterCard(
      BuildContext context, AppColors colors, QuestionBankNode ch) {
    final chapterEnabled = ch.questionCount > 0;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
        boxShadow: colors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: chapterEnabled
                ? () =>
                    _startPractice(context, label: ch.name, chapterId: ch.id)
                : null,
            borderRadius: BorderRadius.circular(10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    ch.name,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                _countBadge(ch.questionCount),
              ],
            ),
          ),
          if (ch.topics.isNotEmpty) ...[
            const SizedBox(height: 12),
            for (final t in ch.topics) _buildTopicRow(context, colors, ch, t),
          ] else if (chapterEnabled) ...[
            const SizedBox(height: 8),
            Text(
              'Tap the chapter to practice all of its questions.',
              style: TextStyle(fontSize: 11, color: colors.textSecondary),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTopicRow(BuildContext context, AppColors colors,
      QuestionBankNode chapter, QuestionBankNode topic) {
    final enabled = topic.questionCount > 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: enabled
            ? () => _startPractice(context,
                label: topic.name, chapterId: chapter.id, topicId: topic.id)
            : null,
        borderRadius: BorderRadius.circular(10),
        child: Opacity(
          opacity: enabled ? 1 : 0.5,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: colors.background,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: colors.borderSubtle),
            ),
            child: Row(
              children: [
                Icon(Icons.check_circle_outline_rounded,
                    size: 16, color: widget.themeColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    topic.name,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                Text(
                  '${topic.questionCount}',
                  style: TextStyle(fontSize: 11, color: colors.textSecondary),
                ),
                const SizedBox(width: 6),
                Icon(Icons.arrow_forward_ios_rounded,
                    size: 12, color: colors.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
