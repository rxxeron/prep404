import 'dart:async';
import 'dart:convert';
import '../models/locked_questions.dart';
import '../network/resilient_api_client.dart';
import '../services/cache_service.dart';
import '../services/supabase_service.dart';
import '../utils/question_clean.dart';

class TodayGoal {
  final int dailyMinutes;
  final int doneMinutes;
  final bool met;
  final String? reminderAt;
  final bool isSet;

  const TodayGoal({
    required this.dailyMinutes,
    required this.doneMinutes,
    required this.met,
    this.reminderAt,
    required this.isSet,
  });

  factory TodayGoal.fromJson(Map<String, dynamic> json) {
    final daily = (json['dailyMinutes'] as num?)?.toInt() ?? 20;
    final done = (json['doneMinutes'] as num?)?.toInt() ?? 0;
    return TodayGoal(
      dailyMinutes: daily,
      doneMinutes: done,
      met: json['met'] == true || done >= daily,
      reminderAt: json['reminderAt']?.toString(),
      isSet: json['isSet'] == true,
    );
  }
}

class TodayStreak {
  final int current;
  final bool activeToday;

  const TodayStreak({required this.current, required this.activeToday});

  factory TodayStreak.fromJson(Map<String, dynamic> json) => TodayStreak(
        current: (json['current'] as num?)?.toInt() ?? 0,
        activeToday: json['activeToday'] == true,
      );
}

class TodayReviewSummary {
  final int due;
  final int minutes;

  const TodayReviewSummary({required this.due, required this.minutes});

  factory TodayReviewSummary.fromJson(Map<String, dynamic> json) =>
      TodayReviewSummary(
        due: (json['due'] as num?)?.toInt() ?? 0,
        minutes: (json['minutes'] as num?)?.toInt() ?? 0,
      );
}

class TodayNextStep {
  final String mode;
  final int? topicId;
  final int questions;
  final int minutes;
  final String reason;
  final String? title;

  const TodayNextStep({
    required this.mode,
    this.topicId,
    required this.questions,
    required this.minutes,
    required this.reason,
    this.title,
  });

  factory TodayNextStep.fromJson(Map<String, dynamic> json) => TodayNextStep(
        mode: json['mode']?.toString() ?? 'mixed',
        topicId: (json['topicId'] as num?)?.toInt(),
        questions: (json['questions'] as num?)?.toInt() ?? 10,
        minutes: (json['minutes'] as num?)?.toInt() ?? 8,
        reason: json['reason']?.toString() ?? 'getting_started',
        title: json['title']?.toString(),
      );
}

class TodaySnapshot {
  final String day;
  final TodayGoal goal;
  final TodayStreak streak;
  final TodayReviewSummary review;
  final TodayNextStep nextStep;
  final bool isOfflineFallback;

  const TodaySnapshot({
    required this.day,
    required this.goal,
    required this.streak,
    required this.review,
    required this.nextStep,
    this.isOfflineFallback = false,
  });

  factory TodaySnapshot.fromJson(
    Map<String, dynamic> json, {
    bool isOfflineFallback = false,
  }) {
    return TodaySnapshot(
      day: json['day']?.toString() ?? '',
      goal: TodayGoal.fromJson(
          Map<String, dynamic>.from(json['goal'] as Map? ?? const {})),
      streak: TodayStreak.fromJson(
          Map<String, dynamic>.from(json['streak'] as Map? ?? const {})),
      review: TodayReviewSummary.fromJson(
          Map<String, dynamic>.from(json['review'] as Map? ?? const {})),
      nextStep: TodayNextStep.fromJson(
          Map<String, dynamic>.from(json['nextStep'] as Map? ?? const {})),
      isOfflineFallback: isOfflineFallback,
    );
  }

