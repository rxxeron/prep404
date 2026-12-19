import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Centralized Environment Configuration for Prep404.
/// All secrets and endpoints are dynamically loaded from the `.env` file.
class AppConfig {
  AppConfig._();

  static const Map<String, String> _compileTimeDefines = {
    'WEB_BASE_URL': String.fromEnvironment('WEB_BASE_URL'),
    'PAY_BASE_URL': String.fromEnvironment('PAY_BASE_URL'),
    'SUPABASE_URL': String.fromEnvironment('SUPABASE_URL'),
    'SUPABASE_ANON_KEY': String.fromEnvironment('SUPABASE_ANON_KEY'),
    'AUTH_REDIRECT_URI': String.fromEnvironment('AUTH_REDIRECT_URI'),
    'GOOGLE_CLIENT_ID': String.fromEnvironment('GOOGLE_CLIENT_ID'),
    'GOOGLE_WEB_CLIENT_ID': String.fromEnvironment('GOOGLE_WEB_CLIENT_ID'),
    'API_HOST': String.fromEnvironment('API_HOST'),
    'API_BASE_URL': String.fromEnvironment('API_BASE_URL'),
    'WS_BATTLE_URL': String.fromEnvironment('WS_BATTLE_URL'),
    'ENABLE_FACEBOOK_AUTH': String.fromEnvironment('ENABLE_FACEBOOK_AUTH'),
    'ENABLE_PHONE_OTP_AUTH': String.fromEnvironment('ENABLE_PHONE_OTP_AUTH'),
  };

  static bool _isLocalOrLegacy(String value) {
    return value.contains('10.0.2.2') ||
        value.contains('127.0.0.1') ||
        value.contains('localhost') ||
        value.contains('/api/v1') ||
        value.contains('prep404.com');
  }

  static String _get(String key, {String defaultValue = ''}) {
    final fromEnv = _compileTimeDefines[key] ?? '';
    if (fromEnv.isNotEmpty) return fromEnv;
    if (dotenv.isInitialized) {
      final value = dotenv.env[key];
      if (value != null &&
          value.isNotEmpty &&
          !(kReleaseMode && _isLocalOrLegacy(value))) {
        return value;
      }
    }
    return defaultValue;
  }

  static bool _getBool(String key, {bool defaultValue = false}) {
    final raw = _get(key).trim().toLowerCase();
    if (raw == 'true' || raw == '1' || raw == 'yes') return true;
    if (raw == 'false' || raw == '0' || raw == 'no') return false;
    return defaultValue;
  }

  /// Platform-accurate client header for API requests.
  static String get appClientHeader =>
      kIsWeb ? 'prep404-web-app' : 'prep404-mobile-app';

  /// Feature flags for optional auth methods (off until provider/SMS setup is enabled)
  static bool get enableFacebookAuth => _getBool('ENABLE_FACEBOOK_AUTH');
  static bool get enablePhoneOtpAuth => _getBool('ENABLE_PHONE_OTP_AUTH');

  /// Web public URL for sharing results, exams, and deep links
  static String get webBaseUrl =>
      _get('WEB_BASE_URL', defaultValue: 'https://prep404.app');

  /// Standalone web payment portal URL (subdomain)
  static String get payBaseUrl =>
      _get('PAY_BASE_URL', defaultValue: 'https://pay.prep404.app');

  /// Supabase project URL
  static String get supabaseUrl => _get('SUPABASE_URL');

  /// Supabase anonymous public API key
  static String get supabaseAnonKey => _get('SUPABASE_ANON_KEY');

  /// OAuth callback URI matched to the Android application ID scheme.
  static String get authRedirectUri => _get(
        'AUTH_REDIRECT_URI',
        defaultValue: 'com.rxxxeron.prep404://login-callback',
      );

  /// Google Client ID for native in-app Google Sign-In.
  static String get googleClientId =>
      _get('GOOGLE_CLIENT_ID', defaultValue: _get('GOOGLE_WEB_CLIENT_ID'));

  /// Google OAuth Web Client ID for native in-app Google Sign-In / token verification.
  static String get googleWebClientId =>
      _get('GOOGLE_WEB_CLIENT_ID', defaultValue: _get('GOOGLE_CLIENT_ID'));

  /// HTTP REST API base host (defaults to https://api.prep404.app in release, local v2 gateway :4140 in debug)
  static String get apiHost {
    final configured = _get('API_HOST');
    if (configured.isNotEmpty) return configured;
    if (kReleaseMode) return 'https://api.prep404.app';
    if (kIsWeb) return 'http://127.0.0.1:4140';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:4140';
    }
    return 'http://127.0.0.1:4140';
  }

  /// REST API v2 Base URL
  static String get apiBaseUrl {
    final configured = _get('API_BASE_URL');
    if (configured.isNotEmpty) return configured;
    return '$apiHost/api/v2';
  }

  /// WebSocket URL for real-time 1v1 PvP battles
  static String get wsBattleUrl {
    final configured = _get('WS_BATTLE_URL');
    if (configured.isNotEmpty) return configured;
    if (kReleaseMode) return 'wss://api.prep404.app/ws/v2/battle';
    if (kIsWeb) return 'ws://127.0.0.1:4140/ws/v2/battle';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'ws://10.0.2.2:4140/ws/v2/battle';
    }
    return 'ws://127.0.0.1:4140/ws/v2/battle';
  }

  /// List of candidate fallback endpoints to query when trying to discover local/remote backend
  static List<String> get candidateApiHosts {
    final configured = _get('API_HOST');
    if (configured.isNotEmpty) return [configured];
    if (kReleaseMode) return const ['https://api.prep404.app'];
    if (defaultTargetPlatform == TargetPlatform.android) {
      return const [
        'https://api.prep404.app',
        'http://10.0.2.2:4140',
        'http://127.0.0.1:4140',
        'http://localhost:4140',
      ];
    }
    return const [
      'https://api.prep404.app',
      'http://127.0.0.1:4140',
      'http://localhost:4140',
      'http://10.0.2.2:4140',
    ];
  }
}
