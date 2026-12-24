import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/repositories/learning_insights_repository.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/utils/bangla_search.dart';
import '../../../../core/widgets/redesign_components.dart';
import '../screens/practice_session_screen.dart';
import '../screens/practice_topics_screen.dart';
import 'topic_blocks.dart';

const _icons = {
  'physics': Icons.bolt_rounded,
  'chemistry': Icons.science_rounded,
  'higher_mathematics': Icons.functions_rounded,
  'general_mathematics': Icons.calculate_rounded,
  'biology': Icons.biotech_rounded,
  'ict': Icons.computer_rounded,
  'english': Icons.spellcheck_rounded,
  'bangla': Icons.translate_rounded,
  'analytical': Icons.psychology_alt_rounded,
  'gk': Icons.public_rounded,
};

IconData subjectIcon(String code) => _icons[code] ?? Icons.menu_book_rounded;

/// The topics of each subject, in the order subjects are always listed.
Map<String, List<CurriculumTopic>> topicsBySubject(
    List<CurriculumTopic> topics) {
  final out = <String, List<CurriculumTopic>>{};
  for (final t in topics) {
    (out[t.subjectCode] ??= []).add(t);
  }
  final codes = out.keys.toList()
    ..sort((a, b) =>
        TopicBlocks.subjectRank(a).compareTo(TopicBlocks.subjectRank(b)));
  return {for (final code in codes) code: out[code]!};
}

/// "10 chapters · 29 topics"
String chaptersAndTopics(BuildContext context, List<CurriculumTopic> topics) {
  final chapters = {for (final t in topics) t.chapterId ?? t.chapterName}.length;
  final n = topics.length;
  return context.tr(
      '$chapters ${chapters == 1 ? 'chapter' : 'chapters'} · $n ${n == 1 ? 'topic' : 'topics'}',
      '$chaptersটি অধ্যায় · $nটি টপিক');
}

/// Every subject at once, each one tap away from its chapters.
class SubjectBlocks extends StatelessWidget {
  final List<CurriculumTopic> topics;

  /// null while unknown: a subject is never called "not started" on a failed
  /// request.
  final Map<int, TopicPractice>? practice;
  final ValueChanged<String> onOpen;

  const SubjectBlocks({
    super.key,
    required this.topics,
    required this.practice,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    String? done(List<CurriculumTopic> topics) {
      final known = practice;
      if (known == null) return null;
      var seen = 0, right = 0;
      for (final t in topics) {
        seen += known[t.id]?.seen ?? 0;
        right += known[t.id]?.correct ?? 0;
      }
      if (seen == 0) return context.tr('Not started yet', 'এখনো শুরু হয়নি');
      final share = (right / seen * 100).round();
      return context.tr(
          '$seen answered · $share% right', '$seenটি উত্তর · $share% সঠিক');
    }

    return RedesignBlockGrid(children: [
      for (final MapEntry(key: code, value: list)
          in topicsBySubject(topics).entries)
        RedesignBlock(
          icon: subjectIcon(code),
          title: list.first.subjectName,
          caption: chaptersAndTopics(context, list),
          footer: done(list),
          ink: c.textBrand,
          onTap: () => onOpen(code),
        ),
    ]);
  }
}

/// Whether the search inside a subject finds this topic.
bool topicMatches(CurriculumTopic t, String query) => matchesSearch(
    query, [t.name, t.nameBn, t.chapterName, t.chapterNameBn]);

/// What to look for inside a subject that was found with [query]: without the
/// subject's own name, and nothing when no topic would be left.
String searchInsideSubject(String query, List<String> subjectNames,
    List<CurriculumTopic> topics) {
  if (query.isEmpty || matchesSearch(query, subjectNames)) return '';
  final rest = query
      .split(RegExp(r'\s+'))
      .where((word) => !matchesSearch(word, subjectNames))
      .join(' ');
  for (final q in [query, rest]) {
    if (topics.any((t) => topicMatches(t, q))) return q;
  }
  return '';
}

/// The papers, chapters and topics of one subject, with a search over them.
class SubjectChapters extends StatefulWidget {
  /// Of one subject only.
  final List<CurriculumTopic> topics;
  final Map<int, TopicPractice>? practice;
  final bool wide;

  /// What the learner was looking for when they opened the subject.
  final String initialQuery;
  final ValueChanged<PracticeRequest> onStart;

  const SubjectChapters({
    super.key,
    required this.topics,
    required this.practice,
    required this.wide,
    this.initialQuery = '',
    required this.onStart,
  });

  @override
  State<SubjectChapters> createState() => _SubjectChaptersState();
}

class _SubjectChaptersState extends State<SubjectChapters> {
  late final _search = TextEditingController(text: widget.initialQuery);

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final query = _search.text.trim();
    final found = [
      for (final t in widget.topics)
        if (query.isEmpty || topicMatches(t, query)) t,
    ];
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: c.borderDefault),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          style: RedesignTypography.bodyRegular(c.textPrimary),
          decoration: InputDecoration(
            hintText: context.tr(
                'Search a chapter or topic', 'অধ্যায় বা টপিক খোঁজো'),
            hintStyle: RedesignTypography.bodyRegular(c.textSecondary),
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: query.isEmpty
                ? null
                : IconButton(
                    tooltip: context.tr('Clear search', 'খোঁজা মুছো'),
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => setState(_search.clear),
                  ),
            filled: true,
            fillColor: c.surfaceCard,
            border: border,
            enabledBorder: border,
          ),
        ),
        const SizedBox(height: RedesignSpacing.s20),
        if (found.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 48),
            child: Text(
              widget.topics.isEmpty
                  ? context.tr('This subject has no questions yet.',
                      'এই বিষয়ে এখনো কোনো প্রশ্ন নেই।')
                  : context.tr('No chapter or topic matches “$query”.',
                      '“$query” নামে কোনো অধ্যায় বা টপিক নেই।'),
              textAlign: TextAlign.center,
              style: RedesignTypography.bodyRegular(c.textSecondary),
            ),
          )
        else
          TopicBlocks(
            topics: found,
            pickable: widget.topics,
            practice: widget.practice,
            wide: widget.wide,
            onStartTopic: (t) =>
                widget.onStart(customPractice(context, [t], 10)),
            onStartCustomPractice: (selected, count) =>
                widget.onStart(customPractice(context, selected, count)),
          ),
      ],
    );
  }
}
