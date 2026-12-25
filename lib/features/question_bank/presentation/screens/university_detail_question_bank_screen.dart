import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/repositories/exam_repository.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/university_logo.dart';
import '../../../../core/widgets/prep_skeleton.dart';
import '../../../exam/presentation/screens/live_model_test_screen.dart';
import '../../../exam/presentation/widgets/exam_tiles.dart';

/// Comprehensive, well-organized Question Bank Hub for a specific Private University
class UniversityDetailQuestionBankScreen extends StatefulWidget {
  final String universityKey; // 'nsu', 'brac', 'iub', 'aust', 'uiu', etc.
  final String universityName;
  final String shortCode;
  final String location;
  final String? logoUrl;
  final String candidateName;
  final String candidateCollege;
  final int initialTabIndex;

  const UniversityDetailQuestionBankScreen({
    super.key,
    required this.universityKey,
    required this.universityName,
    required this.shortCode,
    this.location = 'Dhaka, Bangladesh',
    this.logoUrl,
    this.candidateName = 'Private Uni Candidate',
    this.candidateCollege = 'Notre Dame College',
    this.initialTabIndex = 0,
  });

  @override
  State<UniversityDetailQuestionBankScreen> createState() =>
      _UniversityDetailQuestionBankScreenState();
}

class _UniversityDetailQuestionBankScreenState
    extends State<UniversityDetailQuestionBankScreen> {
  final ExamRepository _repository = ExamRepository();
  bool _isLoading = true;
  Map<String, dynamic>? _uniData;
  List<Map<String, dynamic>> _modelTests = [];
  List<Map<String, dynamic>> _pastPapers = [];
  List<Map<String, dynamic>> _sectionExams = [];
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _loadExams();
  }

  Future<void> _loadExams() async {
    setState(() => _isLoading = true);
    final cleanCode = widget.shortCode.isNotEmpty
        ? widget.shortCode.toUpperCase()
        : widget.universityKey.toUpperCase();

    try {
      final meta = await _repository.fetchDirectoryMetadata();
      final unis = meta['universities'] as List? ?? [];
      for (final u in unis) {
        if (u is! Map) continue;
        final uMap = Map<String, dynamic>.from(u);
        final code = (uMap['code'] as String? ?? '').toUpperCase();
        final slug = (uMap['slug'] as String? ?? '').toUpperCase();
        if (code == cleanCode || slug == cleanCode) {
          _uniData = uMap;
          break;
        }
      }
    } catch (_) {}

    final breakdown = await _repository.fetchUniversityExamBreakdown(cleanCode);

    if (mounted) {
      setState(() {
        _modelTests = (breakdown['modelTests'] as List? ?? [])
            .cast<Map<String, dynamic>>();
        _pastPapers = (breakdown['pastPapers'] as List? ?? [])
            .cast<Map<String, dynamic>>();
        _sectionExams = (breakdown['sectionExams'] as List? ?? [])
            .cast<Map<String, dynamic>>();
        _loadFailed = breakdown['loaded'] == false;
        _isLoading = false;
      });
    }
  }

  /// Opening the exam uses the attempt and starts its clock, so ask first.
  Future<void> _startExam(Map<String, dynamic> exam) async {
    if (await confirmExamStart(context) && mounted) _launchExam(exam);
  }

  void _launchExam(Map<String, dynamic> exam) {
    if (GoRouter.maybeOf(context) != null) {
      context.push(
        AppRoutes.liveModelTest,
        extra: {
          'title': exam['title'] as String? ?? 'Admission Test',
          'slug': exam['id'] as String? ?? exam['slug'] as String? ?? 'exam',
          'durationMinutes': (exam['durationMinutes'] as num?)?.toInt() ?? 60,
          'negativeMark': (exam['negativeMark'] as num?)?.toDouble() ?? 0.0,
        },
      );
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => LiveModelTestScreen(
            title: exam['title'] as String? ?? 'Admission Test',
            slug: exam['id'] as String? ?? exam['slug'] as String? ?? 'exam',
            durationMinutes: (exam['durationMinutes'] as num?)?.toInt() ?? 60,
            negativeMark: (exam['negativeMark'] as num?)?.toDouble() ?? 0.0,
            isPracticeMode: true,
            candidateName: widget.candidateName,
            candidateCollege: widget.candidateCollege,
            onExit: () => Navigator.of(context).pop(),
          ),
        ),
      );
    }
  }

  /// One tab: what can be taken now, then what can be practised.
  Widget _examList(List<Map<String, dynamic>> exams, String nothing) {
    final colors = context.colors;
    if (_loadFailed || exams.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(children: [
            Text(
              _loadFailed
                  ? 'Couldn’t load the exams. Check your connection and try again.'
                  : nothing,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 14.5, height: 1.5, color: colors.textSecondary),
            ),
            if (_loadFailed)
              TextButton(
                  onPressed: _loadExams, child: const Text('Try again')),
          ]),
        ),
      );
    }
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 860),
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
          itemCount: exams.length,
          itemBuilder: (context, i) => exams[i]['state'] == 'closed'
              ? ClosedExamTile(exam: exams[i])
              : OpenExamTile(
                  exam: exams[i], onStart: () => _startExam(exams[i])),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final uniName = _uniData?['full_name'] as String? ?? widget.universityName;
    final uniLocation =
        _uniData?['campus_location'] as String? ?? widget.location;
    final uniPattern = _uniData?['exam_pattern_summary'] as String? ??
        'Official Admission Exams & Model Tests';
    final uniLogo = _uniData?['logo_url'] as String? ?? widget.logoUrl;
    final code = widget.shortCode;
    final tabs = {
      'Past papers': _examList(_pastPapers,
          'No $code papers here yet. An admission test shows up here to practise once it has closed.'),
      'Model tests': _examList(_modelTests,
          'No $code model tests here yet.'),
      if (_sectionExams.isNotEmpty)
        'Sections': _examList(_sectionExams, ''),
    };

    return DefaultTabController(
      key: ValueKey(tabs.length),
      length: tabs.length,
      initialIndex: widget.initialTabIndex.clamp(0, tabs.length - 1),
      child: Scaffold(
      backgroundColor: colors.background,
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) {
          return [
            SliverAppBar(
              expandedHeight: 210,
              pinned: true,
              backgroundColor: const Color(0xFF542747),
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                onPressed: () => Navigator.of(context).pop(),
              ),
              // The big header scrolls away, so the bar says where you are.
              title: AnimatedOpacity(
                opacity: innerBoxIsScrolled ? 1 : 0,
                duration: const Duration(milliseconds: 150),
                child: ExcludeSemantics(
                  excluding: !innerBoxIsScrolled,
                  child: Text(
                    uniName,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(0xFF542747),
                        Color(0xFF7A3667),
                        Color(0xFFFF7A36)
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 44, 20, 54),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          UniversityLogo(
                            universityKey: widget.universityKey,
                            logoUrl: uniLogo,
                            size: 44,
                            isCircle: false,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  uniName,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  uniLocation,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF94A3B8),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          uniPattern,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFE2E8F0),
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              bottom: TabBar(
                indicatorColor: const Color(0xFFFF7A36),
                indicatorWeight: 3,
                labelColor: Colors.white,
                unselectedLabelColor: const Color(0xFF94A3B8),
                labelStyle:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                tabs: [for (final name in tabs.keys) Tab(text: name)],
              ),
            ),
          ];
        },
        body: _isLoading
            ? const PrepPageSkeleton(cardCount: 3)
            : TabBarView(children: tabs.values.toList()),
        ),
      ),
    );
  }
}
