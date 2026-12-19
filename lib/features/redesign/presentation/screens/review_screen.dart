import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/animations/prep_rive.dart';
import '../../../../core/repositories/v2_redesign_repository.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/redesign_components.dart';

/// R06 Review · plain-language ratings + L08 Review · all done.
class ReviewScreen extends StatefulWidget {
  final List<DueReviewCard>? initialCards;
  final V2RedesignRepository? repository;

  const ReviewScreen({super.key, this.initialCards, this.repository});

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  late final V2RedesignRepository _repo =
      widget.repository ?? V2RedesignRepository();
  List<DueReviewCard> _cards = const [];
  int _index = 0;
  int _reviewedToday = 0;
  bool _revealed = false;
  bool _isLoading = false;
  bool _loadFailed = false;
  bool _isSubmittingRating = false;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    if (widget.initialCards != null) {
      _cards = widget.initialCards!;
    } else {
      _loadDue();
    }
  }

  Future<void> _loadDue() async {
    setState(() {
      _isLoading = true;
      _loadFailed = false;
      _submitError = null;
    });
    final cards = await _repo.fetchDueReviewsResult();
    if (!mounted) return;
    setState(() {
      if (cards == null) {
        _loadFailed = true;
      } else {
        _cards = cards;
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
    if (!mounted) return;
    setState(() {
      _isSubmittingRating = false;
      if (ok) {
        _reviewedToday++;
        _index++;
        _revealed = false;
      } else {
        _submitError = 'Could not save your rating. Tap again to retry.';
      }
    });
  }

  String _intervalText(String key, int days) {
    if (key == 'forgot' || days <= 0) return 'See it again today';
    if (days == 1) return 'Again tomorrow';
    return 'Again in $days days';
  }

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);

    if (_isLoading) {
      return Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(c.actionReview),
        ),
      );
    }

    if (_loadFailed) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(RedesignSpacing.s24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const RedesignBanner(
                message: 'Could not load due review cards. Check your connection and retry.',
                tone: RedesignBannerTone.offline,
              ),
              const SizedBox(height: RedesignSpacing.s16),
              RedesignButton(
                label: 'Retry',
                expand: false,
                onPressed: _loadDue,
              ),
            ],
          ),
        ),
      );
    }

    if (_cards.isEmpty || _index >= _cards.length) {
      return _AllCaughtUpView(reviewedToday: _reviewedToday, onRefresh: _loadDue);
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
        Text(
          'Review · ${_index + 1} of ${_cards.length}',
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
              Text(
                card.stem,
                style: RedesignTypography.banglaTitle(c.textPrimary),
              ),
              if (_revealed) ...[
                const SizedBox(height: RedesignSpacing.s16),
                Divider(height: 1, color: c.borderDefault),
                const SizedBox(height: RedesignSpacing.s16),
                if (card.answerText.isNotEmpty)
                  Text(
                    card.answerText,
                    style: RedesignTypography.banglaTitle(c.textReview),
                  ),
                if (card.explanation.isNotEmpty) ...[
                  const SizedBox(height: RedesignSpacing.s8),
                  Text(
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
            label: 'Show answer',
            onPressed: () => setState(() => _revealed = true),
          )
        else ...[
          Text(
            'How well did you remember it?',
            style: RedesignTypography.labelButton(c.textPrimary),
          ),
          const SizedBox(height: RedesignSpacing.s12),
          Row(
            children: [
              Expanded(
                child: _RatingTile(
                  title: 'Forgot',
                  subtitle: _intervalText(
                      'forgot', card.nextInDays['forgot'] ?? 0),
                  enabled: !_isSubmittingRating,
                  onTap: () => _rate('forgot'),
                ),
              ),
              const SizedBox(width: RedesignSpacing.s12),
              Expanded(
                child: _RatingTile(
                  title: 'Hard',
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
                  title: 'Got it',
                  subtitle:
                      _intervalText('good', card.nextInDays['good'] ?? 5),
                  enabled: !_isSubmittingRating,
                  onTap: () => _rate('good'),
                ),
              ),
              const SizedBox(width: RedesignSpacing.s12),
              Expanded(
                child: _RatingTile(
                  title: 'Easy',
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
            'There is no wrong answer here. Be honest and we will time the next review for you.',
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

class _AllCaughtUpView extends StatelessWidget {
  final int reviewedToday;
  final VoidCallback onRefresh;

  const _AllCaughtUpView({
    required this.reviewedToday,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    return ListView(
      padding: const EdgeInsets.all(RedesignSpacing.s24),
      children: [
        const SizedBox(height: RedesignSpacing.s24),
        Center(
          child: Container(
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
          ),
        ).animate().scale(duration: 280.ms, curve: Curves.easeOutBack),
        const SizedBox(height: RedesignSpacing.s20),
        Text(
          'You’re all caught up',
          textAlign: TextAlign.center,
          style: RedesignTypography.displayH2(c.textPrimary),
        ),
        const SizedBox(height: RedesignSpacing.s8),
        Text(
          reviewedToday > 0
              ? '$reviewedToday cards reviewed today. More will appear when they’re due.'
              : 'Questions you miss in practice or live exams will show up here, timed so you remember them.',
          textAlign: TextAlign.center,
          style: RedesignTypography.bodyRegular(c.textSecondary),
        ),
        const SizedBox(height: RedesignSpacing.s24),
        RedesignButton(
          label: 'Refresh due cards',
          variant: RedesignButtonVariant.secondary,
          onPressed: onRefresh,
        ),
      ],
    );
  }
}
