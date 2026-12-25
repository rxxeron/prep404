import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/community_link.dart';
import '../models/university_target.dart';
import '../network/resilient_api_client.dart';
import '../services/cache_service.dart';
import '../services/supabase_service.dart';

class PlatformRemoteSettings {
  final String minSupportedVersion;
  final String latestVersion;
  final bool maintenanceMode;
  final String maintenanceMessage;
  final String checkoutMode;

  const PlatformRemoteSettings({
    this.minSupportedVersion = '1.0.0',
    this.latestVersion = '1.0.0',
    this.maintenanceMode = false,
    this.maintenanceMessage = '',
    this.checkoutMode = 'sandbox',
  });

  factory PlatformRemoteSettings.fromJson(Map<String, dynamic> json) {
    return PlatformRemoteSettings(
      minSupportedVersion: json['minSupportedVersion']?.toString() ?? '1.0.0',
      latestVersion: json['latestVersion']?.toString() ?? '1.0.0',
      maintenanceMode: json['maintenanceMode'] == true,
      maintenanceMessage: json['maintenanceMessage']?.toString() ?? '',
      checkoutMode: json['checkoutMode']?.toString() ?? 'sandbox',
    );
  }
}

class AppFeatureFlags {
  final bool enableAiMentor;
  final bool enable1v1Battle;
  final bool enablePrintableOmr;
  final bool enableBkashCheckout;
  final bool enableNagadCheckout;
  final bool enableCardCheckout;
  final bool enableDashboardPromos;

  const AppFeatureFlags({
    this.enableAiMentor = true,
    this.enable1v1Battle = true,
    this.enablePrintableOmr = true,
    this.enableBkashCheckout = true,
    this.enableNagadCheckout = true,
    this.enableCardCheckout = true,
    this.enableDashboardPromos = true,
  });

  factory AppFeatureFlags.fromJson(Map<String, dynamic> json) {
    return AppFeatureFlags(
      enableAiMentor: json['enableAiMentor'] != false,
      enable1v1Battle: json['enable1v1Battle'] != false,
      enablePrintableOmr: json['enablePrintableOmr'] != false,
      enableBkashCheckout: json['enableBkashCheckout'] != false,
      enableNagadCheckout: json['enableNagadCheckout'] != false,
      enableCardCheckout: json['enableCardCheckout'] != false,
      enableDashboardPromos: json['enableDashboardPromos'] != false,
    );
  }
}

class DashboardSectionConfig {
  final String id;
  final bool enabled;
  final int order;

  const DashboardSectionConfig({
    required this.id,
    this.enabled = true,
    this.order = 0,
  });

  factory DashboardSectionConfig.fromJson(Map<String, dynamic> json) {
    return DashboardSectionConfig(
      id: json['id']?.toString() ?? '',
      enabled: json['enabled'] != false,
      order: (json['order'] as num?)?.toInt() ?? 0,
    );
  }
}

class PromotionalBannerConfig {
  final String id;
  final String title;
  final String subtitle;
  final String badge;
  final String actionRoute;
  final List<String> gradientHex;
  final bool isActive;

  const PromotionalBannerConfig({
    required this.id,
    required this.title,
    required this.subtitle,
    this.badge = '',
    this.actionRoute = '/upgrade',
    this.gradientHex = const ['#542747', '#7A3667', '#FF7A36'],
    this.isActive = true,
  });

  factory PromotionalBannerConfig.fromJson(Map<String, dynamic> json) {
    final rawGrad = json['gradientHex'] as List? ?? const [];
    return PromotionalBannerConfig(
      id: json['id']?.toString() ?? 'promo',
      title: json['title']?.toString() ?? '',
      subtitle: json['subtitle']?.toString() ?? '',
      badge: json['badge']?.toString() ?? '',
      actionRoute: json['actionRoute']?.toString() ?? '/upgrade',
      gradientHex: rawGrad.isNotEmpty
          ? rawGrad.map((e) => e.toString()).toList()
          : const ['#542747', '#7A3667', '#FF7A36'],
      isActive: json['isActive'] != false,
    );
  }
}

class DashboardLayoutConfig {
  final List<DashboardSectionConfig> sections;
  final List<PromotionalBannerConfig> promotionalBanners;

  const DashboardLayoutConfig({
    this.sections = const [],
    this.promotionalBanners = const [],
  });

