import 'dart:convert';
import '../network/resilient_api_client.dart';
import '../services/cache_service.dart';
import '../services/supabase_service.dart';

/// The server sends money in paisa, and Postgres bigints arrive as strings.
int? _paisaToBdt(dynamic paisa) {
  final n = paisa is num ? paisa : num.tryParse(paisa?.toString() ?? '');
  return n == null ? null : (n / 100).round();
}

int? _asInt(dynamic v) =>
    v is num ? v.toInt() : num.tryParse(v?.toString() ?? '')?.toInt();

String _tierForPlanCode(String code) {
  if (code.contains('elite')) return 'elite';
  return code.isEmpty || code == 'free' ? 'free' : 'pro';
}

String _periodLabel(int days) {
  if (days <= 0) return 'forever';
  if (days <= 7) return 'weekly';
  if (days <= 31) return 'monthly';
  return days >= 360 ? 'yearly' : 'season';
}

const _featureLabels = {
  'ai_tutor': 'AI tutor: Prep404 Bhaiya',
  'unlimited_mocks': 'Unlimited model tests',
  'omr_packs': 'Printable OMR packs',
  'mistake_vault': 'Mistake Vault',
  'mentor_priority': 'Priority mentor answers',
};

/// Turns a server feature code into words; text that isn't a code is kept.
String _featureLabel(String code) {
  final known = _featureLabels[code];
  if (known != null) return known;
  if (code.contains(' ') || code.isEmpty) return code;
  final words = code.replaceAll('_', ' ');
  return words[0].toUpperCase() + words.substring(1);
}

class SubscriptionPlanModel {
  final String slug;
  final String tier;
  final String name;
  final String tagline;
  final int priceBdt;
  final int? originalPriceBdt;
  final String billingPeriod;
  final int durationDays;
  final String? badgeText;
  final List<String> features;
  final Map<String, dynamic> entitlements;
  final int sortOrder;

  const SubscriptionPlanModel({
    required this.slug,
    required this.tier,
    required this.name,
    this.tagline = '',
    required this.priceBdt,
    this.originalPriceBdt,
    required this.billingPeriod,
    this.durationDays = 30,
    this.badgeText,
    this.features = const [],
    this.entitlements = const {},
    this.sortOrder = 100,
  });

  factory SubscriptionPlanModel.fromJson(Map<String, dynamic> json) {
    final rawFeatures = json['features'];
    final parsedFeatures = rawFeatures is List
        ? rawFeatures.map((e) => _featureLabel(e.toString())).toList()
        : <String>[];
    final rawEnt = json['entitlements'];
    final slug = (json['slug'] ?? json['code'] ?? 'free').toString();
    final days = _asInt(
            json['durationDays'] ?? json['duration_days'] ?? json['period_days']) ??
        30;
    return SubscriptionPlanModel(
      slug: slug,
      tier: json['tier']?.toString() ?? _tierForPlanCode(slug),
      name: json['name']?.toString() ?? 'Plan',
      tagline: (json['tagline'] ?? json['description'] ?? '').toString(),
      priceBdt: _asInt(json['priceBdt'] ?? json['price_bdt']) ??
          _paisaToBdt(json['price_paisa']) ??
          0,
      originalPriceBdt:
          _asInt(json['originalPriceBdt'] ?? json['original_price_bdt']),
      billingPeriod:
          (json['billingPeriod'] ?? json['billing_period'])?.toString() ??
              _periodLabel(days),
      durationDays: days,
      badgeText: json['badgeText']?.toString() ?? json['badge_text']?.toString(),
      features: parsedFeatures,
      entitlements:
          rawEnt is Map ? Map<String, dynamic>.from(rawEnt) : const {},
      sortOrder: (json['sortOrder'] ?? json['sort_order'] as num?)?.toInt() ?? 100,
    );
  }
}

