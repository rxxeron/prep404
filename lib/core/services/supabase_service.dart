import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/app_config.dart';
import '../models/user_profile.dart';
import '../network/resilient_api_client.dart';
import '../repositories/app_bootstrap_repository.dart';

/// Supabase Authentication & Gateway Bridge Service for Prep404.
/// - Supabase SDK is used strictly for Authentication (PKCE, Google/Facebook OAuth, OTP, JWT refresh).
/// - All data reads and writes are routed through the Nginx API Gateway (:4040) -> Microservices.
class SupabaseService {
  static String get supabaseUrl => AppConfig.supabaseUrl;
  static String get supabaseAnonKey => AppConfig.supabaseAnonKey;

  static final SupabaseService _instance = SupabaseService._internal();
  factory SupabaseService() => _instance;
  SupabaseService._internal();

  bool _isInitialized = false;
  SupabaseClient? _client;
  Future<void>? _initFuture;

  bool get isInitialized => _isInitialized;
  bool get isConfigured => supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  SupabaseClient get client {
    if (!_isInitialized || _client == null) {
      throw StateError('SupabaseService must be initialized before use.');
    }
    return _client!;
  }

  Map<String, String> get _gatewayHeaders => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (currentAccessToken != null)
          'Authorization': 'Bearer $currentAccessToken',
      };

  /// Initialize Supabase Flutter Auth SDK safely, coalescing concurrent calls.
  Future<void> initialize() {
    if (_isInitialized && _client != null) return Future.value();
    return _initFuture ??= _performInitialize();
  }

  /// Ensures Supabase is ready before executing any Auth SDK call.
  Future<void> ensureInitialized() => initialize();

  Future<void> _performInitialize() async {
    try {
      if (supabaseUrl.isEmpty || supabaseAnonKey.isEmpty) {
        throw StateError(
          'SUPABASE_URL and SUPABASE_ANON_KEY must be configured before initializing SupabaseService.',
        );
      }
      await Supabase.initialize(
        url: supabaseUrl,
        // ignore: deprecated_member_use
        anonKey: supabaseAnonKey,
      );
      _client = Supabase.instance.client;
      _isInitialized = true;
    } finally {
      if (!_isInitialized) {
        _initFuture = null;
      }
    }
  }

  /// Fetch private university catalog via Gateway `/api/v2/app/bootstrap` or `/api/v2/catalog/institutions`
  Future<List<Map<String, dynamic>>> fetchUniversities() async {
    await AppBootstrapRepository().fetchBootstrap();
    final bootstrapped = AppBootstrapRepository().rawUniversities;
    if (bootstrapped.isNotEmpty) return bootstrapped;
    try {
      final res = await ResilientApiClient().getWithFallback(
        '/api/v2/catalog/institutions',
        headers: _gatewayHeaders,
      );
      if (res != null && res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic> && decoded['institutions'] is List) {
          final list = (decoded['institutions'] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
          if (list.isNotEmpty) {
            AppBootstrapRepository().cacheFallbackUniversities(list);
          }
          return list;
        }
      }
    } catch (_) {}
    return const [];
  }

  /// Fetch community social links via Gateway `/api/v1/app/bootstrap`
  Future<List<Map<String, dynamic>>> fetchCommunityLinks() async {
    await AppBootstrapRepository().fetchBootstrap();
    return AppBootstrapRepository()
        .communityLinks
        .map((c) => c.toJson())
        .toList();
  }

  /// Fetch admission test patterns via Gateway `/api/v2/catalog/blueprints`
  Future<List<Map<String, dynamic>>> fetchAdmissionPatterns() async {
    try {
      final res = await ResilientApiClient().getWithFallback(
        '/api/v2/catalog/blueprints',
        headers: _gatewayHeaders,
      );
      if (res != null && res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        final list = decoded is Map<String, dynamic>
            ? (decoded['blueprints'] ?? decoded['patterns'])
            : null;
        if (list is List) {
          return list
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      }
    } catch (_) {}
    return [];
  }

  /// Fetch university blueprints via Gateway `/api/v2/catalog/blueprints`
  Future<List<Map<String, dynamic>>> fetchUniversityBlueprints() async {
    return fetchAdmissionPatterns();
  }

  Map<String, dynamic> _normalizeLocationItem(
    dynamic item, {
    String? fallbackDivisionId,
  }) {
    if (item is Map) {
      final map = Map<String, dynamic>.from(item);
      final name = (map['name_en'] ??
              map['divisionName'] ??
              map['districtName'] ??
              map['name'] ??
              map['id'] ??
              '')
          .toString()
          .trim();
      final division = (map['division_id'] ??
              map['divisionId'] ??
              map['division'] ??
              fallbackDivisionId ??
              '')
          .toString()
          .trim();
      final id = (map['id'] ?? name).toString().trim();
      return {
        ...map,
        'id': id,
        'name': name.isNotEmpty ? name : id,
        'name_en': (map['name_en']?.toString().trim().isNotEmpty ?? false)
            ? map['name_en'].toString().trim()
            : (name.isNotEmpty ? name : id),
        if (division.isNotEmpty) 'division_id': division,
      };
    }
    final value = item.toString().trim();
    const divisionBnAliases = <String, String>{
      'barishal': 'বরিশাল',
      'barisal': 'বরিশাল',
      'chattogram': 'চট্টগ্রাম',
      'chittagong': 'চট্টগ্রাম',
      'dhaka': 'ঢাকা',
      'khulna': 'খুলনা',
      'mymensingh': 'ময়মনসিংহ',
      'rajshahi': 'রাজশাহী',
      'rangpur': 'রংপুর',
      'sylhet': 'সিলেট',
    };
    final bnAlias = (fallbackDivisionId == null)
        ? divisionBnAliases[value.toLowerCase()]
        : null;
    return {
      'id': value,
      'name': value,
      'name_en': value,
      if (bnAlias != null) 'name_bn': bnAlias,
      if (fallbackDivisionId != null && fallbackDivisionId.isNotEmpty)
        'division_id': fallbackDivisionId,
    };
  }

  /// Fetch all 8 Administrative Divisions of Bangladesh via Gateway `/api/v2/catalog/locations`
  Future<List<Map<String, dynamic>>> fetchDivisions() async {
    try {
      final res = await ResilientApiClient().getWithFallback(
        '/api/v2/catalog/locations',
        headers: _gatewayHeaders,
      );
      if (res != null && res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic> && decoded['divisions'] is List) {
          return (decoded['divisions'] as List)
              .map((e) => _normalizeLocationItem(e))
              .where((e) => (e['id'] as String).isNotEmpty)
              .toList();
        }
      }
    } catch (_) {}
    return [];
  }

  /// Fetch Districts optionally filtered by division via Gateway `/api/v2/catalog/locations`
  Future<List<Map<String, dynamic>>> fetchDistricts({String? divisionId}) async {
    try {
      final query = (divisionId != null && divisionId.isNotEmpty)
          ? '?division=${Uri.encodeQueryComponent(divisionId)}'
          : '';
      final res = await ResilientApiClient().getWithFallback(
        '/api/v2/catalog/locations$query',
        headers: _gatewayHeaders,
      );
      if (res != null && res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic> && decoded['districts'] is List) {
          return (decoded['districts'] as List)
              .map((e) => _normalizeLocationItem(e, fallbackDivisionId: divisionId))
              .where((e) => (e['id'] as String).isNotEmpty)
              .toList();
        }
      }
    } catch (_) {}
    return [];
  }

  /// Fetch Thanas / Upazilas optionally filtered by district via Gateway `/api/v2/catalog/locations`
  Future<List<Map<String, dynamic>>> fetchThanas({String? districtId}) async {
    try {
      final query = (districtId != null && districtId.isNotEmpty)
          ? '?district=${Uri.encodeQueryComponent(districtId)}'
          : '';
      final res = await ResilientApiClient().getWithFallback(
        '/api/v2/catalog/locations$query',
        headers: _gatewayHeaders,
      );
      if (res != null && res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic> && decoded['thanas'] is List) {
          return (decoded['thanas'] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      }
    } catch (_) {}
    return [];
  }

  /// Search educational institutions via Gateway `/api/v2/catalog/institutions`
  Future<List<Map<String, dynamic>>> searchInstitutions(
    String query, {
    bool isHsc = true,
    bool? collegesOnly,
    int limit = 50,
  }) async {
    try {
      final hscTarget = collegesOnly ?? isHsc;
      final uri = Uri.parse('/api/v2/catalog/institutions').replace(
        queryParameters: {
          'q': query.trim(),
          'medium': 'hsc',
          'isCollege': hscTarget.toString(),
          'limit': limit.toString(),
        },
      );
      final res = await ResilientApiClient().getWithFallback(
        uri.toString(),
        headers: _gatewayHeaders,
      );
      if (res != null && res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic> && decoded['institutions'] is List) {
          return (decoded['institutions'] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      }
    } catch (_) {}
    return [];
  }

  /// Search English Medium institutions via Gateway `/api/v2/catalog/institutions`
  Future<List<Map<String, dynamic>>> searchEnglishMediumInstitutions(
    String query, {
    bool isCollege = false,
    String? board,
    int limit = 250,
  }) async {
    try {
      final uri = Uri.parse('/api/v2/catalog/institutions').replace(
        queryParameters: {
          'q': query.trim(),
          'medium': 'english',
          'isCollege': isCollege.toString(),
          if (board != null && board.isNotEmpty) 'board': board,
          'limit': limit.toString(),
        },
      );
      final res = await ResilientApiClient().getWithFallback(
        uri.toString(),
        headers: _gatewayHeaders,
      );
      if (res != null && res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic> && decoded['institutions'] is List) {
          return (decoded['institutions'] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      }
    } catch (_) {}
    return [];
  }

  /// Fetch active effective academic admission year from dynamic university cycles
  Future<int> fetchEffectiveAdmissionYear() async {
    final unis = await fetchUniversities();
    for (final u in unis) {
      final cycles = (u['admission_cycles'] ?? u['admissionCycles']) as List? ?? [];
      for (final c in cycles) {
        if (c is Map) {
          final yr = c['academicYear'] ?? c['academic_year'];
          if (yr is num && yr > 2020) return yr.toInt();
        }
      }
    }
    return DateTime.now().year;
  }

  /// Fetch distinct curriculum examination boards from English Medium catalog
  Future<List<String>> fetchEnglishMediumBoards() async {
    return const [
      'Cambridge International',
      'Dual (Cambridge & Edexcel)',
      'International Baccalaureate (IB)',
      'Pearson Edexcel',
    ];
  }

  /// Fetch dynamic active academic batches via Gateway `/api/v2/catalog/batches`
  Future<List<Map<String, dynamic>>> fetchAcademicBatches({
    String? examLevel,
    int? prerequisiteYear,
  }) async {
    try {
      final res = await ResilientApiClient().getWithFallback(
        '/api/v2/catalog/batches',
        headers: _gatewayHeaders,
      );
      if (res != null && res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic> && decoded['batches'] is List) {
          var list = (decoded['batches'] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
          if (examLevel != null && examLevel.isNotEmpty) {
            list = list
                .where((b) =>
                    (b['exam_level'] ?? b['level_type'] ?? '')
                        .toString()
                        .toUpperCase() ==
                    examLevel.toUpperCase())
                .toList();
          }
          if (prerequisiteYear != null) {
            list = list
                .where((b) =>
                    b['linked_prerequisite_year'] == null ||
                    b['linked_prerequisite_year'] == prerequisiteYear)
                .toList();
          }
          return list;
        }
      }
    } catch (_) {}
    return [];
  }

  /// Fetch active examination boards
  Future<List<String>> fetchAcademicBoards() async {
    return const [
      'Barishal',
      'Chattogram',
      'Cumilla',
      'Dhaka',
      'Dinajpur',
      'Jashore',
      'Madrasah',
      'Mymensingh',
      'Rajshahi',
      'Sylhet',
      'Technical',
    ];
  }

  /// Fetch Degree Programs optionally filtered by university via Gateway bootstrap
  Future<List<Map<String, dynamic>>> fetchPrograms({String? universityId}) async {
    final unis = await fetchUniversities();
    final progs = <Map<String, dynamic>>[];
    for (final u in unis) {
      if (universityId != null &&
          universityId.isNotEmpty &&
          u['id']?.toString() != universityId) {
        continue;
      }
      final raw = u['programs'] as List? ?? [];
      for (final p in raw) {
        if (p is Map) progs.add(Map<String, dynamic>.from(p));
      }
    }
    return progs;
  }

  /// Launch Google Sign-In
  Future<bool> signInWithGoogle() async {
    try {
      await ensureInitialized();
      if (!kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS)) {
        try {
          await GoogleSignIn.instance.initialize(
            clientId: defaultTargetPlatform == TargetPlatform.android
                ? null
                : (AppConfig.googleClientId.isNotEmpty
                    ? AppConfig.googleClientId
                    : null),
            serverClientId: AppConfig.googleWebClientId.isNotEmpty
                ? AppConfig.googleWebClientId
                : null,
          );
          if (GoogleSignIn.instance.supportsAuthenticate()) {
            final account = await GoogleSignIn.instance.authenticate();
            final idToken = account.authentication.idToken;
            if (idToken != null && idToken.isNotEmpty) {
              await client.auth.signInWithIdToken(
                provider: OAuthProvider.google,
                idToken: idToken,
              );
              return true;
            }
          }
        } catch (nativeError) {
          debugPrint('Native Google sign-in fallback to web OAuth: $nativeError');
        }
      }

      return await client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: kIsWeb ? Uri.base.origin : AppConfig.authRedirectUri,
      );
    } catch (e) {
      debugPrint('Google sign-in error: $e');
      return false;
    }
  }

  /// Launch Facebook OAuth Sign-In via Supabase Auth
  Future<bool> signInWithFacebook() async {
    try {
      await ensureInitialized();
      return await client.auth.signInWithOAuth(
        OAuthProvider.facebook,
        redirectTo: kIsWeb ? Uri.base.origin : AppConfig.authRedirectUri,
      );
    } catch (_) {
      return false;
    }
  }

  /// Email / Password Sign-Up via Supabase Auth
  Future<AuthResult> signUpWithPassword({
    required String email,
    required String password,
    String? fullName,
  }) async {
    try {
      await ensureInitialized();
      final cleanEmail = email.trim().toLowerCase();
      final res = await client.auth.signUp(
        email: cleanEmail,
        password: password,
        emailRedirectTo: kIsWeb ? Uri.base.origin : AppConfig.authRedirectUri,
        data: fullName != null && fullName.isNotEmpty
            ? {'full_name': fullName.trim()}
            : null,
      );
      if (res.session != null) {
        return AuthResult(
          success: true,
          token: res.session!.accessToken,
          needsVerification: false,
        );
      }
      if (res.user != null &&
          (res.user!.identities == null || res.user!.identities!.isEmpty)) {
        return const AuthResult(
          success: false,
          needsVerification: false,
          errorMessage:
              'An account with this email already exists. Switch to Sign In to continue.',
        );
      }
      return const AuthResult(
        success: true,
        needsVerification: true,
      );
    } on AuthException catch (e) {
      return AuthResult(
        success: false,
        needsVerification: false,
        errorMessage: e.message,
      );
    } catch (e) {
      return AuthResult(
        success: false,
        needsVerification: false,
        errorMessage: e.toString(),
      );
    }
  }

  /// Resend email verification link / OTP
  Future<bool> resendEmailVerification(String email) async {
    try {
      await ensureInitialized();
      await client.auth.resend(
        type: OtpType.signup,
        email: email.trim().toLowerCase(),
        emailRedirectTo: kIsWeb ? Uri.base.origin : AppConfig.authRedirectUri,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Sign in with email & password via Supabase Auth
  Future<AuthResult> signInWithPassword({
    required String email,
    required String password,
  }) async {
    try {
      await ensureInitialized();
      final cleanEmail = email.trim().toLowerCase();
      final res = await client.auth.signInWithPassword(
        email: cleanEmail,
        password: password,
      );
      if (res.session != null) {
        return AuthResult(
          success: true,
          token: res.session!.accessToken,
          needsVerification: false,
        );
      }
      return const AuthResult(
        success: false,
        needsVerification: false,
        errorMessage: 'Sign-in failed. Please check your credentials.',
      );
    } on AuthException catch (e) {
      if (e.message.toLowerCase().contains('email not confirmed')) {
        try {
          await client.auth.resend(
            type: OtpType.signup,
            email: email.trim().toLowerCase(),
          );
        } catch (_) {}
        return const AuthResult(
          success: false,
          needsVerification: true,
          errorMessage: 'Email not verified. A 6-digit code has been sent.',
        );
      }
      return AuthResult(
        success: false,
        needsVerification: false,
        errorMessage: e.message,
      );
    } catch (e) {
      return AuthResult(
        success: false,
        needsVerification: false,
        errorMessage: e.toString(),
      );
    }
  }

  /// Verify 6-digit email OTP
  Future<String?> verifyEmailOtp({
    required String email,
    required String token,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanToken = token.trim();
    try {
      await ensureInitialized();
      final res = await client.auth.verifyOTP(
        email: cleanEmail,
        token: cleanToken,
        type: OtpType.signup,
      );
      if (res.session != null) return res.session!.accessToken;
    } catch (_) {}

    try {
      final res = await client.auth.verifyOTP(
        email: cleanEmail,
        token: cleanToken,
        type: OtpType.email,
      );
      return res.session?.accessToken;
    } catch (_) {
      return null;
    }
  }

  /// Send phone OTP via Supabase Auth
  Future<bool> sendOtp(String phone) async {
    try {
      await ensureInitialized();
      await client.auth
          .signInWithOtp(phone: phone.startsWith('+') ? phone : '+88$phone');
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Verify phone OTP via Supabase Auth
  Future<String?> verifyOtp(String phone, String token) async {
    try {
      await ensureInitialized();
      final response = await client.auth.verifyOTP(
        phone: phone.startsWith('+') ? phone : '+88$phone',
        token: token,
        type: OtpType.sms,
      );
      return response.session?.accessToken;
    } catch (_) {
      return null;
    }
  }

  /// Sign out current candidate
  Future<void> signOut() async {
    try {
      await client.auth.signOut();
    } catch (_) {}
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
  }

  /// Current Supabase User
  User? get currentUser => _isInitialized ? _client?.auth.currentUser : null;

  /// Current Supabase access token for authenticated backend requests.
  String? get currentAccessToken =>
      _isInitialized ? _client?.auth.currentSession?.accessToken : null;

  /// Auth changes stream
  Stream<AuthState> get authStateChanges => client.auth.onAuthStateChange;

  /// Fetch questions from Mistake Vault via Gateway `/api/v2/me/vault/summary`
  Future<List<Map<String, dynamic>>> fetchMistakeVault(
      {String? universityCode}) async {
    try {
      final res = await ResilientApiClient().getWithFallback(
        '/api/v2/me/vault/summary',
        headers: _gatewayHeaders,
      );
      if (res != null && res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic> && decoded['weakTopics'] is List) {
          return (decoded['weakTopics'] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      }
    } catch (_) {}
    return [];
  }

  /// Fetch candidate profile via Gateway `/api/v2/me`.
  ///
  /// Null means the server confirmed this learner has not onboarded. Anything
  /// else that stops the profile from loading throws, so a slow or failed
  /// request is never mistaken for a new account.
  Future<UserProfile?> fetchUserProfile([String? uid]) async {
    final res = await ResilientApiClient().getWithFallback(
      '/api/v2/me',
      headers: _gatewayHeaders,
    );
    if (res == null || res.statusCode != 200) {
      throw StateError('Profile request failed (${res?.statusCode ?? 'offline'})');
    }
    final body = jsonDecode(res.body);
    if (body is Map && body['onboarded'] == true && body['profile'] is Map) {
      return UserProfile.fromJson(
          Map<String, dynamic>.from(body['profile'] as Map));
    }
    if (body is Map && body['onboarded'] == false) return null;
    throw StateError('Profile response was not understood');
  }

  /// Save candidate profile via Gateway `/api/v2/me/profile`
  Future<bool> saveUserProfile(UserProfile profile) async {
    try {
      final res = await ResilientApiClient().putWithFallback(
        '/api/v2/me/profile',
        headers: _gatewayHeaders,
        body: jsonEncode(profile.toJson()),
      );
      return res != null && res.statusCode >= 200 && res.statusCode < 300;
    } catch (e) {
      debugPrint('Failed to save user profile via Gateway: $e');
      return false;
    }
  }

  /// Fetch past exam submissions via Gateway `/api/v2/me/analytics/submissions`
  Future<List<Map<String, dynamic>>> fetchExamSubmissions([String? uid]) async {
    try {
      final res = await ResilientApiClient().getWithFallback(
        '/api/v2/me/analytics/submissions',
        headers: _gatewayHeaders,
      );
      if (res != null && res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        final list = decoded is Map<String, dynamic>
            ? (decoded['items'] ?? decoded['submissions'])
            : null;
        if (list is List) {
          return list
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      }
    } catch (e) {
      debugPrint('Failed to fetch exam submissions via Gateway: $e');
    }
    return [];
  }
}

/// Authentication response container for email & password auth attempts
class AuthResult {
  final bool success;
  final String? token;
  final bool needsVerification;
  final String? errorMessage;

  const AuthResult({
    required this.success,
    this.token,
    this.needsVerification = false,
    this.errorMessage,
  });
}
