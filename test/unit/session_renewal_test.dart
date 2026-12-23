// 23 Dec, live: opening the app after the sign-in had run out sent 18 requests with the old one. All were refused, and
// Home said "You're offline" over old data, although the connection was fine.
import 'dart:convert';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:prep404/core/network/resilient_api_client.dart';
import 'package:prep404/core/network/session_renewal.dart';
import 'package:prep404/core/services/cache_service.dart';
import 'package:prep404/features/battle/presentation/controllers/battle_controller.dart';

String signIn(String account, String name, {String? session = 's1'}) =>
    'h.${base64Url.encode(utf8.encode(jsonEncode({'sub': account, if (session != null) 'session_id': session}))).replaceAll('=', '')}.$name';

void main() {
  final oldToken = signIn('learner', 'old'), newToken = signIn('learner', 'new');
  final someoneElse = signIn('someone else', 'new');
  final sameAgain = signIn('learner', 'new', session: 's2');
  var token = oldToken, renewals = 0;
  String? renewed = newToken;
  final sent = <String>[];

  // the client is created once, on first use, so one mock serves every test
  Future<http.Response> server(http.Request r) async {
    final auth = r.headers['authorization'] ?? r.headers['Authorization'];
    sent.add('${r.method} ${auth?.replaceAll(RegExp(r'h\..*\.'), '')} ${r.body}'.trim());
    return http.Response('{}', {newToken, someoneElse, sameAgain}.any((t) => auth == 'Bearer $t') ? 200 : 401);
  }

  Future<T> online<T>(Future<T> Function(ResilientApiClient api) body) =>
      http.runWithClient(() => body(ResilientApiClient()), () => MockClient(server));

  setUp(() {
    dotenv.loadFromString(envString: 'CORE_API_URL=https://api.test', isOptional: true);
    token = oldToken;
    renewals = 0;
    renewed = newToken;
    sent.clear();
    SessionRenewal.instance = SessionRenewal(
      current: () => token,
      refresh: () async {
        renewals++;
        await Future<void>.delayed(const Duration(milliseconds: 20));
        final t = renewed;
        if (t == null) throw Exception('refused');
        return token = t;
      },
    );
  });
  tearDown(() => SessionRenewal.instance = null);

  final old = {'Authorization': 'Bearer $oldToken'};

  test('requests refused together share one renewal and are sent again', () async {
    final all = await online((api) => Future.wait([
          for (var i = 0; i < 5; i++) api.getWithFallback('/api/v2/me/$i', headers: old),
          api.postWithFallback('/api/v2/me/events', headers: old, body: '{"a":1}'),
        ]));
    expect(all.map((r) => r?.statusCode), everyElement(200));
    expect(renewals, 1);
    expect(sent.where((s) => s.startsWith('POST')), ['POST Bearer old {"a":1}', 'POST Bearer new {"a":1}']);
  });

  test('a request still carrying the old sign-in uses the one already renewed', () async {
    token = newToken;
    final res = await online((api) => api.getWithFallback('/api/v2/me', headers: old));
    expect(res?.statusCode, 200);
    expect(renewals, 0);
  });

  test('when the sign-in really ended the refusal is passed on, once', () async {
    renewed = null;
    final res = await online((api) => api.getWithFallback('/api/v2/me', headers: old));
    expect(res?.statusCode, 401);
    expect(sent, hasLength(1));
  });

  test('a new sign-in that is refused as well is not renewed again and again', () async {
    renewed = signIn('learner', 'also refused');
    await online((api) async {
      for (var i = 0; i < 4; i++) {
        final res = await api.getWithFallback('/api/v2/me', headers: {'Authorization': 'Bearer $token'});
        expect(res?.statusCode, 401);
      }
    });
    expect(renewals, 1);
  });

  for (final (who, theirs) in [
    ('someone else', someoneElse),
    ('the same learner after logging out', sameAgain),
  ]) {
    test('a request is never sent again with a new sign-in of $who', () async {
      token = theirs; // signed in before the refusal arrived
      var res = await online((api) => api.postWithFallback('/api/v2/me/events', headers: old, body: '{}'));
      expect(res?.statusCode, 401);
      expect(renewals, 0);

      token = oldToken;
      renewed = theirs; // signed in while the renewal was running
      res = await online((api) => api.postWithFallback('/api/v2/me/events', headers: old, body: '{}'));
      expect(res?.statusCode, 401);
      expect(renewals, 1);
      expect(sent, ['POST Bearer old {}', 'POST Bearer old {}']);
    });
  }

  test('a sign-in that does not name its session is not used to send again', () async {
    token = newToken;
    final unnamed = {'Authorization': 'Bearer ${signIn('learner', 'old', session: null)}'};
    final res = await online((api) => api.getWithFallback('/api/v2/me', headers: unnamed));
    expect(res?.statusCode, 401);
    expect(sent, hasLength(1));
  });

  test('requests that do not go through the shared client are renewed too', () async {
    await http.runWithClient(() async {
      final client = RenewingClient();
      final res = await client.post(Uri.parse('https://api.test/api/v2/ai/chat'), headers: old, body: 'সালাম');
      expect(res.statusCode, 200);
      expect(sent, ['POST Bearer old সালাম', 'POST Bearer new সালাম']);
      client.close();
    }, () => MockClient(server));
  });

  test('the battle page asks for its history again with the renewed sign-in', () async {
    CacheService().write('auth_token', oldToken);
    addTearDown(() => CacheService().write('auth_token', ''));
    await http.runWithClient(() async {
      final battle = BattleController(userId: () => 'learner');
      while (battle.state.isLoadingHistory) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      battle.dispose();
    }, () => MockClient(server));
    expect(sent, containsAllInOrder(['GET Bearer old', 'GET Bearer new']));
  });

  test('a visitor without a sign-in is not renewed', () async {
    final res = await online((api) => api.getWithFallback('/api/v2/exams/feed'));
    expect(res?.statusCode, 401);
    expect(renewals, 0);
  });
}
