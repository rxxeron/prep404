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

String signIn(String account, String name, {String? session = 's1', Duration? endsIn, DateTime? issued}) {
  final ends = endsIn == null ? null : (issued ?? DateTime.now()).add(endsIn);
  final claims = {
    'sub': account,
    if (session != null) 'session_id': session,
    if (issued != null) 'iat': issued.millisecondsSinceEpoch ~/ 1000,
    if (ends != null) 'exp': ends.millisecondsSinceEpoch ~/ 1000,
  };
  return 'h.${base64Url.encode(utf8.encode(jsonEncode(claims))).replaceAll('=', '')}.$name';
}

/// A stopwatch the test moves on by hand.
class HandWatch implements Stopwatch {
  HandWatch(this.time);
  final Duration Function() time;
  Duration _from = Duration.zero;
  @override
  void start() => _from = time();
  @override
  Duration get elapsed => time() - _from;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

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

  // 23 Dec, live: Home sent 19 requests with a sign-in it could tell had run out, and then all of them again.
  group('a sign-in that has already run out', () {
    final ranOut = signIn('learner', 'old', endsIn: const Duration(minutes: -5));
    final headers = {'Authorization': 'Bearer $ranOut'};
    setUp(() => token = ranOut);

    test('is renewed before the first requests are sent', () async {
      final all = await online((api) => Future.wait([
            for (var i = 0; i < 5; i++) api.getWithFallback('/api/v2/me/$i', headers: headers),
            api.postWithFallback('/api/v2/me/events', headers: headers, body: '{"a":1}'),
          ]));
      expect(all.map((r) => r?.statusCode), everyElement(200));
      expect(renewals, 1);
      expect(sent, hasLength(6));
      expect(sent, everyElement(contains('Bearer new')));
    });

    test('is renewed first for requests outside the shared client too', () async {
      await http.runWithClient(() async {
        final res = await RenewingClient.once(
            (client) => client.post(Uri.parse('https://api.test/api/v2/ai/chat'), headers: headers, body: 'সালাম'));
        expect(res.statusCode, 200);
      }, () => MockClient(server));
      expect(sent, ['POST Bearer new সালাম']);
    });

    test('is never replaced by the sign-in of someone else', () async {
      renewed = someoneElse;
      final res = await online((api) => api.postWithFallback('/api/v2/me/events', headers: headers, body: '{}'));
      expect(res?.statusCode, 401);
      expect(sent, ['POST Bearer old {}']);
    });

    test('holds requests up only once when there is no connection', () async {
      SessionRenewal.instance = SessionRenewal(
        current: () => token,
        refresh: () => Future.delayed(const Duration(seconds: 6), () => throw Exception('offline')),
      );
      final noConnection = MockClient((_) async => throw http.ClientException('offline'));
      final watch = Stopwatch()..start();
      await http.runWithClient(() async {
        for (var i = 0; i < 4; i++) {
          await expectLater(
              RenewingClient.once((client) => client.get(Uri.parse('https://api.test/$i'), headers: headers)),
              throwsA(isA<http.ClientException>()));
        }
      }, () => noConnection);
      expect(watch.elapsed, lessThan(const Duration(seconds: 3)));
    });

    test('renewed by the app itself after a failed try is used at once', () async {
      renewed = null;
      await online((api) => api.getWithFallback('/api/v2/me', headers: headers));
      token = newToken; // stored a moment later
      sent.clear();
      final res = await online((api) => api.getWithFallback('/api/v2/me', headers: headers));
      expect(res?.statusCode, 200);
      expect(sent, ['GET Bearer new']);
    });
  });

  group('a phone with a wrong clock', () {
    // the phone's time; the server's is two hours behind it
    late DateTime phone;
    var awake = Duration.zero; // stands still while the phone sleeps
    const ahead = Duration(hours: 2), lasts = Duration(hours: 1);
    var fails = false;
    var slow = Duration.zero; // how long a renewal takes
    Future<int> requests(int n) async {
      await http.runWithClient(() async {
        for (var i = 0; i < n; i++) {
          await RenewingClient.once(
              (client) => client.get(Uri.parse('https://api.test/$i'), headers: {'Authorization': 'Bearer $token'}));
        }
      }, () => MockClient((_) async => http.Response('{}', 200)));
      return renewals;
    }

    setUp(() {
      fails = false;
      slow = awake = Duration.zero;
      phone = DateTime.now().add(ahead);
      token = signIn('learner', 'old', issued: phone.subtract(ahead), endsIn: lasts);
      SessionRenewal.instance = SessionRenewal(
        now: () => phone,
        watch: () => HandWatch(() => awake),
        current: () => token,
        refresh: () async {
          renewals++;
          phone = phone.add(slow);
          awake += slow;
          if (fails) throw Exception('offline');
          return token = signIn('learner', 'new $renewals', issued: phone.subtract(ahead), endsIn: lasts);
        },
      );
    });

    test('renews once, and again only when the sign-in has really run out', () async {
      expect(await requests(2), 1);
      phone = phone.add(const Duration(minutes: 50));
      expect(await requests(2), 1);
      phone = phone.add(const Duration(minutes: 11));
      expect(await requests(2), 2);
    });

    test('notices the end of the sign-in after its clock was set right', () async {
      expect(await requests(1), 1);
      phone = phone.subtract(ahead);
      expect(await requests(2), 1);
      phone = phone.add(const Duration(minutes: 61));
      awake += const Duration(minutes: 61);
      expect(await requests(1), 2);
    });

    test('counts from the moment the renewal was asked for, not when it arrived', () async {
      slow = const Duration(seconds: 6);
      expect(await requests(1), 1);
      phone = phone.add(lasts - slow);
      expect(await requests(1), 2);
    });

    test('uses a sign-in the app renewed by itself, also right after a failed renewal', () async {
      fails = true;
      final sentWith = <String?>[];
      Future<void> request(String withToken) => http.runWithClient(
          () => RenewingClient.once(
              (client) => client.get(Uri.parse('https://api.test/me'), headers: {'Authorization': 'Bearer $withToken'})),
          () => MockClient((r) async {
                sentWith.add(r.headers['Authorization']);
                return http.Response('{}', 200);
              }));
      final ranOut = token;
      await request(ranOut);
      final byItself = token = signIn('learner', 'by itself', issued: phone.subtract(ahead), endsIn: lasts);
      await request(ranOut);
      expect(sentWith, ['Bearer $ranOut', 'Bearer $byItself']);
    });

    test('tries again after a failed renewal when the clock is set back', () async {
      fails = true;
      expect(await requests(3), 1);
      phone = phone.subtract(const Duration(minutes: 5));
      expect(await requests(3), 2);
    });
  });

  test('a sign-in that still holds is sent as it is', () async {
    token = signIn('learner', 'old', endsIn: const Duration(minutes: 5));
    await http.runWithClient(
        () => RenewingClient.once(
            (client) => client.get(Uri.parse('https://api.test/api/v2/me'), headers: {'Authorization': 'Bearer $token'})),
        () => MockClient((r) async {
              sent.add(r.headers['Authorization'] ?? '');
              return http.Response('{}', 200);
            }));
    expect(sent, ['Bearer $token']);
    expect(renewals, 0);
  });

  test('a visitor without a sign-in is not renewed', () async {
    final res = await online((api) => api.getWithFallback('/api/v2/exams/feed'));
    expect(res?.statusCode, 401);
    expect(renewals, 0);
  });
}
