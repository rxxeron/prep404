import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/models/university_target.dart';
import 'package:prep404/core/models/user_profile.dart';
import 'package:prep404/core/providers/app_providers.dart' hide AuthState;
import 'package:prep404/core/services/supabase_service.dart';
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

const _profile = UserProfile(
  id: 'learner-1',
  name: 'Learner',
  phone: '',
  medium: StudentMedium.bangla,
  academicBatch: "HSC '25",
  institutionName: 'College',
  targetSelections: {},
);

void main() {
  const user = User(
      id: 'learner-1',
      appMetadata: {},
      userMetadata: {},
      aud: 'authenticated',
      createdAt: '2030-01-01T00:00:00Z');

  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<AsyncValue<UserProfile?>> syncWith(
      Future<UserProfile?> Function() load) async {
    final container = ProviderContainer(overrides: [
      supabaseServiceProvider.overrideWithValue(_Supabase(load)),
    ]);
    addTearDown(container.dispose);
    container.read(cacheServiceProvider).clearAccountData();
    await container.read(supabaseSyncProvider.notifier).syncUser(user);
    return container.read(supabaseSyncProvider);
  }

  test('a failed profile load is an error, not a new learner', () async {
    final state = await syncWith(() async => throw StateError('offline'));
    expect(state.hasError, isTrue);
  });

  test('only a confirmed missing profile means onboarding', () async {
    final state = await syncWith(() async => null);
    expect(state.hasValue, isTrue);
    expect(state.hasError, isFalse);
    expect(state.value, isNull);
  });

  test('an onboarded learner gets their profile', () async {
    final state = await syncWith(() async => _profile);
    expect(state.value?.id, 'learner-1');
  });

  test('the app can read the sign-in state before Supabase has started', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(supabaseSyncProvider).isLoading, isTrue);
  });
}
