// 25 Dec: changing a target opened the whole setup from step 1, and the old target stayed on Home afterwards.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:prep404/core/models/university_target.dart';
import 'package:prep404/core/models/user_profile.dart';
import 'package:prep404/core/network/resilient_api_client.dart';
import 'package:prep404/core/providers/app_providers.dart' hide AuthState;
import 'package:prep404/core/repositories/app_bootstrap_repository.dart';
import 'package:prep404/core/routing/app_router.dart';
import 'package:prep404/core/services/cache_service.dart';
import 'package:prep404/core/services/supabase_service.dart';
import 'package:prep404/core/services/university_roadmap_service.dart';
import 'package:prep404/features/onboarding/presentation/controllers/onboarding_controller.dart';
import 'package:prep404/features/onboarding/presentation/screens/onboarding_flow_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthState, User;

class _Supabase implements SupabaseService {
  _Supabase(this.load);
  final Future<UserProfile?> Function() load;
  @override
  bool get isInitialized => false;
  @override
  Stream<AuthState> get authStateChanges => const Stream.empty();
  @override
  User? get currentUser => null;
  @override
  Future<UserProfile?> fetchUserProfile([String? uid]) => load();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _user = User(
    id: 'learner-1',
    appMetadata: {},
    userMetadata: {},
    aud: 'authenticated',
    createdAt: '2030-01-01T00:00:00Z');

const _learner = UserProfile(
  id: 'learner-1',
  name: 'Learner',
  phone: '',
  medium: StudentMedium.bangla,
  academicBatch: "HSC '25",
  institutionName: 'College',
  targetSelections: {
    'AIUB': ['AIUB_cse'],
    'gone': ['gone_general'],
  },
);

Map<String, dynamic> _uni(String code, String slug) => {
      'id': slug,
      'code': code,
      'slug': slug,
      'full_name': '$code University',
      'programs': [
        {'slug': 'cse', 'name': '$code Computing'},
        {'slug': 'bba', 'name': '$code Business'},
      ],
    };

/// What the server says to every request; set by a test that needs more.
Future<http.Response> Function() answer = _silent;
Future<http.Response> _silent() async => http.Response('', 503);

void main() {
  // No server answers: the app's one client is made here, with this in place.
  setUpAll(() => http.runWithClient(
      ResilientApiClient.new, () => MockClient((_) => answer())));

  setUp(() {
    answer = _silent;
    SharedPreferences.setMockInitialValues({});
    CacheService().clearAccountData();
    AppBootstrapRepository().cacheFallbackUniversities([
      _uni('AIUB', 'aiub'),
      _uni('BRACU', 'brac'),
      _uni('IUB', 'iub'),
    ]);
  });

  for (final width in [360.0, 1200.0]) {
    testWidgets(
        'at $width, Edit Targets opens only the targets, and saving returns what is ticked',
        (tester) async {
      tester.view.physicalSize = Size(width, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container
          .read(authStateProvider.notifier)
          .setSession(token: 'guest-1', name: 'Learner', phone: '');
      CacheService().write('auth_token', 'guest-1');
      container.read(userProfileProvider.notifier).setProfile(_learner);
      final router =
          container.read(appRouterProvider(() => Completer<void>().future));
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ));
      await tester.pump(const Duration(seconds: 1));
      unawaited(router.push(AppRoutes.editProfile(2)));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(find.text('Edit Target Universities'), findsOneWidget);
      expect(find.text('Save Changes'), findsOneWidget);
      for (final gone in ['1. Medium', '2. Education', 'Previous', 'Next']) {
        expect(find.text(gone), findsNothing);
      }
      expect(tester.takeException(), isNull);

      // A refresh of the router (a renewed sign-in) leaves the edit open.
      router.refresh();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Edit Target Universities'), findsOneWidget);

      // Its target was saved under the code, and can still be unticked.
      await tester.tap(find.text('AIUB University'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('IUB University'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('IUB Computing'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Save Changes'));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byType(OnboardingFlowScreen), findsNothing);
      final saved = container.read(userProfileProvider)!;
      expect(saved.targetSelections.keys, ['iub']);
      expect(saved.targetSelections['iub'], contains('IUB_cse'));
      // Nothing the learner did not touch is made up on the way.
      expect(saved.gender, isNull);
      expect(saved.sscGroup, isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 5));
    });
  }

  test('Home shows IUB alone when only IUB is a target', () {
    final service = UniversityRoadmapService();
    expect(UniversityRoadmapService.sameUniversity('aiub', 'iub'), isFalse);
    expect(UniversityRoadmapService.sameUniversity('BRACU', 'brac'), isTrue);
    expect(UniversityRoadmapService.sameUniversity('uiu', 'iub'), isFalse);
    expect(service.getRoadmapsForTargets(['iub']).map((r) => r.key),
        isNot(contains('aiub')));
  });

  test('a draft is kept for a first setup only', () {
    OnboardingController(initialProfile: _learner).nextStep();
    expect(OnboardingController().studentName, isEmpty);
  });

  test('an answer that was on its way does not undo a change', () async {
    final answer = Completer<UserProfile?>();
    final container = ProviderContainer(overrides: [
      supabaseServiceProvider.overrideWithValue(_Supabase(() => answer.future)),
    ]);
    addTearDown(container.dispose);
    CacheService().saveProfile(_learner);
    final sync = container.read(supabaseSyncProvider.notifier).syncUser(_user);
    await Future<void>.delayed(Duration.zero);
    final changed = _learner.copyWith(targetSelections: {
      'iub': ['IUB_cse']
    });
    container.read(userProfileProvider.notifier).setProfile(changed);
    answer.complete(_learner);
    await sync;
    expect(jsonEncode(container.read(userProfileProvider)!.toJson()),
        jsonEncode(changed.toJson()));
  });

  test('a change saved without a connection is kept until it is sent',
      () async {
    var asked = 0;
    final container = ProviderContainer(overrides: [
      supabaseServiceProvider.overrideWithValue(_Supabase(() async {
        asked++;
        return _learner;
      })),
    ]);
    addTearDown(container.dispose);
    final changed = _learner.copyWith(targetSelections: {
      'iub': ['IUB_cse']
    });
    CacheService().saveProfile(changed);
    CacheService().write('profile_needs_cloud_sync', true);
    // No server answers here, so the change stays unsent.
    await container.read(supabaseSyncProvider.notifier).syncUser(_user);
    expect(asked, 0);
    expect(container.read(userProfileProvider)!.targetSelections.keys, ['iub']);
  });

  Future<ProviderContainer> syncing(UserProfile saved) async {
    final container = ProviderContainer(overrides: [
      supabaseServiceProvider
          .overrideWithValue(_Supabase(() async => _learner)),
    ]);
    CacheService().saveProfile(saved);
    CacheService().write('profile_needs_cloud_sync', true);
    return container;
  }

  final iub = _learner.copyWith(targetSelections: {
    'iub': ['IUB_cse']
  });
  final nsu = _learner.copyWith(targetSelections: {
    'nsu': ['NSU_cse']
  });

  test('sending an older change does not undo one saved meanwhile', () async {
    final reply = Completer<http.Response>();
    answer = () => reply.future;
    final container = await syncing(iub);
    addTearDown(container.dispose);
    final sync = container.read(supabaseSyncProvider.notifier).syncUser(_user);
    await Future<void>.delayed(Duration.zero);
    container.read(userProfileProvider.notifier).setProfile(nsu);
    reply.complete(http.Response('{}', 200));
    await sync;
    expect(CacheService().loadProfile()!.targetSelections.keys, ['nsu']);
    expect(container.read(userProfileProvider)!.targetSelections.keys, ['nsu']);
    expect(CacheService().read<bool>('profile_needs_cloud_sync'), isTrue,
        reason: 'the newer one is sent after it');
  });

  for (final (status, kept) in [(429, true), (401, true), (422, false)]) {
    test('a change the server answers with $status is ${kept ? 'kept' : 'given up'}',
        () async {
      answer = () async => http.Response('{}', status);
      final container = await syncing(iub);
      addTearDown(container.dispose);
      await container.read(supabaseSyncProvider.notifier).syncUser(_user);
      expect(container.read(userProfileProvider)!.targetSelections.keys,
          kept ? ['iub'] : ['AIUB', 'gone']);
      expect(CacheService().read<bool>('profile_needs_cloud_sync'), kept);
    });
  }

  testWidgets('a link to edit targets opens the whole setup for a new learner',
      (tester) async {
    final container = ProviderContainer(overrides: [
      supabaseServiceProvider.overrideWithValue(_Supabase(() async => null)),
    ]);
    addTearDown(container.dispose);
    container
        .read(authStateProvider.notifier)
        .setSession(token: 't', name: 'Learner', phone: '');
    await container.read(supabaseSyncProvider.notifier).syncUser(_user);
    final router =
        container.read(appRouterProvider(() => Completer<void>().future));
    router.go(AppRoutes.editProfile(2));
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(routerConfig: router),
    ));
    await tester.pump(const Duration(seconds: 1));
    expect(router.routerDelegate.currentConfiguration.uri.toString(),
        AppRoutes.onboarding);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 5));
  });
}
