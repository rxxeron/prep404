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
    // Switched off, not busy: busy ones keep their words readable.
    final isOff = widget.onPressed == null && !widget.isLoading;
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
            : c.textBrand.withValues(alpha: isOff ? 0.45 : 1);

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
                      : Border.all(
                          color: isOff ? c.borderDefault : c.borderStrong,
                          width: 1)),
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

enum RedesignBannerTone { success, warning, offline, locked }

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
      RedesignBannerTone.locked => (
          c.infoContainer,
          c.infoText,
          Icons.lock_clock_outlined,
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
  /// Home · Practice · Plan · Universities · Live · History; any other number
  /// selects none.
  final int selectedIndex;
  final ValueChanged<int> onItemSelected;

  const RedesignBottomNav({
    super.key,
    required this.selectedIndex,
    required this.onItemSelected,
  });

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);

    Widget item(int i, String label, IconData icon, IconData activeIcon,
        {bool live = false}) {
      final active = i == selectedIndex;
      // Live keeps its orange, but is only filled in when it is open: one tab
      // looks selected at a time.
      final raised = live && active;
      void onTap() => onItemSelected(i);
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
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 58),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 48,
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
                      active ? activeIcon : icon,
                      size: raised ? 24 : 22,
                      color: raised
                          ? c.textOnPrimary
                          : active || live
                              ? c.textLink
                              : c.textMuted,
                    ),
                  ),
                  const SizedBox(height: RedesignSpacing.s4),
                  // Six labels share a phone's width, so a long one shrinks.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: RedesignTypography.bodyCaption(
                        active ? c.textLink : c.textMuted,
                      ).copyWith(
                          fontSize: 12,
                          fontWeight: active ? FontWeight.w700 : null),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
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
            item(0, context.tr('Home', 'হোম'), Icons.home_outlined,
                Icons.home_rounded),
            item(1, context.tr('Practice', 'অনুশীলন'),
                Icons.edit_note_rounded, Icons.edit_note_rounded),
            item(2, context.tr('Plan', 'প্ল্যান'), Icons.trending_up_rounded,
                Icons.trending_up_rounded),
            item(3, context.tr('Universities', 'বিশ্ববিদ্যালয়'),
                Icons.account_balance_outlined, Icons.account_balance_rounded),
            item(4, context.tr('Live', 'লাইভ'), Icons.bolt_rounded,
                Icons.bolt_rounded,
                live: true),
            item(5, context.tr('History', 'ইতিহাস'), Icons.history_rounded,
                Icons.history_rounded),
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

/// A tappable tile: icon, title, and what it is about.
class RedesignBlock extends StatelessWidget {
  final IconData? icon;

  /// Shown in place of [icon], such as a university logo.
  final Widget? leading;
  final String title;
  final String? caption;

  /// A short line at the bottom, such as "Step 1 · 8 min".
  final String? footer;
  final double? progress;
  final Color? color;

  /// Icon and footer colour.
  final Color? ink;
  final Color? textColor;
  final VoidCallback? onTap;

  const RedesignBlock({
    super.key,
    this.icon,
    this.leading,
    required this.title,
    this.caption,
    this.footer,
    this.progress,
    this.color,
    this.ink,
    this.textColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final ink = this.ink ?? c.textLink;
    return Semantics(
      button: onTap != null,
      child: Material(
        color: color ?? c.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(RedesignRadii.lg),
          side: BorderSide(
              color: color == null || color == c.surfaceCard
                  ? c.borderDefault
                  : ink.withValues(alpha: 0.22)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                leading ??
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: ink.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(RedesignRadii.md),
                      ),
                      child: Icon(icon, size: 20, color: ink),
                    ),
                const SizedBox(height: RedesignSpacing.s12),
                Text(
                  title,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style:
                      RedesignTypography.labelButton(textColor ?? c.textPrimary),
                ),
                if (caption != null) ...[
                  const SizedBox(height: RedesignSpacing.s4),
                  Text(caption!,
                      style: RedesignTypography.bodyCaption(
                          textColor ?? c.textSecondary)),
                ],
                if (progress != null) ...[
                  const SizedBox(height: RedesignSpacing.s12),
                  RedesignProgressBar(value: progress!),
                ],
                if (footer != null) ...[
                  const SizedBox(height: RedesignSpacing.s12),
                  Text(footer!,
                      style: RedesignTypography.bodyCaption(ink)
                          .copyWith(fontWeight: FontWeight.w700)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Blocks side by side: two columns on a phone, up to four when there is room,
/// one when large text needs the width. Blocks in a row are equally tall.
class RedesignBlockGrid extends StatelessWidget {
  final List<Widget> children;

  const RedesignBlockGrid({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    const gap = RedesignSpacing.s12;
    return LayoutBuilder(builder: (context, constraints) {
      final least = MediaQuery.textScalerOf(context).scale(138);
      final columns =
          ((constraints.maxWidth + gap) / (least + gap)).floor().clamp(1, 4);
      return Column(
        children: [
          for (var i = 0; i < children.length; i += columns) ...[
            if (i > 0) const SizedBox(height: gap),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: gap,
                children: [
                  for (var j = i; j < i + columns; j++)
                    Expanded(
                      child: j < children.length
                          ? children[j]
                          : const SizedBox.shrink(),
                    ),
                ],
              ),
            ),
          ],
        ],
      );
    });
  }
}