  static TodaySnapshot fallback() => const TodaySnapshot(
        day: '',
        goal: TodayGoal(
          dailyMinutes: 20,
          doneMinutes: 0,
          met: false,
          isSet: false,
        ),
        streak: TodayStreak(current: 0, activeToday: false),
        review: TodayReviewSummary(due: 0, minutes: 0),
        nextStep: TodayNextStep(
          mode: 'mixed',
          questions: 10,
          minutes: 8,
          reason: 'getting_started',
        ),
        isOfflineFallback: true,
      );
}

class DueReviewCard {
  final String questionId;
  final String stem;

  /// The text the question is about, when it has one.
  final String? passage;
  final String answerText;
  final String explanation;
  final String sourceLabel;
  final Map<String, int> nextInDays;

  const DueReviewCard({
    required this.questionId,
    required this.stem,
    this.passage,
    required this.answerText,
    required this.explanation,
    required this.sourceLabel,
    required this.nextInDays,
  });

  factory DueReviewCard.fromJson(Map<String, dynamic> json) {
    final rawIntervals =
        Map<String, dynamic>.from(json['nextInDays'] as Map? ?? const {});
    return DueReviewCard(
      questionId: json['questionId']?.toString() ?? '',
      stem: QuestionClean.stem(json['stem']?.toString() ?? 'Review question'),
      passage: json['passage']?.toString(),
      answerText: json['answerText']?.toString() ?? '',
      explanation: json['explanation']?.toString() ?? '',
      sourceLabel: json['sourceLabel']?.toString() ?? 'FROM YOUR MISTAKES',
      nextInDays: {
        'forgot': (rawIntervals['forgot'] as num?)?.toInt() ?? 0,
        'hard': (rawIntervals['hard'] as num?)?.toInt() ?? 2,
        'good': (rawIntervals['good'] as num?)?.toInt() ?? 5,
        'easy': (rawIntervals['easy'] as num?)?.toInt() ?? 12,
      },
    );
  }
}

class ProgressSnapshot {
  final int xp;
  final int currentStreak;
  final int longestStreak;
  final int freezes;
  final String consistency;
  final int answered;
  final int correct;

  /// Questions answered per day, keyed `YYYY-MM-DD`; days without practice are
  /// absent.
  final Map<String, int> questionsByDay;

  const ProgressSnapshot({
    required this.xp,
    required this.currentStreak,
    required this.longestStreak,
    required this.freezes,
    required this.consistency,
    required this.answered,
    required this.correct,
    this.questionsByDay = const {},
  });

  factory ProgressSnapshot.fromJson(Map<String, dynamic> json) {
    final s = Map<String, dynamic>.from(json['streak'] as Map? ?? const {});
    final t = Map<String, dynamic>.from(json['totals'] as Map? ?? const {});
    return ProgressSnapshot(
      xp: (json['xp'] as num?)?.toInt() ?? 0,
      currentStreak: (s['current'] as num?)?.toInt() ?? 0,
      longestStreak: (s['longest'] as num?)?.toInt() ?? 0,
      freezes: (s['freezes'] as num?)?.toInt() ?? 0,
      consistency: s['consistency']?.toString() ?? 'developing',
      answered: (t['answered'] as num?)?.toInt() ?? 0,
      correct: (t['correct'] as num?)?.toInt() ?? 0,
      questionsByDay: {
        for (final d in ((json['last7Days'] as List?) ?? const []).whereType<Map>())
          if ('${d['day']}'.length >= 10)
            '${d['day']}'.substring(0, 10): (d['questions'] as num?)?.toInt() ?? 0,
      },
    );
  }
}

/// Repository for Prep404 Core v2 redesign endpoints (`/api/v2/*`).
class V2RedesignRepository {
  final ResilientApiClient _client;
  final CacheService _cache;
  final String? Function() _accessToken;

  V2RedesignRepository({
    ResilientApiClient? client,
    CacheService? cache,
    String? Function()? accessToken,
  })  : _client = client ?? ResilientApiClient(),
        _cache = cache ?? CacheService(),
        _accessToken =
            accessToken ?? (() => SupabaseService().currentAccessToken);

