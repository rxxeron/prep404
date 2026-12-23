import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/widgets/redesign_components.dart';
import 'package:prep404/features/auth/presentation/screens/auth_screen.dart';
import 'package:prep404/features/onboarding/presentation/screens/onboarding_flow_screen.dart';
import 'package:prep404/core/repositories/v2_redesign_repository.dart';
import 'package:prep404/features/redesign/presentation/screens/redesign_app_shell.dart';
import 'package:prep404/features/redesign/presentation/screens/today_screen.dart';

import '../support/fake_v2_api.dart';

void main() {
  testWidgets('AuthScreen adapts between desktop Web split layout and mobile',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: AuthScreen(
          onAuthSuccess: (_, __) {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));

    expect(
      find.text('Crack your admission test.\nOne question at a time.'),
      findsOneWidget,
    );
    expect(find.text('Live Model Tests & Arena'), findsOneWidget);

    tester.view.physicalSize = const Size(400, 800);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(
      find.text('Crack your admission test.\nOne question at a time.'),
      findsNothing,
    );
    expect(find.widgetWithText(ElevatedButton, 'Sign In'), findsOneWidget);
  });

  testWidgets('RedesignAppShell switches between desktop sidebar and bottom nav',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: RedesignAppShell(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));

    const expectedSubtitle = kIsWeb
        ? 'Student Web App · app.prep404.app'
        : 'Student Workspace · Prep404';
    expect(find.text(expectedSubtitle), findsOneWidget);
    expect(find.byType(RedesignBottomNav), findsNothing);

    tester.view.physicalSize = const Size(1280, 340);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text(expectedSubtitle), findsOneWidget);

    tester.view.physicalSize = const Size(400, 800);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text(expectedSubtitle), findsNothing);
    expect(find.byType(RedesignBottomNav), findsOneWidget);
  });

  // 23 Dec, live: one more link pushed the profile off the bottom of a laptop screen.
  for (final height in [650.0, 784.0]) {
    testWidgets('Bhaiya and the profile stay in view at $height px',
        (tester) async {
      tester.view.physicalSize = Size(1280, height);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const ProviderScope(
          child: MaterialApp(home: RedesignAppShell())));
      await tester.pump(const Duration(milliseconds: 600));

      for (final label in ['Ask Bhaiya', 'Account']) {
        expect(tester.getRect(find.text(label)).bottom, lessThan(height),
            reason: '$label is cut off');
      }
      final last = find.text('My classes');
      await tester.ensureVisible(last);
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.getRect(last).bottom,
          lessThan(tester.getRect(find.text('Ask Bhaiya')).top));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('OnboardingFlowScreen adapts between desktop sidebar and mobile',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: OnboardingFlowScreen(
          onCompleted: (_) {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Step 1 of 3 · Personalized setup'), findsOneWidget);
    expect(find.text('Curriculum & medium'), findsOneWidget);

    tester.view.physicalSize = const Size(400, 800);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Step 1 of 3 · Personalized setup'), findsNothing);
    expect(find.text('1. Medium'), findsOneWidget);
  });

  testWidgets('TodayScreen places reviews beside the next step on wide desktop',
      (tester) async {
    tester.view.physicalSize = const Size(1000, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: TodayScreen(
              initialSnapshot:
                  TodaySnapshot.fromJson(today()),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));

    final heroTopLeft = tester.getTopLeft(find.text('YOUR NEXT STEP'));
    final reviewTopLeft =
        tester.getTopLeft(find.textContaining('to review').first);
    expect(reviewTopLeft.dx, greaterThan(heroTopLeft.dx + 200));
    expect((reviewTopLeft.dy - heroTopLeft.dy).abs(), lessThan(80));
  });
}
