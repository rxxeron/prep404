import 'dart:async';

import 'package:flutter/material.dart';
import '../../../../core/repositories/exam_repository.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/dhaka_time.dart';
import '../../../../core/widgets/prep_skeleton.dart';
import '../widgets/exam_tiles.dart';
import 'live_model_test_screen.dart';
import '../../../../core/widgets/feature_gate.dart';
import '../../../../core/widgets/page_width.dart';

/// The exams the server lists as open now or opening soon, and below them the
/// papers and model tests that are over, to practise.
class ModelTestCatalogScreen extends StatefulWidget {
  final String candidateName;
  final String candidateCollege;

  const ModelTestCatalogScreen({
    super.key,
    this.candidateName = 'Private Uni Candidate',
    this.candidateCollege = 'Notre Dame College',
  });

  @override
  State<ModelTestCatalogScreen> createState() => _ModelTestCatalogScreenState();
}

class _ModelTestCatalogScreenState extends State<ModelTestCatalogScreen> {
  final ExamRepository _repository = ExamRepository();
  List<Map<String, dynamic>> _exams = [];
  List<Map<String, dynamic>> _closed = [];
  bool _isLoading = true;
  String _selectedFilter = 'All';
  String _selectedTypeFilter =
      'all'; // 'all', 'model_test', 'uni_exam', 'section_exam'

  /// Redraws the list when the next exam opens or closes.
  Timer? _nextChange;

  @override
  void initState() {
    super.initState();
    _loadExams();
  }

  @override
  void dispose() {
    _nextChange?.cancel();
    super.dispose();
  }

  void _watchSchedule() {
    _nextChange?.cancel();
    final now = DateTime.now();
    final changes = [
      for (final exam in _exams)
        for (final key in const ['opens_at', 'closes_at'])
          DateTime.tryParse(exam[key]?.toString() ?? ''),
    ].whereType<DateTime>().where((t) => t.isAfter(now)).toList()
      ..sort();
    if (changes.isEmpty) return;
    // At most an hour at a time: browsers cut very long timers short.
    final wait = changes.first.difference(now) + const Duration(seconds: 1);
    const hour = Duration(hours: 1);
    _nextChange = Timer(wait < hour ? wait : hour, () {
      if (!mounted) return;
      setState(() {});
      _watchSchedule();
    });
  }