class UserSubscriptionModel {
  final String? id;
  final String planSlug;
  final String tier;
  final String planName;
  final String tagline;
  final String status;
  final String paymentMethod;
  final int amountPaidBdt;
  final int priceBdt;
  final String billingPeriod;
  final String startedAt;
  final String? expiresAt;
  final bool autoRenew;
  final List<String> features;
  final Map<String, dynamic> entitlements;

  const UserSubscriptionModel({
    this.id,
    this.planSlug = 'free',
    this.tier = 'free',
    this.planName = 'Free Starter Plan',
    this.tagline = '',
    this.status = 'active',
    this.paymentMethod = 'Free',
    this.amountPaidBdt = 0,
    this.priceBdt = 0,
    this.billingPeriod = 'forever',
    this.startedAt = '',
    this.expiresAt,
    this.autoRenew = false,
    this.features = const [],
    this.entitlements = const {},
  });

  bool get isProOrElite => tier != 'free' && status == 'active';

  factory UserSubscriptionModel.fromJson(Map<String, dynamic> json) {
    final rawFeatures = json['features'];
    final rawEnt = json['entitlements'];
    return UserSubscriptionModel(
      id: json['id']?.toString(),
      planSlug: json['planSlug']?.toString() ?? 'free',
      tier: json['tier']?.toString() ?? 'free',
      planName: json['planName']?.toString() ?? 'Free Starter Plan',
      tagline: json['tagline']?.toString() ?? '',
      status: json['status']?.toString() ?? 'active',
      paymentMethod: json['paymentMethod']?.toString() ?? 'Free',
      amountPaidBdt: (json['amountPaidBdt'] as num?)?.toInt() ?? 0,
      priceBdt: (json['priceBdt'] as num?)?.toInt() ?? 0,
      billingPeriod: json['billingPeriod']?.toString() ?? 'forever',
      startedAt: json['startedAt']?.toString() ?? '',
      expiresAt: json['expiresAt']?.toString(),
      autoRenew: json['autoRenew'] == true,
      features: rawFeatures is List
          ? rawFeatures.map((e) => e.toString()).toList()
          : const [],
      entitlements:
          rawEnt is Map ? Map<String, dynamic>.from(rawEnt) : const {},
    );
  }
}

class PaymentTransactionModel {
  final String id;
  final String invoiceNumber;
  final String planSlug;
  final String planName;
  final int amountBdt;
  final String paymentMethod;
  final String? payerAccount;
  final String? providerTrxId;
  final String status;
  final String createdAt;

  const PaymentTransactionModel({
    required this.id,
    required this.invoiceNumber,
    required this.planSlug,
    required this.planName,
    required this.amountBdt,
    required this.paymentMethod,
    this.payerAccount,
    this.providerTrxId,
    required this.status,
    required this.createdAt,
  });

  factory PaymentTransactionModel.fromJson(Map<String, dynamic> json) {
    final id = json['id']?.toString() ?? '';
    final planSlug =
        (json['planSlug'] ?? json['plan_code'] ?? 'pro_season').toString();
    return PaymentTransactionModel(
      id: id,
      invoiceNumber: json['invoiceNumber']?.toString() ??
          (id.isEmpty ? 'INV-0000' : 'INV-${id.split('-').first.toUpperCase()}'),
      planSlug: planSlug,
      planName: (json['planName'] ?? json['plan_name'])?.toString() ??
          (json['plan_code'] == null ? 'Prep404 Pass' : _featureLabel(planSlug)),
      amountBdt:
          _asInt(json['amountBdt']) ?? _paisaToBdt(json['amount_paisa']) ?? 0,
      paymentMethod:
          (json['paymentMethod'] ?? json['wallet'] ?? json['provider'] ?? 'bKash')
              .toString(),
      payerAccount: json['payerAccount']?.toString(),
      providerTrxId: json['providerTrxId']?.toString(),
      status: json['status']?.toString() ?? 'pending',
      createdAt: (json['createdAt'] ?? json['created_at'] ?? '').toString(),
    );
  }
}

