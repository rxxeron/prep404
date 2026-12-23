import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Gets a token the server accepts after it refused one.
/// Many requests are refused at once when a sign-in runs out, so they share one renewal.
class SessionRenewal {
  SessionRenewal({required this.current, required this.refresh, this.now = DateTime.now, this.watch = Stopwatch.new});

  /// Set when sign-in is ready.
  static SessionRenewal? instance;

  final String? Function() current;
  final Future<String?> Function() refresh;
  final DateTime Function() now;
  final Stopwatch Function() watch;

  Future<String?>? _running;
  DateTime? _renewedAt, _failedAt;

  /// The last renewed token, when it was asked for and how long it lasts. Its
  /// age is measured, not read from the phone's clock: that may be hours off,
  /// or be set right meanwhile.
  ({String token, DateTime asked, Stopwatch age, Duration lasts})? _latest;

  static const _scheme = 'Bearer ';

  /// The `Authorization` to send a request with. A sign-in that has already run
  /// out would only be refused, so the request waits a moment for a new one.
  /// Without a connection only the first requests wait.
  static Future<String?> before(String? authorization) async {
    final renewal = instance;
    if (renewal == null || !renewal._ranOut(authorization)) return authorization;
    // it may have been renewed meanwhile, also after a try that seemed to fail
    final session = _session(authorization!.substring(_scheme.length)), newest = renewal.current();
    final own = session != null && _session(newest) == session ? '$_scheme$newest' : null;
    if (own != null && !renewal._ranOut(own)) return own;
    // too soon for another try. What the app holds now is still the better guess: the phone's clock may be wrong about it
    if (renewal._justNow(renewal._failedAt)) return own ?? authorization;
    final renewed = await after(401, authorization).timeout(const Duration(seconds: 2), onTimeout: () {
      renewal._failedAt = renewal.now();
      return null;
    });
    return renewed ?? authorization;
  }

  /// The `Authorization` to send a refused request again with, or null when
  /// the refusal stands.
  static Future<String?> after(int status, String? authorization) async {
    if (status != 401 || authorization == null || !authorization.startsWith(_scheme)) return null;
    final token = await instance?._replace(authorization.substring(_scheme.length));
    return token == null ? null : '$_scheme$token';
  }

  /// False for a time that lies ahead: the phone's clock was set back since.
  bool _justNow(DateTime? time) {
    if (time == null) return false;
    final ago = now().difference(time);
    return !ago.isNegative && ago < const Duration(seconds: 30);
  }

  static Map? _claims(String? token) {
    try {
      final payload = base64Url.normalize(token!.split('.')[1]);
      return jsonDecode(utf8.decode(base64Url.decode(payload))) as Map;
    } catch (_) {
      return null;
    }
  }

  bool _ranOut(String? authorization) {
    if (authorization == null || !authorization.startsWith(_scheme)) return false;
    final token = authorization.substring(_scheme.length), latest = _latest;
    if (token == latest?.token) {
      // the stopwatch stands still while the phone sleeps, the clock can be set back
      return latest!.age.elapsed >= latest.lasts || now().difference(latest.asked) >= latest.lasts;
    }
    final end = _claims(token)?['exp'];
    return end is num && end * 1000 <= now().millisecondsSinceEpoch;
  }

  /// The account and session a token belongs to, or null when it can't be
  /// read. A renewed token keeps both; signing in again starts a new session.
  static String? _session(String? token) {
    final claims = _claims(token);
    final account = claims?['sub'], session = claims?['session_id'];
    return account == null || session == null ? null : '$account $session';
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
    final token = current();
    if (token == null || token.isEmpty) return null;
    if (token != refused) return token;
    // a brand-new token was refused too: renewing again would not help
    if (_justNow(_renewedAt)) return null;
    return _running ??= _renew().whenComplete(() => _running = null);
  }

  Future<String?> _renew() async {
    final asked = now(), age = watch()..start();
    try {
      final token = await refresh().timeout(const Duration(seconds: 8));
      _renewedAt = now();
      _failedAt = null;
      final claims = _claims(token), issued = claims?['iat'], end = claims?['exp'];
      if (token != null && issued is num && end is num) {
        _latest = (token: token, asked: asked, age: age, lasts: Duration(seconds: (end - issued).toInt()));
      }
      return token;
    } catch (_) {
      _failedAt = now();
      return null;
    }
  }
}

/// Sends each request with a sign-in that still holds, and once more with a
/// renewed one when the server refuses it.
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
    final authorization = await SessionRenewal.before(request.headers['Authorization']);
    if (authorization != null) request.headers['Authorization'] = authorization;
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
