import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/models/university_target.dart';
import 'package:prep404/core/models/user_profile.dart';
import 'package:prep404/core/providers/app_providers.dart';
import 'package:prep404/core/services/cache_service.dart';
import 'package:prep404/core/services/university_roadmap_service.dart';
import 'package:prep404/core/theme/app_theme.dart';
import 'package:prep404/features/dashboard/presentation/widgets/prep_bottom_nav_bar.dart';
import 'package:prep404/features/dashboard/presentation/widgets/dashboard_university_carousel.dart';
import 'package:prep404/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// QA report, 20 Dec 2026: at 1366×900 Home showed the phone layout with its bottom bar,
/// and its target card ran past the right edge, so only BRAC could be seen.
void main() {
  const profile = UserProfile(
    id: 'qa_user',
    name: 'QA',
    phone: '01700112233',
    medium: StudentMedium.english,
    nctbVersion: NctbVersion.english,
    academicBatch: 'HSC 26',
    institutionName: 'Notre Dame',
    targetSelections: {'brac': ['cse'], 'buet': ['eng'], 'nsu': ['cse']},
  );

  // the university list comes from the start-up snapshot, which the service reads once
  setUpAll(() => CacheService().write(
        'app_bootstrap_snapshot_v1',
        jsonEncode({
          'success': true,
          'universities': [
            for (final slug in ['brac', 'buet', 'nsu'])
              {'slug': slug, 'code': slug.toUpperCase(), 'full_name': '$slug University', 'admission_test_patterns': []},
          ],
        }),
      ));

  void desktopWindow(WidgetTester tester) {
    tester.view.physicalSize = const Size(1366, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('on a laptop every target card fits beside the sidebar', (tester) async {
    desktopWindow(tester);
    final unis = UniversityRoadmapService().getRoadmapsForTargets(['brac', 'buet', 'nsu']);
    const homeWidth = 1366 - 244 - 32.0; // window − sidebar − Home's side padding
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: homeWidth,
            child: DashboardUniversityCarousel(universities: unis, activeKey: 'brac', onSelectUniversity: (_) {}),
          ),
        ),
      ),
    ));
    final cards = find.byType(AnimatedContainer);
    expect(cards, findsNWidgets(3));
    for (var i = 0; i < 3; i++) {
      expect(tester.getRect(cards.at(i)).right, lessThanOrEqualTo(homeWidth), reason: 'card ${i + 1} is cut off');
    }
  });

  testWidgets('on a phone the next card still peeks in', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final unis = UniversityRoadmapService().getRoadmapsForTargets(['brac', 'buet']);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(body: DashboardUniversityCarousel(universities: unis, activeKey: 'brac', onSelectUniversity: (_) {})),
    ));
    expect(tester.getSize(find.byType(AnimatedContainer).first).width, closeTo(390 * 0.76, 0.5));
  });

  testWidgets('the start page never shows the old phone-only dashboard', (tester) async {
    desktopWindow(tester);
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(theme: AppTheme.lightTheme, home: RootFlowController(initializeApp: () async {})),
    ));
    await tester.pump();
    container.read(authStateProvider.notifier).setSession(token: 't', name: 'QA', phone: '');
    container.read(userProfileProvider.notifier).setProfile(profile);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(PrepBottomNavBar), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));
  });
}
