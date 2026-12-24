import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/repositories/learning_insights_repository.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/prep_skeleton.dart';
import '../../../../core/widgets/redesign_components.dart';
import '../../../redesign/learner_refresh.dart';
import '../../../redesign/presentation/screens/practice_session_screen.dart';
import '../../../redesign/presentation/widgets/subject_chapters.dart';

/// One subject on its own page: its papers, chapters and topics as the
/// question bank has them.
class SubjectChapterDirectoryScreen extends StatefulWidget {
  final String subjectCode;
  final String initialQuery;
  final LearningInsightsRepository? insights;

  const SubjectChapterDirectoryScreen({
    super.key,
    required this.subjectCode,
    this.initialQuery = '',
    this.insights,
  });

  @override
  State<SubjectChapterDirectoryScreen> createState() =>
      _SubjectChapterDirectoryScreenState();
}

class _SubjectChapterDirectoryScreenState
    extends State<SubjectChapterDirectoryScreen> {
  late final _insights = widget.insights ?? LearningInsightsRepository();

  /// null until loaded, and still null when that failed.
  List<CurriculumTopic>? _topics;
  Map<int, TopicPractice>? _practice;
  bool _loading = false;

  /// Only the newest load may write: an older answer can arrive after it.
  int _newest = 0;

  @override
  void initState() {
    super.initState();
    // Back from a session: the figures on the topics have changed.
    LearnerRefresh.revision.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    LearnerRefresh.revision.removeListener(_load);
    super.dispose();
  }

  Future<void> _load({bool refresh = false}) async {
    final mine = ++_newest;
    setState(() => _loading = true);
    final (topics, practice) = await (
      _insights.fetchCurriculum(refresh: refresh),
      _insights.fetchPracticeMap()
    ).wait;
    if (!mounted || mine != _newest) return;
    setState(() {
      _loading = false;
      if (topics != null) {
        _topics = topicsBySubject(topics)[widget.subjectCode] ?? const [];
      }
      if (practice != null) {
        _practice = {for (final p in practice) p.topicId: p};
      }
    });
    // The chapters stay on screen, so the failure has to be said.
    if (_topics != null && (topics == null || practice == null)) {
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(context.tr(
              'Couldn’t refresh. You are seeing what was loaded before.',
              'রিফ্রেশ করা গেল না। আগে লোড হওয়া তথ্য দেখছো।')),
          action: SnackBarAction(
            label: context.tr('Try again', 'আবার চেষ্টা করো'),
            onPressed: () => _load(refresh: true),
          ),
        ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final topics = _topics;
    return Scaffold(
      backgroundColor: c.bgPage,
      appBar: AppBar(
        backgroundColor: c.bgPage,
        surfaceTintColor: Colors.transparent,
        title: Text(topics?.firstOrNull?.subjectName ?? '',
            style: RedesignTypography.displayH2(c.textPrimary)),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1080),
            child: LayoutBuilder(builder: (context, box) {
              final wide = box.maxWidth >= 680;
              final side = wide ? 32.0 : 20.0;
              return RefreshIndicator(
                onRefresh: () => _load(refresh: true),
                color: c.actionPrimary,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(side, 12, side, 64),
                  children: [
                    if (topics != null)
                      SubjectChapters(
                        topics: topics,
                        practice: _practice,
                        wide: wide,
                        initialQuery: widget.initialQuery,
                        onStart: (request) =>
                            Navigator.of(context, rootNavigator: true).push(
                          MaterialPageRoute<void>(
                            builder: (_) => PracticeSessionScreen(
                                request: request, insights: _insights),
                          ),
                        ),
                      )
                    else if (_loading)
                      const PrepInlineSkeleton(count: 5)
                    else
                      RedesignRetry(
                        title: context.tr('Couldn’t load the chapters',
                            'অধ্যায়গুলো লোড করা গেল না'),
                        message: context.tr(
                            'Check your connection and try again.',
                            'ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করো।'),
                        action: context.tr('Try again', 'আবার চেষ্টা করো'),
                        onRetry: _load,
                      ),
                  ],
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
