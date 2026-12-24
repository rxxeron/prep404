import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show SemanticsBinding;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/utils/start_once.dart';
import 'core/network/resilient_api_client.dart';
import 'core/repositories/app_bootstrap_repository.dart';
import 'core/services/supabase_service.dart';
import 'core/services/api_client.dart';
import 'core/services/telemetry_service.dart';
import 'core/services/analytics_service.dart';
import 'core/services/university_roadmap_service.dart';
import 'core/services/fcm_service.dart';
import 'core/models/user_profile.dart';
import 'core/services/cache_service.dart';
import 'core/services/remote_config_service.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/account_blocked_screen.dart';
import 'core/widgets/keyboard_focus_ring.dart';
import 'core/widgets/maintenance_screen.dart';
import 'core/widgets/prep404_entry_splash.dart';
import 'core/widgets/profile_load_error_screen.dart';
import 'core/providers/app_providers.dart' hide AuthState;
import 'core/localization/app_strings.dart';
import 'core/routing/app_router.dart';
import 'features/auth/presentation/screens/auth_screen.dart';
import 'features/onboarding/presentation/screens/onboarding_flow_screen.dart';

export 'core/widgets/prep404_logo.dart';
export 'core/widgets/prep404_entry_splash.dart';
export 'core/providers/app_providers.dart';
export 'core/routing/app_router.dart';
export 'features/dashboard/presentation/screens/main_dashboard_screen.dart';

/// Loads `.env` assets when present without allowing an empty or missing `.env`
/// file to abort startup when values come from compile-time `--dart-define`.
Future<void> loadDotEnvSafely({
  Future<void> Function()? loader,
  bool? isInitializedOverride,
}) async {
  if (isInitializedOverride ?? dotenv.isInitialized) return;
  try {
    if (loader != null) {
      await loader();
    } else {
      await dotenv.load(fileName: '.env');
    }
  } catch (e) {
    debugPrint('Skipping optional .env load: $e');
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Flutter web otherwise hides this behind an off-screen "Enable
  // accessibility" button that keyboard users land on first.
  if (kIsWeb) SemanticsBinding.instance.ensureSemantics();
  // They load while the rest starts. A phone keeps them after the first time.
  final fonts = kIsWeb ? AppTheme.loadFonts() : Future<void>.value();
  await loadDotEnvSafely();
  await CacheService().init();
  AppTheme.init();
  try {
    await SupabaseService().initialize();
  } catch (e) {
    debugPrint('Supabase initialization skipped at startup: $e');
  }
  TelemetryService().init();
  await fonts;
  const compileSentryDsn = String.fromEnvironment('SENTRY_DSN');
  final envSentryDsn = dotenv.isInitialized ? (dotenv.env['SENTRY_DSN'] ?? '') : '';
  final sentryDsn = compileSentryDsn.isNotEmpty ? compileSentryDsn : envSentryDsn;
  if (sentryDsn.isNotEmpty) {
    await startOnce(
      (ready) => SentryFlutter.init(
        (options) {
          options.dsn = sentryDsn;
          options.tracesSampleRate = 0.2;
          options.sendDefaultPii = false;
        },
        appRunner: ready,
      ),
      () => runApp(const Prep404App()),
      // On the web Sentry first loads a script from its CDN, without a time
      // limit. A slow or blocked one must not keep the app from opening.
      limit: kIsWeb ? const Duration(seconds: 2) : null,
    );
  } else {
    runApp(const Prep404App());
  }
}

class Prep404App extends StatelessWidget {
  /// Optional startup override for tests. Production passes nothing, so the
  /// app initializes Supabase, the cache and the theme as usual.
  final Future<void> Function()? initializeApp;

  const Prep404App({super.key, this.initializeApp});

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      child: _Prep404AppBody(initializeApp: initializeApp),
    );
  }
}

class _Prep404AppBody extends ConsumerStatefulWidget {
  final Future<void> Function()? initializeApp;

  const _Prep404AppBody({this.initializeApp});

  @override
  ConsumerState<_Prep404AppBody> createState() => _Prep404AppBodyState();
}

class _Prep404AppBodyState extends ConsumerState<_Prep404AppBody> {
  StreamSubscription<AuthState>? _authSub;

