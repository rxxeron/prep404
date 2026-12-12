import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/widgets/prep404_logo.dart';
import 'package:prep404/features/redesign/presentation/screens/paywall_checkout_screen.dart';
import 'package:prep404/features/redesign/presentation/screens/practice_feedback_screen.dart';
import 'package:prep404/features/redesign/presentation/screens/welcome_screen.dart';

void main() {
  group('Figma Redesign Phase 2 Tests', () {
    testWidgets('RedesignWelcomeScreen uses Prep404Logo and interactive preview',
        (tester) async {
      bool triedFree = false;

      await tester.pumpWidget(
        MaterialApp(
          home: RedesignWelcomeScreen(
            onTryFree: () => triedFree = true,
            onSignIn: () {},
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(Prep404Logo), findsOneWidget);
      expect(
        find.text('Get admission-ready in one short session a day.'),
        findsOneWidget,
      );
      expect(find.text('BUET 2022 · PHYSICS'), findsOneWidget);
      expect(find.text('Try 3 questions free'), findsOneWidget);

      await tester.tap(find.text('Try 3 questions free'));
      expect(triedFree, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 400));
    });

    testWidgets(
        'PracticeFeedbackScreen locks answer on check and reaches SessionResultScreen',
        (tester) async {
      const items = [
        PracticeFeedbackItem(
          id: 'q1',
          stem: 'একটি বস্তুর ভর 2 kg এবং ত্বরণ 3 m/s²। বস্তুটির উপর বল কত?',
          options: ['1.5 N', '5 N', '6 N', '9 N'],
          correctIndex: 2,
          explanation: 'F = ma = 2 × 3 = 6 N.',
          topicTag: 'নিউটনের গতিসূত্র',
        ),
      ];

      await tester.pumpWidget(
        const MaterialApp(
          home: PracticeFeedbackScreen(items: items),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('5 N'));
      await tester.pump();
      await tester.tap(find.text('Check answer'));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.textContaining('Not quite. F = ma'), findsOneWidget);

      await tester.tap(find.text('See session result'));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Session complete'), findsOneWidget);
      expect(find.text('Today’s 20-minute goal is done'), findsOneWidget);
      expect(find.text('1 mistakes are ready to fix'), findsOneWidget);
      expect(find.text('নিউটনের গতিসূত্র'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 400));
    });

    testWidgets(
        'RedesignPaywallScreen navigates to Checkout with SSLCommerz and SMS auto-match TrxID',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: RedesignPaywallScreen(),
        ),
      );
      await tester.pump();

      expect(find.text('Keep practising with Pro'), findsOneWidget);
      expect(find.text('Pro Season'), findsOneWidget);
      expect(find.text('Have a coupon code?'), findsOneWidget);

      await tester.tap(find.text('Continue with Pro Season · ৳499'));
      await tester.pumpAndSettle();

      expect(find.text('Checkout'), findsOneWidget);
      expect(
        find.text(
            'Pay via SSLCommerz (bKash, Nagad, or card). Pro turns on right away.'),
        findsOneWidget,
      );
      expect(
        find.text(
            'From your bKash or Nagad personal account. Auto-matched by SMS, or checked within 30 min.'),
        findsOneWidget,
      );
      expect(
        find.text(
            '6–30 letters and numbers (TrxID from your bKash or Nagad SMS)'),
        findsOneWidget,
      );
    });
  });
}
