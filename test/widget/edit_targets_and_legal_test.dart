// 23 Dec, live: saving changed targets threw the learner into first-time setup, and Terms and Privacy said they were
// "not configured in this app build".
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:prep404/core/models/university_target.dart';
import 'package:prep404/core/models/user_profile.dart';
import 'package:prep404/features/dashboard/presentation/screens/profile_settings_screen.dart';
import 'package:prep404/features/onboarding/presentation/screens/onboarding_flow_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _learner = UserProfile(
  id: 'learner-1',
  name: 'Learner',
  phone: '',
  medium: StudentMedium.bangla,
  academicBatch: "HSC '25",
  institutionName: 'College',
  targetSelections: {
    'nsu': ['seps_cse'],
  },
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  // The wide page has a "Sign Out" button, the narrow one an icon with this tooltip.
  for (final (width, signOut) in [
    (1000.0, find.text('Sign Out')),
    (420.0, find.byTooltip('Sign Out / Back to Login')),
  ]) {
    testWidgets('at $width, saving an edit closes the page, also when it was built again without knowing it is an edit',
      (tester) => http.runWithClient(() async {
            tester.view.physicalSize = Size(width, 2400);
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.reset);
            var editing = true;
            late StateSetter rebuild;
            UserProfile? returned;
            await tester.pumpWidget(MaterialApp(
              home: Builder(
                builder: (context) => TextButton(
                  onPressed: () async => returned = await Navigator.push<UserProfile>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => StatefulBuilder(builder: (_, set) {
                        rebuild = set;
                        return OnboardingFlowScreen(
                          initialProfile: editing ? _learner : null,
                          initialStep: 2,
                          isEditing: editing,
                          onSignOut: () {},
                          onCompleted: (_) {},
                        );
                      }),
                    ),
                  ),
                  child: const Text('Edit Targets'),
                ),
              ),
            ));
            await tester.tap(find.text('Edit Targets'));
            await tester.pumpAndSettle();
            rebuild(() => editing = false); // what a router refresh does on the web
            await tester.pump();
            expect(signOut, findsNothing);
            await tester.tap(find.text('Save Changes'));
            for (var i = 0; i < 20; i++) {
              await tester.pump(const Duration(milliseconds: 100));
            }
            expect(find.byType(OnboardingFlowScreen), findsNothing);
            expect(returned?.targetSelections.keys, ['nsu']);
          }, () => MockClient((_) async => http.Response('{}', 200))));
  }

  testWidgets('Terms and Privacy open the published pages', (tester) async {
    final opened = <String>[];
    const browser = MethodChannel('plugins.flutter.io/url_launcher');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(browser, (call) async {
      if (call.method == 'launch') opened.add((call.arguments as Map)['url'] as String);
      return true;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(browser, null));
    tester.view.physicalSize = const Size(900, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: ProfileSettingsScreen(profile: _learner, onLogOut: () {})));
    await tester.pump(const Duration(milliseconds: 200));
    for (final title in ['Terms of Service', 'Privacy Policy']) {
      await tester.ensureVisible(find.text(title));
      await tester.tap(find.text(title));
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(opened, ['https://prep404.app/terms/', 'https://prep404.app/privacy/']);
    expect(find.textContaining('not configured'), findsNothing);
  });
}
