import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/animations/prep_rive.dart';
import '../../../../core/repositories/v2_redesign_repository.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/prep404_logo.dart';
import '../../../../core/widgets/prep_skeleton.dart';
import '../../../../core/widgets/redesign_components.dart';
import '../../../../core/widgets/page_width.dart';

enum RedesignPaymentStatus { confirming, active, failed }

/// Figma P11 (Confirming), P12 (Pro Season on), and P13 (Payment failed).
class RedesignPaymentStatusScreen extends StatelessWidget {
  final RedesignPaymentStatus status;
  final String planName;
  final String? trxId;
  final String? errorReason;
  final VoidCallback? onPrimaryAction;
  final VoidCallback? onSecondaryAction;

  const RedesignPaymentStatusScreen({
    super.key,
    required this.status,
    this.planName = 'Pro Season',
    this.trxId,
    this.errorReason,
    this.onPrimaryAction,
    this.onSecondaryAction,
  });

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    return Scaffold(
      backgroundColor: c.bgPage,
      body: PageWidth(child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(RedesignSpacing.s24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: Prep404Logo(height: 28),
              ),
              const SizedBox(height: RedesignSpacing.s32),
              _buildIllustration(c),
              const SizedBox(height: RedesignSpacing.s24),
              _buildBody(c),
              const SizedBox(height: RedesignSpacing.s32),
              _buildActions(context, c),
            ],
          ),
        ),
      )),
    );
  }

  Widget _buildIllustration(RedesignColors c) {
    switch (status) {
      case RedesignPaymentStatus.confirming:
        return Center(
          child: Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: c.warningContainer,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: PrepRive(
                assetPath: 'assets/rive/prep_loading.riv',
                width: 64,
                height: 64,
                fallback: Icon(
                  Icons.hourglass_top_rounded,
                  size: 44,
                  color: c.warningText,
                ),
              ),
            ),
          )
              .animate()
              .fadeIn(duration: 280.ms)
              .scale(begin: const Offset(0.92, 0.92), end: const Offset(1, 1)),
        );
      case RedesignPaymentStatus.active:
        return Center(
          child: Container(
            width: 112,
            height: 112,
            decoration: BoxDecoration(
              color: c.surfacePlumSoft,
              shape: BoxShape.circle,
              border: Border.all(color: c.accentSunshine, width: 2),
            ),
            child: Center(
              child: PrepRive(
                assetPath: 'assets/rive/prep_celebration.riv',
                width: 84,
                height: 84,
                fallback: Icon(
                  Icons.workspace_premium_rounded,
                  size: 52,
                  color: c.actionPrimary,
                ),
              ),
            ),
          )
              .animate()
              .fadeIn(duration: 300.ms)
              .scale(begin: const Offset(0.85, 0.85), end: const Offset(1, 1)),
        );
      case RedesignPaymentStatus.failed:
        return Center(
          child: Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: c.errorContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.error_outline_rounded,
              size: 46,
              color: c.errorText,
            ),
          ).animate().fadeIn(duration: 240.ms),
        );
    }
  }

  Widget _buildBody(RedesignColors c) {
    switch (status) {
      case RedesignPaymentStatus.confirming:
        return Column(
          children: [
            Text(
              'Confirming your payment',
              textAlign: TextAlign.center,
              style: RedesignTypography.displayH2(c.textPrimary),
            ),
            const SizedBox(height: RedesignSpacing.s12),
            Text(
              'Your Send Money TrxID is auto-matched by SMS or verified by our team within 30 minutes. You can keep practicing right now.',
              textAlign: TextAlign.center,
              style: RedesignTypography.bodyRegular(c.textSecondary),
            ),
            if (trxId != null && trxId!.isNotEmpty) ...[
              const SizedBox(height: RedesignSpacing.s20),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: RedesignSpacing.s16,
                  vertical: RedesignSpacing.s12,
                ),
                decoration: BoxDecoration(
                  color: c.bgSubtle,
                  borderRadius: BorderRadius.circular(RedesignRadii.md),
                  border: Border.all(color: c.borderDefault),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Reference TrxID',
                      style: RedesignTypography.bodyCaption(c.textMuted),
                    ),
                    Text(
                      trxId!,
                      style: RedesignTypography.labelButton(c.textPrimary),
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
      case RedesignPaymentStatus.active:
        return Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: c.surfaceHero,
                borderRadius: BorderRadius.circular(RedesignRadii.full),
              ),
              child: Text(
                '${planName.toUpperCase()} ACTIVE',
                style: RedesignTypography.labelOverline(c.accentSunshine),
              ),
            ),
            const SizedBox(height: RedesignSpacing.s12),
            Text(
              '$planName is on',
              textAlign: TextAlign.center,
              style: RedesignTypography.displayH2(c.textPrimary),
            ),
            const SizedBox(height: RedesignSpacing.s12),
            Text(
              'Unlimited daily drills, full ranked model tests, spaced review decks, and Ask Bhaiya step-by-step hints are unlocked.',
              textAlign: TextAlign.center,
              style: RedesignTypography.bodyRegular(c.textSecondary),
            ),
            const SizedBox(height: RedesignSpacing.s20),
            Container(
              padding: const EdgeInsets.all(RedesignSpacing.s16),
              decoration: BoxDecoration(
                color: c.successContainer,
                borderRadius: BorderRadius.circular(RedesignRadii.md),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _perkRow(c, 'All admission question banks unlocked'),
                  const SizedBox(height: RedesignSpacing.s8),
                  _perkRow(c, 'FSRS spaced-repetition mistake deck active'),
                  const SizedBox(height: RedesignSpacing.s8),
                  _perkRow(c, 'Live model tests with national rank'),
                ],
              ),
            ),
          ],
        );
      case RedesignPaymentStatus.failed:
        return Column(
          children: [
            Text(
              'Payment could not be completed',
              textAlign: TextAlign.center,
              style: RedesignTypography.displayH2(c.textPrimary),
            ),
            const SizedBox(height: RedesignSpacing.s12),
            Text(
              errorReason ??
                  'No money was charged, or your bank declined the attempt. You can retry SSLCommerz or switch to bKash/Nagad Send Money.',
              textAlign: TextAlign.center,
              style: RedesignTypography.bodyRegular(c.textSecondary),
            ),
          ],
        );
    }
  }

  Widget _perkRow(RedesignColors c, String label) {
    return Row(
      children: [
        Icon(Icons.check_circle_rounded, size: 18, color: c.successText),
        const SizedBox(width: RedesignSpacing.s8),
        Expanded(
          child: Text(
            label,
            style: RedesignTypography.bodyRegular(c.successText),
          ),
        ),
      ],
    );
  }

  Widget _buildActions(BuildContext context, RedesignColors c) {
    switch (status) {
      case RedesignPaymentStatus.confirming:
        return Column(
          children: [
            RedesignButton(
              label: 'Back to Today',
              onPressed: onPrimaryAction ?? () => Navigator.of(context).maybePop(),
            ),
            const SizedBox(height: RedesignSpacing.s12),
            RedesignButton(
              label: 'View billing history',
              variant: RedesignButtonVariant.secondary,
              onPressed: onSecondaryAction,
            ),
          ],
        );
      case RedesignPaymentStatus.active:
        return RedesignButton(
          label: 'Start practicing',
          onPressed: onPrimaryAction ?? () => Navigator.of(context).maybePop(),
        );
      case RedesignPaymentStatus.failed:
        return Column(
          children: [
            RedesignButton(
              label: 'Try again',
              onPressed: onPrimaryAction ?? () => Navigator.of(context).maybePop(),
            ),
            const SizedBox(height: RedesignSpacing.s12),
            RedesignButton(
              label: 'Pay with bKash / Nagad Send Money',
              variant: RedesignButtonVariant.secondary,
              onPressed: onSecondaryAction,
            ),
          ],
        );
    }
  }
}

