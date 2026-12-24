import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:prep404/core/services/remote_config_service.dart';
import 'package:prep404/core/widgets/feature_gate.dart';

void main() {
  /// Lets the app read the switches from a server that answers [features].
  Future<void> switches(WidgetTester tester, String features) async {
    await tester.runAsync(() => http.runWithClient(
        () => RemoteConfigService().refresh(),
        () => MockClient((_) async => http.Response(
            '{"config": {"features": $features}}', 200))));
    await tester.pump();
  }

  Widget page() => MaterialApp(
        home: FeatureGate(
            feature: 'mistakeVault', builder: (_) => const Text('My mistakes')),
      );
  final off = find.text('This is switched off for a short while');

  setUp(() => dotenv.loadFromString(
      envString: 'API_HOST=https://api.test', isOptional: true));

  testWidgets('a page opened while its part is off says so, and opens again',
      (tester) async {
    await switches(tester, '{"mistakeVault": false}');
    await tester.pumpWidget(page());
    expect(off, findsOneWidget);
    expect(find.text('My mistakes'), findsNothing);
    await switches(tester, '{"mistakeVault": true}');
    expect(find.text('My mistakes'), findsOneWidget);
  });

  testWidgets('somebody already on the page stays there', (tester) async {
    await switches(tester, '{"mistakeVault": true}');
    await tester.pumpWidget(page());
    await switches(tester, '{"mistakeVault": false}');
    expect(find.text('My mistakes'), findsOneWidget);
  });

  testWidgets('another part that is off changes nothing here', (tester) async {
    await switches(tester, '{"battles": false}');
    await tester.pumpWidget(page());
    expect(find.text('My mistakes'), findsOneWidget);
  });

  testWidgets('the button leads back', (tester) async {
    await switches(tester, '{"mistakeVault": false}');
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => FeatureGate(
                  feature: 'mistakeVault',
                  builder: (_) => const Text('My mistakes')))),
          child: const Text('Open'),
        ),
      ),
    ));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(off, findsOneWidget);
    await tester.tap(find.text('Go back'));
    await tester.pumpAndSettle();
    expect(find.text('Open'), findsOneWidget);
  });
}
