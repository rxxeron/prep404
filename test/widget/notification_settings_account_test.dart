import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/repositories/v2_redesign_repository.dart';
import 'package:prep404/core/services/cache_service.dart';
import 'package:prep404/features/dashboard/presentation/screens/notification_settings_screen.dart';

import '../support/fake_v2_api.dart';

const _path = '/api/v2/me/notification-settings';
const _all = {
  'practiceReminders': true,
  'streakAlerts': true,
  'circularAlerts': true,
  'examScheduleAlerts': true,
  'contentUpdates': true,
  'weeklySummary': true,
};

void main() {
  Future<void> pump(WidgetTester tester, FakeV2Api api, String user) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
        home: NotificationSettingsScreen(
            key: UniqueKey(),
            userId: user,
            repository: V2RedesignRepository(client: api))));
    await tester.pumpAndSettle();
  }

  List<bool> shown(WidgetTester tester) =>
      [for (final s in tester.widgetList<Switch>(find.byType(Switch))) s.value];

  testWidgets('switches come from the account and are saved to it',
      (tester) async {
    var status = 200;
    final api = FakeV2Api({
      'GET $_path': (_) => (
            200,
            {
              'settings': {..._all, 'streakAlerts': false, 'isSet': true}
            }
          ),
      'PUT $_path': (_) => (status, {'settings': _all}),
    });
    await pump(tester, api, 'u1');
    expect(shown(tester), [true, false, true, true, true, true]);

    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(api.of('PUT', _path).single.body, {'practiceReminders': false});
    expect(CacheService().read<bool>('practice_reminders_enabled'), isFalse);

    // Not saved: the switch goes back and the learner is told.
    status = 500;
    await tester.tap(find.byType(Switch).last);
    await tester.pumpAndSettle();
    expect(shown(tester).last, isTrue);
    expect(find.textContaining('Couldn’t save this'), findsOneWidget);
  });

  testWidgets('another learner on the same phone starts with their own',
      (tester) async {
    CacheService()
      ..write('notification_settings_owner', 'u1')
      ..write('practice_reminders_enabled', false);
    final api = FakeV2Api({
      'GET $_path': (_) => (
            200,
            {
              'settings': {..._all, 'isSet': false}
            }
          ),
      'PUT $_path': (_) => (200, {'settings': _all}),
    });
    await pump(tester, api, 'u2');
    expect(shown(tester), everyElement(isTrue));
    expect(api.of('PUT', _path), isEmpty);
  });
}
