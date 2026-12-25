import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/repositories/learning_insights_repository.dart';
import '../../../../core/repositories/mistake_check_repository.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/redesign_components.dart';
import '../../learner_refresh.dart';
import 'question_text.dart';

/// Says what the AI did, and stands only where it did the work.
class AiTag extends StatelessWidget {
  final String label;
  const AiTag(this.label, {super.key});

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: RedesignSpacing.s8, vertical: RedesignSpacing.s4),
      decoration: BoxDecoration(
        color: c.surfacePrimarySoft,
        borderRadius: BorderRadius.circular(RedesignRadii.md),
      ),
      child: Text.rich(
        TextSpan(children: [
          TextSpan(
              text: 'AI  ', style: RedesignTypography.labelOverline(c.textBrand)),
          TextSpan(
              text: label,
              style: RedesignTypography.bodyCaption(c.textPrimary)),
        ]),
      ),
    );
  }
}

/// Why the learner keeps getting a topic wrong, one card per topic: the AI is
/// reading, what it found with new questions to fix it, or that it is fixed.
/// Nothing is shown when there is nothing to say.
class MistakeCauses extends StatefulWidget {
  /// Only these topics; all of them when null.
  final Set<int>? topicIds;

  /// Practises these missed questions with new ones on the same topic.
  final void Function(List<String> questionIds, String title) onFix;
  final bool isInFront;
  final MistakeCheckRepository? repository;
  final LearningInsightsRepository? insights;

  const MistakeCauses({
    super.key,
    this.topicIds,
    required this.onFix,
    this.isInFront = true,
    this.repository,
    this.insights,
  });

  /// How often it looks while the AI reads, and when it stops looking.
  static const every = Duration(seconds: 6);
  static const patience = 40;

  @override
  State<MistakeCauses> createState() => _MistakeCausesState();
}

class _MistakeCausesState extends State<MistakeCauses> {
  late final _repo = widget.repository ?? MistakeCheckRepository();
  late final _insights = widget.insights ?? LearningInsightsRepository();
  List<MistakeCheck> _checks = const [];
  Map<int, CurriculumTopic> _topics = const {};
  Timer? _again;
  int _looked = 0;
  bool _loading = false;

  /// Asked for while an older answer was on its way.
  bool _once = false;

  /// An answer that was on its way must not bring these back.
  final _denied = <String>{};

  @override
  void initState() {
    super.initState();
    LearnerRefresh.revision.addListener(_fresh);
    _load();
  }

  @override
  void didUpdateWidget(MistakeCauses old) {
    super.didUpdateWidget(old);
    if (widget.isInFront && !old.isInFront) _fresh();
  }

  @override
  void dispose() {
    LearnerRefresh.revision.removeListener(_fresh);
    _again?.cancel();
    super.dispose();
  }

  void _fresh() {
    _looked = 0;
    _load();
  }

  Future<void> _load() async {
    if (_loading) {
      _once = true;
      return;
    }
    _loading = true;
    _again?.cancel();
    final checks = await _repo.fetch();
    if (checks != null && checks.isNotEmpty && _topics.isEmpty) {
      final topics = await _insights.fetchCurriculum();
      _topics = {for (final t in topics ?? const []) t.id: t};
    }
    _loading = false;
    if (!mounted) return;
    if (checks != null) {
      setState(() => _checks = [
            for (final c in checks)
              if (!_denied.contains(c.id)) c
          ]);
    }
    if (_once) {
      _once = false;
      return _load();
    }
    // Results reach the AI a moment after they are graded, so a page about one
    // practice looks a few times even when nothing is there yet.
    final expects = _checks.any((c) => _mine(c) && c.isWaiting) ||
        (widget.topicIds != null && _looked < 3);
    if (expects && widget.isInFront && _looked++ < MistakeCauses.patience) {
      _again = Timer(MistakeCauses.every, _load);
    }
  }

  bool _mine(MistakeCheck c) => widget.topicIds?.contains(c.topicId) ?? true;

