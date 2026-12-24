import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';

class MaintenanceStatus {
  final bool enabled;
  final String title;
  final String message;
  final String eta;

  const MaintenanceStatus({
    this.enabled = false,
    this.title = 'Scheduled Maintenance',
    this.message =
        'Prep404 is undergoing quick maintenance to make your experience faster and more reliable. Please check back shortly.',
    this.eta = '',
  });

  factory MaintenanceStatus.fromJson(Map<String, dynamic> json) {
    return MaintenanceStatus(
      enabled: json['enabled'] == true,
      title: (json['title']?.toString().trim().isNotEmpty ?? false)
          ? json['title'].toString().trim()
          : 'Scheduled Maintenance',
      message: (json['message']?.toString().trim().isNotEmpty ?? false)
          ? json['message'].toString().trim()
          : 'Prep404 is undergoing quick maintenance to make your experience faster and more reliable.',
      eta: json['eta']?.toString().trim() ?? '',
    );
  }
}

/// Live remote configuration & feature kill-switches fetched from
/// `GET /api/v2/app/bootstrap` (`app_config` public keys `maintenance` & `features`).
class RemoteConfigService extends ChangeNotifier {
  static final RemoteConfigService _instance = RemoteConfigService._internal();
  factory RemoteConfigService() => _instance;
  RemoteConfigService._internal();

  MaintenanceStatus _maintenance = const MaintenanceStatus();
  Map<String, bool> _features = const {};
  bool _loaded = false;
  bool _refreshing = false;

  MaintenanceStatus get maintenance => _maintenance;
  bool get maintenanceEnabled => _maintenance.enabled;
  bool get isLoaded => _loaded;
  bool get isRefreshing => _refreshing;

  /// Defaults to `true` when unset or offline so cached features keep working.
  bool isFeatureEnabled(String featureKey) => _features[featureKey] ?? true;

  Future<void>? _running;
  DateTime? _readAt;

  /// Asks the server for the current switches. Several calls share one request.
  Future<void> refresh() =>
      _running ??= _read().whenComplete(() => _running = null);

  /// The same, unless they were read in the last minute. Before the first
  /// answer it only waits for a request that is already on its way.
  Future<void> refreshIfOld() async {
    final at = _readAt;
    if (at == null) return _running;
    if (DateTime.now().difference(at) > const Duration(minutes: 1)) {
      await refresh();
    }
  }

  Future<void> _read() async {
    _refreshing = true;
    notifyListeners();
    try {
      for (final host in AppConfig.candidateApiHosts) {
        try {
          final res = await http
              .get(Uri.parse('$host/api/v2/app/bootstrap'))
              .timeout(const Duration(seconds: 6));
          if (res.statusCode == 200) {
            final decoded = jsonDecode(res.body);
            if (decoded is Map<String, dynamic>) {
              final cfg = decoded['config'];
              if (cfg is Map<String, dynamic>) {
                final maint = cfg['maintenance'];
                if (maint is Map<String, dynamic>) {
                  _maintenance = MaintenanceStatus.fromJson(maint);
                } else {
                  _maintenance = const MaintenanceStatus();
                }
                final feats = cfg['features'];
                if (feats is Map<String, dynamic>) {
                  _features = feats.map((k, v) => MapEntry(k, v != false));
                }
              }
              _loaded = true;
              _readAt = DateTime.now();
              break;
            }
          }
        } catch (_) {
          // Try next candidate host
        }
      }
    } finally {
      _refreshing = false;
      notifyListeners();
    }
  }
}
