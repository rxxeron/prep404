import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Gets a token the server accepts after it refused one.
/// Many requests are refused at once when a sign-in runs out, so they share one renewal.
class SessionRenewal {
  SessionRenewal({required this.current, required this.refresh});

  /// Set when sign-in is ready.
  static SessionRenewal? instance;

  final String? Function() current;
  final Future<String?> Function() refresh;

  Future<String?>? _running;
  DateTime? _renewedAt;

  /// The `Authorization` to send a refused request again with, or null when
  /// the refusal stands.
  static Future<String?> after(int status, String? authorization) async {
    const scheme = 'Bearer ';
    if (status != 401 || authorization == null || !authorization.startsWith(scheme)) return null;
    final token = await instance?._replace(authorization.substring(scheme.length));
    return token == null ? null : '$scheme$token';
  }

  /// The account and session a token belongs to, or null when it can't be
  /// read. A renewed token keeps both; signing in again starts a new session.
  static String? _session(String? token) {
    try {
      final payload = base64Url.normalize(token!.split('.')[1]);
      final claims = jsonDecode(utf8.decode(base64Url.decode(payload))) as Map;
      final account = claims['sub'], session = claims['session_id'];
      return account == null || session == null ? null : '$account $session';
    } catch (_) {
      return null;
    }
  }

  Future<String?> _replace(String refused) async {
    // Someone else may have signed in on this phone since the request left.
    // Their sign-in must never carry another learner's request.
    final session = _session(refused);
    if (session == null) return null;
    final token = await _newer(refused);
    return _session(token) == session && _session(current()) == session ? token : null;
  }

  Future<String?> _newer(String refused) async {
    final now = current();
    if (now == null || now.isEmpty) return null;
    if (now != refused) return now;
    // a brand-new token was refused too: renewing again would not help
    final last = _renewedAt;
    if (last != null && DateTime.now().difference(last) < const Duration(seconds: 30)) {
      return null;
    }
    return _running ??= _renew().whenComplete(() => _running = null);
  }

  Future<String?> _renew() async {
    try {
      final token = await refresh().timeout(const Duration(seconds: 8));
      _renewedAt = DateTime.now();
      return token;
    } catch (_) {
      return null;
    }
  }
}

/// Sends a request again with a renewed sign-in when the one it had ran out.
class RenewingClient extends http.BaseClient {
  final http.Client _inner = http.Client();

  /// One request with a client of its own, closed when the answer is in.
  static Future<T> once<T>(Future<T> Function(http.Client client) request) async {
    final client = RenewingClient();
    try {
      return await request(client);
    } finally {
      client.close();
    }
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final res = await _inner.send(request);
    if (request is! http.Request) return res;
    final renewed = await SessionRenewal.after(res.statusCode, request.headers['Authorization']);
    if (renewed == null) return res;
    // not awaited: the session was checked just now and must not change first
    res.stream.drain<void>().ignore();
    return _inner.send(http.Request(request.method, request.url)
      ..headers.addAll({...request.headers, 'Authorization': renewed})
      ..bodyBytes = request.bodyBytes);
  }

  @override
  void close() => _inner.close();
}