  Future<void> _deny(MistakeCheck check) async {
    final ok = await _repo.deny(check.id);
    if (!mounted) return;
    if (ok) {
      _denied.add(check.id);
      setState(() => _checks = [
            for (final c in _checks)
              if (c.id != check.id) c
          ]);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(context.tr('That didn’t go through. Try again.',
            'কাজটা হলো না। আবার চেষ্টা করো।')),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final weekAgo = DateTime.now().subtract(const Duration(days: 7));
    final shown = [
      for (final c in _checks)
        if (_mine(c) &&
            (c.isWaiting ||
                (c.isFound && (c.fixedAt?.isAfter(weekAgo) ?? true))))
          c
    ];
    if (shown.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final check in shown) ...[
          _card(context, check),
          const SizedBox(height: RedesignSpacing.s12),
        ],
      ],
    );
  }

  Widget _card(BuildContext context, MistakeCheck check) {
    final c = RedesignColors.of(context);
    final bangla = AppStrings.of(context).isBangla;
    final topic = _topics[check.topicId]?.label(bangla: bangla) ??
        context.tr('This topic', 'এই টপিক');
    final n = check.mistakes;
    final open = check.open;
    final fixed = check.fixedAt != null;
    return Semantics(
      liveRegion: check.isWaiting,
      child: Container(
        padding: const EdgeInsets.all(RedesignSpacing.s20),
        decoration: BoxDecoration(
          color: c.surfaceCard,
          borderRadius: BorderRadius.circular(RedesignRadii.lg),
          border: Border.all(color: c.borderDefault),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(topic, style: RedesignTypography.displayH3(c.textPrimary)),
            const SizedBox(height: RedesignSpacing.s8),
            AiTag(check.isWaiting
                ? context.tr('is reading your $n mistakes',
                    'তোমার $n টি ভুল পড়ছে')
                : context.tr('read your $n mistakes and found one cause',
                    'তোমার $n টি ভুল পড়ে একটি কারণ পেয়েছে')),
            const SizedBox(height: RedesignSpacing.s12),
            if (check.isWaiting) ...[
              LinearProgressIndicator(
                minHeight: 6,
                color: c.actionReview,
                backgroundColor: c.surfaceReviewSoft,
                borderRadius: BorderRadius.circular(RedesignRadii.full),
              ),
              const SizedBox(height: RedesignSpacing.s8),
              Text(
                context.tr(
                    'It looks for what they have in common. This can take a few minutes; you can go on.',
                    'ভুলগুলোর মিল খুঁজছে। কয়েক মিনিট লাগতে পারে; তুমি পড়া চালিয়ে যাও।'),
                style: RedesignTypography.bodyRegular(c.textSecondary),
              ),
            ] else ...[
              QuestionText(check.text(bangla: bangla),
                  style: RedesignTypography.banglaBody(c.textPrimary)),
              const SizedBox(height: RedesignSpacing.s12),
              if (fixed)
                Text(
                  context.tr(
                      'Fixed. You got new questions on it right.',
                      'ঠিক হয়ে গেছে। এই টপিকের নতুন প্রশ্ন তুমি ঠিক করেছ।'),
                  style: RedesignTypography.labelButton(c.textReview),
                )
              else ...[
                if (check.closed.isNotEmpty) ...[
                  Text(
                    context.tr(
                        '${check.closed.length} of ${check.evidence.length} fixed',
                        '${check.evidence.length} টির মধ্যে ${check.closed.length} টি ঠিক হয়েছে'),
                    style: RedesignTypography.bodyCaption(c.textSecondary),
                  ),
                  const SizedBox(height: RedesignSpacing.s8),
                ],
                RedesignButton(
                  label: context.tr(
                      'Fix it: ${open.length} new ${open.length == 1 ? 'question' : 'questions'}',
                      'ঠিক করো: ${open.length} টি নতুন প্রশ্ন'),
                  variant: RedesignButtonVariant.review,
                  onPressed: () => widget.onFix(open, topic),
                ),
                const SizedBox(height: RedesignSpacing.s4),
                RedesignButton(
                  label: context.tr(
                      'This is not my problem', 'আমার সমস্যা এটা নয়'),
                  variant: RedesignButtonVariant.ghost,
                  onPressed: () => _deny(check),
                ),
                Text(
                  context.tr(
                      'Tested: this reason alone led the AI to the wrong options you chose. It can still be wrong.',
                      'যাচাই করা: শুধু এই কারণ থেকেই AI তোমার বেছে নেওয়া ভুল উত্তরগুলো ধরতে পেরেছে। তবু ভুল হতে পারে।'),
                  style: RedesignTypography.bodyCaption(c.textMuted),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
