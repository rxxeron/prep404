import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/services/cache_service.dart';
import 'package:prep404/core/services/university_roadmap_service.dart';
import 'package:prep404/core/theme/app_theme.dart';
import 'package:prep404/features/dashboard/presentation/widgets/dashboard_university_carousel.dart';

/// QA report, 20 Dec 2026: Home's BRAC card said 100 marks / 60 mins beside a 40 mark / 40 min test.
/// The server had sent no exam pattern for BRAC; the app had made the figures up.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Map<String, dynamic> university(String slug, List<Map<String, dynamic>> patterns) => {
        'slug': slug,
        'code': slug.toUpperCase(),
        'full_name': '$slug University',
        'admission_test_patterns': patterns,
      };

  // The service is a singleton that reads this cache once, so both cases live in one snapshot.
  setUpAll(() => CacheService().write(
        'app_bootstrap_snapshot_v1',
        jsonEncode({
          'success': true,
          'universities': [
            university('brac', const []),
            university('uiu', const [
              {'total_marks': 45, 'duration_minutes': 70, 'sections': []},
            ]),
          ],
        }),
      ));

  Future<void> showCard(WidgetTester tester, String key) async {
    final uni = UniversityRoadmapService().getRoadmap(key);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: DashboardUniversityCarousel(
          universities: [uni],
          activeKey: key,
          onSelectUniversity: (_) {},
        ),
      ),
    ));
  }

  testWidgets('no pattern from the server: no marks or minutes are claimed', (tester) async {
    await showCard(tester, 'brac');
    expect(find.textContaining('Details'), findsOneWidget);
    expect(find.textContaining('Marks'), findsNothing);
    expect(find.textContaining('Mins'), findsNothing);
  });

  testWidgets('a real pattern shows its own figures', (tester) async {
    await showCard(tester, 'uiu');
    expect(find.text('45 Marks • 70 Mins'), findsOneWidget);
  });
}
