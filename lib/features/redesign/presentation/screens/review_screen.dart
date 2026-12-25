import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/animations/prep_rive.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/models/locked_questions.dart';
import '../../../../core/repositories/learning_insights_repository.dart';
import '../../../../core/repositories/mistake_check_repository.dart';
import '../../../../core/repositories/v2_redesign_repository.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/prep_skeleton.dart';
import '../../../../core/widgets/redesign_components.dart';
import '../../../companion/data/companion.dart';
import '../../../companion/presentation/live_panda.dart';
import '../../learner_refresh.dart';
import '../widgets/mistake_causes.dart';
import '../widgets/passage_box.dart';
import '../widgets/question_text.dart';
import '../../../../core/widgets/feature_gate.dart';

/// R06 Review · plain-language ratings + L08 Review · all done.
class ReviewScreen extends StatefulWidget {
  final List<DueReviewCard>? initialCards;
  final V2RedesignRepository? repository;

  /// False while another tab or page covers this one.
  final bool isInFront;

  /// Practises missed questions with new ones; what the AI found in the
  /// mistakes is shown only when it is given.
  final void Function(List<String> questionIds, String title)? onFix;
  final LearningInsightsRepository? insights;
  final MistakeCheckRepository? checks;

  const ReviewScreen({
    super.key,
    this.onFix,
    this.insights,
    this.checks,
    this.initialCards,
    this.repository,
    this.isInFront = true,
  });

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  late final V2RedesignRepository _repo =
      widget.repository ?? V2RedesignRepository();
  List<DueReviewCard> _cards = const [];
  LockedQuestions _locked = LockedQuestions.none;
  int _index = 0;
  int _generation = 0;
  int _reviewedToday = 0;
  bool _revealed = false;
  bool _isLoading = false;
  bool _loadFailed = false;
  bool _isSubmittingRating = false;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    LearnerRefresh.revision.addListener(_onRefresh);
    if (widget.initialCards != null) {
      _cards = widget.initialCards!;
    } else {
      _loadDue();
    }
  }

  @override
  void dispose() {
    LearnerRefresh.revision.removeListener(_onRefresh);
    super.dispose();
  }

  /// New cards never replace a pile the learner is working through.
  void _onRefresh() {
    final untouched = _index == 0 && !_revealed;
    if (untouched || _index >= _cards.length) _loadDue();
  }

  Future<void> _loadDue() async {
    final generation = ++_generation;
    setState(() {
      _isLoading = true;
      _loadFailed = false;
      _submitError = null;
    });
    final due = await _repo.fetchDueReviews();
    if (!mounted || generation != _generation) return;
    setState(() {
      if (due == null) {
        _loadFailed = true;
      } else {
        _cards = due.cards;
        _locked = due.locked;
        _index = 0;
        _revealed = false;
      }
      _isLoading = false;
    });
  }

  Future<void> _rate(String rating) async {
    if (_isSubmittingRating || _index >= _cards.length) return;
    HapticFeedback.selectionClick();
    setState(() {
      _isSubmittingRating = true;
      _submitError = null;
    });

    final card = _cards[_index];
    final ok = await _repo.submitReviewRating(
      questionId: card.questionId,
      rating: rating,
    );
    if (ok) LearnerRefresh.markChanged();
    if (!mounted) return;
    setState(() {
      _isSubmittingRating = false;
      if (ok) {
        _reviewedToday++;
        _index++;
        _revealed = false;
      } else {
        _submitError = context.tr(
            'Could not save your rating. Tap again to retry.',
            'রেটিং সেভ করা গেল না। আবার চাপ দাও।');
      }
    });
    // The pile is loaded 20 at a time: ask for the rest, and update Today.
    // Leaving earlier updates it too: the shell flushes when the page changes.
    if (_index >= _cards.length) LearnerRefresh.flush();
  }

  String _intervalText(String key, int days) {
    if (key == 'forgot' || days <= 0) return context.tr('See it again today', 'আজই আবার');
    if (days == 1) return context.tr('Again tomorrow', 'আগামীকাল আবার');
    return context.tr('Again in $days days', '$days দিন পরে আবার');
  }

  /// Keeps what it loaded when the cards run out and the page changes.
  final _causesKey = GlobalKey();

  Widget _causes() => widget.onFix == null
      ? const SizedBox.shrink()
      : MistakeCauses(
          key: _causesKey,
          onFix: widget.onFix!,
          isInFront: widget.isInFront,
          repository: widget.checks,
          insights: widget.insights,
        );

  @override
  Widget build(BuildContext context) =>
      FeatureGate(feature: 'mistakeVault', builder: _page);

  Widget _page(BuildContext context) {
    final c = RedesignColors.of(context);

    if (_isLoading) {
      return const PrepPageSkeleton();
    }

    if (_loadFailed) {
      return RedesignRetry(
        title: context.tr('Couldn’t load your reviews', 'রিভিউ লোড করা গেল না'),
        message: context.tr('Check your connection and try again.',
            'ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করো।'),
        action: context.tr('Try again', 'আবার চেষ্টা করো'),
        onRetry: _loadDue,
      );
    }

    if (_cards.isEmpty || _index >= _cards.length) {
      return _AllCaughtUpView(
        reviewedToday: _reviewedToday,
        locked: _locked,
        onRefresh: _loadDue,
        isInFront: widget.isInFront,
        causes: _causes(),
      );
    }

    final card = _cards[_index];
    final progress = (_index + 1) / _cards.length;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ListView(
          padding: const EdgeInsets.symmetric(
            horizontal: RedesignSpacing.s20,
            vertical: RedesignSpacing.s16,
          ),
          children: [
        if (_index == 0) _causes(),
        Text(
          context.tr('Review · ${_index + 1} of ${_cards.length}',
              'রিভিউ · ${_index + 1} / ${_cards.length}'),
          style: RedesignTypography.displayH3(c.textPrimary),
        ),
        if (_submitError != null) ...[
          const SizedBox(height: RedesignSpacing.s8),
          RedesignBanner(
            message: _submitError!,
            tone: RedesignBannerTone.warning,
          ),
        ],
        const SizedBox(height: RedesignSpacing.s12),
        RedesignProgressBar(value: progress, tone: RedesignProgressTone.review),
        const SizedBox(height: RedesignSpacing.s20),

        // Raised Card
        Container(
          padding: const EdgeInsets.all(RedesignSpacing.s20),
          decoration: BoxDecoration(
            color: c.surfaceCard,
            borderRadius: BorderRadius.circular(RedesignRadii.lg),
            border: Border.all(color: c.borderDefault),
            boxShadow: RedesignShadows.raised,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                card.sourceLabel,
                style: RedesignTypography.labelOverline(c.textReview),
              ),
              const SizedBox(height: RedesignSpacing.s12),
              // Keyed by card: a text that was folded away stays folded only here.
              if (card.passage case final text?)
                PassageBox(text, key: ValueKey(card.questionId)),
              QuestionText(
                card.stem,
                style: RedesignTypography.banglaTitle(c.textPrimary),
              ),
              if (_revealed) ...[
                const SizedBox(height: RedesignSpacing.s16),
                Divider(height: 1, color: c.borderDefault),
                const SizedBox(height: RedesignSpacing.s16),
                if (card.answerText.isNotEmpty)
                  QuestionText(
                    card.answerText,
                    style: RedesignTypography.banglaTitle(c.textReview),
                  ),
                if (card.explanation.isNotEmpty) ...[
                  const SizedBox(height: RedesignSpacing.s8),
                  QuestionText(
                    card.explanation,
                    style: RedesignTypography.banglaBody(c.textSecondary),
                  ),
                ],
              ],
            ],
          ),
        ).animate().fadeIn(duration: 220.ms).slideY(begin: 0.03, end: 0),

        const SizedBox(height: RedesignSpacing.s20),

        if (!_revealed)
          RedesignButton(
            label: context.tr('Show answer', 'উত্তর দেখাও'),
            onPressed: () => setState(() => _revealed = true),
          )
        else ...[
          Text(
            context.tr('How well did you remember it?', 'কতটা মনে ছিল?'),
            style: RedesignTypography.labelButton(c.textPrimary),
          ),
          const SizedBox(height: RedesignSpacing.s12),
          Row(
            children: [
              Expanded(
                child: _RatingTile(
                  title: context.tr('Forgot', 'ভুলে গেছি'),
                  subtitle: _intervalText(
                      'forgot', card.nextInDays['forgot'] ?? 0),
                  enabled: !_isSubmittingRating,
                  onTap: () => _rate('forgot'),
                ),
              ),
              const SizedBox(width: RedesignSpacing.s12),
              Expanded(
                child: _RatingTile(
                  title: context.tr('Hard', 'কঠিন'),
                  subtitle:
                      _intervalText('hard', card.nextInDays['hard'] ?? 2),
                  enabled: !_isSubmittingRating,
                  onTap: () => _rate('hard'),
                ),
              ),
            ],
          ),
          const SizedBox(height: RedesignSpacing.s12),
          Row(
            children: [
              Expanded(
                child: _RatingTile(
                  title: context.tr('Got it', 'পেরেছি'),
                  subtitle:
                      _intervalText('good', card.nextInDays['good'] ?? 5),
                  enabled: !_isSubmittingRating,
                  onTap: () => _rate('good'),
                ),
              ),
              const SizedBox(width: RedesignSpacing.s12),
              Expanded(
                child: _RatingTile(
                  title: context.tr('Easy', 'সহজ'),
                  subtitle:
                      _intervalText('easy', card.nextInDays['easy'] ?? 12),
                  enabled: !_isSubmittingRating,
                  onTap: () => _rate('easy'),
                ),
              ),
            ],
          ),
          const SizedBox(height: RedesignSpacing.s16),
          Text(
            context.tr(
                'There is no wrong answer here. Be honest and we will time the next review for you.',
                'এখানে ভুল উত্তর নেই। সত্যিটা বলো, পরের রিভিউয়ের সময় আমরা ঠিক করে দেব।'),
            style: RedesignTypography.bodyCaption(c.textMuted),
          ),
        ],
      ],
        ),
      ),
    );
  }
}