  factory DashboardLayoutConfig.fromJson(Map<String, dynamic> json) {
    final rawSections = json['sections'] as List? ?? const [];
    final rawBanners = json['promotionalBanners'] as List? ?? const [];
    final parsedSections = rawSections
        .whereType<Map>()
        .map((e) => DashboardSectionConfig.fromJson(Map<String, dynamic>.from(e)))
        .where((s) => s.enabled && s.id.isNotEmpty)
        .toList()
      ..sort((a, b) => a.order.compareTo(b.order));
    final parsedBanners = rawBanners
        .whereType<Map>()
        .map((e) => PromotionalBannerConfig.fromJson(Map<String, dynamic>.from(e)))
        .where((b) => b.isActive && b.title.isNotEmpty)
        .toList();
    return DashboardLayoutConfig(
      sections: parsedSections,
      promotionalBanners: parsedBanners,
    );
  }

  bool isSectionEnabled(String sectionId) {
    if (sections.isEmpty) return true;
    return sections.any((s) => s.id == sectionId && s.enabled);
  }
}

/// Central Server-Driven Application Bootstrap & Dynamic Config Repository.
/// Communicates exclusively with `/api/v1/app/bootstrap` through the API Gateway (:4040).
class AppBootstrapRepository {
  static final AppBootstrapRepository _instance = AppBootstrapRepository._internal();
  factory AppBootstrapRepository() => _instance;
  AppBootstrapRepository._internal();

  static const String _cacheKey = 'app_bootstrap_snapshot_v1';
  final CacheService _cache = CacheService();

  Map<String, dynamic>? _memorySnapshot;
  bool _hasCompleteBootstrap = false;

  /// Settings that arrived stay for as long as the app runs, so one test would
  /// decide for the next.
  @visibleForTesting
  void debugForget() {
    _memorySnapshot = null;
    _hasCompleteBootstrap = false;
  }

  List<PrivateUniversity> _typedUniversities = [];

  List<PrivateUniversity> get cachedTypedUniversities {
    if (_typedUniversities.isNotEmpty) return _typedUniversities;
    final snap = _readCachedSnapshot();
    if (snap != null) {
      _hydrateFromSnapshot(snap);
    }
    return _typedUniversities;
  }

  PlatformRemoteSettings get platformSettings {
    final snap = _memorySnapshot ?? _readCachedSnapshot() ?? const {};
    final raw = snap['platformSettings'];
    if (raw is Map) {
      return PlatformRemoteSettings.fromJson(Map<String, dynamic>.from(raw));
    }
    return const PlatformRemoteSettings();
  }

  AppFeatureFlags get featureFlags {
    final snap = _memorySnapshot ?? _readCachedSnapshot() ?? const {};
    final raw = snap['featureFlags'];
    if (raw is Map) {
      return AppFeatureFlags.fromJson(Map<String, dynamic>.from(raw));
    }
    return const AppFeatureFlags();
  }

  /// The signed-in layout. The redesign is the default; setting the public
  /// app-config key `app.student_layout` to `classic` brings the six-tab layout
  /// back without an app release (PUT /api/v2/management/app-config/:key).
  bool get useClassicLayout {
    final snap = _memorySnapshot ?? _readCachedSnapshot() ?? const {};
    final config = snap['config'];
    return config is Map && config['app.student_layout'] == 'classic';
  }

  /// The panda companion is on unless the public app-config key
  /// `feature.panda` is false, which hides it for everyone without a release.
  bool get isPandaAllowed {
    final snap = _memorySnapshot ?? _readCachedSnapshot() ?? const {};
    final config = snap['config'];
    return !(config is Map && config['feature.panda'] == false);
  }

  /// The short games with the panda, off with `feature.panda_games` = false.
  bool get arePandaGamesAllowed {
    final snap = _memorySnapshot ?? _readCachedSnapshot() ?? const {};
    final config = snap['config'];
    return !(config is Map && config['feature.panda_games'] == false);
  }

  /// The panda's tour from the public app-config key `panda.tour`, if set.
  Object? get pandaTour {
    final snap = _memorySnapshot ?? _readCachedSnapshot() ?? const {};
    final config = snap['config'];
    return config is Map ? config['panda.tour'] : null;
  }

  /// What the panda says at study moments, from the public app-config key
  /// `panda.moments`, if set.
  Object? get pandaMoments {
    final snap = _memorySnapshot ?? _readCachedSnapshot() ?? const {};
    final config = snap['config'];
    return config is Map ? config['panda.moments'] : null;
  }

  DashboardLayoutConfig get dashboardLayout {
    final snap = _memorySnapshot ?? _readCachedSnapshot() ?? const {};
    final raw = snap['dashboardLayout'];
    if (raw is Map) {
      return DashboardLayoutConfig.fromJson(Map<String, dynamic>.from(raw));
    }
    return const DashboardLayoutConfig();
  }

