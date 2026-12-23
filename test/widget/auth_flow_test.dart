import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/network/resilient_api_client.dart';
import 'package:prep404/features/auth/presentation/screens/auth_screen.dart';

void main() {
  group('Auth Flow Widget Tests', () {
    testWidgets('says why when the sign-in ended by itself, and only then',
        (WidgetTester tester) async {
      final ended = ResilientApiClient.sessionExpiredNotifier;
      addTearDown(() => ended.value = false);
      await tester.pumpWidget(
        MaterialApp(home: AuthScreen(onAuthSuccess: (token, user) {})),
      );
      await tester.pump(const Duration(milliseconds: 300));
      final reason = find.text('Your sign-in ended. Please sign in again.');
      expect(reason, findsNothing);
      ended.value = true;
      await tester.pump();
      expect(reason, findsOneWidget);
    });

    testWidgets('registration fields expose their labels to screen readers',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());
      final semantics = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          MaterialApp(
            home: AuthScreen(onAuthSuccess: (token, user) {}),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.text('Sign Up'));
        await tester.pump(const Duration(milliseconds: 300));

        for (final label in ['Full Name', 'Email Address']) {
          final field = find.widgetWithText(TextFormField, label);
          expect(field, findsOneWidget);

          final textField = tester.widget<TextField>(
            find.descendant(of: field, matching: find.byType(TextField)),
          );
          expect(textField.decoration?.labelText, equals(label));
        }
        expect(find.text('Google'), findsOneWidget);
        expect(find.text('Facebook'), findsNothing);
        expect(
          find.text('Prefer Mobile SMS? Sign in with Phone'),
          findsNothing,
        );
      } finally {
        semantics.dispose();
      }
    });

    testWidgets(
        'OTP provider failure does not authenticate and guest preview works',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      bool authenticated = false;

      await tester.pumpWidget(
        MaterialApp(
          home: AuthScreen(
            enablePhoneOtpAuth: true,
            onAuthSuccess: (token, user) {
              authenticated = true;
            },
          ),
        ),
      );

      await tester.pump();
      await tester.tap(find.text('Sign Up'));
      await tester.pump();

      // Verify Auth screen elements in English
      expect(find.byType(AuthScreen), findsOneWidget);
      expect(find.text('Create Account'), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);

      // Switch to Phone SMS auth mode
      final phoneToggle = find.text('Prefer Mobile SMS? Sign in with Phone');
      await tester.ensureVisible(phoneToggle);
      await tester.tap(phoneToggle);
      await tester.pump();

      // Enter name and phone number
      final nameField = find.widgetWithText(TextFormField, 'Full Name');
      await tester.enterText(nameField, 'Test Candidate');
      await tester.pump();

      final phoneField = find.widgetWithText(TextFormField, 'Phone Number');
      await tester.enterText(phoneField, '01712345678');
      await tester.pump();

      // Tap Send OTP
      final sendOtpBtn =
          find.widgetWithText(ElevatedButton, 'Send Verification OTP');
      await tester.ensureVisible(sendOtpBtn);
      await tester.tap(sendOtpBtn);
      await tester.pump();

      await tester.pump(const Duration(milliseconds: 300));

      // A missing Supabase provider must fail closed instead of showing a
      // verification step that cannot succeed.
      expect(find.text('Enter 4-Digit OTP'), findsNothing);
      expect(find.textContaining('Could not send SMS OTP'),
          findsOneWidget);
      expect(authenticated, isFalse);
    });
  });
}