/// Figma P14 — Billing · plan and history (wired to GET /api/v2/billing/me & POST /api/v2/billing/cancel).
class RedesignBillingHistoryScreen extends StatefulWidget {
  final V2RedesignRepository? repository;
  final VoidCallback? onUpgradeTap;

  const RedesignBillingHistoryScreen({
    super.key,
    this.repository,
    this.onUpgradeTap,
  });

  @override
  State<RedesignBillingHistoryScreen> createState() =>
      _RedesignBillingHistoryScreenState();
}

class _RedesignBillingHistoryScreenState
    extends State<RedesignBillingHistoryScreen> {
  late final V2RedesignRepository _repo;
  BillingSummary? _summary;
  bool _loading = true;
  bool _cancelling = false;
  String? _statusBanner;

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? V2RedesignRepository();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final summary = await _repo.fetchBillingSummary();
    if (!mounted) return;
    setState(() {
      _summary = summary;
      _loading = false;
    });
  }

  Future<void> _confirmCancel() async {
    final c = RedesignColors.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: c.surfaceCard,
        title: Text(
          'Cancel subscription?',
          style: RedesignTypography.displayH3(c.textPrimary),
        ),
        content: Text(
          'You will keep Pro access until the end of your current period, and no future charges will be made.',
          style: RedesignTypography.bodyRegular(c.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text('Keep Pro', style: TextStyle(color: c.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              'Cancel plan',
              style: TextStyle(color: c.errorText, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    setState(() => _cancelling = true);
    final ok = await _repo.cancelSubscription();
    if (!mounted) return;
    setState(() {
      _cancelling = false;
      _statusBanner = ok
          ? 'Your subscription has been cancelled. Access remains until the current period ends.'
          : 'Could not cancel right now. Please try again.';
    });
    if (ok) {
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final summary = _summary;

    return Scaffold(
      backgroundColor: c.bgPage,
      appBar: AppBar(
        backgroundColor: c.bgPage,
        elevation: 0,
        title: Text(
          'Billing & history',
          style: RedesignTypography.displayH3(c.textPrimary),
        ),
      ),
      body: PageWidth(child: SafeArea(
        child: _loading
            ? const PrepPageSkeleton()
            : RefreshIndicator(
                color: c.actionPrimary,
                onRefresh: _load,
                child: ListView(
                  padding: const EdgeInsets.all(RedesignSpacing.s20),
                  children: [
                    if (_statusBanner != null) ...[
                      RedesignBanner(
                        message: _statusBanner!,
                        tone: RedesignBannerTone.success,
                      ),
                      const SizedBox(height: RedesignSpacing.s16),
                    ],
                    _buildPlanCard(c, summary!),
                    const SizedBox(height: RedesignSpacing.s24),
                    Text(
                      'PAYMENT HISTORY',
                      style: RedesignTypography.labelOverline(c.textMuted),
                    ),
                    const SizedBox(height: RedesignSpacing.s12),
                    if (summary.payments.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(RedesignSpacing.s20),
                        decoration: BoxDecoration(
                          color: c.bgSubtle,
                          borderRadius: BorderRadius.circular(RedesignRadii.md),
                          border: Border.all(color: c.borderDefault),
                        ),
                        child: Text(
                          'No payments yet. Receipts from SSLCommerz, bKash, and Nagad will appear here.',
                          style: RedesignTypography.bodyRegular(c.textSecondary),
                        ),
                      )
                    else
                      ...summary.payments.map((p) => _buildPaymentTile(c, p)),
                  ],
                ),
              ),
      )),
    );
  }

  Widget _buildPlanCard(RedesignColors c, BillingSummary summary) {
    return Container(
      padding: const EdgeInsets.all(RedesignSpacing.s20),
      decoration: BoxDecoration(
        color: summary.isActive ? c.surfaceHero : c.surfaceCard,
        borderRadius: BorderRadius.circular(RedesignRadii.lg),
        border: summary.isActive ? null : Border.all(color: c.borderDefault),
        boxShadow: RedesignShadows.raised,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'CURRENT PLAN',
                style: RedesignTypography.labelOverline(
                  summary.isActive ? c.accentSunshine : c.textMuted,
                ),
              ),
              const Prep404Logo(height: 22),
            ],
          ),
          const SizedBox(height: RedesignSpacing.s8),
          Text(
            summary.planName,
            style: RedesignTypography.displayH2(
              summary.isActive ? c.textOnDark : c.textPrimary,
            ),
          ),
          if (summary.endsAt != null && summary.endsAt!.isNotEmpty) ...[
            const SizedBox(height: RedesignSpacing.s4),
            Text(
              'Active until ${summary.endsAt}',
              style: RedesignTypography.bodyCaption(
                summary.isActive
                    ? c.textOnDark.withValues(alpha: 0.8)
                    : c.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: RedesignSpacing.s20),
          if (!summary.isActive)
            RedesignButton(
              label: 'Upgrade to Pro Season',
              onPressed: widget.onUpgradeTap,
            )
          else
            RedesignButton(
              label: 'Cancel subscription',
              loadingLabel: 'Cancelling…',
              isLoading: _cancelling,
              variant: RedesignButtonVariant.secondary,
              onPressed: _confirmCancel,
            ),
        ],
      ),
    );
  }

  Widget _buildPaymentTile(RedesignColors c, BillingPaymentRecord record) {
    final normalized = record.status.toLowerCase();
    final (badgeBg, badgeFg, label) = switch (normalized) {
      'verified' || 'paid' || 'succeeded' => (
          c.successContainer,
          c.successText,
          'Paid',
        ),
      'pending' || 'submitted' => (
          c.warningContainer,
          c.warningText,
          'Pending',
        ),
      _ => (c.errorContainer, c.errorText, 'Failed'),
    };

    return Container(
      margin: const EdgeInsets.only(bottom: RedesignSpacing.s12),
      padding: const EdgeInsets.all(RedesignSpacing.s16),
      decoration: BoxDecoration(
        color: c.surfaceCard,
        borderRadius: BorderRadius.circular(RedesignRadii.md),
        border: Border.all(color: c.borderDefault),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '৳${record.amountTaka} · ${record.planCode.replaceAll('_', ' ')}',
                  style: RedesignTypography.labelButton(c.textPrimary),
                ),
                const SizedBox(height: 4),
                Text(
                  '${record.provider.toUpperCase()} · ${record.createdAt}',
                  style: RedesignTypography.bodyCaption(c.textMuted),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(RedesignRadii.full),
            ),
            child: Text(
              label,
              style: RedesignTypography.bodyCaption(badgeFg),
            ),
          ),
        ],
      ),
    );
  }
}
