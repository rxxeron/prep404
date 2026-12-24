import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/models/user_profile.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/models/university_target.dart';
import '../../../../core/repositories/exam_repository.dart';
import '../../../../core/repositories/learning_insights_repository.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/bangla_search.dart';
import '../../../../core/widgets/university_logo.dart';
import '../../../../core/widgets/prep_skeleton.dart';
import '../../../../core/widgets/prep_staggered_list.dart';
import '../../../../core/widgets/redesign_components.dart';
import '../../../exam/presentation/screens/model_test_catalog_screen.dart';
import '../../../printable_omr/services/printable_omr_launcher.dart';
import '../../../redesign/presentation/widgets/subject_chapters.dart';
import 'university_detail_question_bank_screen.dart';
import 'subject_chapter_directory_screen.dart';
import '../../../../core/widgets/feature_gate.dart';
import '../../../../core/widgets/page_width.dart';

/// Private University Question Bank & Model Test Directory (Prep404 UI Pattern)
class QuestionBankScreen extends StatefulWidget {
  final UserProfile? profile;
  final void Function(String filter)? onSelectTrack;
  final bool isEnglish;
  final LearningInsightsRepository? insights;

  const QuestionBankScreen({
    super.key,
    this.profile,
    this.onSelectTrack,
    this.isEnglish = true,
    this.insights,
  });

  @override
  State<QuestionBankScreen> createState() =>
      _QuestionBankScreenState();
}

class _QuestionBankScreenState extends State<QuestionBankScreen> {
  int _selectedFilterPill =
      0; // 0: University-wise, 1: Subject-wise, 2: Model Tests
  String _searchQuery = '';
  final _searchController = TextEditingController();
  bool _isLoading = true;

  List<Map<String, dynamic>> _institutionCards = [];

  /// null while loading, or when loading failed ([_subjectsFailed]).
  List<Map<String, dynamic>>? _subjectCards;
  bool _subjectsFailed = false;
  List<Map<String, dynamic>> _modelTestCards = [];

