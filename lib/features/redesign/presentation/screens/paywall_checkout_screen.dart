import 'package:flutter/material.dart';
import '../../../../core/repositories/v2_redesign_repository.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/redesign_components.dart';
import '../../../../core/widgets/page_width.dart';

class RedesignPlanOption {
  final String code;
  final String name;
  final int priceTaka;
  final String subtitle;
  final String? badge;

  const RedesignPlanOption({
    required this.code,
    required this.name,
    required this.priceTaka,
    required this.subtitle,
    this.badge,
  });
}

/// P02 Pro plans + P03–P08 Coupon bottom sheet + P09 Checkout + P10 Send money TrxID.
class RedesignPaywallScreen extends StatefulWidget {
  final V2RedesignRepository? repository;

  const RedesignPaywallScreen({super.key, this.repository});

  @override
  State<RedesignPaywallScreen> createState() => _RedesignPaywallScreenState();
}

class _RedesignPaywallScreenState extends State<RedesignPaywallScreen> {
  static const _plans = [
    RedesignPlanOption(
      code: 'pro_season',
      name: 'Pro Season',
      priceTaka: 499,
      subtitle: 'Until exam day, 15 Mar 2027. One payment.',
      badge: 'Best for this exam',
    ),
    RedesignPlanOption(
      code: 'pro_monthly',
      name: 'Pro Monthly',
      priceTaka: 199,
      subtitle: '30 days. One payment, nothing renews.',
    ),
  ];

  late final V2RedesignRepository _repo =
      widget.repository ?? V2RedesignRepository();
  int _selectedPlanIdx = 0;
  CouponCheckResult? _appliedCoupon;

  RedesignPlanOption get _plan => _plans[_selectedPlanIdx];
  int get _payableTaka {
    if (_appliedCoupon != null &&
        _appliedCoupon!.status == CouponCheckStatus.applied) {
      return (_plan.priceTaka - _appliedCoupon!.discountTaka)
          .clamp(1, _plan.priceTaka);
    }
    return _plan.priceTaka;
  }

