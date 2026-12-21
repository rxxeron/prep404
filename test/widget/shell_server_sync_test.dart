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
import 'package:prep404/core/providers/app_providers.dart';
import 'package:prep404/core/repositories/app_bootstrap_repository.dart';
import 'package:prep404/core/repositories/learning_insights_repository.dart';
import 'package:prep404/core/routing/app_router.dart';
import 'package:prep404/core/services/cache_service.dart';
import 'package:prep404/features/dashboard/presentation/learner_shell_sync.dart';
import 'package:prep404/features/dashboard/presentation/screens/notification_center_screen.dart';
import 'package:prep404/features/redesign/presentation/screens/redesign_app_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_v2_api.dart';

const _profile = UserProfile(
  id: 'learner-1',
  name: 'Learner',
  phone: '',
  medium: StudentMedium.bangla,
  academicBatch: "HSC '25",
  institutionName: 'College',
  targetSelections: {},
);

Future<void> _initialize() async {}

class _Shell extends StatefulWidget {
  const _Shell();
  @override
  State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> with LearnerShellSync<_Shell> {
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

void main() {
  FutureOr<Object?> Function(String path) server = (_) => null;

  setUpAll(() {
    // The shared client is created here, so it uses this server.
    http.runWithClient(
      ResilientApiClient.new,
      () => MockClient((request) async {
        final body = await server(request.url.path);
        return http.Response.bytes(
            utf8.encode(jsonEncode(body ?? {})), body == null ? 404 : 200);
      }),
    );
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('a "today" notification opens Home in the same shell',
      (tester) async {
    CacheService().write('notification_prompted', true);
    server = (path) => path.endsWith('/me/notifications')
        ? {
            'items': [
              {
                'id': 'n1',
                'kind': 'goal_reminder',
                'title': 'Your goal is waiting',
                'body': '',
                'target_route': '/today',
              }
            ]
          }
        : null;
    tester.view.physicalSize = const Size(895, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final router = container.read(appRouterProvider(_initialize));
    container
        .read(authStateProvider.notifier)
        .setSession(token: 't', name: 'Learner', phone: '');
    container.read(userProfileProvider.notifier).setProfile(_profile);
    router.go(AppRoutes.dashboardRanks);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(routerConfig: router),
    ));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 2));
    unawaited(router.push(AppRoutes.notifications));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Your goal is waiting'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 1));

    expect(tester.takeException(), isNull);
    expect(router.state.uri.path, AppRoutes.dashboardHome);
    expect(find.byType(NotificationCenterScreen, skipOffstage: false),
        findsNothing);
    expect(find.byType(RedesignAppShell, skipOffstage: false), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('a late streak keeps the targets changed meanwhile',
      (tester) async {
    final answer = Completer<void>();
    server = (path) async {
      if (!path.endsWith('/me/progress')) return null;
      await answer.future;
      return {
        'streak': {'current': 7, 'longest': 7},
        'last7Days': <Object>[],
      };
    };
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
        UncontrolledProviderScope(container: container, child: const _Shell()));
    final shell = tester.state<_ShellState>(find.byType(_Shell));
    shell.shellProfile = _profile;
    final sync = shell.syncLiveStreak();
    shell.shellProfile = _profile.copyWith(name: 'New name');
    answer.complete();
    await tester.runAsync(() => sync);
    expect(shell.activeStreakDays, 7);
    expect(shell.shellProfile!.name, 'New name');
    expect(container.read(userProfileProvider)!.name, 'New name');
    expect(container.read(userProfileProvider)!.studyStreakDays, 7);
  });

  test('refreshing asks for the topic list again', () async {
    Object tree = {'tree': <Object>[]};
    server = (path) => path.endsWith('/curriculum/tree') ? tree : null;
    final repo = LearningInsightsRepository();
    expect(await repo.fetchCurriculum(), isEmpty);
    // An empty list is not kept.
    tree = {
      'tree': [(curriculumTree['tree'] as List).last]
    };
    expect(await repo.fetchCurriculum(), hasLength(2));
    tree = curriculumTree;
    expect(await repo.fetchCurriculum(), hasLength(2));
    expect(await repo.fetchCurriculum(refresh: true), hasLength(3));
  });

  testWidgets('start-up waits for the server settings, but not for ever',
      (tester) async {
    final answer = Completer<Map<String, dynamic>>();
    var done = false;
    unawaited(
        AppBootstrapRepository.settle(answer.future).then((_) => done = true));
    await tester.pump(const Duration(seconds: 2));
    expect(done, isFalse);
    answer.complete({});
    await tester.pump();
    expect(done, isTrue);

    done = false;
    unawaited(
        AppBootstrapRepository.settle(Completer<Map<String, dynamic>>().future)
            .then((_) => done = true));
    await tester.pump(const Duration(seconds: 4));
    expect(done, isTrue);
  });
}