  List<Map<String, String>> get aiStarterPrompts {
    final snap = _memorySnapshot ?? _readCachedSnapshot() ?? const {};
    final raw = snap['aiStarterPrompts'];
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => {
                'label': (e['label'] ?? '').toString(),
                'prompt': (e['prompt'] ?? '').toString(),
              })
          .where((e) => e['label']!.isNotEmpty && e['prompt']!.isNotEmpty)
          .toList();
    }
    return const [];
  }

  List<CommunityLink> get communityLinks {
    final snap = _memorySnapshot ?? _readCachedSnapshot() ?? const {};
    final raw = snap['communityLinks'];
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => CommunityLink.fromJson(Map<String, dynamic>.from(e)))
          .where((l) => l.isActive)
          .toList();
    }
    return const [];
  }

  List<Map<String, dynamic>> get rawUniversities {
    final snap = _memorySnapshot ?? _readCachedSnapshot() ?? const {};
    final raw = snap['universities'];
    if (raw is List) {
      return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return const [];
  }

  List<Map<String, dynamic>> get rawAcademicSubjects {
    final snap = _memorySnapshot ?? _readCachedSnapshot() ?? const {};
    final raw = snap['academicSubjects'];
    if (raw is List) {
      return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return const [];
  }

  /// Waits for [bootstrap], at most [limit], so settings that are read once (the
  /// layout) come from the server. On a slow connection the saved ones apply.
  static Future<void> settle(Future<Map<String, dynamic>> bootstrap,
      {Duration limit = const Duration(seconds: 3)}) async {
    try {
      await bootstrap.timeout(limit);
    } catch (_) {}
  }

  /// Fires when settings arrive from the server, for screens already open.
  static final ValueNotifier<int> changes = ValueNotifier<int>(0);

  DateTime? _fetchedAt;

  /// [maxAge] asks the server again when the settings in memory are older.
  Future<Map<String, dynamic>> fetchBootstrap(
      {bool forceRefresh = false, Duration? maxAge}) async {
    final fetchedAt = _fetchedAt;
    final tooOld = maxAge != null &&
        (fetchedAt == null || DateTime.now().difference(fetchedAt) > maxAge);
    if (!forceRefresh &&
        !tooOld &&
        _hasCompleteBootstrap &&
        _memorySnapshot != null) {
      return _memorySnapshot!;
    }

    try {
      final token = SupabaseService().currentAccessToken;
      final endpoint = forceRefresh
          ? '/api/v2/app/bootstrap?forceRefresh=true'
          : '/api/v2/app/bootstrap';
      final res = await ResilientApiClient().getWithFallback(
        endpoint,
        headers: {
          'Accept': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );
      if (res != null && res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic>) {
          final existingUnis = (_memorySnapshot ?? _readCachedSnapshot())?['universities'];
          final incomingUnis = decoded['universities'];
          if ((incomingUnis is! List || incomingUnis.isEmpty) &&
              existingUnis is List &&
              existingUnis.isNotEmpty) {
            decoded['universities'] = existingUnis;
          }
          _cache.write(_cacheKey, jsonEncode(decoded));
          _hydrateFromSnapshot(decoded, complete: true);
          _fetchedAt = DateTime.now();
          changes.value++;
          return decoded;
        }
      }
    } catch (_) {}

    final cached = _readCachedSnapshot();
    if (cached != null) {
      _hydrateFromSnapshot(cached);
      return cached;
    }

    return const {'success': false};
  }

  Map<String, dynamic>? _readCachedSnapshot() {
    final raw = _cache.read<String>(_cacheKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {}
    return null;
  }

  void cacheFallbackUniversities(List<Map<String, dynamic>> rawUniversities) {
    if (rawUniversities.isEmpty) return;
    final current = Map<String, dynamic>.from(_memorySnapshot ?? _readCachedSnapshot() ?? const {});
    current['universities'] = rawUniversities;
    _cache.write(_cacheKey, jsonEncode(current));
    _hydrateFromSnapshot(current);
  }

  void _hydrateFromSnapshot(Map<String, dynamic> snap, {bool complete = false}) {
    _memorySnapshot = snap;
    if (complete) {
      _hasCompleteBootstrap = true;
    }
    final rawUnis = snap['universities'];
    if (rawUnis is List) {
      _typedUniversities = rawUnis
          .whereType<Map>()
          .map((u) => PrivateUniversity.fromJson(Map<String, dynamic>.from(u)))
          .toList();
    }
  }
}
