import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/repositories/learning_insights_repository.dart';
import 'package:prep404/core/routing/app_router.dart';
import 'package:prep404/features/redesign/presentation/screens/practice_topics_screen.dart';

import '../support/fake_v2_api.dart';

void main() {
  testWidgets('Rankings opens from Practice even when topics fail to load',
      (tester) async {
    tester.view.physicalSize = const Size(400, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final opened = <String>[];
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: RedesignPracticeTopicsScreen(
                insights: LearningInsightsRepository(client: FakeV2Api()),
                onOpen: opened.add))));
    await tester.pumpAndSettle();
    expect(find.text('Couldn’t load the topics'), findsOneWidget);
    await tester.tap(find.text('Rankings'));
    expect(opened, [AppRoutes.dashboardRanks]);
  });
}
