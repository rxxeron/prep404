import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:prep404/core/models/university_target.dart';
import 'package:prep404/core/models/user_profile.dart';
import 'package:prep404/core/network/resilient_api_client.dart';
import 'package:prep404/core/providers/app_providers.dart';
import 'package:prep404/core/repositories/app_bootstrap_repository.dart';
import 'package:prep404/core/routing/app_router.dart';
import 'package:prep404/features/dashboard/presentation/screens/app_shell.dart';
import 'package:prep404/features/redesign/presentation/screens/redesign_app_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _initialize() async {}

void main() {
  testWidgets('app.student_layout = classic brings the old layout back',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(895, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    // The shared API client is created here, so it uses this server.
    var config = <String, String>{'app.student_layout': 'classic'};
    http.runWithClient(
      ResilientApiClient.new,
      () => MockClient((request) async =>
          request.url.path.endsWith('/app/bootstrap')
              ? http.Response(
                  jsonEncode({'success': true, 'config': config}), 200)
              : http.Response('{}', 404)),
    );

    Future<void> openApp() async {
      await AppBootstrapRepository().fetchBootstrap(forceRefresh: true);
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final router = container.read(appRouterProvider(_initialize));
      container
          .read(authStateProvider.notifier)
          .setSession(token: 't', name: 'Learner', phone: '');
      container.read(userProfileProvider.notifier).setProfile(const UserProfile(
            id: 'learner-1',
            name: 'Learner',
            phone: '',
            medium: StudentMedium.bangla,
            academicBatch: "HSC '25",
            institutionName: 'College',
            targetSelections: {},
          ));
      router.go(AppRoutes.dashboard);
      await tester.pumpWidget(UncontrolledProviderScope(
        key: UniqueKey(),
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(seconds: 2));
    }

    await openApp();
    expect(find.byType(AppShell), findsOneWidget);
    expect(find.byType(RedesignAppShell), findsNothing);

    config = {};
    await openApp();
    expect(find.byType(RedesignAppShell), findsOneWidget);
    expect(find.byType(AppShell), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 10));
  });
}