  Future<void> _loadExams() async {
    setState(() => _isLoading = true);
    try {
      final (list, closed) = await (
        _repository.fetchLiveExams(limit: 200),
        _repository.fetchClosedExams(),
      ).wait;
      if (mounted) {
        setState(() {
          _exams = list;
          _closed = [
            for (final e in closed ?? const <Map<String, dynamic>>[])
              if (e['category_slug'] != 'daily_live') e
          ];
          _isLoading = false;
        });
        _watchSchedule();
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  static bool _hasClosed(Map<String, dynamic> exam) {
    final closes = DateTime.tryParse(exam['closes_at']?.toString() ?? '');
    return closes != null && !closes.isAfter(DateTime.now());
  }

  static bool _isOpen(Map<String, dynamic> exam) {
    final opens = DateTime.tryParse(exam['opens_at']?.toString() ?? '');
    return opens == null
        ? exam['state'] == 'live'
        : !opens.isAfter(DateTime.now());
  }

  Future<void> _confirmLaunch(Map<String, dynamic> exam) async {
    if (await confirmExamStart(context) && mounted) _launchExam(exam);
  }

  void _launchExam(Map<String, dynamic> exam) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LiveModelTestScreen(
          title: exam['title'] as String? ?? 'Model Test',
          slug: (exam['slug'] ?? exam['id']).toString(),
          durationMinutes: (exam['durationMinutes'] as num?)?.toInt() ?? 30,
          negativeMark: (exam['negativeMark'] as num?)?.toDouble() ?? 0,
          candidateName: widget.candidateName,
          candidateCollege: widget.candidateCollege,
          onExit: () => Navigator.of(context).pop(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) =>
      FeatureGate(feature: 'exams', builder: _page);

  Widget _page(BuildContext context) {
    final colors = context.colors;
    // The list is of live and scheduled exams, so one that closes leaves it.
    bool matches(Map<String, dynamic> e) {
      final matchesUni = _selectedFilter == 'All' ||
          (e['institution_code'] ?? '').toString().toUpperCase() ==
              _selectedFilter.toUpperCase();
      final matchesType = _selectedTypeFilter == 'all' ||
          (e['category_slug'] ?? '').toString() == _selectedTypeFilter;
      return matchesUni && matchesType;
    }

    final filtered =
        _exams.where((e) => !_hasClosed(e) && matches(e)).toList();
    final closed = _closed.where(matches).toList();

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.surface,
        elevation: 0.5,
        title: Text(
          'Private University Model Tests',
          style: TextStyle(
              fontWeight: FontWeight.bold,
              color: colors.textPrimary,
              fontSize: 16),
        ),
        actions: [
          const ThemeToggleIconButton(),
          IconButton(
            icon: Icon(Icons.refresh, color: colors.primary),
            onPressed: _loadExams,
          ),
        ],
      ),
      body: PageWidth(maxWidth: PageWidth.cards, child: _isLoading
          ? const PrepPageSkeleton(cardCount: 3)
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 2. Filter Tabs: All, BRACU, NSU, IUB
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Live & Scheduled Exams',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: colors.dangerRed.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          filtered.length == 1
                              ? '1 exam'
                              : '${filtered.length} exams',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: colors.dangerRed,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Exam Type Filter Pills (Model Tests, Past Papers, Section Drills)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        {'label': 'All Exams', 'key': 'all'},
                        {'label': 'Model Tests', 'key': 'model_test'},
                        {'label': 'Past Papers', 'key': 'uni_exam'},
                        {'label': 'Section Drills', 'key': 'section_exam'},
                      ].map((t) {
                        final isSelected = _selectedTypeFilter == t['key'];
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(t['label']!),
                            selected: isSelected,
                            onSelected: (_) =>
                                setState(() => _selectedTypeFilter = t['key']!),
                            selectedColor: colors.primary,
                            labelStyle: TextStyle(
                              color: isSelected
                                  ? Colors.white
                                  : colors.textPrimary,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.w500,
                              fontSize: 11,
                            ),
                            backgroundColor: colors.surfaceElevated,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16)),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // University Filter Pills
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        'All',
                        'BRACU',
                        'NSU',
                        'IUB',
                        'AUST',
                        'EWU',
                        'AIUB',
                        'UAP',
                        'UIU'
                      ].map((filter) {
                        final isSelected = _selectedFilter == filter;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: InkWell(
                            onTap: () =>
                                setState(() => _selectedFilter = filter),
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 6),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? colors.primary
                                    : colors.surfaceElevated,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isSelected
                                      ? colors.primary
                                      : colors.border,
                                ),
                              ),
                              child: Text(
                                filter,
                                style: TextStyle(
                                  color: isSelected
                                      ? Colors.white
                                      : colors.textSecondary,
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 14),

                  if (filtered.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 32),
                      child: Center(
                        child: Text(
                          'No exams are open or coming up in the next 7 days for this choice.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: colors.textSecondary),
                        ),
                      ),
                    ),

                  // Exam cards
                  ...filtered.map((exam) {
                    final isLive = _isOpen(exam);
                    final opens = DhakaTime.label(exam['opens_at']);
                    final institution =
                        (exam['institution_code'] ?? '').toString();
                    final title = exam['title'] ?? 'Model Test';
                    final negative = exam['negativeMark'] as num? ?? 0;
                    final facts = [
                      if (exam['questionCount'] != null)
                        '${exam['questionCount']} questions',
                      if (exam['durationMinutes'] != null)
                        '${exam['durationMinutes']} min',
                      negative > 0
                          ? '-$negative per wrong answer'
                          : 'No negative marks',
                    ].join(' • ');

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isLive
                                ? colors.primary.withValues(alpha: 0.4)
                                : colors.border,
                          ),
                          boxShadow: colors.cardShadow,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: colors.accentPurple
                                        .withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                        color: colors.accentPurple
                                            .withValues(alpha: 0.5)),
                                  ),
                                  child: Text(
                                    institution.isEmpty
                                        ? 'All universities'
                                        : institution,
                                    style: TextStyle(
                                      color: colors.accentPurple,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                                if (isLive)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: colors.dangerRed
                                          .withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(12),
                                      border:
                                          Border.all(color: colors.dangerRed),
                                    ),
                                    child: Row(
                                      children: [
                                        CircleAvatar(
                                            radius: 3,
                                            backgroundColor: colors.dangerRed),
                                        const SizedBox(width: 6),
                                        Text(
                                          'LIVE NOW',
                                          style: TextStyle(
                                            color: colors.dangerRed,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 10,
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                else
                                  Text(
                                    'Upcoming',
                                    style: TextStyle(
                                        color: colors.textSecondary,
                                        fontSize: 11),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              title,
                              style: TextStyle(
                                  color: colors.textPrimary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              facts,
                              style: TextStyle(
                                  color: colors.textSecondary, fontSize: 12),
                            ),
                            const SizedBox(height: 14),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: isLive
                                      ? colors.primary
                                      : colors.surfaceElevated,
                                  foregroundColor: isLive
                                      ? Colors.white
                                      : colors.textPrimary,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 11),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    side: isLive
                                        ? BorderSide.none
                                        : BorderSide(color: colors.border),
                                  ),
                                  elevation: isLive ? 2 : 0,
                                ),
                                onPressed: isLive
                                    ? () => _confirmLaunch(exam)
                                    : null,
                                icon: Icon(
                                    isLive ? Icons.play_arrow : Icons.schedule,
                                    size: 18),
                                label: Text(
                                  isLive
                                      ? 'Start exam'
                                      : opens == null
                                          ? 'Not open yet'
                                          : 'Opens $opens',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),

                  if (closed.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text(
                      'To practise (${closed.length})',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'These are over. Practise them as often as you like. Your ranking stays the same.',
                      style: TextStyle(
                          fontSize: 13,
                          height: 1.4,
                          color: colors.textSecondary),
                    ),
                    const SizedBox(height: 14),
                    for (final exam in closed)
                      ClosedExamTile(key: ValueKey(exam['id']), exam: exam),
                  ],
                ],
              ),
            )),
    );
  }
}
