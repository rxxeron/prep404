import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/repositories/billing_repository.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/prep_skeleton.dart';
import 'upgrade_screen.dart';
import '../../../../core/widgets/page_width.dart';

/// Server-Driven Subscription & Billing History Screen powered by `prep404-billing-service (:4047)`
/// via the API Gateway (`:4040`). Zero hardcoded local receipts.
class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key});

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen>
    with WidgetsBindingObserver {
  final BillingRepository _billingRepo = BillingRepository();
  bool _isLoading = true;
  UserSubscriptionModel _subscription = const UserSubscriptionModel();
  List<PaymentTransactionModel> _transactions = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadSubscriptionData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadSubscriptionData();
    }
  }

  Future<void> _loadSubscriptionData() async {
    setState(() => _isLoading = true);
    final res = await _billingRepo.fetchMySubscription();
    if (!mounted) return;
    setState(() {
      _subscription = res.subscription;
      _transactions = res.transactions;
      _isLoading = false;
    });
  }

  void _showCancelConfirmation() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.colors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Cancel Subscription?',
          style: TextStyle(
            color: context.colors.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        content: Text(
          'Cancelling will revert your account to the Free Starter Plan.',
          style: TextStyle(
            color: context.colors.textSecondary,
            fontSize: 13.5,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Keep My Subscription'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final ok = await _billingRepo.cancelSubscription();
              if (!mounted) return;
              await _loadSubscriptionData();
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    ok
                        ? 'Subscription cancelled. Reverted to Free Starter Plan.'
                        : 'Could not cancel subscription right now. Please try again.',
                  ),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
            ),
            child: const Text('Confirm Cancellation'),
          ),
        ],
      ),
    );
  }

  void _showReceiptDialog(PaymentTransactionModel trx) {
    final colors = context.colors;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: [
            const Icon(Icons.receipt_long, color: Color(0xFFFF7A36), size: 22),
            const SizedBox(width: 8),
            Text(
              'Payment Receipt',
              style: TextStyle(
                color: colors.textPrimary,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildReceiptRow('Invoice #', trx.invoiceNumber, colors),
            _buildReceiptRow('Plan', trx.planName, colors),
            _buildReceiptRow('Amount Paid', '৳${trx.amountBdt}.00', colors),
            _buildReceiptRow('Payment Via', trx.paymentMethod, colors),
            if (trx.providerTrxId != null && trx.providerTrxId!.isNotEmpty)
              _buildReceiptRow('Transaction ID', trx.providerTrxId!, colors),
            _buildReceiptRow(
              'Payment Date',
              trx.createdAt.isNotEmpty ? trx.createdAt.split('T').first : '-',
              colors,
            ),
            _buildReceiptRow(
              'Status',
              trx.status.toUpperCase(),
              colors,
              isStatus: true,
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF7A36),
              foregroundColor: Colors.white,
            ),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildReceiptRow(
    String label,
    String value,
    AppColors colors, {
    bool isStatus = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: colors.textSecondary, fontSize: 13)),
          Text(
            value,
            style: TextStyle(
              color: isStatus ? const Color(0xFF10B981) : colors.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isPro = _subscription.isProOrElite;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.surface,
        elevation: 0,
        title: Text(
          'Subscription & Billing',
          style: TextStyle(
            color: colors.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh_rounded, color: colors.textPrimary),
            onPressed: _loadSubscriptionData,
          ),
        ],
      ),
      body: PageWidth(child: _isLoading
          ? const PrepPageSkeleton()
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isPro ? const Color(0xFFFF7A36) : colors.border,
                        width: isPro ? 2 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _subscription.planName,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: colors.textPrimary,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: isPro
                                    ? const Color(0xFF10B981).withValues(alpha: 0.15)
                                    : _subscription.status == 'pending'
                                        ? const Color(0xFFF59E0B).withValues(alpha: 0.18)
                                        : colors.surfaceElevated,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                _subscription.status.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: isPro
                                      ? const Color(0xFF10B981)
                                      : _subscription.status == 'pending'
                                          ? const Color(0xFFF59E0B)
                                          : colors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          isPro
                              ? '৳${_subscription.amountPaidBdt} • Paid via ${_subscription.paymentMethod}'
                              : _subscription.status == 'pending'
                                  ? 'Payment submitted via ${_subscription.paymentMethod} • Pending verification'
                                  : 'Free Tier • Upgrade anytime to unlock full exam & AI features',
                          style: TextStyle(fontSize: 13.5, color: colors.textSecondary),
                        ),
                        if (_subscription.expiresAt != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Valid until: ${_subscription.expiresAt!.split('T').first}',
                            style: TextStyle(
                              fontSize: 13,
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () {
                                  if (GoRouter.maybeOf(context) != null) {
                                    context.push(AppRoutes.upgrade);
                                  } else {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => const UpgradeScreen(),
                                      ),
                                    );
                                  }
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFFF7A36),
                                  foregroundColor: const Color(0xFF542747),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: Text(
                                  isPro ? 'Change Plan' : 'Upgrade to Pro / Elite',
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                            if (isPro) ...[
                              const SizedBox(width: 12),
                              OutlinedButton(
                                onPressed: _showCancelConfirmation,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFFEF4444),
                                  side: const BorderSide(color: Color(0xFFEF4444)),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: const Text('Cancel'),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'PAYMENT & INVOICE HISTORY',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: colors.textSecondary,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_transactions.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: colors.border),
                      ),
                      child: Text(
                        'No payment transactions recorded on this account yet.',
                        style: TextStyle(color: colors.textSecondary, fontSize: 13.5),
                      ),
                    )
                  else
                    ..._transactions.map(
                      (trx) => Card(
                        color: colors.surface,
                        margin: const EdgeInsets.only(bottom: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(color: colors.border),
                        ),
                        child: ListTile(
                          onTap: () => _showReceiptDialog(trx),
                          leading: const Icon(
                            Icons.receipt_long_rounded,
                            color: Color(0xFFFF7A36),
                          ),
                          title: Text(
                            '${trx.planName} • ৳${trx.amountBdt}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14.5,
                              color: colors.textPrimary,
                            ),
                          ),
                          subtitle: Text(
                            '${trx.invoiceNumber} • ${trx.paymentMethod} • ${trx.createdAt.split('T').first}',
                            style: TextStyle(
                              fontSize: 13,
                              color: colors.textSecondary,
                            ),
                          ),
                          trailing: Text(
                            trx.status.toUpperCase(),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF10B981),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            )),
    );
  }
}
