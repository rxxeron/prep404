import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/services/supabase_service.dart';
import 'package:prep404/main.dart';

void main() {
  test('loadDotEnvSafely absorbs empty or missing .env failures', () async {
    await expectLater(
      loadDotEnvSafely(
        isInitializedOverride: false,
        loader: () async {
          throw StateError('EmptyFileError');
        },
      ),
      completes,
    );
  });

  test('loadDotEnvSafely skips loader when already initialized', () async {
    var called = false;
    await loadDotEnvSafely(
      isInitializedOverride: true,
      loader: () async {
        called = true;
      },
    );
    expect(called, isFalse);
  });

  test('SupabaseService initialize throws clear error when config is missing',
      () async {
    final service = SupabaseService();
    expect(service.isConfigured, isFalse);
    await expectLater(
      service.initialize(),
      throwsA(isA<StateError>()),
    );
    expect(service.isInitialized, isFalse);
  });

  test('SupabaseService signInWithGoogle fails safely without throwing',
      () async {
    final ok = await SupabaseService().signInWithGoogle();
    expect(ok, isFalse);
  });
}
