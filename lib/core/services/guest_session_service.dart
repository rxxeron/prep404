import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../config/app_config.dart';
import '../models/university_target.dart';
import '../models/user_profile.dart';
import 'cache_service.dart';
import 'supabase_service.dart';

/// Thrown when a guest session is refused (for example by the per-IP limit).
class GuestSessionException implements Exception {
  final String message;
  const GuestSessionException(this.message);

  @override
  String toString() => message;
}

/// A started guest session.
class GuestSession {
  final String token;
  final String userId;
  final DateTime expiresAt;

  /// True when neither the backend nor Supabase could issue a session and the
  /// app runs as an offline preview (`guest-` token, no server identity).
  final bool isLocalOnly;

  const GuestSession({
    required this.token,
    required this.userId,
    required this.expiresAt,
    required this.isLocalOnly,
  });

  UserProfile get profile => GuestSessionService.defaultProfile(userId);

  /// Payload for `AuthScreen.onAuthSuccess`.
  Map<String, dynamic> toUserJson() => {
        'id': userId,
        'name': GuestSessionService.guestName,
        'phone': '',
        'email': '',
        'isGuest': true,
        'guestExpiresAt': expiresAt.toIso8601String(),
      };
}

/// "Explore as Guest": a short-lived Supabase anonymous session.
///
/// Order of attempts:
/// 1. `POST /api/v1/auth/guest` on the auth service (rate-limited per IP,
///    flags the learner row `is_guest`), then adopt the returned session.
/// 2. Supabase `signInAnonymously()` directly, if the backend is unreachable.
/// 3. An offline local preview, so the demo still opens without a network.
///
/// Anonymous Supabase JWTs pass the same `/auth/v1/user` verification every
/// microservice uses, so exams, battles and the AI tutor work unchanged.
class GuestSessionService {
  static const String guestName = 'Guest Explorer';
  static const Duration guestTtl = Duration(hours: 24);
  static const String _guestFlagKey = 'guest_mode';
  static const String _guestExpiresKey = 'guest_expires_at';
  static const Uuid _uuid = Uuid();

  final http.Client _httpClient;
  final CacheService _cache;
  final SupabaseService _supabase;

  GuestSessionService({
    http.Client? httpClient,
    CacheService? cache,
    SupabaseService? supabase,
  })  : _httpClient = httpClient ?? http.Client(),
        _cache = cache ?? CacheService(),
        _supabase = supabase ?? SupabaseService();

  /// Sensible onboarding defaults so guests skip straight to the dashboard.
  static UserProfile defaultProfile(String id) => UserProfile(
        id: id,
        name: guestName,
        phone: '',
        medium: StudentMedium.bangla,
        academicBatch: "HSC '25",
        institutionName: 'Guest Preview',
        hscBatch: "HSC '25",
        hscInstitution: 'Guest Preview',
        targetSelections: const {
          'nsu': ['seps_cse'],
        },
      );

  static bool isLocalGuestToken(String? token) =>
      token != null && token.startsWith('guest-');

  /// True if the stored state marks this device's session as a guest.
  bool get isGuestActive => _cache.read<bool>(_guestFlagKey) ?? false;

  DateTime? get expiresAt {
    final raw = _cache.read<String>(_guestExpiresKey);
    return raw == null ? null : DateTime.tryParse(raw);
  }

  /// A guest session past its 24h lifetime must be signed out.
  bool get isExpired {
    final at = expiresAt;
    return isGuestActive && at != null && DateTime.now().isAfter(at);
  }

  /// Whether [user] (or the stored state) is a guest.
  bool isGuestUser(User? user) =>
      (user?.isAnonymous ?? false) ||
      (isGuestActive && isLocalGuestToken(_cache.read<String>('auth_token')));

  Future<GuestSession> start() async {
    if (_supabase.isInitialized) {
      final viaBackend = await _startViaBackend();
      if (viaBackend != null) return _remember(viaBackend);
      final viaSupabase = await _startViaSupabase();
      if (viaSupabase != null) return _remember(viaSupabase);
    }
    return _remember(GuestSession(
      token: 'guest-${_uuid.v4()}',
      userId: 'guest-${_uuid.v4()}',
      expiresAt: DateTime.now().add(guestTtl),
      isLocalOnly: true,
    ));
  }

  Future<GuestSession?> _startViaBackend() async {
    http.Response response;
    try {
      response = await _httpClient
          .post(
            Uri.parse('${AppConfig.apiBaseUrl}/auth/guest'),
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: '{}',
          )
          .timeout(const Duration(seconds: 10));
    } catch (e) {
      debugPrint('Guest backend unreachable, trying Supabase directly: $e');
      return null;
    }

    Map<String, dynamic>? body;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map) body = Map<String, dynamic>.from(decoded);
    } catch (_) {}

    if (response.statusCode == 429) {
      throw GuestSessionException(body?['error'] as String? ??
          'Too many guest sessions from this network. Please create an account.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) return null;

    final session = body?['session'];
    final refreshToken = session is Map ? session['refreshToken'] : null;
    if (refreshToken is! String || refreshToken.isEmpty) return null;
    try {
      final auth = await _supabase.client.auth.setSession(refreshToken);
      final user = auth.user ?? _supabase.currentUser;
      final token = auth.session?.accessToken ?? _supabase.currentAccessToken;
      if (user == null || token == null) return null;
      return GuestSession(
        token: token,
        userId: user.id,
        expiresAt:
            DateTime.tryParse(body?['guestExpiresAt'] as String? ?? '') ??
                DateTime.now().add(guestTtl),
        isLocalOnly: false,
      );
    } catch (e) {
      debugPrint('Could not adopt guest session: $e');
      return null;
    }
  }

  Future<GuestSession?> _startViaSupabase() async {
    try {
      final auth = await _supabase.client.auth.signInAnonymously(
        data: {'full_name': guestName, 'is_guest': true},
      );
      final user = auth.user;
      final token = auth.session?.accessToken;
      if (user == null || token == null) return null;
      return GuestSession(
        token: token,
        userId: user.id,
        expiresAt: DateTime.now().add(guestTtl),
        isLocalOnly: false,
      );
    } catch (e) {
      debugPrint('Supabase anonymous sign-in unavailable: $e');
      return null;
    }
  }

  GuestSession _remember(GuestSession session) {
    _cache.write(_guestFlagKey, true);
    _cache.write(_guestExpiresKey, session.expiresAt.toIso8601String());
    _cache.write('auth_token', session.token);
    _cache.saveProfile(session.profile);
    return session;
  }

  /// Upgrade the guest to a real account by linking Google, keeping the same
  /// user id and progress. Requires "Manual linking" in Supabase Auth
  /// settings. Returns false if linking could not start.
  Future<bool> linkGoogle() async {
    if (!_supabase.isInitialized || _supabase.currentUser == null) {
      return false;
    }
    try {
      return await _supabase.client.auth.linkIdentity(
        OAuthProvider.google,
        redirectTo: kIsWeb ? null : AppConfig.authRedirectUri,
      );
    } catch (e) {
      debugPrint('Guest account linking failed: $e');
      return false;
    }
  }
}
