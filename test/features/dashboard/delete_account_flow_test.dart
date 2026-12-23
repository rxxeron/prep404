import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/theme/app_theme.dart';
import 'package:prep404/features/dashboard/presentation/widgets/delete_account_flow.dart';

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(430, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Widget _host(Future<void> Function(String) onConfirm) => MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => showDialog(
                context: context,
                builder: (_) => DeleteAccountDialog(colors: AppColors.light, onConfirm: onConfirm),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );

void main() {
  test('confirmation word accepts DELETE in any case and the Bangla word', () {
    expect(isDeleteConfirmation('delete'), isTrue);
    expect(isDeleteConfirmation(' DELETE '), isTrue);
    expect(isDeleteConfirmation('মুছুন'), isTrue);
    expect(isDeleteConfirmation('del'), isFalse);
  });

  testWidgets('delete stays disabled until DELETE is typed, then sends the reason', (tester) async {
    _phone(tester);
    String? sent;
    await tester.pumpWidget(_host((r) async => sent = r));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Before you go'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Privacy concerns'));
    await tester.pump();
    final button = find.byKey(const Key('delete-confirm-button'));
    expect(tester.widget<FilledButton>(button).onPressed, isNull);

    await tester.enterText(find.byKey(const Key('delete-confirm-field')), 'delete');
    await tester.pump();
    expect(tester.widget<FilledButton>(button).onPressed, isNotNull);

    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(sent, 'privacy_concerns');
    expect(find.text('Your account is scheduled for deletion and you are signed out.'), findsOneWidget);
    expect(find.text('Before you go'), findsNothing);
  });

  testWidgets('a failed deletion shows the error and Retry works', (tester) async {
    _phone(tester);
    var calls = 0;
    await tester.pumpWidget(_host((r) async {
      calls++;
      if (calls == 1) throw StateError('Account deletion is not configured on the server.');
    }));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('delete-confirm-field')), 'DELETE');
    await tester.pump();
    await tester.tap(find.byKey(const Key('delete-confirm-button')));
    await tester.pumpAndSettle();

    expect(find.text('Could not confirm account deletion'), findsOneWidget);
    expect(find.text('Account deletion is not configured on the server.'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.text('Your account is scheduled for deletion and you are signed out.'), findsOneWidget);
  });

  testWidgets('Keep my account closes without deleting', (tester) async {
    _phone(tester);
    var called = false;
    await tester.pumpWidget(_host((r) async => called = true));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep my account'));
    await tester.pumpAndSettle();
    expect(called, isFalse);
    expect(find.text('Before you go'), findsNothing);
  });
}
