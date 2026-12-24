import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';
import 'session_renewal.dart';

/// Central Resilient Network Client for Prep404
/// Automatically iterates over candidate hosts with timeout and fallback heuristics
class ResilientApiClient {
  static final ResilientApiClient _instance = ResilientApiClient._internal();
  factory ResilientApiClient() => _instance;
  ResilientApiClient._internal();

  final http.Client _client = http.Client();

  /// How long a request may take unless its caller says otherwise. A phone on
  /// a weak connection, or a busy server, needs more than the 4 seconds this
  /// once was: the page then said it could not load while the answer was on
  /// its way. No connection at all still fails at once.
  static const patience = Duration(seconds: 15);

  /// Global notifiers for app-wide reactive state management
  /// True after a sign-in ended without the learner logging out; the sign-in page says so.
  static final ValueNotifier<bool> sessionExpiredNotifier = ValueNotifier<bool>(false);
  static final ValueNotifier<bool> slowNetworkNotifier = ValueNotifier<bool>(false);
  static final ValueNotifier<bool> offlineNotifier = ValueNotifier<bool>(false);

  /// True once the server says an admin has blocked this account.
  static final ValueNotifier<bool> accountBlockedNotifier = ValueNotifier<bool>(false);

  /// Sends a request with a sign-in that still holds. When the server refuses
  /// it all the same, renews it and sends once more.
  static Future<http.Response> _send(
    Map<String, String> headers,
    Duration timeout,
    Future<http.Response> Function(Map<String, String> headers) request,
  ) async {
    final authorization = await SessionRenewal.before(headers['Authorization']);
    final current = {...headers, if (authorization != null) 'Authorization': authorization};
    final res = await request(current).timeout(timeout);
    final renewed = await SessionRenewal.after(res.statusCode, authorization);
    if (renewed == null) return res;
    return request({...headers, 'Authorization': renewed}).timeout(timeout);
  }

  static void _noteRefusal(http.Response res) {
    if (res.statusCode == 403 && res.body.contains('"account_suspended"')) {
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
    Duration timeout = patience,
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
        final res = await _send(mergedHeaders, timeout,
            (headers) => _client.get(uri, headers: headers));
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
    Duration timeout = patience,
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
        final res = await _send(mergedHeaders, timeout,
            (headers) => _client.post(uri, headers: headers, body: body));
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
    Duration timeout = patience,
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
        final res = await _send(mergedHeaders, timeout,
            (headers) => _client.put(uri, headers: headers, body: body));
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
    Duration timeout = patience,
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
        final res = await _send(withoutBody(mergedHeaders), timeout,
            (headers) => _client.delete(uri, headers: headers));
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
