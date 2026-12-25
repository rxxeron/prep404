import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../main.dart';
import '../models/user_profile.dart';
import '../repositories/app_bootstrap_repository.dart';
import '../repositories/exam_repository.dart';
import '../../features/analytics/data/models/exam_history_item.dart';
import '../widgets/page_width.dart';
import '../../features/analytics/presentation/screens/exam_history_screen.dart';
import '../../features/analytics/presentation/screens/exam_script_review_screen.dart';
import '../../features/analytics/presentation/screens/mistake_vault_screen.dart';
import '../../features/analytics/presentation/screens/study_streak_detail_screen.dart';
import '../../features/dashboard/presentation/widgets/profile_dialogs.dart';
import '../../core/theme/app_theme.dart';
import '../localization/app_strings.dart';
import '../../features/ai_tutor/services/ai_socratic_tutor.dart';
import '../../features/practice/presentation/widgets/dynamic_practice_view.dart';
import '../../features/insights/presentation/screens/learning_insights_screen.dart';
import '../../features/insights/presentation/screens/focused_practice_screen.dart';
import '../../features/auth/presentation/screens/auth_screen.dart';
import '../../features/battle/presentation/widgets/battle_arena_view.dart';
import '../../features/dashboard/presentation/screens/about_us_screen.dart';
import '../../features/dashboard/presentation/screens/app_shell.dart';
import '../../features/dashboard/presentation/screens/account_info_screen.dart';
import '../../features/dashboard/presentation/screens/community_links_screen.dart';
import '../../features/dashboard/presentation/screens/learner_support_screen.dart';
import '../../features/dashboard/presentation/screens/notification_center_screen.dart';
import '../../features/dashboard/presentation/screens/notification_settings_screen.dart';
import '../../features/dashboard/presentation/screens/profile_settings_screen.dart';
import '../../features/dashboard/presentation/screens/reported_questions_screen.dart';
import '../../features/dashboard/presentation/screens/subscription_screen.dart';
import '../../features/dashboard/presentation/screens/upgrade_screen.dart';
import '../../features/dashboard/presentation/screens/private_uni_dashboard_screen.dart';
import '../../features/exam/presentation/screens/daily_exam_arena_screen.dart';
import '../../features/exam/presentation/screens/leaderboard_screen.dart';
import '../../features/exam/presentation/screens/live_model_test_screen.dart';
import '../../features/exam/presentation/screens/model_test_catalog_screen.dart';
import '../../features/onboarding/presentation/screens/onboarding_flow_screen.dart';
import '../../features/classes/presentation/screens/my_classes_screen.dart';
import '../../features/practice_map/presentation/screens/admission_hiking_roadmap_screen.dart';
import '../../features/question_bank/presentation/screens/question_bank_screen.dart';
import '../../features/redesign/learner_refresh.dart';
import '../../features/redesign/presentation/screens/redesign_app_shell.dart';
import '../../features/redesign/presentation/screens/start_test_screen.dart';
import '../../features/question_bank/presentation/screens/subject_chapter_directory_screen.dart';
import '../../features/question_bank/presentation/screens/university_detail_question_bank_screen.dart';
/// Central Declarative Routes for Prep404
class AppRoutes {
  static const String root = '/';
  static const String auth = '/auth';
  static const String onboarding = '/onboarding';

  /// Editing the saved profile: step 1 (education) and 2 (targets) open
  /// alone, 0 opens the whole setup. The address itself says it is an edit:
  /// an `extra` is lost whenever the router refreshes, as it does on saving.
  static String editProfile(int step) => '$onboarding?step=$step';
  static const String dashboard = '/dashboard';
  static const String dashboardHome = '/dashboard/home';
  static const String dashboardPlan = '/dashboard/plan';
  static const String dashboardBank = '/dashboard/bank';
  static const String dashboardLive = '/dashboard/live';
  static const String dashboardHistory = '/dashboard/history';
  static const String dashboardRanks = '/dashboard/ranks';
  static const String focusMode = '/focus';

