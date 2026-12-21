import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/models/university_target.dart';
import 'package:prep404/core/models/user_profile.dart';
import 'package:prep404/core/providers/app_providers.dart';
import 'package:prep404/core/routing/app_router.dart';
import 'package:prep404/core/services/supabase_service.dart';
import 'package:prep404/features/onboarding/presentation/screens/onboarding_flow_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('a failed profile request is never read as "not onboarded"',
      (tester) async {
    // Widget tests answer every request with HTTP 400.
    Object? outcome;
    await tester.runAsync(() async {
      try {
        outcome = await SupabaseService().fetchUserProfile('learner-1');
      } catch (e) {
        outcome = e;
      }
    });
    expect(outcome, isA<StateError>());
  });

  testWidgets('a refreshed page comes back once the profile has loaded',
      (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final router = container
        .read(appRouterProvider(() => Completer<void>().future));
    container
        .read(authStateProvider.notifier)
        .setSession(token: 't', name: 'Learner', phone: '');
    router.go(AppRoutes.dashboardBank);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(routerConfig: router),
    ));
    await tester.pump(const Duration(milliseconds: 100));

    // Signed in, profile still loading: wait, don't start onboarding.
    expect(find.byType(OnboardingFlowScreen), findsNothing);

    container.read(userProfileProvider.notifier).setProfile(const UserProfile(
          id: 'learner-1',
          name: 'Learner',
          phone: '',
          medium: StudentMedium.bangla,
          academicBatch: "HSC '25",
          institutionName: 'College',
          targetSelections: {},
        ));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(router.routerDelegate.currentConfiguration.uri.path,
        AppRoutes.dashboardBank);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
