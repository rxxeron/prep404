import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:prep404/core/network/resilient_api_client.dart';
import 'package:prep404/core/widgets/account_blocked_screen.dart';

void main() {
  final blocked = ResilientApiClient.accountBlockedNotifier;
  setUp(() {
    dotenv.loadFromString(
        envString: 'CORE_API_URL=https://api.test', isOptional: true);
    blocked.value = false;
  });
  tearDown(() => blocked.value = false);

  test('only a block refusal marks the account as blocked', () async {
    // the client is created once, on first use, so one mock serves every call
    var reply = http.Response('{"error":"forbidden"}', 403);
    await http.runWithClient(() async {
      final api = ResilientApiClient();
      await api.getWithFallback('/api/v2/me');
      expect(blocked.value, isFalse);
      reply = http.Response('{"error":"account_suspended"}', 403);
      await api.getWithFallback('/api/v2/me');
      expect(blocked.value, isTrue);
      await ResilientApiClient.recheckBlocked('t');
      expect(blocked.value, isTrue, reason: 'still blocked');
      reply = http.Response('{}', 200);
      await ResilientApiClient.recheckBlocked('t');
      expect(blocked.value, isFalse);
    }, () => MockClient((_) async => reply));
  });

  testWidgets('says what happened and offers a way out', (tester) async {
    var checks = 0, outs = 0;
    await tester.pumpWidget(MaterialApp(
        home: AccountBlockedScreen(
            onCheckAgain: () async => checks++, onSignOut: () async => outs++)));
    expect(find.text('Your account is blocked'), findsOneWidget);
    await tester.tap(find.text('Check again'));
    await tester.pump();
    await tester.tap(find.text('Sign Out'));
    await tester.pump();
    expect([checks, outs], [1, 1]);
  });
}
