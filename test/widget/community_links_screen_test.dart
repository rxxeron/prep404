import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/services/cache_service.dart';
import 'package:prep404/features/dashboard/presentation/screens/community_links_screen.dart';

void main() {
  group('CommunityLinksScreen Tests', () {
    setUp(() {
      CacheService().write(
        'app_bootstrap_snapshot_v1',
        jsonEncode({
          'success': true,
          'communityLinks': [
            {
              'id': 'fb',
              'platform': 'facebook',
              'title': 'Facebook Community Group',
              'description': 'Connect with peers',
              'url': 'https://facebook.com',
              'icon_name': 'facebook',
              'sort_order': 1,
              'is_active': true,
            },
            {
              'id': 'ig',
              'platform': 'instagram',
              'title': 'Instagram',
              'description': 'Updates & tips',
              'url': 'https://instagram.com',
              'icon_name': 'instagram',
              'sort_order': 2,
              'is_active': true,
            },
            {
              'id': 'li',
              'platform': 'linkedin',
              'title': 'LinkedIn Official',
              'description': 'Company updates',
              'url': 'https://linkedin.com',
              'icon_name': 'linkedin',
              'sort_order': 3,
              'is_active': true,
            },
            {
              'id': 'x',
              'platform': 'x',
              'title': 'X (formerly Twitter)',
              'description': 'Announcements',
              'url': 'https://x.com',
              'icon_name': 'x',
              'sort_order': 4,
              'is_active': true,
            },
            {
              'id': 'yt',
              'platform': 'youtube',
              'title': 'YouTube Channel',
              'description': 'Video lessons',
              'url': 'https://youtube.com',
              'icon_name': 'youtube',
              'sort_order': 5,
              'is_active': true,
            },
          ],
        }),
      );
    });

    testWidgets('renders all official community channels and header banner',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const MaterialApp(
          home: CommunityLinksScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Screen Title
      expect(find.text('Prep404 Community'), findsOneWidget);

      // Verify Hero Banner
      expect(find.text('Connect with Prep404'), findsOneWidget);
      expect(find.text('Official Channels'), findsOneWidget);

      // Verify Social Channels
      expect(find.text('Facebook Community Group'), findsOneWidget);
      expect(find.text('Instagram'), findsOneWidget);
      expect(find.text('LinkedIn Official'), findsOneWidget);
      expect(find.text('X (formerly Twitter)'), findsOneWidget);
      expect(find.text('YouTube Channel'), findsOneWidget);
    });
  });
}