  Future<void> _openCouponSheet() async {
    final result = await showModalBottomSheet<CouponCheckResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CouponBottomSheet(
        planCode: _plan.code,
        planName: _plan.name,
        repository: _repo,
      ),
    );
    if (!mounted) return;
    if (result != null && result.status == CouponCheckStatus.applied) {
      setState(() => _appliedCoupon = result);
    }
  }

  void _openCheckout() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RedesignCheckoutScreen(
          plan: _plan,
          coupon: _appliedCoupon,
          payableTaka: _payableTaka,
          repository: _repo,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    return Scaffold(
      backgroundColor: c.bgPage,
      appBar: const RedesignAppBar(title: 'Pro plans'),
      body: PageWidth(child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(RedesignSpacing.s20),
              children: [
                Text(
                  'Keep practising with Pro',
                  style: RedesignTypography.displayH2(c.textPrimary),
                ),
                const SizedBox(height: RedesignSpacing.s8),
                Text(
                  'Unlimited questions, mock tests, review and Bhaiya until your exam.',
                  style: RedesignTypography.bodyRegular(c.textSecondary),
                ),
                const SizedBox(height: RedesignSpacing.s20),
                ...List.generate(_plans.length, (i) {
                  final p = _plans[i];
                  final selected = i == _selectedPlanIdx;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: RedesignSpacing.s12),
                    child: InkWell(
                      onTap: () => setState(() {
                        _selectedPlanIdx = i;
                        _appliedCoupon = null;
                      }),
                      borderRadius: BorderRadius.circular(RedesignRadii.lg),
                      child: Container(
                        padding: const EdgeInsets.all(RedesignSpacing.s20),
                        decoration: BoxDecoration(
                          color: selected ? c.surfacePlumSoft : c.surfaceCard,
                          borderRadius: BorderRadius.circular(RedesignRadii.lg),
                          border: Border.all(
                            color: selected ? c.borderFocus : c.borderDefault,
                            width: selected ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    p.name,
                                    style: RedesignTypography.displayH3(
                                        c.textPrimary),
                                  ),
                                ),
                                Text(
                                  '৳${p.priceTaka}',
                                  style: RedesignTypography.displayH3(
                                      c.textPrimary),
                                ),
                              ],
                            ),
                            const SizedBox(height: RedesignSpacing.s4),
                            Text(
                              p.subtitle,
                              style: RedesignTypography.bodyRegular(
                                  c.textSecondary),
                            ),
                            if (p.badge != null) ...[
                              const SizedBox(height: RedesignSpacing.s8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: RedesignSpacing.s8,
                                  vertical: RedesignSpacing.s4,
                                ),
                                decoration: BoxDecoration(
                                  color: c.surfacePrimarySoft,
                                  borderRadius:
                                      BorderRadius.circular(RedesignRadii.full),
                                ),
                                child: Text(
                                  p.badge!,
                                  style: RedesignTypography.bodyCaption(
                                      c.textLink),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: RedesignSpacing.s8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: _openCouponSheet,
                    child: Text(
                      _appliedCoupon != null
                          ? 'Coupon ${_appliedCoupon!.code} applied (−৳${_appliedCoupon!.discountTaka})'
                          : 'Have a coupon code?',
                      style: RedesignTypography.labelButton(c.textLink),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(RedesignSpacing.s20),
              child: Column(
                children: [
                  RedesignButton(
                    label: 'Continue with ${_plan.name} · ৳$_payableTaka',
                    onPressed: _openCheckout,
                  ),
                  const SizedBox(height: RedesignSpacing.s8),
                  RedesignButton(
                    label: 'Not now',
                    variant: RedesignButtonVariant.ghost,
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                ],
              ),
            ),
          ),
        ],
      )),
    );
  }
}

/// P03–P08 Coupon bottom sheet (empty, checking, not found, expired, wrong plan, applied).
class CouponBottomSheet extends StatefulWidget {
  final String planCode;
  final String planName;
  final V2RedesignRepository repository;

  const CouponBottomSheet({
    super.key,
    required this.planCode,
    required this.planName,
    required this.repository,
  });

  @override
  State<CouponBottomSheet> createState() => _CouponBottomSheetState();
}

class _CouponBottomSheetState extends State<CouponBottomSheet> {
  final TextEditingController _controller = TextEditingController();
  bool _checking = false;
  CouponCheckResult? _result;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _apply() async {
    if (_checking) return;
    setState(() {
      _checking = true;
      _result = null;
    });
    final res = await widget.repository.checkCoupon(
      code: _controller.text,
      planCode: widget.planCode,
    );
    if (!mounted) return;
    setState(() {
      _checking = false;
      _result = res;
    });
    if (res.status == CouponCheckStatus.applied) {
      Navigator.of(context).pop(res);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    return Container(
      padding: EdgeInsets.only(
        left: RedesignSpacing.s20,
        right: RedesignSpacing.s20,
        top: RedesignSpacing.s20,
        bottom: MediaQuery.of(context).viewInsets.bottom + RedesignSpacing.s24,
      ),
      decoration: BoxDecoration(
        color: c.surfaceCard,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(RedesignRadii.lg),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Add a coupon code',
            style: RedesignTypography.displayH3(c.textPrimary),
          ),
          const SizedBox(height: RedesignSpacing.s4),
          Text(
            'Applies to ${widget.planName}. The discount shows before you pay.',
            style: RedesignTypography.bodyRegular(c.textSecondary),
          ),
          const SizedBox(height: RedesignSpacing.s16),
          TextField(
            controller: _controller,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              hintText: 'e.g. BHAIYA50',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(RedesignRadii.md),
              ),
            ),
          ),
          if (_result != null && _result!.status != CouponCheckStatus.applied) ...[
            const SizedBox(height: RedesignSpacing.s12),
            Text(
              _result!.message,
              style: RedesignTypography.bodyRegular(c.errorText),
            ),
          ],
          const SizedBox(height: RedesignSpacing.s16),
          RedesignButton(
            label: 'Apply code',
            loadingLabel: 'Checking…',
            isLoading: _checking,
            onPressed: _apply,
          ),
        ],
      ),
    );
  }
}