  Map<String, String> _headers() {
    final token = _accessToken();
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  String? _currentAccountId() => SupabaseService().currentUser?.id;

  /// The panda's running events and what the learner was given; null when it
  /// cannot be reached, or when somebody else signed in meanwhile.
  Future<Map<String, dynamic>?> fetchPanda() async {
    final accountId = _currentAccountId();
    try {
      final res = await _client.getWithFallback('/api/v2/me/panda',
          headers: _headers());
      if (res?.statusCode != 200 || _currentAccountId() != accountId) {
        return null;
      }
      final decoded = jsonDecode(utf8.decode(res!.bodyBytes));
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  /// Keeps the panda's look in the account.
  Future<bool> savePandaLook(Map<String, Object?> look) async {
    try {
      final res = await _client.putWithFallback('/api/v2/me/panda/look',
          headers: _headers(), body: jsonEncode(look));
      return res?.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<TodaySnapshot> fetchToday() async {
    final accountId = _currentAccountId();
    final cacheKey = accountId != null && accountId.isNotEmpty
        ? 'v2_today_snapshot_$accountId'
        : null;
    try {
      final res = await _client.getWithFallback(
        '/api/v2/me/today',
        headers: _headers(),
      );
      if (_currentAccountId() != accountId) {
        return TodaySnapshot.fallback();
      }
      if (res != null && res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic>) {
          var parsed = TodaySnapshot.fromJson(decoded);
          // An older server also counts cards of an exam that is still open.
          // One that says how many are locked has left them out already.
          if (parsed.review.due > 0 && !decoded.containsKey('locked')) {
            final reconciled = await _reconcileRenderableReviewCount(
              limit: parsed.review.due.clamp(1, 50),
            );
            if (reconciled != null && reconciled != parsed.review.due) {
              parsed = TodaySnapshot(
                day: parsed.day,
                goal: parsed.goal,
                streak: parsed.streak,
                review: TodayReviewSummary(
                  due: reconciled,
                  minutes: reconciled == 0 ? 0 : (reconciled * 0.75).ceil(),
                ),
                nextStep: parsed.nextStep,
                isOfflineFallback: parsed.isOfflineFallback,
              );
            }
          }
          if (cacheKey != null) {
            _cache.write(cacheKey, res.body);
          }
          return parsed;
        }
      }
    } catch (_) {}

    if (cacheKey != null && _currentAccountId() == accountId) {
      final cached = _cache.read<String>(cacheKey);
      if (cached != null) {
        try {
          final decoded = jsonDecode(cached);
          if (decoded is Map<String, dynamic>) {
            return TodaySnapshot.fromJson(decoded, isOfflineFallback: true);
          }
        } catch (_) {}
      }
    }
    return TodaySnapshot.fallback();
  }

  Future<bool> updateGoal({
    required int dailyMinutes,
    String? reminderAt,
  }) async {
    try {
      final res = await _client.putWithFallback(
        '/api/v2/me/goal',
        headers: _headers(),
        body: jsonEncode({
          'dailyMinutes': dailyMinutes,
          'reminderAt': reminderAt,
        }),
      );
      return res != null && res.statusCode >= 200 && res.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  /// The six notification switches, by the server's names, and whether this
  /// account ever chose them. Null when the request failed.
  Future<({Map<String, bool> switches, bool isSet})?>
      fetchNotificationSettings() async {
    try {
      final res = await _client.getWithFallback(
          '/api/v2/me/notification-settings',
          headers: _headers());
      if (res == null || res.statusCode != 200) return null;
      final s = (jsonDecode(res.body) as Map)['settings'];
      if (s is! Map) return null;
      return (
        switches: {
          for (final e in s.entries)
            if (e.key != 'isSet' && e.value is bool)
              '${e.key}': e.value as bool,
        },
        isSet: s['isSet'] == true,
      );
    } catch (_) {
      return null;
    }
  }

  /// Saves the given switches; the others keep their value.
  Future<bool> saveNotificationSettings(Map<String, bool> switches) async {
    try {
      final res = await _client.putWithFallback(
          '/api/v2/me/notification-settings',
          headers: _headers(),
          body: jsonEncode(switches));
      return res != null && res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Returns the count of actually renderable due review cards when the server
  /// returned due cards that had to be hydrated and some were withheld/gone.
  /// Returns `null` if the endpoint returned no cards or failed.
  Future<int?> _reconcileRenderableReviewCount({int limit = 20}) async {
    try {
      final res = await _client.getWithFallback(
        '/api/v2/me/review/due?limit=$limit',
        headers: _headers(),
      );
      if (res == null || res.statusCode != 200) return null;
      final decoded = jsonDecode(res.body);
      if (decoded is! Map<String, dynamic> || decoded['cards'] is! List) {
        return null;
      }
      final rawCards = (decoded['cards'] as List)
          .whereType<Map>()
          .map((c) => Map<String, dynamic>.from(c))
          .toList();
      if (rawCards.isEmpty) return null;
      final missingIds = rawCards
          .where((c) =>
              (c['stem']?.toString().trim().isEmpty ?? true) &&
              (c['questionId']?.toString().isNotEmpty ?? false))
          .map((c) => c['questionId'].toString())
          .toSet()
          .toList();
      if (missingIds.isEmpty) return rawCards.length;
      final idsParam = missingIds.map(Uri.encodeQueryComponent).join(',');
      final qRes = await _client.getWithFallback(
        '/api/v2/questions/review-cards?ids=$idsParam',
        headers: _headers(),
      );
      if (qRes == null || qRes.statusCode != 200) return null;
      final qDecoded = jsonDecode(qRes.body);
      final okIds = <String>{};
      for (final row in ((qDecoded as Map)['cards'] as List).whereType<Map>()) {
        if (row['status'] == 'ok') {
          okIds.add(row['questionId']?.toString() ?? '');
        }
      }
      return rawCards.where((c) {
        final qid = c['questionId']?.toString() ?? '';
        return !missingIds.contains(qid) || okIds.contains(qid);
      }).length;
    } catch (_) {
      return null;
    }
  }

  /// Returns `null` when the request fails so callers can show a retry state
  /// instead of confusing an error with "all caught up".
  /// Hydrates card stems/answers/explanations from `/api/v2/questions/review-cards`
  /// when `/api/v2/me/review/due` only returns FSRS scheduling metadata.
  Future<List<DueReviewCard>?> fetchDueReviewsResult({int limit = 20}) async =>
      (await fetchDueReviews(limit: limit))?.cards;

  /// The same, with the cards that wait for an exam to close counted apart.
  Future<({List<DueReviewCard> cards, LockedQuestions locked})?>
      fetchDueReviews({int limit = 20}) async {
    // One learner for the whole load: if another signs in meanwhile, the
    // cleanup below must not reach their cards.
    final headers = _headers();
    try {
      final res = await _client.getWithFallback(
        '/api/v2/me/review/due?limit=$limit',
        headers: headers,
      );
      if (res != null && res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic> && decoded['cards'] is List) {
          final rawCards = (decoded['cards'] as List)
              .whereType<Map>()
              .map((c) => Map<String, dynamic>.from(c))
              .toList();
          final missingIds = rawCards
              .where((c) =>
                  (c['stem']?.toString().trim().isEmpty ?? true) &&
                  (c['questionId']?.toString().isNotEmpty ?? false))
              .map((c) => c['questionId'].toString())
              .toSet()
              .toList();
          final contentById = <String, Map<String, dynamic>>{};
          if (missingIds.isNotEmpty) {
            final idsParam = missingIds.map(Uri.encodeQueryComponent).join(',');
            final qRes = await _client.getWithFallback(
              '/api/v2/questions/review-cards?ids=$idsParam',
              headers: headers,
            );
            // Without the question text there is nothing to review: a failure.
            if (qRes == null || qRes.statusCode != 200) return null;
            final qDecoded = jsonDecode(qRes.body);
            for (final row in ((qDecoded as Map)['cards'] as List).whereType<Map>()) {
              final m = Map<String, dynamic>.from(row);
              final qid = m['questionId']?.toString() ?? '';
              if (m['status'] == 'ok') {
                contentById[qid] = m;
              } else if (m['status'] == 'gone') {
                // Withdrawn question: drop its card so it stops counting as due.
                unawaited(_client.deleteWithFallback('/api/v2/me/review/$qid',
                    headers: headers));
              }
            }
          }
          // A question in an open exam (or withdrawn) has no text to show.
          rawCards.removeWhere((c) {
            final qid = c['questionId']?.toString() ?? '';
            return missingIds.contains(qid) && !contentById.containsKey(qid);
          });
          final cards = rawCards.map((c) {
            final qid = c['questionId']?.toString() ?? '';
            final hydrated = contentById[qid];
            if (hydrated != null) {
              final opts = hydrated['options'];
              final correctIdx = (hydrated['correctOption'] as num?)?.toInt();
              String answerText = c['answerText']?.toString() ?? '';
              if (answerText.isEmpty && opts is List && correctIdx != null) {
                for (final opt in opts) {
                  if (opt is Map && (opt['pos'] as num?)?.toInt() == correctIdx) {
                    answerText =
                        QuestionClean.option(opt['body']?.toString() ?? '');
                    break;
                  }
                }
                if (answerText.isEmpty &&
                    correctIdx >= 0 &&
                    correctIdx < opts.length) {
                  final rawOpt = opts[correctIdx];
                  answerText = rawOpt is Map
                      ? QuestionClean.option(rawOpt['body']?.toString() ??
                          rawOpt['text']?.toString() ??
                          '')
                      : rawOpt.toString();
                }
              }
              return DueReviewCard.fromJson({
                ...c,
                'stem': hydrated['stem'] ?? c['stem'],
                'passage': hydrated['passage'],
                'answerText': answerText,
                'explanation': hydrated['explanation'] ?? c['explanation'],
              });
            }
            return DueReviewCard.fromJson(c);
          }).toList();
          return (
            cards: cards,
            locked: LockedQuestions.fromJson(decoded['locked']),
          );
        }
      }
    } catch (_) {}
    return null;
  }

  Future<bool> submitReviewRating({
    required String questionId,
    required String rating,
  }) async {
    try {
      final res = await _client.postWithFallback(
        '/api/v2/me/review/$questionId',
        headers: _headers(),
        body: jsonEncode({'rating': rating}),
      );
      return res != null && res.statusCode >= 200 && res.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  Future<ProgressSnapshot?> fetchProgress() async {
    try {
      final res = await _client.getWithFallback(
        '/api/v2/me/progress',
        headers: _headers(),
      );
      if (res != null && res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic>) {
          return ProgressSnapshot.fromJson(decoded);
        }
      }
    } catch (_) {}
    return null;
  }

  /// POST /api/v2/billing/coupons/check (P03–P08 coupon sheet).
  Future<CouponCheckResult> checkCoupon({
    required String code,
    required String planCode,
  }) async {
    final normalized = code.trim().toUpperCase();
    if (normalized.isEmpty) {
      return const CouponCheckResult(
        status: CouponCheckStatus.notFound,
        message: 'Enter a coupon code first.',
      );
    }
    try {
      final res = await _client.postWithFallback(
        '/api/v2/billing/coupons/check',
        headers: _headers(),
        body: jsonEncode({'code': normalized, 'planCode': planCode}),
      );
      if (res == null) {
        return const CouponCheckResult(
          status: CouponCheckStatus.error,
          message: 'Could not check this code right now. Try again.',
        );
      }
      final decoded = jsonDecode(res.body);
      if (res.statusCode == 200 && decoded is Map<String, dynamic>) {
        final cp = Map<String, dynamic>.from(decoded['coupon'] as Map? ?? const {});
        return CouponCheckResult(
          status: CouponCheckStatus.applied,
          code: cp['code']?.toString() ?? normalized,
          discountPaisa: (cp['discountPaisa'] as num?)?.toInt() ?? 0,
          amountPaisa: (cp['amountPaisa'] as num?)?.toInt() ?? 0,
          listPricePaisa: (cp['listPricePaisa'] as num?)?.toInt() ?? 0,
          message: 'Coupon $normalized applied.',
        );
      }
      final errCode = decoded is Map ? decoded['error']?.toString() ?? '' : '';
      final errMsg = decoded is Map ? decoded['message']?.toString() ?? '' : '';
      if (errCode.contains('expired') || errMsg.toLowerCase().contains('expired')) {
        return CouponCheckResult(
          status: CouponCheckStatus.expired,
          message: errMsg.isNotEmpty ? errMsg : 'This coupon has expired.',
        );
      }
      if (errCode.contains('plan') || errMsg.toLowerCase().contains('plan')) {
        return CouponCheckResult(
          status: CouponCheckStatus.wrongPlan,
          message: errMsg.isNotEmpty
              ? errMsg
              : 'This coupon doesn’t apply to the selected plan.',
        );
      }
      return CouponCheckResult(
        status: CouponCheckStatus.notFound,
        message: errMsg.isNotEmpty ? errMsg : 'We couldn’t find that coupon code.',
      );
    } catch (_) {
      return const CouponCheckResult(
        status: CouponCheckStatus.error,
        message: 'Could not check this code right now. Try again.',
      );
    }
  }

  /// POST /api/v2/billing/checkout (P09 Checkout).
  Future<CheckoutStartResult?> startCheckout({
    required String planCode,
    required String provider,
    String? wallet,
    String? phone,
    String? couponCode,
  }) async {
    try {
      final normalizedPhone = phone?.trim();
      final res = await _client.postWithFallback(
        '/api/v2/billing/checkout',
        headers: _headers(),
        body: jsonEncode({
          'planCode': planCode,
          'provider': provider,
          if (wallet != null) 'wallet': wallet,
          if (normalizedPhone != null && normalizedPhone.isNotEmpty)
            'phone': normalizedPhone,
          if (couponCode != null && couponCode.isNotEmpty)
            'couponCode': couponCode.trim().toUpperCase(),
        }),
      );
      if (res != null && (res.statusCode == 200 || res.statusCode == 201)) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic>) {
          return CheckoutStartResult.fromJson(decoded);
        }
      }
    } catch (_) {}
    return null;
  }

  /// POST /api/v2/billing/payments/:id/manual (P10 Send money TrxID).
  Future<String?> submitManualTrxId({
    required String paymentId,
    required String txnId,
  }) async {
    try {
      final res = await _client.postWithFallback(
        '/api/v2/billing/payments/$paymentId/manual',
        headers: _headers(),
        body: jsonEncode({'txnId': txnId.trim().toUpperCase()}),
      );
      if (res != null && res.statusCode >= 200 && res.statusCode < 300) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic>) {
          return decoded['status']?.toString();
        }
      }
    } catch (_) {}
    return null;
  }

  /// GET /api/v2/billing/me (P14 Billing · plan and history).
  Future<BillingSummary> fetchBillingSummary() async {
    try {
      final res = await _client.getWithFallback(
        '/api/v2/billing/me',
        headers: _headers(),
      );
      if (res != null && res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic>) {
          return BillingSummary.fromJson(decoded);
        }
      }
    } catch (_) {}
    return const BillingSummary(
      planCode: 'free',
      planName: 'Free Plan',
      isActive: false,
      payments: [],
    );
  }

  /// POST /api/v2/billing/cancel (P14 Cancel subscription).
  Future<bool> cancelSubscription() async {
    try {
      final res = await _client.postWithFallback(
        '/api/v2/billing/cancel',
        headers: _headers(),
        body: jsonEncode({'confirm': true}),
      );
      return res != null && res.statusCode >= 200 && res.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  /// DELETE /api/v2/me (U02 Delete account · immediate deletion scheduling).
  Future<bool> deleteAccount() async {
    try {
      final res = await _client.deleteWithFallback(
        '/api/v2/me',
        headers: _headers(),
      );
      return res != null && (res.statusCode == 200 || res.statusCode == 202);
    } catch (_) {
      return false;
    }
  }

  /// POST /api/v2/ai/conversations -> /messages (L09 Ask Bhaiya Socratic tutor).
  /// Throws when there is no reply, so a made-up one is never shown as
  /// Bhaiya's.
  Future<String> askBhaiya(String prompt, {String? topic}) async {
    try {
      final convRes = await _client.postWithFallback(
        '/api/v2/ai/conversations',
        headers: _headers(),
        body: jsonEncode({
          'persona': 'bhaiya_mentor',
        }),
      );
      if (convRes != null && convRes.statusCode >= 200 && convRes.statusCode < 300) {
        final conv = jsonDecode(convRes.body);
        final convId = conv is Map<String, dynamic>
            ? (conv['conversationId'] ?? conv['id'])?.toString()
            : null;
        if (convId != null && convId.isNotEmpty) {
          final res = await _client.postWithFallback(
            '/api/v2/ai/conversations/$convId/messages',
            headers: _headers(),
            body: jsonEncode({'body': prompt}),
            timeout: const Duration(seconds: 75),
          );
          if (res != null && res.statusCode >= 200 && res.statusCode < 300) {
            final decoded = jsonDecode(res.body);
            if (decoded is Map<String, dynamic>) {
              final reply = decoded['reply']?.toString() ??
                  decoded['answer']?.toString() ??
                  decoded['message']?.toString();
              if (reply != null && reply.trim().isNotEmpty) {
                return reply.trim();
              }
            }
          }
        }
      }
    } catch (_) {}
    throw StateError('Bhaiya did not reply');
  }

  /// GET /api/v2/me/practice-map (L01 Practice topics with mastery & due counts).
  Future<List<Map<String, dynamic>>> fetchPracticeTopicsRaw() async {
    try {
      final res = await _client.getWithFallback(
        '/api/v2/me/practice-map',
        headers: _headers(),
      );
      if (res != null && res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        final list = decoded is List
            ? decoded
            : (decoded is Map<String, dynamic>
                ? (decoded['nodes'] ?? decoded['topics'] ?? decoded['items'])
                : null);
        if (list is List) {
          return list
              .whereType<Map>()
              .map((m) => Map<String, dynamic>.from(m))
              .toList();
        }
      }
    } catch (_) {}
    return const [];
  }

  /// GET /api/v2/me/league (L10 Weekly league standings).
  Future<List<Map<String, dynamic>>> fetchWeeklyLeagueRaw() async {
    try {
      final res = await _client.getWithFallback(
        '/api/v2/me/league',
        headers: _headers(),
      );
      if (res != null && res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        final leagueMap = decoded is Map<String, dynamic> &&
                decoded['league'] is Map
            ? Map<String, dynamic>.from(decoded['league'] as Map)
            : null;
        final list = decoded is List
            ? decoded
            : (leagueMap?['standings'] ??
                (decoded is Map<String, dynamic>
                    ? (decoded['entries'] ??
                        decoded['standings'] ??
                        decoded['leaderboard'])
                    : null));
        if (list is List) {
          return list
              .whereType<Map>()
              .map((m) => Map<String, dynamic>.from(m))
              .toList();
        }
      }
    } catch (_) {}
    return const [];
  }

  /// POST /api/v2/attempts/:attemptId/submit (L06–L07 Live exam submission).
  Future<int?> submitLiveExamAttempt({
    required String slug,
    required Map<String, int> answers,
    List<int>? answerList,
    List<int>? answerMs,
  }) async {
    try {
      final orderedAnswers = answerList ??
          (answers.entries.toList()..sort((a, b) => a.key.compareTo(b.key)))
              .map((e) => e.value)
              .toList();
      final orderedMs = answerMs ??
          List<int>.filled(orderedAnswers.length, 0);
      final res = await _client.postWithFallback(
        '/api/v2/attempts/$slug/submit',
        headers: {
          ..._headers(),
          'Idempotency-Key': 'attempt-$slug-${DateTime.now().millisecondsSinceEpoch}',
        },
        body: jsonEncode({
          'answers': orderedAnswers,
          'answerMs': orderedMs,
        }),
      );
      if (res != null && res.statusCode >= 200 && res.statusCode < 300) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic>) {
          return (decoded['rank'] as num?)?.toInt();
        }
      }
    } catch (_) {}
    return null;
  }
}

class BillingPaymentRecord {
  final String id;
  final String planCode;
  final String provider;
  final int amountPaisa;
  final String status;
  final String createdAt;

  const BillingPaymentRecord({
    required this.id,
    required this.planCode,
    required this.provider,
    required this.amountPaisa,
    required this.status,
    required this.createdAt,
  });

  int get amountTaka => (amountPaisa / 100).round();

  factory BillingPaymentRecord.fromJson(Map<String, dynamic> json) =>
      BillingPaymentRecord(
        id: json['id']?.toString() ?? '',
        planCode: json['plan_code']?.toString() ?? '',
        provider: json['provider']?.toString() ?? '',
        amountPaisa: num.tryParse('${json['amount_paisa']}')?.toInt() ?? 0,
        status: json['status']?.toString() ?? 'pending',
        createdAt: json['created_at']?.toString() ?? '',
      );
}

class BillingSummary {
  final String planCode;
  final String planName;
  final bool isActive;
  final String? endsAt;
  final List<BillingPaymentRecord> payments;

  const BillingSummary({
    required this.planCode,
    required this.planName,
    required this.isActive,
    this.endsAt,
    required this.payments,
  });

  factory BillingSummary.fromJson(Map<String, dynamic> json) {
    final ent =
        Map<String, dynamic>.from(json['entitlements'] as Map? ?? const {});
    final code = ent['plan']?.toString() ?? 'free';
    final rawPayments = json['payments'] as List? ?? const [];
    return BillingSummary(
      planCode: code,
      planName: code == 'pro_season'
          ? 'Pro Season'
          : code == 'pro_monthly'
              ? 'Pro Monthly'
              : 'Free Plan',
      isActive: code != 'free',
      endsAt: ent['endsAt']?.toString(),
      payments: rawPayments
          .whereType<Map>()
          .map((p) => BillingPaymentRecord.fromJson(Map<String, dynamic>.from(p)))
          .toList(),
    );
  }
}

enum CouponCheckStatus { applied, notFound, expired, wrongPlan, error }

class CouponCheckResult {
  final CouponCheckStatus status;
  final String? code;
  final int discountPaisa;
  final int amountPaisa;
  final int listPricePaisa;
  final String message;

  const CouponCheckResult({
    required this.status,
    this.code,
    this.discountPaisa = 0,
    this.amountPaisa = 0,
    this.listPricePaisa = 0,
    required this.message,
  });

  int get discountTaka => (discountPaisa / 100).round();
  int get amountTaka => (amountPaisa / 100).round();
}

class CheckoutStartResult {
  final String paymentId;
  final int amountPaisa;
  final int listPricePaisa;
  final int discountPaisa;
  final String? couponCode;
  final String provider;
  final String? gatewayUrl;

  const CheckoutStartResult({
    required this.paymentId,
    required this.amountPaisa,
    required this.listPricePaisa,
    required this.discountPaisa,
    this.couponCode,
    required this.provider,
    this.gatewayUrl,
  });

  factory CheckoutStartResult.fromJson(Map<String, dynamic> json) =>
      CheckoutStartResult(
        paymentId: json['paymentId']?.toString() ?? '',
        amountPaisa: (json['amountPaisa'] as num?)?.toInt() ?? 0,
        listPricePaisa: (json['listPricePaisa'] as num?)?.toInt() ?? 0,
        discountPaisa: (json['discountPaisa'] as num?)?.toInt() ?? 0,
        couponCode: json['couponCode']?.toString(),
        provider: json['provider']?.toString() ?? 'manual',
        gatewayUrl: json['gatewayUrl']?.toString(),
      );
}
