import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/widgets/prep_skeleton.dart';

void main() {
  testWidgets('a loading page shows its outline and says it is loading',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: PrepPageSkeleton(cardCount: 2))));
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.bySemanticsLabel('Loading'), findsOneWidget);
    semantics.dispose();
  });
}
