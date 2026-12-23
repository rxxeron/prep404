import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';

/// Central Resilient Network Client for Prep404
/// Automatically iterates over candidate hosts with timeout and fallback heuristics
class ResilientApiClient {
  static final ResilientApiClient _instance = ResilientApiClient._internal();
  factory ResilientApiClient() => _instance;
  ResilientApiClient._internal();

  final http.Client _client = http.Client();

  /// Global notifiers for app-wide reactive state management
  static final ValueNotifier<bool> sessionExpiredNotifier = ValueNotifier<bool>(false);
  static final ValueNotifier<bool> slowNetworkNotifier = ValueNotifier<bool>(false);
  static final ValueNotifier<bool> offlineNotifier = ValueNotifier<bool>(false);

  /// True once the server says an admin has blocked this account.
  static final ValueNotifier<bool> accountBlockedNotifier = ValueNotifier<bool>(false);

  static void _noteRefusal(http.Response res) {
    if (res.statusCode == 401) {
      sessionExpiredNotifier.value = true;
    } else if (res.statusCode == 403 && res.body.contains('"account_suspended"')) {
      accountBlockedNotifier.value = true;
    }
  }

  /// Asks the server again; lifts the block only when it accepts the account.
  static Future<void> recheckBlocked(String? token) async {
    final res = await ResilientApiClient().getWithFallback('/api/v2/me',
        headers: {if (token != null) 'Authorization': 'Bearer $token'});
    if (res != null && res.statusCode == 200) accountBlockedNotifier.value = false;
  }

  Map<String, String> get defaultHeaders => {
        'X-Prep404-App-Client': AppConfig.appClientHeader,
        'Accept': 'application/json',
      };

  /// Headers for a request without a body. The server refuses an empty body
  /// that is announced as JSON, so the content type has to go.
  static Map<String, String> withoutBody(Map<String, String> headers) => {
        for (final h in headers.entries)
          if (h.key.toLowerCase() != 'content-type') h.key: h.value,
      };

  /// Executes GET request across all candidate API hosts until first success
  Future<http.Response?> getWithFallback(
    String endpointPath, {
    Map<String, String>? headers,
    Duration timeout = const Duration(seconds: 4),
  }) async {
    final cleanPath = endpointPath.startsWith('/') ? endpointPath : '/$endpointPath';
    final candidateHosts = AppConfig.candidateApiHosts;

    for (final host in candidateHosts) {
      try {
        final uri = Uri.parse('$host$cleanPath');
        final mergedHeaders = {
          ...defaultHeaders,
          if (headers != null) ...headers,
        };
        final res = await _client.get(uri, headers: mergedHeaders).timeout(timeout);
        _noteRefusal(res);
        if (res.statusCode >= 200 && res.statusCode < 500) {
          slowNetworkNotifier.value = false;
          offlineNotifier.value = false;
          return res;
        }
      } on TimeoutException {
        slowNetworkNotifier.value = true;
      } catch (_) {
        offlineNotifier.value = true;
      }
    }
    return null;
  }

  /// Executes POST request across candidate API hosts.
  /// With [keepServerError], a 5xx reply is returned when no host did better,
  /// so the caller can show the server's reason instead of "offline".
  Future<http.Response?> postWithFallback(
    String endpointPath, {
    Object? body,
    Map<String, String>? headers,
    Duration timeout = const Duration(seconds: 5),
    bool keepServerError = false,
  }) async {
    final cleanPath = endpointPath.startsWith('/') ? endpointPath : '/$endpointPath';
    final candidateHosts = AppConfig.candidateApiHosts;

    http.Response? serverError;
    for (final host in candidateHosts) {
      try {
        final uri = Uri.parse('$host$cleanPath');
        final mergedHeaders = {
          ...defaultHeaders,
          'Content-Type': 'application/json',
          if (headers != null) ...headers,
        };
        final res = await _client
            .post(uri, headers: mergedHeaders, body: body)
            .timeout(timeout);
        _noteRefusal(res);
        if (res.statusCode >= 200 && res.statusCode < 500) {
          slowNetworkNotifier.value = false;
          offlineNotifier.value = false;
          return res;
        }
        if (keepServerError) serverError = res;
      } on TimeoutException {
        slowNetworkNotifier.value = true;
      } catch (_) {
        offlineNotifier.value = true;
      }
    }
    return serverError;
  }

  /// Resilient HTTP PUT across candidate API hosts.
  Future<http.Response?> putWithFallback(
    String endpointPath, {
    Object? body,
    Map<String, String>? headers,
    Duration timeout = const Duration(seconds: 5),
  }) async {
    final cleanPath =
        endpointPath.startsWith('/') ? endpointPath : '/$endpointPath';
    final candidateHosts = AppConfig.candidateApiHosts;

    for (final host in candidateHosts) {
      try {
        final uri = Uri.parse('$host$cleanPath');
        final mergedHeaders = {
          ...defaultHeaders,
          'Content-Type': 'application/json',
          if (headers != null) ...headers,
        };
        final res = await _client
            .put(uri, headers: mergedHeaders, body: body)
            .timeout(timeout);
        _noteRefusal(res);
        if (res.statusCode >= 200 && res.statusCode < 500) {
          slowNetworkNotifier.value = false;
          offlineNotifier.value = false;
          return res;
        }
      } on TimeoutException {
        slowNetworkNotifier.value = true;
      } catch (_) {
        offlineNotifier.value = true;
      }
    }
    return null;
  }

  /// Resilient HTTP DELETE across candidate API hosts.
  Future<http.Response?> deleteWithFallback(
    String endpointPath, {
    Map<String, String>? headers,
    Duration timeout = const Duration(seconds: 5),
  }) async {
    final cleanPath =
        endpointPath.startsWith('/') ? endpointPath : '/$endpointPath';
    final candidateHosts = AppConfig.candidateApiHosts;

    for (final host in candidateHosts) {
      try {
        final uri = Uri.parse('$host$cleanPath');
        final mergedHeaders = {
          ...defaultHeaders,
          if (headers != null) ...headers,
        };
        final res = await _client
            .delete(uri, headers: withoutBody(mergedHeaders))
            .timeout(timeout);
        _noteRefusal(res);
        if (res.statusCode >= 200 && res.statusCode < 500) {
          slowNetworkNotifier.value = false;
          offlineNotifier.value = false;
          return res;
        }
      } on TimeoutException {
        slowNetworkNotifier.value = true;
      } catch (_) {
        offlineNotifier.value = true;
      }
    }
    return null;
  }
}
