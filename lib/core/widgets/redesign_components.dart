import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../localization/app_strings.dart';
import '../theme/redesign_tokens.dart';

enum RedesignButtonVariant { primary, secondary, review, ghost }

/// Redesign button (Figma 56:257):
/// - 52px tall (above 48px touch target minimum)
/// - Plum (#2A1424) label on orange (#FF7A36) for 6.6:1 WCAG AA contrast
/// - Built-in idempotent loading lock so a second tap cannot double-submit
class RedesignButton extends StatefulWidget {
  final String label;
  final String loadingLabel;
  final VoidCallback? onPressed;
  final bool isLoading;
  final RedesignButtonVariant variant;
  final bool expand;

  const RedesignButton({
    super.key,
    required this.label,
    this.loadingLabel = 'Saving…',
    required this.onPressed,
    this.isLoading = false,
    this.variant = RedesignButtonVariant.primary,
    this.expand = true,
  });

  @override
  State<RedesignButton> createState() => _RedesignButtonState();
}

class _RedesignButtonState extends State<RedesignButton> {
  bool _pressed = false;
  bool _focused = false;

  void _activate() {
    if (widget.onPressed == null || widget.isLoading) return;
    HapticFeedback.selectionClick();
    widget.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final enabled = widget.onPressed != null && !widget.isLoading;
    final isPrimary = widget.variant == RedesignButtonVariant.primary;
    final isReview = widget.variant == RedesignButtonVariant.review;
    final isGhost = widget.variant == RedesignButtonVariant.ghost;

    final bgColor = isPrimary
        ? (_pressed
            ? c.actionPrimaryPressed
            : (enabled
                ? c.actionPrimary
                : c.actionPrimary.withValues(alpha: 0.5)))
        : isReview
            ? (enabled
                ? c.actionReview
                : c.actionReview.withValues(alpha: 0.5))
            : isGhost
                ? Colors.transparent
                : c.surfaceCard;

    final fgColor = isPrimary
        ? c.textOnPrimary
        : isReview
            ? c.textOnDark
            : c.textBrand;

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.isLoading ? widget.loadingLabel : widget.label,
      child: FocusableActionDetector(
        enabled: enabled,
        onShowFocusHighlight: (focused) {
          if (_focused != focused) setState(() => _focused = focused);
        },
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _activate();
              return null;
            },
          ),
        },
        child: GestureDetector(
          onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
          onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
          onTapCancel: () {
            if (_pressed) setState(() => _pressed = false);
          },
          onTap: enabled ? _activate : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 100),
            curve: Curves.easeOut,
            constraints: const BoxConstraints(minHeight: 52),
            width: widget.expand ? double.infinity : null,
            padding: const EdgeInsets.symmetric(
              horizontal: RedesignSpacing.s24,
              vertical: RedesignSpacing.s12,
            ),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(RedesignRadii.md),
              border: _focused
                  ? Border.all(color: c.borderFocus, width: 2)
                  : ((isPrimary || isReview || isGhost)
                      ? null
                      : Border.all(color: c.borderStrong, width: 1)),
            ),
          child: Row(
            mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.isLoading) ...[
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    valueColor: AlwaysStoppedAnimation<Color>(fgColor),
                  ),
                ),
                const SizedBox(width: RedesignSpacing.s8),
                Flexible(
                  child: Text(
                    widget.loadingLabel,
                    textAlign: TextAlign.center,
                    style: RedesignTypography.labelButton(fgColor),
                  ),
                ),
              ] else
                Flexible(
                  child: Text(
                    widget.label,
                    textAlign: TextAlign.center,
                    style: RedesignTypography.labelButton(fgColor),
                  ),
                ),
            ],
          ),
        ),
        ),
      ),
    );
  }
}

enum RedesignBannerTone { success, warning, offline }

/// Redesign Banner (Figma 58:307 / 58:311 / 58:316).
class RedesignBanner extends StatelessWidget {
  final String message;
  final RedesignBannerTone tone;

  const RedesignBanner({
    super.key,
    required this.message,
    this.tone = RedesignBannerTone.success,
  });

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final (bg, fg, icon) = switch (tone) {
      RedesignBannerTone.success => (
          c.successContainer,
          c.successText,
          Icons.check_circle_outline_rounded,
        ),
      RedesignBannerTone.warning => (
          c.warningContainer,
          c.warningText,
          Icons.schedule_rounded,
        ),
      RedesignBannerTone.offline => (
          c.neutralTrack,
          c.textSecondary,
          Icons.wifi_off_rounded,
        ),
    };

    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: RedesignSpacing.s16,
        vertical: RedesignSpacing.s12,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(RedesignRadii.md),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: fg),
          const SizedBox(width: RedesignSpacing.s12),
          Expanded(
            child: Text(
              message,
              style: RedesignTypography.bodyRegular(fg),
            ),
          ),
        ],
      ),
    );
  }
}