  // Profile and Settings
  static const String profile = '/profile';
  static const String accountInfo = '/profile/account-info';
  static const String notificationSettings = '/profile/notifications';
  static const String aboutUs = '/profile/about-us';
  static const String communityLinks = '/profile/community';
  static const String learnerSupport = '/profile/support';
  static const String upgrade = '/profile/upgrade';
  static const String subscription = '/profile/subscription';
  static const String reportedQuestions = '/profile/reported-questions';
  static const String myClasses = '/profile/classes';

  // Exams
  static const String dailyExam = '/exams/daily';
  static const String modelTestCatalog = '/exams/catalog';
  static const String liveModelTest = '/exams/live';
  static const String examHistory = '/exams/history';
  static const String examScriptReview = '/exams/review';
  static const String mistakeVault = '/exams/vault';
  static const String insights = '/insights';
  static const String insightsPractice = '/insights/practice';

  // Practice & Roadmap
  static const String hikingRoadmap = '/roadmap';
  static const String questionBank = '/question-bank';
  static const String subjectChapters = '/question-bank/chapters';
  static const String universityDetail = '/question-bank/university';

  /// "Find your starting point"; `?first=1` right after onboarding.
  static const String startTest = '/start-test';

  // Modals & Dialogs
  static const String streakModal = '/dashboard/streak';
  static const String streakDetail = '/dashboard/streak-detail';
  static const String notifications = '/dashboard/notifications';
  static const String logoutDialog = '/profile/logout';
  static const String deleteAccountDialog = '/profile/delete-account';

  // Battle & Practice
  static const String battle = '/battle';
  static const String practice = '/practice';

  /// Addresses shown by the tab shell (the old roadmap address leads to the
  /// plan tab). Pushing one of them would build a second shell on top.
  static const Set<String> _tabs = {
    dashboard,
    dashboardHome,
    dashboardPlan,
    dashboardBank,
    dashboardLive,
    dashboardHistory,
    dashboardRanks,
    hikingRoadmap,
  };

  static bool isTab(String route) => _tabs.contains(Uri.parse(route).path);
}

extension ServerRouteOpening on BuildContext {
  /// Opens an address sent by the server (a notification, a banner): tabs are
  /// switched to, other pages open on top.
  void openServerRoute(String route) =>
      AppRoutes.isTab(route) ? go(route) : push(route);
}

/// Listenable that notifies GoRouter to re-evaluate route redirection
class RouterNotifier extends ChangeNotifier {
  final Ref _ref;
  late AuthState authState;
  late UserProfile? userProfile;
  late AsyncValue<UserProfile?> profileSync;
  late AppLanguage appLanguage;
  late final AuthNotifier authNotifier;
  late final UserProfileNotifier profileNotifier;
  late final AppLanguageNotifier languageNotifier;

  /// The page asked for before sign-in and the profile were ready, so a
  /// refresh or shared link returns there instead of Home.
  String? _requestedLocation;
  bool _hasBeenSignedIn = false;

  /// The server confirmed that this learner still has to onboard.
  bool get needsOnboarding =>
      userProfile == null &&
      profileSync.hasValue &&
      !profileSync.isLoading &&
      !profileSync.hasError &&
      profileSync.value == null;

  void rememberLocation(Uri uri) => _requestedLocation ??= uri.toString();

  /// A link opened while signed out is kept for after sign-in; the page
  /// someone signs out from is not.
  void rememberSignedOutLocation(Uri uri) {
    if (!_hasBeenSignedIn) rememberLocation(uri);
  }

