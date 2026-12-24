import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/repositories/billing_repository.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/services/cache_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/prep_skeleton.dart';
import 'subscription_screen.dart';
import '../../../../core/widgets/feature_gate.dart';
import '../../../../core/widgets/page_width.dart';

/// Server-Driven Upgrade Screen powered by `prep404-billing-service (:4047)` via API Gateway.
/// Redirects learners to the external web checkout portal (`/pay`) and auto-refreshes on return.
class UpgradeScreen extends StatefulWidget {
  const UpgradeScreen({super.key});

  @override
  State<UpgradeScreen> createState() => _UpgradeScreenState();
}

class _UpgradeScreenState extends State<UpgradeScreen> with WidgetsBindingObserver {
  final BillingRepository _billingRepo = BillingRepository();
  String _selectedBillingPeriod = 'season';
  bool _isLoading = true;
  bool _isLaunchingWeb = false;
  String _currentTier = 'free';
  String _currentPlanSlug = 'free';
  String _currentStatus = 'active';
  List<SubscriptionPlanModel> _plans = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _currentTier = CacheService().read<String>('user_subscription_tier') ?? 'free';
    _loadBillingState();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadBillingState();
    }
  }

  Future<void> _loadBillingState() async {
    setState(() => _isLoading = true);
    final plansFuture = _billingRepo.fetchPlans();
    final mySubFuture = _billingRepo.fetchMySubscription();

    final plans = await plansFuture;
    final mySub = await mySubFuture;
    if (!mounted) return;
    final availablePeriods = plans
        .where((p) => p.tier != 'free')
        .map((p) => p.billingPeriod)
        .toSet()
        .toList();
    setState(() {
      _plans = plans;
      if (availablePeriods.isNotEmpty &&
          !availablePeriods.contains(_selectedBillingPeriod)) {
        _selectedBillingPeriod = availablePeriods.first;
      }
      _currentTier = mySub.subscription.tier;
      _currentPlanSlug = mySub.subscription.planSlug;
      _currentStatus = mySub.subscription.status;
      _isLoading = false;
    });
  }

  List<String> get _availableBillingPeriods {
    final set = <String>{};
    for (final p in _plans) {
      if (p.tier != 'free' && p.billingPeriod.isNotEmpty) {
        set.add(p.billingPeriod);
      }
    }
    return set.toList();
  }

  List<SubscriptionPlanModel> get _visiblePlans {
    return _plans
        .where((p) =>
            p.tier != 'free' &&
            (_selectedBillingPeriod.isEmpty ||
                p.billingPeriod == _selectedBillingPeriod))
        .toList();
  }

  Future<void> _openWebCheckout(SubscriptionPlanModel plan) async {
    setState(() => _isLaunchingWeb = true);
    final base = AppConfig.payBaseUrl.replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse('$base/?plan=${Uri.encodeComponent(plan.slug)}');
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Please open $uri in your browser to complete upgrade.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open browser. Visit $uri')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLaunchingWeb = false);
    }
  }

  @override
  Widget build(BuildContext context) =>
      FeatureGate(feature: 'billingCheckout', builder: _page);

  Widget _page(BuildContext context) {
    final colors = context.colors;
    final periods = _availableBillingPeriods;
    final visiblePlans = _visiblePlans;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.surface,
        elevation: 0,
        title: Text(
          'Upgrade Prep404 Pass',
          style: TextStyle(
            color: colors.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh status',
            icon: Icon(Icons.refresh_rounded, color: colors.textPrimary, size: 20),
            onPressed: _loadBillingState,
          ),
          TextButton.icon(
            onPressed: () {
              if (GoRouter.maybeOf(context) != null) {
                context.push(AppRoutes.subscription);
              } else {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SubscriptionScreen()),
                );
              }
            },
            icon: const Icon(Icons.receipt_long, size: 18, color: Color(0xFFFF7A36)),
            label: const Text(
              'My Billing',
              style: TextStyle(
                color: Color(0xFFFF7A36),
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
      body: PageWidth(maxWidth: PageWidth.cards, child: _isLoading
          ? const PrepPageSkeleton()
          : visiblePlans.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.cloud_off_rounded,
                            size: 44, color: colors.textSecondary),
                        const SizedBox(height: 12),
                        Text(
                          'Subscription plans are currently unavailable.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: colors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        ElevatedButton.icon(
                          onPressed: _loadBillingState,
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_currentStatus == 'pending') ...[
                        Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF59E0B).withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: const Color(0xFFF59E0B).withValues(alpha: 0.45),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.hourglass_top_rounded,
                                  color: Color(0xFFF59E0B), size: 20),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Payment pending verification. Your pass will activate automatically once verified.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: colors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (periods.length > 1) ...[
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: colors.surfaceElevated,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: colors.border),
                          ),
                          child: Row(
                            children: periods.map((period) {
                              final isSelected = _selectedBillingPeriod == period;
                              return Expanded(
                                child: GestureDetector(
                                  onTap: () => setState(
                                      () => _selectedBillingPeriod = period),
                                  child: Container(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 10),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? const Color(0xFFFF7A36)
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      period.toUpperCase(),
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color: isSelected
                                            ? const Color(0xFF542747)
                                            : colors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                      ...visiblePlans.asMap().entries.map(
                            (entry) => Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: _buildPlanCard(
                                entry.value,
                                colors,
                                isHighlighted: entry.key == 0,
                              ),
                            ),
                          ),
                    ],
                  ),
                )),
    );
  }

  Widget _buildPlanCard(
    SubscriptionPlanModel plan,
    AppColors colors, {
    required bool isHighlighted,
  }) {
    final isCurrent = _currentStatus == 'active' &&
        (_currentPlanSlug == plan.slug ||
            (_currentTier == plan.tier && _currentTier != 'free'));
    final isPending = _currentStatus == 'pending' && _currentPlanSlug == plan.slug;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isHighlighted ? const Color(0xFFFF7A36) : colors.border,
          width: isHighlighted ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  plan.name,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: colors.textPrimary,
                  ),
                ),
              ),
              if (plan.badgeText != null && plan.badgeText!.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF7A36).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    plan.badgeText!,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFFF7A36),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            plan.tagline,
            style: TextStyle(fontSize: 12, color: colors.textSecondary),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '৳${plan.priceBdt}',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(width: 6),
              if (plan.originalPriceBdt != null &&
                  plan.originalPriceBdt! > plan.priceBdt)
                Text(
                  '৳${plan.originalPriceBdt}',
                  style: TextStyle(
                    fontSize: 14,
                    color: colors.textSecondary,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
              const SizedBox(width: 6),
              Text(
                '/ ${plan.billingPeriod}',
                style: TextStyle(fontSize: 12, color: colors.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...plan.features.map(
            (f) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    color: Color(0xFF10B981),
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      f,
                      style: TextStyle(fontSize: 13, color: colors.textPrimary),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          ElevatedButton(
            onPressed: isCurrent || _isLaunchingWeb
                ? null
                : () => _openWebCheckout(plan),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF7A36),
              foregroundColor: const Color(0xFF542747),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              isCurrent
                  ? 'Active Plan'
                  : isPending
                      ? 'Pending Verification · Open Web Portal'
                      : 'Upgrade via Web (${plan.name})',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