  @override
  void initState() {
    super.initState();
    _loadDirectoryFromDb();
    _loadSubjects();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  static const _gradients = [
    [Color(0xFF542747), Color(0xFFFF7A36)],
    [Color(0xFF7A3667), Color(0xFFFFD166)],
    [Color(0xFFFF7A36), Color(0xFF542747)],
    [Color(0xFFFFD166), Color(0xFF542747)],
    [Color(0xFF542747), Color(0xFF7A3667)],
    [Color(0xFFFF7A36), Color(0xFFFFD166)],
    [Color(0xFF7A3667), Color(0xFFFF7A36)],
    [Color(0xFF542747), Color(0xFFFFD166)],
  ];

  /// The subjects of the question bank with their real chapters and topics.
  Future<void> _loadSubjects() async {
    if (_subjectsFailed) setState(() => _subjectsFailed = false);
    final topics = await (widget.insights ?? LearningInsightsRepository())
        .fetchCurriculum();
    if (!mounted) return;
    if (topics == null) {
      setState(() => _subjectsFailed = true);
      return;
    }
    setState(() => _subjectCards = [
          for (final (i, MapEntry(key: code, value: list))
              in topicsBySubject(topics).entries.indexed)
            _subjectCard(
                context, code, list, _gradients[i % _gradients.length]),
        ]);
  }

  static Map<String, dynamic> _subjectCard(BuildContext context, String code,
      List<CurriculumTopic> topics, List<Color> gradient) {
    final questions = topics.fold(0, (n, t) => n + t.questions);
    return {
      'title': topics.first.subjectName,
      'badge': code.toUpperCase(),
      'slug': code,
      'subtitle': chaptersAndTopics(context, topics),
      'calendarText': 'Practise a chapter or a topic',
      'count': '$questions ${questions == 1 ? 'question' : 'questions'}',
      'gradient': gradient,
      'watermarkIcon': subjectIcon(code),
      'topics': topics,
      // A chapter or topic finds its subject.
      'inside': [
        for (final t in topics) ...[
          t.name,
          t.nameBn,
          t.chapterName,
          t.chapterNameBn,
        ],
      ].toSet().join(' '),
    };
  }

  Future<void> _loadDirectoryFromDb() async {
    setState(() => _isLoading = true);
    try {
      final meta = await ExamRepository().fetchDirectoryMetadata();
      final unis = meta['universities'] as List? ?? [];
      final examRows = meta['exams'] as List? ?? [];

      final trackToExamCount = <String, int>{};
      final trackToModelCount = <String, int>{};

      for (final row in examRows) {
        final t = (row['track'] as String? ?? '').toUpperCase();
        trackToExamCount[t] = (trackToExamCount[t] ?? 0) + 1;
        if (row['exam_type'] == 'model_test' ||
            row['exam_type'] == 'daily_live') {
          trackToModelCount[t] = (trackToModelCount[t] ?? 0) + 1;
        }
      }

      List rawUnis = unis;
      if (rawUnis.isEmpty) {
        rawUnis = UniversityCatalog.universities
            .map((u) => {
                  'code': u.code,
                  'short_name': u.code,
                  'full_name': u.fullName,
                  'campus_location': u.location,
                  'logo_url': u.logoUrl ??
                      UniversityLogo.officialLogos[u.code.toLowerCase()],
                })
            .toList();
      }

      // Build Institution Cards
      final instList = <Map<String, dynamic>>[];

      for (int i = 0; i < rawUnis.length; i++) {
        final u = rawUnis[i];
        final code = (u['code'] as String? ?? 'UNI').toUpperCase();
        final count = trackToExamCount[code] ?? 0;
        final grad = _gradients[i % _gradients.length];

        instList.add({
          'title': u['short_name'] ?? u['full_name'] ?? code,
          'badge': code,
          'subtitle': u['full_name'] ?? 'Admission Tests & Question Bank',
          'hasLive': count > 0,
          'calendarText': u['campus_location'] ?? 'Dhaka, Bangladesh',
          'count': '$count ${count == 1 ? "Exam" : "Exams"}',
          'filterKey': code,
          'logoUrl':
              u['logo_url'] ?? UniversityLogo.officialLogos[code.toLowerCase()],
          'gradient': grad,
          'watermarkIcon': Icons.school_rounded,
        });
      }

      // Build Model Test Cards
      final modelList = <Map<String, dynamic>>[];
      for (int i = 0; i < rawUnis.length; i++) {
        final u = rawUnis[i];
        final code = (u['code'] as String? ?? 'UNI').toUpperCase();
        final count = trackToModelCount[code] ?? 0;
        final grad = _gradients[(i + 2) % _gradients.length];

        modelList.add({
          'title': code,
          'badge': 'MOCK',
          'subtitle': '${u['short_name'] ?? code} Official Model Tests',
          'hasLive': count > 0,
          'calendarText': 'Real Timing & OMR Simulation',
          'count': '$count ${count == 1 ? "Set" : "Sets"}',
          'filterKey': code,
          'logoUrl':
              u['logo_url'] ?? UniversityLogo.officialLogos[code.toLowerCase()],
          'gradient': grad,
          'watermarkIcon': Icons.quiz_rounded,
        });
      }

      if (mounted) {
        setState(() {
          _institutionCards = instList;
          _modelTestCards = modelList;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  List<Map<String, dynamic>> _getActiveCards() {
    switch (_selectedFilterPill) {
      case 0:
        return _institutionCards;
      case 1:
        return _subjectCards ?? const [];
      case 2:
      default:
        return _modelTestCards;
    }
  }

  @override
  Widget build(BuildContext context) =>
      FeatureGate(feature: 'questionBank', builder: _page);

  Widget _page(BuildContext context) {
    final colors = context.colors;

    final activeCards = _getActiveCards();
    final loading =
        _selectedFilterPill == 1 ? _subjectCards == null : _isLoading;
    final query = _searchQuery.trim();
    final filteredCards = query.isEmpty
        ? activeCards
        : activeCards
            .where((c) => matchesSearch(query, [
                  c['title'] as String,
                  c['subtitle'] as String,
                  c['inside'] as String? ?? '',
                  banglaNames((c['filterKey'] ?? c['slug'] ?? '') as String),
                ]))
            .toList();

    return Scaffold(
      backgroundColor: colors.background,
      body: PageWidth(maxWidth: PageWidth.grid, child: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Search Bar + Scan OMR QR Button
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 48,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3F4F6),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: const Color(0xFFE5E7EB)),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            child: Row(
                              children: [
                                const Icon(Icons.search_rounded,
                                    color: Color(0xFF9CA3AF), size: 22),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: TextField(
                                    controller: _searchController,
                                    onChanged: (val) =>
                                        setState(() => _searchQuery = val),
                                    decoration: InputDecoration(
                                      hintText: _selectedFilterPill == 1
                                          ? 'Search a subject, chapter or topic'
                                          : (_selectedFilterPill == 2
                                              ? 'Search full model tests...'
                                              : 'Search universities (BUET, DU, BRACU...)'),
                                      hintStyle: const TextStyle(
                                        color: Color(0xFF9CA3AF),
                                        fontSize: 13.5,
                                      ),
                                      border: InputBorder.none,
                                      isDense: true,
                                    ),
                                  ),
                                ),
                                if (_searchQuery.isNotEmpty)
                                  SizedBox(
                                    width: 48,
                                    height: 48,
                                    child: InkWell(
                                      onTap: () {
                                        _searchController.clear();
                                        setState(() => _searchQuery = '');
                                      },
                                      child: const Center(
                                        child: Icon(Icons.close_rounded,
                                            color: Color(0xFF9CA3AF), size: 18),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Tooltip(
                          message: 'Scan Printable OMR QR Code',
                          child: InkWell(
                            onTap: () => PrintableOmrLauncher.openQrScanner(context),
                            borderRadius: BorderRadius.circular(24),
                            child: Container(
                              height: 48,
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                              decoration: BoxDecoration(
                                color: colors.primary.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: colors.primary.withValues(alpha: 0.35),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.qr_code_scanner_rounded,
                                      size: 20, color: colors.primary),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Scan QR',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: colors.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // 2. Section Title
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                          _selectedFilterPill == 1
                              ? 'Subject-Wise Practice & Chapters'
                              : (_selectedFilterPill == 2
                                  ? 'Full Admission Model Tests'
                                  : 'University Question Banks'),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: colors.textPrimary,
                          ),
                        ),
                        ),
                        if (!loading)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: colors.surfaceElevated,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: colors.border),
                          ),
                          child: Text(
                            '${filteredCards.length} Available',
                            style: TextStyle(
                              color: colors.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Quick Banner to All 60+ Database Model Tests
                    if (_selectedFilterPill == 2)
                      Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF542747), Color(0xFFFF7A36)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFFF7A36)
                                  .withValues(alpha: 0.25),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.auto_stories_rounded,
                                  color: Colors.white, size: 20),
                            ),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Full Model Test Catalog',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13.5,
                                      color: Colors.white,
                                    ),
                                  ),
                                  Text(
                                    'Live and practice university model tests',
                                    style: TextStyle(
                                        fontSize: 12, color: Color(0xFFFFF3E6)),
                                  ),
                                ],
                              ),
                            ),
                            ElevatedButton(
                              onPressed: () {
                                if (GoRouter.maybeOf(context) != null) {
                                  context.push(AppRoutes.modelTestCatalog);
                                } else {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => ModelTestCatalogScreen(
                                        candidateName:
                                            widget.profile?.name ?? 'Candidate',
                                        candidateCollege:
                                            widget.profile?.institutionName ??
                                                'Scholar',
                                      ),
                                    ),
                                  );
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: const Color(0xFF542747),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8)),
                                elevation: 0,
                              ),
                              child: const Text(
                                'Browse',
                                style: TextStyle(
                                    fontSize: 12, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // 3. 2-Column Grid of 3D Glossy Cards (Dynamically Loaded from Database)
                    if (_selectedFilterPill == 1 && _subjectsFailed)
                      RedesignRetry(
                        title: 'Couldn’t load the subjects',
                        message: 'Check your connection and try again.',
                        onRetry: _loadSubjects,
                      )
                    else if (loading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: PrepInlineSkeleton(count: 3),
                      )
                    else if (filteredCards.isEmpty)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 40),
                          child: Text(
                            'No matching items found',
                            style: TextStyle(
                                fontSize: 13.5, color: colors.textSecondary),
                          ),
                        ),
                      )
                    else
                      LayoutBuilder(
                        // Two columns on a phone, more as the window widens.
                        builder: (context, box) => GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: filteredCards.length,
                        gridDelegate:
                            SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount:
                              math.max(2, (box.maxWidth / 300).ceil()),
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                          // Fits the card's four lines of text at any width or text size.
                          mainAxisExtent:
                              88 + MediaQuery.textScalerOf(context).scale(80),
                        ),
                        itemBuilder: (context, index) {
                          final card = filteredCards[index];
                          return PrepStaggeredItem(
                            index: index,
                            slideOffset: 16,
                            child: _buildGlossyTrackCard(context, card),
                          );
                        },
                      ),
                      ),
                    // Room to scroll the last cards clear of the help button.
                    const SizedBox(height: 80),
                  ],
                ),
              ),
            ),

            // 4. Filter Pills at Bottom (Model Tests, University-wise, Subject-wise)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: colors.surface,
                border: const Border(
                    top: BorderSide(color: Color(0xFFF3F4F6), width: 1)),
              ),
              child: Row(
                children: [
                  _buildFilterPill(0, 'University-wise'),
                  const SizedBox(width: 8),
                  _buildFilterPill(1, 'Subject-wise'),
                  const SizedBox(width: 8),
                  _buildFilterPill(2, 'Model Tests'),
                ],
              ),
            ),
          ],
        ),
      )),
    );
  }

  Widget _buildFilterPill(int index, String label) {
    final isSelected = _selectedFilterPill == index;
    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() => _selectedFilterPill = index);
        },
        borderRadius: BorderRadius.circular(24),
        child: AnimatedContainer(
          duration: MediaQuery.of(context).disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 170),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF542747) : context.colors.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFFFF7A36)
                  : context.colors.border,
              width: isSelected ? 1.5 : 1.2,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: const Color(0xFF542747).withValues(alpha: 0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: isSelected
                  ? const Color(0xFFFFF3E6)
                  : context.colors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGlossyTrackCard(
      BuildContext context, Map<String, dynamic> card) {
    final gradient = card['gradient'] as List<Color>;
    final title = card['title'] as String;
    final subtitle = card['subtitle'] as String;
    final calendarText = card['calendarText'] as String;
    final count = card['count'] as String;
    final watermarkIcon = card['watermarkIcon'] as IconData;
    final badge = card['badge'] as String?;

    return InkWell(
      onTap: () {
        if (_selectedFilterPill == 0) {
          final uniKey = (card['badge'] ?? card['filterKey'] ?? title)
              .toString()
              .toLowerCase();
          if (GoRouter.maybeOf(context) != null) {
            context.push(
              AppRoutes.universityDetail,
              extra: {
                'universityKey': uniKey,
                'universityName': title,
                'shortCode':
                    (card['badge'] ?? card['filterKey'] ?? title).toString(),
              },
            );
          } else {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => UniversityDetailQuestionBankScreen(
                  universityKey: uniKey,
                  universityName: title,
                  shortCode:
                      (card['badge'] ?? card['filterKey'] ?? title).toString(),
                  location: calendarText,
                  candidateName: widget.profile?.name ?? 'Candidate',
                  candidateCollege:
                      widget.profile?.institutionName ?? 'Prep404 Scholar',
                ),
              ),
            );
          }
        } else if (_selectedFilterPill == 1) {
          final code = card['slug'] as String;
          // Looking for a chapter: the subject opens with it already found.
          final inside = searchInsideSubject(
              _searchQuery.trim(),
              [title, banglaNames(code)],
              card['topics'] as List<CurriculumTopic>);
          if (GoRouter.maybeOf(context) != null) {
            context.push(Uri(path: AppRoutes.subjectChapters, queryParameters: {
              'subject': code,
              if (inside.isNotEmpty) 'q': inside,
            }).toString());
          } else {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => SubjectChapterDirectoryScreen(
                  subjectCode: code,
                  initialQuery: inside,
                  insights: widget.insights,
                ),
              ),
            );
          }
        } else {
          final uniKey = (card['badge'] ?? card['filterKey'] ?? title)
              .toString()
              .toLowerCase();
          if (GoRouter.maybeOf(context) != null) {
            context.push(
              AppRoutes.universityDetail,
              extra: {
                'universityKey': uniKey,
                'universityName': '${card['title']} Model Tests',
                'shortCode':
                    (card['filterKey'] ?? card['badge'] ?? title).toString(),
              },
            );
          } else {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => UniversityDetailQuestionBankScreen(
                  universityKey: uniKey,
                  universityName: '${card['title']} Model Tests',
                  shortCode:
                      (card['filterKey'] ?? card['badge'] ?? title).toString(),
                  location: calendarText,
                  candidateName: widget.profile?.name ?? 'Candidate',
                  candidateCollege:
                      widget.profile?.institutionName ?? 'Prep404 Scholar',
                  initialTabIndex: 2,
                ),
              ),
            );
          }
        }
      },
      borderRadius: BorderRadius.circular(22),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: gradient,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: gradient.first.withValues(alpha: 0.35),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Top Gloss Glass Shine Reflection Overlay
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 50,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(22)),
                  gradient: LinearGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.25),
                      Colors.white.withValues(alpha: 0.0),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),

            // Background Watermark Icon
            Positioned(
              right: -10,
              bottom: 10,
              child: Icon(
                watermarkIcon,
                size: 90,
                color: Colors.white.withValues(alpha: 0.12),
              ),
            ),

            // Content
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Row: Logo/Icon on left, clean count badge on right
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (_selectedFilterPill == 0 ||
                          (_selectedFilterPill == 2 &&
                              card['filterKey'] != null))
                        UniversityLogo(
                          universityKey:
                              (badge ?? card['filterKey'] ?? title).toString(),
                          logoUrl: card['logoUrl'] as String?,
                          size: 32,
                          isCircle: true,
                          showShadow: true,
                        )
                      else
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(watermarkIcon,
                              color: Colors.white, size: 18),
                        ),
                      if (badge != null &&
                          _selectedFilterPill != 1 &&
                          badge.toLowerCase() != title.toLowerCase())
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            badge,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],
                  ),

                  const Spacer(),

                  // Big White Title
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.4,
                      shadows: [
                        Shadow(
                          color: Colors.black26,
                          offset: Offset(0, 2),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),

                  // Subtitle
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 6),

                  // Location / Topic row
                  Row(
                    children: [
                      Icon(
                          _selectedFilterPill == 1
                              ? Icons.menu_book_outlined
                              : Icons.location_on_outlined,
                          size: 12,
                          color: Colors.white.withValues(alpha: 0.85)),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          calendarText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Bottom Left Count Pill
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.edit_rounded,
                            size: 11, color: Color(0xFF542747)),
                        const SizedBox(width: 4),
                        // Long figures at a large text size are cut, not spilled.
                        Flexible(
                          child: Text(
                            count,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF542747),
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