  String? takeRequestedLocation() {
    final location = _requestedLocation;
    if (location != null) {
      // Cleared after this frame: sign-in and the profile can each trigger a
      // redirect before the router has reported the new location.
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _requestedLocation = null);
    }
    return location;
  }

  RouterNotifier(this._ref) {
    authState = _ref.read(authStateProvider);
    userProfile = _ref.read(userProfileProvider);
    profileSync = _ref.read(supabaseSyncProvider);
    appLanguage = _ref.read(appLanguageProvider);
    authNotifier = _ref.read(authStateProvider.notifier);
    profileNotifier = _ref.read(userProfileProvider.notifier);
    languageNotifier = _ref.read(appLanguageProvider.notifier);

    _hasBeenSignedIn = authState.isAuthenticated;

    _ref.listen<AsyncValue<UserProfile?>>(supabaseSyncProvider, (_, next) {
      profileSync = next;
      notifyListeners();
    });
    _ref.listen<AuthState>(authStateProvider, (_, next) {
      authState = next;
      if (next.isAuthenticated) {
        _hasBeenSignedIn = true;
      } else if (_hasBeenSignedIn) {
        _requestedLocation = null;
      }
      notifyListeners();
    });
    _ref.listen<UserProfile?>(userProfileProvider, (_, next) {
      userProfile = next;
      notifyListeners();
    });
    _ref.listen<AppLanguage>(appLanguageProvider, (_, next) {
      appLanguage = next;
      notifyListeners();
    });
  }
}

final routerNotifierProvider = Provider<RouterNotifier>((ref) {
  final notifier = RouterNotifier(ref);
  ref.onDispose(notifier.dispose);
  return notifier;
});