  @override
  void initState() {
    super.initState();
    if (widget.initializeApp == null) {
      unawaited(RemoteConfigService().refresh());
    }
    if (widget.initializeApp == null && SupabaseService().isInitialized) {
      _authSub = SupabaseService().authStateChanges.listen((state) {
        if (!mounted) return;
        if (state.event == AuthChangeEvent.signedOut) {
          ResilientApiClient.sessionExpiredNotifier.value =
              state.signOutReason == SignOutReason.sessionExpired;
          ref.read(authStateProvider.notifier).clearLocalSession();
          ref.read(userProfileProvider.notifier).clear();
        } else if (state.event == AuthChangeEvent.signedIn &&
            state.session != null) {
          ResilientApiClient.sessionExpiredNotifier.value = false;
          final authUser = state.session!.user;
          ref.read(authStateProvider.notifier).setSession(
                token: state.session!.accessToken,
                name: authUser.userMetadata?['full_name'] as String? ??
                    authUser.userMetadata?['name'] as String? ??
                    '',
                phone: authUser.phone ?? '',
              );
        }
      });
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final appLanguage = ref.watch(appLanguageProvider);
    final router = ref.watch(appRouterProvider(widget.initializeApp));

    return MaterialApp.router(
      title: 'Prep404 • Exam Prep Platform',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      locale: AppStrings(appLanguage).locale,
      supportedLocales: const [Locale('en'), Locale('bn')],
      localizationsDelegates: const [
        // ignore: deprecated_member_use
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        // ignore: deprecated_member_use
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
      builder: (context, child) {
        return KeyboardFocusRing(
            child: ListenableBuilder(
          listenable: Listenable.merge([
            RemoteConfigService(),
            ResilientApiClient.accountBlockedNotifier,
          ]),
          builder: (context, _) {
            final rc = RemoteConfigService();
            if (rc.maintenanceEnabled) {
              return MaintenanceScreen(
                status: rc.maintenance,
                isRefreshing: rc.isRefreshing,
                onRetry: () => unawaited(rc.refresh()),
              );
            }
            if (ResilientApiClient.accountBlockedNotifier.value) {
              return AccountBlockedScreen(
                onCheckAgain: () => ResilientApiClient.recheckBlocked(SupabaseService().currentAccessToken),
                onSignOut: () async {
                  await ref.read(authStateProvider.notifier).signOut();
                  ResilientApiClient.accountBlockedNotifier.value = false;
                },
              );
            }
            return child ?? const SizedBox.shrink();
          },
        ));
      },
    );
  }
}

/// Root Navigation Flow Controller
class RootFlowController extends ConsumerStatefulWidget {
  final Future<void> Function()? initializeApp;

  const RootFlowController({super.key, this.initializeApp});

  @override
  ConsumerState<RootFlowController> createState() => _RootFlowControllerState();
}

class _RootFlowControllerState extends ConsumerState<RootFlowController> {
  bool _isReady = false;
  bool _isAuthenticated = false;
  UserProfile? _userProfile;
  String _candidateName = '';
  String _candidatePhone = '';

  @override
  void initState() {
    super.initState();
    unawaited(_initialize());
  }

  Future<void> _initialize() async {
    if (widget.initializeApp != null) {
      try {
        await widget.initializeApp!();
      } catch (_) {}
    } else {
      await loadDotEnvSafely();
      try {
        await SupabaseService().initialize();
      } catch (e) {
        debugPrint('Supabase initialization failed: $e');
      }

      if (SupabaseService().isInitialized) {
        try {
          unawaited(AnalyticsService().init().then((_) async {
            final uid = SupabaseService().currentUser?.id;
            if (uid != null) {
              await AnalyticsService().identify(
                uid,
                accountConsent: ApiClient().fetchAnalyticsConsent,
              );
            }
            SupabaseService().authStateChanges.listen((state) {
              final id = state.session?.user.id;
              if (id != null) {
                unawaited(AnalyticsService().identify(
                  id,
                  accountConsent: ApiClient().fetchAnalyticsConsent,
                ));
              } else {
                unawaited(AnalyticsService().reset());
              }
              if (state.event == AuthChangeEvent.signedIn &&
                  state.session != null &&
                  mounted &&
                  !_isAuthenticated) {
                _restoreSession();
                _syncWithRiverpod();
                setState(() {});
              }
            });
          }));
        } catch (e) {
          debugPrint('Auth/analytics listener setup failed: $e');
        }
      }

      final bootstrap = AppBootstrapRepository().fetchBootstrap();
      unawaited(bootstrap
          .then((_) => UniversityRoadmapService().syncFromDatabase()));
      unawaited(FcmService().initialize());

      await CacheService().init();
      AppTheme.init();
      // A signed-in learner goes straight to the dashboard, whose layout is
      // chosen once.
      if (SupabaseService().currentUser != null) {
        await AppBootstrapRepository.settle(bootstrap);
      }
    }

    // The learner may be on another page by now, and then this one is gone.
    if (!mounted) return;
    ref.read(appLanguageProvider.notifier).restore();

    _restoreSession();
    _syncWithRiverpod();
    setState(() => _isReady = true);
  }

  void _restoreSession() {
    final cache = CacheService();
    final token = cache.read<String>('auth_token');
    final authUser = SupabaseService().currentUser;
    final accessToken = SupabaseService().currentAccessToken;
    _isAuthenticated = authUser != null && accessToken != null;
    if (authUser != null && accessToken != null) {
      cache.write('auth_token', accessToken);
      _candidateName = authUser.userMetadata?['full_name'] as String? ??
          authUser.userMetadata?['name'] as String? ??
          '';
      _candidatePhone = authUser.phone ?? '';
    } else if (token != null && token.isNotEmpty) {
      cache.write('auth_token', '');
    }
    final cachedProfile = _isAuthenticated ? cache.loadProfile() : null;
    _userProfile = cachedProfile?.id == authUser?.id ? cachedProfile : null;
    if (_isAuthenticated && _userProfile != null) {
      unawaited(ApiClient().syncPendingProfileIfNeeded());
    }
  }

  void _syncWithRiverpod() {
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      if (_isAuthenticated) {
        final token = CacheService().read<String>('auth_token') ?? '';
        container.read(authStateProvider.notifier).setSession(
              token: token,
              name: _candidateName,
              phone: _candidatePhone,
            );
        container
            .read(supabaseSyncProvider.notifier)
            .syncUser(SupabaseService().currentUser);
      }
      if (_userProfile != null) {
        container.read(userProfileProvider.notifier).setProfile(_userProfile);
      }
    } catch (_) {
      // Standalone widget test without ProviderScope
    }
  }

  Future<void> _handleSignOut() async {
    TelemetryService()
        .logInfo('user_sign_out', message: 'Candidate signed out');
    await SupabaseService().signOut();
    CacheService().clearAccountData();
    if (!mounted) return;
    setState(() {
      _isAuthenticated = false;
      _userProfile = null;
    });
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      await container.read(authStateProvider.notifier).signOut();
      container.read(userProfileProvider.notifier).clear();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    if (!_isReady) return const Prep404EntrySplash();
    final language = ref.watch(appLanguageProvider);
    final auth = ref.watch(authStateProvider);
    final profile = ref.watch(userProfileProvider);

    final isAuthenticated =
        auth.isInitialized ? auth.isAuthenticated : _isAuthenticated;
    final userProfile = isAuthenticated ? (profile ?? _userProfile) : null;

    // Stage 1: Authentication Screen (Social & Mobile OTP)
    if (!isAuthenticated) {
      return AuthScreen(
        language: language,
        onLanguageChanged: ref.read(appLanguageProvider.notifier).setLanguage,
        onAuthSuccess: (token, userJson) {
          CacheService().write('auth_token', token);
          setState(() {
            _isAuthenticated = true;
            _candidateName = userJson['name'] as String? ?? '';
            _candidatePhone = userJson['phone'] as String? ?? '';
          });
          _syncWithRiverpod();
          TelemetryService().logInfo(
            'user_sign_in',
            message: 'Candidate authenticated successfully',
            metadata: {'name': _candidateName, 'phone': _candidatePhone},
          );
        },
      );
    }

    // Stage 2: Onboarding Flow (Target Selection & Batch), only once the
    // server has confirmed that this learner has no profile yet.
    if (userProfile == null) {
      final sync = ref.watch(supabaseSyncProvider);
      if (sync.hasError) {
        return ProfileLoadErrorScreen(
          onRetry: () => ref
              .read(supabaseSyncProvider.notifier)
              .syncUser(SupabaseService().currentUser),
          onSignOut: _handleSignOut,
        );
      }
      if (sync.isLoading) {
        return Prep404EntrySplash(
            statusText: AppStrings(language).loadingProfile);
      }
      return OnboardingFlowScreen(
        language: language,
        onLanguageChanged: ref.read(appLanguageProvider.notifier).setLanguage,
        initialName: _candidateName,
        initialPhone: _candidatePhone,
        onSignOut: _handleSignOut,
        onCompleted: (completedProfile) {
          CacheService().saveProfile(completedProfile);
          setState(() {
            _userProfile = completedProfile;
          });
          _syncWithRiverpod();
        },
      );
    }

    // Stage 3: the router opens Home in its shell as soon as it has the profile. This page used to show
    // an older dashboard here, which has no desktop layout, whenever the cached profile arrived first.
    if (profile == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || ref.read(userProfileProvider) != null) return;
        ref.read(userProfileProvider.notifier).setProfile(userProfile);
      });
    }
    return Prep404EntrySplash(statusText: AppStrings(language).loadingProfile);
  }
}