/// Repository connecting Flutter Upgrade & Subscription screens to `prep404-billing-service (:4047)`
/// via the API Gateway (`:4040`).
class BillingRepository {
  static final BillingRepository _instance = BillingRepository._internal();
  factory BillingRepository() => _instance;
  BillingRepository._internal();

  static const String _plansCacheKey = 'billing_plans_cache_v1';
  static const String _mySubCacheKey = 'billing_my_sub_cache_v1';
  final CacheService _cache = CacheService();

  Map<String, String> get _authHeaders {
    final token = SupabaseService().currentAccessToken;
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<List<SubscriptionPlanModel>> fetchPlans({bool forceRefresh = false}) async {
    try {
      final res = await ResilientApiClient().getWithFallback(
        '/api/v2/billing/plans',
        headers: _authHeaders,
      );
      if (res != null && res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic> && decoded['plans'] is List) {
          _cache.write(_plansCacheKey, res.body);
          return (decoded['plans'] as List)
              .whereType<Map>()
              .map((p) => SubscriptionPlanModel.fromJson(Map<String, dynamic>.from(p)))
              .toList();
        }
      }
    } catch (_) {}

    final cached = _cache.read<String>(_plansCacheKey);
    if (cached != null) {
      try {
        final decoded = jsonDecode(cached);
        if (decoded is Map<String, dynamic> && decoded['plans'] is List) {
          return (decoded['plans'] as List)
              .whereType<Map>()
              .map((p) => SubscriptionPlanModel.fromJson(Map<String, dynamic>.from(p)))
              .toList();
        }
      } catch (_) {}
    }
    return const [];
  }

  Future<({UserSubscriptionModel subscription, List<PaymentTransactionModel> transactions})>
      fetchMySubscription() async {
    try {
      final res = await ResilientApiClient().getWithFallback(
        '/api/v2/billing/me',
        headers: _authHeaders,
      );
      if (res != null && res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic>) {
          _cache.write(_mySubCacheKey, res.body);
          final sub = _parseSubscriptionFromBillingPayload(decoded);
          final rawList = (decoded['transactions'] as List?) ?? (decoded['payments'] as List?) ?? const [];
          final trxs = rawList
              .whereType<Map>()
              .map((t) => PaymentTransactionModel.fromJson(Map<String, dynamic>.from(t)))
              .toList();
          _cache.write('user_subscription_tier', sub.tier);
          return (subscription: sub, transactions: trxs);
        }
      }
    } catch (_) {}

    final cached = _cache.read<String>(_mySubCacheKey);
    if (cached != null) {
      try {
        final decoded = jsonDecode(cached);
        if (decoded is Map<String, dynamic>) {
          final sub = _parseSubscriptionFromBillingPayload(decoded);
          final rawList = (decoded['transactions'] as List?) ?? (decoded['payments'] as List?) ?? const [];
          final trxs = rawList
              .whereType<Map>()
              .map((t) => PaymentTransactionModel.fromJson(Map<String, dynamic>.from(t)))
              .toList();
          return (subscription: sub, transactions: trxs);
        }
      } catch (_) {}
    }