class _RatingTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool enabled;
  final VoidCallback onTap;

  const _RatingTile({
    required this.title,
    required this.subtitle,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(RedesignRadii.md),
      child: Container(
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.symmetric(
          horizontal: RedesignSpacing.s16,
          vertical: RedesignSpacing.s12,
        ),
        decoration: BoxDecoration(
          color: c.surfaceCard,
          borderRadius: BorderRadius.circular(RedesignRadii.md),
          border: Border.all(color: c.borderStrong),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: RedesignTypography.labelButton(c.textPrimary)),
            const SizedBox(height: RedesignSpacing.s4),
            Text(subtitle, style: RedesignTypography.bodyCaption(c.textSecondary)),
          ],
        ),
      ),
    );
  }
}

class _AllCaughtUpView extends StatefulWidget {
  final int reviewedToday;
  final LockedQuestions locked;
  final VoidCallback onRefresh;
  final bool isInFront;
  final Widget causes;

  const _AllCaughtUpView({
    required this.reviewedToday,
    required this.locked,
    required this.onRefresh,
    required this.isInFront,
    required this.causes,
  });

  @override
  State<_AllCaughtUpView> createState() => _AllCaughtUpViewState();
}

class _AllCaughtUpViewState extends State<_AllCaughtUpView> {
  /// This tab is built behind Home too; the panda loads when it is first seen.
  late bool _opened = widget.isInFront;

