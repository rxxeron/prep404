import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/widgets/redesign_components.dart';
import 'package:prep404/features/auth/presentation/screens/auth_screen.dart';
import 'package:prep404/features/redesign/presentation/screens/redesign_app_shell.dart';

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
    expect(find.text('Create Account'), findsOneWidget);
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

    expect(find.text('Student Web App · app.prep404.app'), findsOneWidget);
    expect(find.byType(RedesignBottomNav), findsNothing);

    tester.view.physicalSize = const Size(1280, 340);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Student Web App · app.prep404.app'), findsOneWidget);

    tester.view.physicalSize = const Size(400, 800);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Student Web App · app.prep404.app'), findsNothing);
    expect(find.byType(RedesignBottomNav), findsOneWidget);
  });
}
