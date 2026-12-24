import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/main.dart';

void main() {
  testWidgets('shows an announced startup state before sign-in is ready',
      (tester) async {
    final initialization = Completer<void>();
    final semantics = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        Prep404App(initializeApp: () => initialization.future),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Preparing your study space…'), findsOneWidget);
      expect(find.bySemanticsLabel('Loading Prep404'), findsOneWidget);

      initialization.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      // Opens on Sign In: the tab and the button.
      expect(find.text('Sign In'), findsNWidgets(2));
    } finally {
      semantics.dispose();
    }
  });

  // Sentry, 23 and 24 Dec: "Null check operator used on a null value".
  testWidgets('a page left before startup is done causes no error',
      (tester) async {
    final initialization = Completer<void>();
    await tester.pumpWidget(
      Prep404App(initializeApp: () => initialization.future),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpWidget(const SizedBox.shrink());
    initialization.complete();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