enum RedesignProgressTone { primary, review, brand }

/// Redesign ProgressBar (Figma 58:177): 8px track, full radius.
class RedesignProgressBar extends StatelessWidget {
  final double value;
  final RedesignProgressTone tone;

  const RedesignProgressBar({
    super.key,
    required this.value,
    this.tone = RedesignProgressTone.primary,
  });

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final fillColor = switch (tone) {
      RedesignProgressTone.primary => c.actionPrimary,
      RedesignProgressTone.review => c.actionReview,
      RedesignProgressTone.brand => c.surfaceHero,
    };
    final clamped = value.clamp(0.0, 1.0);

    return ClipRRect(
      borderRadius: BorderRadius.circular(RedesignRadii.full),
      child: Container(
        height: 8,
        width: double.infinity,
        color: c.neutralTrack,
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: clamped,
          child: Container(
            height: 8,
            decoration: BoxDecoration(
              color: fillColor,
              borderRadius: BorderRadius.circular(RedesignRadii.full),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bottom navigation: Today · Practice · Live · Review · Progress.
/// Live is the raised orange button and opens the exam arena, so it is not one
/// of the [selectedIndex] tabs (0-3).
class RedesignBottomNav extends StatelessWidget {
  final int selectedIndex;
  final bool liveSelected;
  final ValueChanged<int> onItemSelected;
  final VoidCallback? onLive;

  const RedesignBottomNav({
    super.key,
    required this.selectedIndex,
    required this.onItemSelected,
    this.liveSelected = false,
    this.onLive,
  });

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);

    Widget item(String label, IconData icon, bool active, VoidCallback onTap,
        {bool raised = false}) {
      return Expanded(
        child: Semantics(
          button: true,
          selected: active,
          label: label,
          excludeSemantics: true,
          onTap: onTap,
          child: InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              onTap();
            },
            borderRadius: BorderRadius.circular(RedesignRadii.md),
            child: SizedBox(
              height: 58,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 52,
                    height: raised ? 36 : 32,
                    decoration: BoxDecoration(
                      color: raised
                          ? c.actionPrimary
                          : active
                              ? c.surfacePrimarySoft
                              : Colors.transparent,
                      borderRadius: BorderRadius.circular(RedesignRadii.full),
                      boxShadow: raised
                          ? [
                              BoxShadow(
                                color: c.actionPrimary.withValues(alpha: 0.28),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ]
                          : null,
                    ),
                    child: Icon(
                      icon,
                      size: raised ? 24 : 22,
                      color: raised
                          ? c.textOnPrimary
                          : active
                              ? c.textLink
                              : c.textMuted,
                    ),
                  ),
                  const SizedBox(height: RedesignSpacing.s4),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: RedesignTypography.bodyCaption(
                      raised || active ? c.textLink : c.textMuted,
                    ).copyWith(
                        fontWeight:
                            raised || active ? FontWeight.w700 : null),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    Widget tab(int i, String label, IconData icon, IconData activeIcon) {
      final active = !liveSelected && i == selectedIndex;
      return item(
          label, active ? activeIcon : icon, active, () => onItemSelected(i));
    }

    return Container(
      decoration: BoxDecoration(
        color: c.surfaceCard,
        border: Border(top: BorderSide(color: c.borderDefault)),
        boxShadow: RedesignShadows.raised,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            tab(0, context.tr('Today', 'আজ'), Icons.home_outlined,
                Icons.home_rounded),
            tab(1, context.tr('Practice', 'অনুশীলন'), Icons.menu_book_outlined,
                Icons.menu_book_rounded),
            if (onLive != null)
              item(context.tr('Live', 'লাইভ'), Icons.bolt_rounded,
                  liveSelected, onLive!,
                  raised: true),
            tab(2, context.tr('Review', 'রিভিউ'), Icons.repeat_rounded,
                Icons.repeat_rounded),
            tab(3, context.tr('Progress', 'অগ্রগতি'), Icons.bar_chart_outlined,
                Icons.bar_chart_rounded),
          ],
        ),
      ),
    );
  }
}

/// Redesign AppBar (Figma 58:291): 56px tall, 48x48 touch targets.
class RedesignAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final VoidCallback? onBack;
  final VoidCallback? onClose;

  const RedesignAppBar({
    super.key,
    required this.title,
    this.onBack,
    this.onClose,
  });

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    return AppBar(
      backgroundColor: c.bgPage,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: 4,
      leading: SizedBox(
        width: 48,
        height: 48,
        child: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: c.textPrimary),
          onPressed: onBack ?? () => Navigator.of(context).maybePop(),
          tooltip: 'Back',
        ),
      ),
      title: Text(
        title,
        style: RedesignTypography.displayH3(c.textPrimary),
      ),
      actions: [
        if (onClose != null)
          SizedBox(
            width: 48,
            height: 48,
            child: IconButton(
              icon: Icon(Icons.close_rounded, color: c.textPrimary),
              onPressed: onClose,
              tooltip: 'Close',
            ),
          ),
      ],
    );
  }
}