    return (
      subscription: const UserSubscriptionModel(),
      transactions: const <PaymentTransactionModel>[],
    );
  }

  Future<({UserSubscriptionModel subscription, PaymentTransactionModel transaction})>
      initiateCheckout({
    required String planSlug,
    required String paymentMethod,
    required String payerAccount,
    String? providerTrxId,
  }) async {
    final lower = paymentMethod.trim().toLowerCase();
    final isManualWallet = lower == 'bkash' || lower == 'nagad' || lower == 'rocket';
    final provider = isManualWallet ? 'manual' : lower;
    final res = await ResilientApiClient().postWithFallback(
      '/api/v2/billing/checkout',
      headers: _authHeaders,
      body: jsonEncode({
        'planCode': planSlug,
        'provider': provider,
        if (isManualWallet) 'wallet': lower,
        if (isManualWallet && payerAccount.trim().isNotEmpty)
          'phone': payerAccount.trim(),
        if (providerTrxId != null && providerTrxId.isNotEmpty)
          'txnId': providerTrxId.trim().toUpperCase(),
      }),
    );

    if (res == null) {
      throw StateError('Unable to reach billing server. Please check your connection.');
    }
    final decoded = jsonDecode(res.body);
    if (res.statusCode < 200 || res.statusCode >= 300 || decoded is! Map<String, dynamic>) {
      final errMsg = (decoded is Map ? decoded['error']?.toString() : null) ??
          'Checkout failed (${res.statusCode}).';
      throw StateError(errMsg);
    }

    final sub = UserSubscriptionModel.fromJson(
      Map<String, dynamic>.from(decoded['subscription'] as Map? ?? const {}),
    );
    final trx = PaymentTransactionModel.fromJson(
      Map<String, dynamic>.from(decoded['transaction'] as Map? ?? const {}),
    );
    _cache.write('user_subscription_tier', sub.tier);
    return (subscription: sub, transaction: trx);
  }

  UserSubscriptionModel _parseSubscriptionFromBillingPayload(Map<String, dynamic> decoded) {
    if (decoded['subscription'] is Map) {
      return UserSubscriptionModel.fromJson(
          Map<String, dynamic>.from(decoded['subscription'] as Map));
    }
    final ent = decoded['entitlements'];
    if (ent is Map) {
      final features = (ent['features'] as List?) ?? const [];
      final validUntilRaw = (ent['validUntil'] ?? ent['valid_until'])?.toString();
      final validUntil = validUntilRaw != null ? DateTime.tryParse(validUntilRaw) : null;
      final isUnexpired = validUntil == null || validUntil.isAfter(DateTime.now().toUtc());
      if (features.isNotEmpty && isUnexpired) {
        final rawPayments = (decoded['payments'] as List?) ??
            (decoded['transactions'] as List?) ??
            const [];
        Map<String, dynamic>? latestPaid;
        for (final item in rawPayments) {
          if (item is Map) {
            final status = item['status']?.toString().toLowerCase() ?? '';
            if (status == 'succeeded' || status == 'verified' || status == 'active') {
              latestPaid = Map<String, dynamic>.from(item);
              break;
            }
          }
        }
        final planSlug = (latestPaid?['plan_code'] ?? latestPaid?['planCode'] ?? 'pro').toString();
        final planName = (latestPaid?['plan_name'] ?? latestPaid?['planName'] ?? 'Prep404 Pro').toString();
        final paymentMethod =
            (latestPaid?['wallet'] ?? latestPaid?['provider'] ?? 'Verified').toString();
        final amountPaidBdt = _paisaToBdt(latestPaid?['amount_paisa']) ??
            _asInt(latestPaid?['amountPaidBdt'] ?? latestPaid?['amount_bdt']) ??
            0;
        return UserSubscriptionModel.fromJson({
          'tier': _tierForPlanCode(planSlug),
          'planSlug': planSlug,
          'planName': planName,
          'status': 'active',
          'paymentMethod': paymentMethod,
          'amountPaidBdt': amountPaidBdt,
          'expiresAt': validUntilRaw,
          'features': features.map((f) => _featureLabel(f.toString())).toList(),
        });
      }
    }
    return const UserSubscriptionModel();
  }

  Future<bool> cancelSubscription() async {
    final res = await ResilientApiClient().postWithFallback(
      '/api/v2/billing/cancel',
      headers: _authHeaders,
      body: jsonEncode(const {'confirm': true}),
    );
    if (res != null && res.statusCode == 200) {
      _cache.write('user_subscription_tier', 'free');
      _cache.remove(_mySubCacheKey);
      return true;
    }
    return false;
  }
}