  @override
  void didUpdateWidget(_AllCaughtUpView old) {
    super.didUpdateWidget(old);
    _opened = _opened || widget.isInFront;
  }

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final reviewedToday = widget.reviewedToday;
    final check = Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              color: c.surfaceReviewSoft,
              borderRadius: BorderRadius.circular(RedesignRadii.full),
            ),
            child: PrepRive(
              assetPath: 'assets/animations/review_done.riv',
              width: 64,
              height: 64,
              fallback: Icon(
                Icons.check_circle_rounded,
                size: 44,
                color: c.actionReview,
              ),
            ),
          );
    return ListView(
      padding: const EdgeInsets.symmetric(
        horizontal: RedesignSpacing.s20,
        vertical: RedesignSpacing.s16,
      ),
      children: [
        Text(context.tr('Review', 'রিভিউ'),
            style: RedesignTypography.displayH2(c.textPrimary)),
        const SizedBox(height: RedesignSpacing.s16),
        widget.causes,
        const SizedBox(height: RedesignSpacing.s16),
        Center(
          child: ListenableBuilder(
            listenable: Companion.changes,
            builder: (context, _) => _opened && Companion.isOn
                ? LivePanda(
                    width: 190,
                    active: widget.isInFront,
                    day: const PandaDay.celebrating(),
                    instead: check,
                  )
                : check,
          ),
        ).animate().scale(duration: 280.ms, curve: Curves.easeOutBack),
        const SizedBox(height: RedesignSpacing.s20),
        Text(
          context.tr('You’re all caught up', 'সব রিভিউ শেষ'),
          textAlign: TextAlign.center,
          style: RedesignTypography.displayH2(c.textPrimary),
        ),
        const SizedBox(height: RedesignSpacing.s8),
        Text(
          reviewedToday > 0
              ? context.tr(
                  reviewedToday == 1
                      ? 'You just reviewed 1 card. More will appear when they’re due.'
                      : 'You just reviewed $reviewedToday cards. More will appear when they’re due.',
                  'তুমি এইমাত্র $reviewedToday টি কার্ড রিভিউ করেছ। সময় হলে আরও আসবে।')
              : context.tr(
                  'Questions you miss in practice or live exams will show up here, timed so you remember them.',
                  'অনুশীলন বা পরীক্ষায় ভুল করা প্রশ্নগুলো ঠিক সময়ে এখানে আসবে।'),
          textAlign: TextAlign.center,
          style: RedesignTypography.bodyRegular(c.textSecondary),
        ),
        if (widget.locked.count > 0) ...[
          const SizedBox(height: RedesignSpacing.s16),
          RedesignBanner(
            tone: RedesignBannerTone.locked,
            message: context.tr(
                '${widget.locked.count == 1 ? '1 more card waits' : '${widget.locked.count} more cards wait'} for an exam that is still open.'
                    '${widget.locked.opens == null ? '' : ' The first comes back on ${widget.locked.opens}.'}',
                'আরও ${widget.locked.count} টি কার্ড একটি চলমান পরীক্ষা শেষ হওয়ার অপেক্ষায় আছে।'
                    '${widget.locked.opens == null ? '' : ' প্রথমটি ফিরবে ${widget.locked.opens}।'}'),
          ),
        ],
        const SizedBox(height: RedesignSpacing.s24),
        RedesignButton(
          label: context.tr('Check for more', 'আরও আছে কি দেখো'),
          variant: RedesignButtonVariant.secondary,
          onPressed: widget.onRefresh,
        ),
      ],
    );
  }
}