enum RedesignOptionState { normal, selected, correct, wrong, disabled }

/// Redesign OptionTile (Figma 58:170):
/// 56px min height, whole row is the tap target.
/// Correct and Wrong pair color with an icon so state never relies on color alone.
class RedesignOptionTile extends StatelessWidget {
  final String letter;
  final String option;
  final RedesignOptionState state;
  final VoidCallback? onTap;

  /// Draws [option] when plain text is not enough (formulas).
  final Widget Function(TextStyle style)? contentBuilder;

  const RedesignOptionTile({
    super.key,
    required this.letter,
    required this.option,
    this.contentBuilder,
    this.state = RedesignOptionState.normal,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final (bg, border, borderWidth, badgeBg, badgeBorder, badgeText, textColor, trailingIcon) =
        switch (state) {
      RedesignOptionState.normal => (
          c.surfaceCard,
          c.borderDefault,
          1.0,
          c.bgSubtle,
          c.borderStrong,
          c.textPrimary,
          c.textPrimary,
          null,
        ),
      RedesignOptionState.selected => (
          c.surfacePlumSoft,
          c.borderFocus,
          2.0,
          c.surfaceHero,
          c.surfaceHero,
          c.textOnDark,
          c.textPrimary,
          null,
        ),
      RedesignOptionState.correct => (
          c.successContainer,
          c.successText,
          2.0,
          c.surfaceCard,
          c.successText,
          c.successText,
          c.textPrimary,
          Icon(Icons.check_rounded, size: 22, color: c.successText),
        ),
      RedesignOptionState.wrong => (
          c.errorContainer,
          c.errorText,
          2.0,
          c.surfaceCard,
          c.errorText,
          c.errorText,
          c.textPrimary,
          Icon(Icons.close_rounded, size: 22, color: c.errorText),
        ),
      RedesignOptionState.disabled => (
          c.surfaceCard,
          c.borderDefault,
          1.0,
          c.bgSubtle,
          c.textMuted,
          c.textMuted,
          c.textMuted,
          null,
        ),
    };

    return Semantics(
      button: true,
      selected: state == RedesignOptionState.selected,
      enabled: onTap != null && state != RedesignOptionState.disabled,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(RedesignRadii.md),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(
            horizontal: RedesignSpacing.s16,
            vertical: RedesignSpacing.s12,
          ),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(RedesignRadii.md),
            border: Border.all(color: border, width: borderWidth),
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: badgeBg,
                  shape: BoxShape.circle,
                  border: Border.all(color: badgeBorder, width: 1.5),
                ),
                child: Text(
                  letter,
                  style: RedesignTypography.banglaBody(badgeText),
                ),
              ),
              const SizedBox(width: RedesignSpacing.s12),
              Expanded(
                child: contentBuilder
                        ?.call(RedesignTypography.banglaBody(textColor)) ??
                    Text(
                      option,
                      style: RedesignTypography.banglaBody(textColor),
                    ),
              ),
              if (trailingIcon != null) ...[
                const SizedBox(width: RedesignSpacing.s8),
                trailingIcon,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A failed load, with a way to try again.
class RedesignRetry extends StatelessWidget {
  final String title;
  final String message;
  final String action;
  final IconData icon;
  final VoidCallback onRetry;

  const RedesignRetry({
    super.key,
    required this.title,
    required this.message,
    this.action = 'Try again',
    this.icon = Icons.cloud_off_rounded,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(RedesignSpacing.s24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 40, color: c.textMuted),
              const SizedBox(height: RedesignSpacing.s16),
              Text(title,
                  textAlign: TextAlign.center,
                  style: RedesignTypography.displayH2(c.textPrimary)),
              const SizedBox(height: RedesignSpacing.s8),
              Text(message,
                  textAlign: TextAlign.center,
                  style: RedesignTypography.bodyRegular(c.textSecondary)),
              const SizedBox(height: RedesignSpacing.s20),
              RedesignButton(label: action, onPressed: onRetry),
            ],
          ),
        ),
      ),
    );
  }
}

/// A tappable row that opens another page.
class RedesignLinkRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const RedesignLinkRow({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    return Material(
      color: c.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(RedesignRadii.md),
        side: BorderSide(color: c.borderDefault),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(RedesignSpacing.s12),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: c.surfacePrimarySoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 20, color: c.textLink),
              ),
              const SizedBox(width: RedesignSpacing.s12),
              Expanded(
                child: Text(label,
                    style: RedesignTypography.labelButton(c.textPrimary)),
              ),
              Icon(Icons.chevron_right_rounded, color: c.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