/// Riverpod Provider delivering the configured GoRouter instance
final appRouterProvider =
    Provider.family<GoRouter, Future<void> Function()?>((ref, initializeApp) {
  final notifier = ref.watch(routerNotifierProvider);

  // Read once, on the first dashboard page, so the shell and its home page
  // always agree. A changed setting applies the next time the app opens.
  late final useClassicLayout = AppBootstrapRepository().useClassicLayout;

  return GoRouter(
    initialLocation: AppRoutes.root,
    refreshListenable: notifier,
    errorBuilder: (context, state) => Scaffold(
      backgroundColor: const Color(0xFFF8F5F2),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFE2DED8)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Prep404Logo(height: 44, onDark: false),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF3E6),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Text(
                      '404',
                      style: TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFFF7A36),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Failure not found — just this page',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1A1715),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'This route does not exist or has moved.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: Color(0xFF5C5650),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      onPressed: () => context.go(AppRoutes.root),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFFF7A36),
                      ),
                      child: const Text('Return to Prep404'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
    redirect: (context, state) {
      if (state.error != null) return null;
      final auth = notifier.authState;
      final location = state.matchedLocation;
      final isEntry = location == AppRoutes.root || location == AppRoutes.auth;
      final profile = notifier.userProfile;
      if (!auth.isInitialized) {
        // Startup is still restoring the session; the root page does that.
        if (isEntry || profile != null) return null;
        notifier.rememberLocation(state.uri);
        return AppRoutes.root;
      }
      if (!auth.isAuthenticated) {
        if (isEntry) return null;
        notifier.rememberSignedOutLocation(state.uri);
        return AppRoutes.auth;
      }
      if (state.uri.host == 'billing-return' || location == '/billing-return') {
        return AppRoutes.subscription;
      }
      if (location == '/redesign' || location.startsWith('/redesign/')) {
        return AppRoutes.dashboard;
      }
      if (location == AppRoutes.dashboard) return AppRoutes.dashboardHome;

      final isOnboarding = location == AppRoutes.onboarding;
      if (profile == null) {
        if (!isEntry && !isOnboarding) notifier.rememberLocation(state.uri);
        if (notifier.needsOnboarding) {
          // A link to edit one part means nothing before the first setup.
          return isOnboarding && !state.uri.queryParameters.containsKey('step')
              ? null
              : AppRoutes.onboarding;
        }
        // Still loading, or the load failed: the root page shows which.
        return location == AppRoutes.root ? null : AppRoutes.root;
      }
      // Onboarding stays open for someone with a profile only when editing it.
      if (isEntry || (isOnboarding && !state.uri.queryParameters.containsKey('step'))) {
        return notifier.takeRequestedLocation() ?? AppRoutes.dashboard;
      }
      return null;
    },
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          final profile = notifier.userProfile;
          if (profile == null) {
            return RootFlowController(initializeApp: initializeApp);
          }
          if (!useClassicLayout) {
            return RedesignAppShell(navigationShell: navigationShell);
          }
          return AppShell(
            navigationShell: navigationShell,
            profile: profile,
            onOpenStreak: () => context.push(AppRoutes.streakModal),
            onOpenNotifications: () => context.push(AppRoutes.notifications),
            onOpenProfile: () => context.push(AppRoutes.profile),
          );
        },
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.dashboardHome,
              name: 'dashboardHome',
              builder: (context, state) {
                // The redesign shell draws Home, Practice, Review and Progress.
                if (!useClassicLayout) return const SizedBox.shrink();
                final profile = notifier.userProfile!;
                return PrivateUniDashboardScreen(
                  profile: profile,
                  onStartPractice: ({topicId, subjectId}) => context.push(
                    AppRoutes.practice,
                    extra: {
                      'title': topicId ?? 'Practice Drill',
                      'subjectId': subjectId
                    },
                  ),
                  onStartBattle: () => context.push(AppRoutes.battle),
                  onSwitchTab: (index) => context.go([
                    AppRoutes.dashboardHome,
                    AppRoutes.dashboardPlan,
                    AppRoutes.dashboardBank,
                    AppRoutes.dashboardLive,
                    AppRoutes.dashboardHistory,
                    AppRoutes.dashboardRanks,
                  ][index]),
                  onEditProfile: (step) => context.push(
                    AppRoutes.editProfile(step),
                  ),
                  isEnglish: !AppStrings.of(context).isBangla,
                );
              },
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.dashboardPlan,
              name: 'dashboardPlan',
              builder: (context, state) {
                // The redesign shell draws the adaptive plan itself.
                if (!useClassicLayout) return const SizedBox.shrink();
                return AdmissionHikingRoadmapScreen(
                  targetUniversityKeys: ref
                          .watch(userProfileProvider)
                          ?.targetSelections
                          .keys
                          .toList() ??
                      [],
                  onStartTest: () => context.go(AppRoutes.dailyExam),
                  isEnglish: !AppStrings.of(context).isBangla,
                );
              },
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.dashboardBank,
              name: 'dashboardBank',
              builder: (context, state) => QuestionBankScreen(
                profile: notifier.userProfile,
                isEnglish: !AppStrings.of(context).isBangla,
              ),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.dashboardLive,
              name: 'dashboardLive',
              builder: (context, state) {
                final profile = notifier.userProfile;
                return DailyExamArenaScreen(
                  userId: profile?.id,
                  candidateName: profile?.name ?? 'Candidate',
                  candidateCollege: profile?.institutionName ?? 'College',
                  targetUniversityKeys:
                      profile?.targetSelections.keys.toList() ?? [],
                  isEnglish: !AppStrings.of(context).isBangla,
                );
              },
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.dashboardHistory,
              name: 'dashboardHistory',
              builder: (context, state) => ExamHistoryScreen(
                userId: notifier.userProfile?.id,
                onPracticeMistakes: () => context.go(AppRoutes.dashboardPlan),
                isEnglish: !AppStrings.of(context).isBangla,
              ),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.dashboardRanks,
              name: 'dashboardRanks',
              builder: (context, state) {
                final profile = notifier.userProfile;
                return LeaderboardScreen(
                  userId: profile?.id,
                  targetUniversityKeys:
                      profile?.targetSelections.keys.toList() ?? const [],
                );
              },
            ),
          ]),
        ],
      ),
      GoRoute(
        path: AppRoutes.root,
        name: 'root',
        builder: (context, state) =>
            RootFlowController(initializeApp: initializeApp),
        routes: [
          GoRoute(
            path: 'auth',
            name: 'auth',
            builder: (context, state) => AuthScreen(
              language: notifier.appLanguage,
              onLanguageChanged: notifier.languageNotifier.setLanguage,
              onAuthSuccess: (token, userJson) {
                notifier.authNotifier.setSession(
                  token: token,
                  name: userJson['name'] as String? ?? '',
                  phone: userJson['phone'] as String? ?? '',
                );
                ref
                    .read(supabaseSyncProvider.notifier)
                    .syncUser(ref.read(supabaseServiceProvider).currentUser);
              },
            ),
          ),
          GoRoute(
            path: 'onboarding',
            name: 'onboarding',
            builder: (context, state) {
              final auth = notifier.authState;
              final step =
                  int.tryParse(state.uri.queryParameters['step'] ?? '');
              final editProfile = step == null ? null : notifier.userProfile;
              final onlyThisStep =
                  editProfile != null && (step == 1 || step == 2);
              return OnboardingFlowScreen(
                initialStep: onlyThisStep ? step! : 0,
                onlyThisStep: onlyThisStep,
                language: notifier.appLanguage,
                onLanguageChanged: notifier.languageNotifier.setLanguage,
                initialName: auth.candidateName,
                initialPhone: auth.candidatePhone,
                initialProfile: editProfile,
                isEditing: editProfile != null,
                onSignOut: () => notifier.authNotifier.signOut(),
                onCompleted: (profile) {
                  // The starting test comes right after onboarding, unless a
                  // link brought the learner here for something else.
                  if (editProfile == null) {
                    notifier.rememberLocation(
                        Uri.parse('${AppRoutes.startTest}?first=1'));
                  }
                  notifier.profileNotifier.setProfile(profile);
                  // A first-time learner is moved on by the redirect. When
                  // editing, the screen closes itself: closing it here too
                  // would also close the page underneath.
                },
              );
            },
          ),
          GoRoute(
            path: 'start-test',
            name: 'startTest',
            builder: (context, state) => StartTestScreen(
              institutions: notifier.userProfile?.targetCodes ?? const [],
              afterOnboarding: state.uri.queryParameters['first'] == '1',
              onDone: (seePlan) {
                if (seePlan) {
                  // The plan is made a moment after the last answer.
                  LearnerRefresh.bump();
                  context.go(AppRoutes.dashboardPlan);
                } else if (state.uri.queryParameters['first'] != '1' &&
                    context.canPop()) {
                  context.pop();
                } else {
                  // After onboarding only the entry splash is underneath.
                  context.go(AppRoutes.dashboard);
                }
              },
            ),
          ),
          GoRoute(
            path: 'dashboard',
            name: 'dashboard',
            builder: (context, state) {
              final profile = notifier.userProfile;
              if (profile == null) {
                return RootFlowController(initializeApp: initializeApp);
              }
              return MainDashboardScreen(
                profile: profile,
                onProfileUpdated: (p) =>
                    notifier.profileNotifier.updateProfile(p),
                onResetProfile: () {
                  notifier.authNotifier.signOut();
                  notifier.profileNotifier.clear();
                  context.go(AppRoutes.root);
                },
                onDeleteAccount: (reason) async {
                  await ref
                      .read(authStateProvider.notifier)
                      .deleteAccount(reason);
                  notifier.profileNotifier.clear();
                  if (context.mounted) {
                    context.go(AppRoutes.root);
                  }
                },
              );
            },
            routes: [
              GoRoute(
                path: 'streak',
                name: 'streakModal',
                pageBuilder: (context, state) {
                  final profile = notifier.userProfile;
                  return CustomTransitionPage<void>(
                    key: state.pageKey,
                    opaque: false,
                    barrierDismissible: true,
                    barrierColor: Colors.black54,
                    transitionsBuilder:
                        (context, animation, secondaryAnimation, child) {
                      return SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 1),
                          end: Offset.zero,
                        ).animate(CurvedAnimation(
                          parent: animation,
                          curve: Curves.easeOutCubic,
                        )),
                        child: child,
                      );
                    },
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Material(
                        color: Colors.transparent,
                        child: Builder(builder: (context) {
                          final cached = ExamRepository.cachedStreak;
                          final effectiveStreak =
                              (cached != null && cached['streak'] is Map)
                                  ? ((cached['streak']['currentStreak'] as num?)
                                          ?.toInt() ??
                                      profile?.studyStreakDays ??
                                      0)
                                  : (profile?.studyStreakDays ?? 0);
                          return ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 640),
                            child: StudyStreakModalContent(
                              streakDays: effectiveStreak,
                              userId: profile?.id,
                              onKeepPracticing: () => context.pop(),
                            ),
                          );
                        }),
                      ),
                    ),
                  );
                },
              ),
              GoRoute(
                path: 'streak-detail',
                name: 'streakDetail',
                builder: (context, state) {
                  final profile = notifier.userProfile;
                  return StudyStreakDetailScreen(userId: profile?.id);
                },
              ),
              GoRoute(
                path: 'notifications',
                name: 'notificationCenter',
                builder: (context, state) {
                  final profile = notifier.userProfile;
                  return NotificationCenterScreen(userId: profile?.id);
                },
              ),
            ],
          ),
          GoRoute(
            path: 'profile',
            name: 'profile',
            builder: (context, state) {
              final profile = notifier.userProfile;
              if (profile == null) {
                return RootFlowController(initializeApp: initializeApp);
              }
              return ProfileSettingsScreen(
                profile: profile,
                onLanguageChanged: notifier.languageNotifier.setLanguage,
                onProfileUpdated: (p) =>
                    notifier.profileNotifier.updateProfile(p),
                onLogOut: () {
                  notifier.authNotifier.signOut();
                  notifier.profileNotifier.clear();
                  context.go(AppRoutes.root);
                },
                onDeleteAccount: (reason) async {
                  await ref
                      .read(authStateProvider.notifier)
                      .deleteAccount(reason);
                  notifier.profileNotifier.clear();
                  if (context.mounted) {
                    context.go(AppRoutes.root);
                  }
                },
              );
            },
            routes: [
              GoRoute(
                path: 'account-info',
                name: 'accountInfo',
                builder: (context, state) {
                  final profile = notifier.userProfile;
                  if (profile == null) {
                    return RootFlowController(initializeApp: initializeApp);
                  }
                  return AccountInfoScreen(
                    profile: profile,
                    onProfileUpdated: (p) =>
                        notifier.profileNotifier.updateProfile(p),
                    onLogOut: () {
                      notifier.authNotifier.signOut();
                      notifier.profileNotifier.clear();
                      context.go(AppRoutes.root);
                    },
                    onDeleteAccount: (reason) async {
                      await ref
                          .read(authStateProvider.notifier)
                          .deleteAccount(reason);
                      notifier.profileNotifier.clear();
                      if (context.mounted) {
                        context.go(AppRoutes.root);
                      }
                    },
                  );
                },
              ),
              GoRoute(
                path: 'notifications',
                name: 'notifications',
                builder: (context, state) => const NotificationSettingsScreen(),
              ),
              GoRoute(
                path: 'about-us',
                name: 'aboutUs',
                builder: (context, state) => const AboutUsScreen(),
              ),
              GoRoute(
                path: 'community',
                name: 'community',
                builder: (context, state) => const CommunityLinksScreen(),
              ),
              GoRoute(
                path: 'support',
                name: 'support',
                builder: (context, state) => const LearnerSupportScreen(),
              ),
              GoRoute(
                path: 'upgrade',
                name: 'upgrade',
                builder: (context, state) => const UpgradeScreen(),
              ),
              GoRoute(
                path: 'subscription',
                name: 'subscription',
                builder: (context, state) => const SubscriptionScreen(),
              ),
              GoRoute(
                path: 'reported-questions',
                name: 'reportedQuestions',
                builder: (context, state) => const ReportedQuestionsScreen(),
              ),
              GoRoute(
                path: 'classes',
                name: 'myClasses',
                builder: (context, state) => const MyClassesScreen(),
              ),
              GoRoute(
                path: 'logout',
                name: 'logoutDialog',
                pageBuilder: (context, state) => CustomTransitionPage<void>(
                  key: state.pageKey,
                  opaque: false,
                  barrierDismissible: true,
                  barrierColor: Colors.black54,
                  transitionsBuilder:
                      (context, animation, secondaryAnimation, child) =>
                          FadeTransition(opacity: animation, child: child),
                  child: LogoutConfirmDialog(
                    colors: context.colors,
                    onConfirm: () async {
                      await notifier.authNotifier.signOut();
                      notifier.profileNotifier.clear();
                      if (context.mounted) {
                        context.go(AppRoutes.root);
                      }
                    },
                  ),
                ),
              ),
              GoRoute(
                path: 'delete-account',
                name: 'deleteAccountDialog',
                pageBuilder: (context, state) => CustomTransitionPage<void>(
                  key: state.pageKey,
                  opaque: false,
                  barrierDismissible: true,
                  barrierColor: Colors.black54,
                  transitionsBuilder:
                      (context, animation, secondaryAnimation, child) =>
                          FadeTransition(opacity: animation, child: child),
                  child: DeleteAccountDialog(
                    colors: context.colors,
                    onConfirm: (reason) async {
                      await ref
                          .read(authStateProvider.notifier)
                          .deleteAccount(reason);
                      notifier.profileNotifier.clear();
                      if (context.mounted) {
                        context.go(AppRoutes.root);
                      }
                    },
                  ),
                ),
              ),
            ],
          ),
          GoRoute(
            path: 'exams/daily',
            name: 'dailyExam',
            builder: (context, state) {
              final profile = notifier.userProfile;
              return DailyExamArenaScreen(
                candidateName: profile?.name ?? 'Candidate',
                candidateCollege: profile?.institutionName ?? 'College',
                targetUniversityKeys:
                    profile?.targetSelections.keys.toList() ?? [],
              );
            },
          ),
          GoRoute(
            path: 'exams/catalog',
            name: 'modelTestCatalog',
            builder: (context, state) {
              final profile = notifier.userProfile;
              return ModelTestCatalogScreen(
                candidateName: profile?.name ?? 'Candidate',
                candidateCollege: profile?.institutionName ?? 'College',
              );
            },
          ),
          GoRoute(
            path: 'exam/:slug',
            name: 'sharedExam',
            builder: (context, state) {
              final profile = notifier.userProfile;
              final slug = state.pathParameters['slug'] ?? 'live-model-test';
              return LiveModelTestScreen(
                key: ValueKey('exam-$slug'),
                slug: slug,
                candidateName: profile?.name ?? 'Candidate',
                candidateCollege: profile?.institutionName ?? 'College',
                onExit: () => context.canPop()
                    ? context.pop()
                    : context.go(AppRoutes.dashboard),
              );
            },
          ),
          GoRoute(
            path: 'exams/live',
            name: 'liveModelTest',
            builder: (context, state) {
              final profile = notifier.userProfile;
              final extra = state.extra as Map<String, dynamic>? ?? {};
              final slug = (extra['slug'] as String?) ??
                  state.uri.queryParameters['slug'] ??
                  'live-model-test';
              return LiveModelTestScreen(
                key: ValueKey('exam-$slug'),
                slug: slug,
                title: extra['title'] as String?,
                durationMinutes: extra['durationMinutes'] as int? ?? 30,
                negativeMark:
                    (extra['negativeMark'] as num?)?.toDouble() ?? 0.0,
                isPracticeMode: extra['isPracticeMode'] as bool? ?? false,
                candidateName: profile?.name ?? 'Candidate',
                candidateCollege: profile?.institutionName ?? 'College',
                onExit: () => context.canPop()
                    ? context.pop()
                    : context.go(AppRoutes.dashboard),
              );
            },
          ),
          GoRoute(
            path: 'exams/history',
            name: 'examHistory',
            builder: (context, state) {
              final profile = notifier.userProfile;
              // Behind the menu the shell sets the width; here the page is alone.
              return ColoredBox(
                color: Theme.of(context).scaffoldBackgroundColor,
                child: PageWidth(
                  maxWidth: PageWidth.grid,
                  child: ExamHistoryScreen(
                    userId: profile?.id,
                    openAttemptId: state.uri.queryParameters['attempt'],
                    onPracticeMistakes: () =>
                        context.go(AppRoutes.hikingRoadmap),
                  ),
                ),
              );
            },
          ),
          GoRoute(
            path: 'exams/review',
            name: 'examScriptReview',
            builder: (context, state) {
              final item = state.extra as ExamHistoryItem?;
              if (item == null) {
                return Scaffold(
                  appBar: AppBar(title: const Text('Exam Review')),
                  body: const Center(child: Text('No exam attempt provided.')),
                );
              }
              return ExamScriptReviewScreen(item: item);
            },
          ),
          GoRoute(
            path: 'insights',
            name: 'insights',
            builder: (context, state) => const LearningInsightsScreen(),
          ),
          GoRoute(
            path: 'insights/practice',
            name: 'insightsPractice',
            builder: (context, state) {
              final extra = state.extra as Map<String, dynamic>? ?? {};
              final request = extra['request'] as Map<String, dynamic>? ??
                  const {'mode': 'mixed', 'topicIds': <int>[], 'size': 10};
              return FocusedPracticeScreen(
                  request: request,
                  title: extra['title'] as String? ?? 'Practice');
            },
          ),
          GoRoute(
            path: 'exams/vault',
            name: 'mistakeVault',
            builder: (context, state) {
              final profile = notifier.userProfile;
              return MistakeVaultScreen(userId: profile?.id);
            },
          ),
          GoRoute(
            path: 'roadmap',
            name: 'hikingRoadmap',
            redirect: (context, state) =>
                useClassicLayout ? null : AppRoutes.dashboardPlan,
            builder: (context, state) {
              final profile = notifier.userProfile;
              return AdmissionHikingRoadmapScreen(
                targetUniversityKeys:
                    profile?.targetSelections.keys.toList() ?? [],
                onStartTest: () => context.go(AppRoutes.dailyExam),
              );
            },
          ),
          GoRoute(
            path: 'question-bank',
            name: 'questionBank',
            builder: (context, state) {
              final profile = notifier.userProfile;
              if (profile == null) {
                return RootFlowController(initializeApp: initializeApp);
              }
              return QuestionBankScreen(profile: profile);
            },
            routes: [
              GoRoute(
                path: 'chapters',
                name: 'subjectChapters',
                // In the address, so the page survives a reload.
                builder: (context, state) => SubjectChapterDirectoryScreen(
                  subjectCode: state.uri.queryParameters['subject'] ?? '',
                  initialQuery: state.uri.queryParameters['q'] ?? '',
                ),
              ),
              GoRoute(
                path: 'university',
                name: 'universityDetail',
                builder: (context, state) {
                  final profile = notifier.userProfile;
                  final extra = state.extra as Map<String, dynamic>? ?? {};
                  return UniversityDetailQuestionBankScreen(
                    universityKey: extra['universityKey'] as String? ?? 'nsu',
                    universityName: extra['universityName'] as String? ??
                        'North South University',
                    shortCode: extra['shortCode'] as String? ?? 'NSU',
                    candidateName: profile?.name ?? 'Candidate',
                    candidateCollege: profile?.institutionName ?? 'College',
                  );
                },
              ),
            ],
          ),
          GoRoute(
            path: 'battle',
            name: 'battle',
            builder: (context, state) => Scaffold(
              appBar: AppBar(
                title: const Text('PvP Quiz Battle'),
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => context.pop(),
                ),
              ),
              body: const PageWidth(child: BattleArenaPage()),
            ),
          ),
          GoRoute(
            path: 'practice',
            name: 'practice',
            builder: (context, state) {
              final extra = state.extra as Map<String, dynamic>? ?? {};
              final title = extra['title'] as String? ?? 'Practice Drill';
              final subjectId = extra['subjectId'] as String?;
              return Scaffold(
                appBar: AppBar(
                  title: Text(
                    title,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  leading: IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => context.pop(),
                  ),
                ),
                body: PageWidth(
                  child: DynamicPracticeView(
                    studyHintService: SocraticStudyHintService(),
                    initialSubjectId: subjectId,
                  ),
                ),
              );
            },
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.focusMode,
        name: 'focusMode',
        builder: (context, state) {
          final profile = notifier.userProfile;
          if (profile == null) {
            return RootFlowController(initializeApp: initializeApp);
          }
          final extra = state.extra as Map<String, dynamic>? ?? const {};
          return LiveModelTestScreen(
            slug: extra['slug'] as String? ?? 'focus-practice',
            title: extra['title'] as String? ?? 'Focus Mode',
            durationMinutes: extra['durationMinutes'] as int? ?? 30,
            candidateName: profile.name,
            candidateCollege: profile.institutionName,
            startInFocusMode: true,
            onExit: () => context.go(AppRoutes.dashboard),
          );
        },
      ),
    ],
  );
});