/// P09 Checkout + P10 Send money TrxID (aligned with prep404-core-v2 billing).
class RedesignCheckoutScreen extends StatefulWidget {
  final RedesignPlanOption plan;
  final CouponCheckResult? coupon;
  final int payableTaka;
  final V2RedesignRepository repository;

  const RedesignCheckoutScreen({
    super.key,
    required this.plan,
    this.coupon,
    required this.payableTaka,
    required this.repository,
  });

  @override
  State<RedesignCheckoutScreen> createState() => _RedesignCheckoutScreenState();
}

class _RedesignCheckoutScreenState extends State<RedesignCheckoutScreen> {
  final TextEditingController _trxController = TextEditingController();
  String _method = 'manual';
  String _wallet = 'bkash';
  bool _submitting = false;
  String? _statusMessage;

  @override
  void dispose() {
    _trxController.dispose();
    super.dispose();
  }

  Future<void> _submitPayment() async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _statusMessage = null;
    });

    final started = await widget.repository.startCheckout(
      planCode: widget.plan.code,
      provider: _method,
      wallet: _method == 'manual' ? _wallet : null,
      couponCode: widget.coupon?.code,
    );

    if (!mounted) return;
    if (started == null) {
      setState(() {
        _submitting = false;
        _statusMessage = 'Could not start checkout right now. Please try again.';
      });
      return;
    }

    if (_method == 'manual' && _trxController.text.trim().isNotEmpty) {
      final status = await widget.repository.submitManualTrxId(
        paymentId: started.paymentId,
        txnId: _trxController.text,
      );
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _statusMessage = status == null
            ? 'Could not submit your TrxID right now. Please try again.'
            : status == 'succeeded'
                ? 'Pro is now active!'
                : 'TrxID submitted. Auto-matching by SMS or checking within 30 min.';
      });
      return;
    }

    setState(() {
      _submitting = false;
      _statusMessage = 'Checkout started (ref ${started.paymentId}).';
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final trxValid = RegExp(r'^[A-Za-z0-9]{6,30}$')
        .hasMatch(_trxController.text.trim());

    return Scaffold(
      backgroundColor: c.bgPage,
      appBar: const RedesignAppBar(title: 'Checkout'),
      body: PageWidth(child: ListView(
        padding: const EdgeInsets.all(RedesignSpacing.s20),
        children: [
          // Summary card
          Container(
            padding: const EdgeInsets.all(RedesignSpacing.s20),
            decoration: BoxDecoration(
              color: c.surfaceCard,
              borderRadius: BorderRadius.circular(RedesignRadii.lg),
              border: Border.all(color: c.borderDefault),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.plan.name,
                  style: RedesignTypography.labelButton(c.textPrimary),
                ),
                const SizedBox(height: RedesignSpacing.s12),
                Divider(height: 1, color: c.borderDefault),
                const SizedBox(height: RedesignSpacing.s12),
                _PriceRow(label: 'Plan price', value: '৳${widget.plan.priceTaka}'),
                if (widget.coupon != null) ...[
                  const SizedBox(height: RedesignSpacing.s8),
                  _PriceRow(
                    label: 'Coupon ${widget.coupon!.code}',
                    value: '− ৳${widget.coupon!.discountTaka}',
                    valueColor: c.successText,
                  ),
                ],
                const SizedBox(height: RedesignSpacing.s8),
                const _PriceRow(label: 'Payment fee', value: '৳0'),
                const SizedBox(height: RedesignSpacing.s12),
                Divider(height: 1, color: c.borderDefault),
                const SizedBox(height: RedesignSpacing.s12),
                _PriceRow(
                  label: 'You pay',
                  value: '৳${widget.payableTaka}',
                  isTotal: true,
                ),
              ],
            ),
          ),

          const SizedBox(height: RedesignSpacing.s20),
          Text(
            'How would you like to pay?',
            style: RedesignTypography.labelButton(c.textPrimary),
          ),
          const SizedBox(height: RedesignSpacing.s12),

          // SSLCommerz online option
          _MethodTile(
            title: 'Pay online',
            subtitle:
                'Pay via SSLCommerz (bKash, Nagad, or card). Pro turns on right away.',
            selected: _method == 'sslcommerz',
            onTap: () => setState(() => _method = 'sslcommerz'),
          ),
          const SizedBox(height: RedesignSpacing.s12),

          // Manual Send money option (SMS auto-match)
          _MethodTile(
            title: 'Send money',
            subtitle:
                'From your bKash or Nagad personal account. Auto-matched by SMS, or checked within 30 min.',
            selected: _method == 'manual',
            onTap: () => setState(() => _method = 'manual'),
          ),

          if (_method == 'manual') ...[
            const SizedBox(height: RedesignSpacing.s16),
            Row(
              children: [
                ChoiceChip(
                  label: const Text('bKash'),
                  selected: _wallet == 'bkash',
                  onSelected: (_) => setState(() => _wallet = 'bkash'),
                ),
                const SizedBox(width: RedesignSpacing.s8),
                ChoiceChip(
                  label: const Text('Nagad'),
                  selected: _wallet == 'nagad',
                  onSelected: (_) => setState(() => _wallet = 'nagad'),
                ),
              ],
            ),
            const SizedBox(height: RedesignSpacing.s12),
            TextField(
              controller: _trxController,
              onChanged: (_) => setState(() {}),
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                labelText: 'Transaction ID (TrxID)',
                helperText:
                    '6–30 letters and numbers (TrxID from your bKash or Nagad SMS)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(RedesignRadii.md),
                ),
              ),
            ),
          ],

          if (_statusMessage != null) ...[
            const SizedBox(height: RedesignSpacing.s16),
            RedesignBanner(
              message: _statusMessage!,
              tone: RedesignBannerTone.success,
            ),
          ],

          const SizedBox(height: RedesignSpacing.s20),
          RedesignButton(
            label: _method == 'manual'
                ? 'Submit TrxID · ৳${widget.payableTaka}'
                : 'Continue to SSLCommerz · ৳${widget.payableTaka}',
            loadingLabel: 'Processing…',
            isLoading: _submitting,
            onPressed: (_method == 'manual' && !trxValid) ? null : _submitPayment,
          ),
        ],
      )),
    );
  }
}

class _PriceRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool isTotal;

  const _PriceRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.isTotal = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: isTotal
                ? RedesignTypography.labelButton(c.textPrimary)
                : RedesignTypography.bodyRegular(c.textSecondary),
          ),
        ),
        Text(
          value,
          style: isTotal
              ? RedesignTypography.displayH3(valueColor ?? c.textPrimary)
              : RedesignTypography.labelButton(valueColor ?? c.textPrimary),
        ),
      ],
    );
  }
}

class _MethodTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _MethodTile({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(RedesignRadii.md),
      child: Container(
        padding: const EdgeInsets.all(RedesignSpacing.s16),
        decoration: BoxDecoration(
          color: selected ? c.surfacePlumSoft : c.surfaceCard,
          borderRadius: BorderRadius.circular(RedesignRadii.md),
          border: Border.all(
            color: selected ? c.borderFocus : c.borderDefault,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              color: selected ? c.borderFocus : c.borderStrong,
            ),
            const SizedBox(width: RedesignSpacing.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: RedesignTypography.labelButton(c.textPrimary)),
                  const SizedBox(height: RedesignSpacing.s4),
                  Text(subtitle,
                      style: RedesignTypography.bodyCaption(c.textSecondary)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
