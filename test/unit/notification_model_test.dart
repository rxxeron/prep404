// Second QA pass, 21 Dec: read state was lost on reload, every item said "Just now" and ANNOUNCEMENT, and
// View Details on "Result ready" opened the 404 page. The API sends read_at, created_at, kind and /attempts/<id>.
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/models/notification_model.dart';

void main() {
  final fromApi = {
    'id': 'n1',
    'kind': 'attempt_graded',
    'title': 'Result ready',
    'body': 'You scored 0',
    'target_route': '/attempts/0b7c',
    'external_url': null,
    'read_at': '2026-12-20T22:12:00.000Z',
    'created_at': '2026-12-20T20:00:00.000Z',
  };

  test('read_at from the API means the item is read', () {
    final n = AppNotification.fromJson(fromApi);
    expect(n.isRead, isTrue);
    expect(n.readAt, isNotNull);
    expect(AppNotification.fromJson({...fromApi, 'read_at': null}).isRead, isFalse);
  });

  test('created_at from the API is the item time, not now', () {
    final n = AppNotification.fromJson(fromApi);
    expect(n.createdAt.toUtc(), DateTime.utc(2026, 12, 20, 20));
  });

  test('kind from the API sets the type, so results show under Exams', () {
    expect(AppNotification.fromJson(fromApi).eventType, 'exam_result');
    expect(AppNotification.fromJson({...fromApi, 'kind': 'goal_reminder'}).eventType, contains('streak'));
  });

  test('a result opens its own attempt in exam history', () {
    final n = AppNotification.fromJson(fromApi);
    expect(n.targetRoute, '/exams/history?attempt=0b7c');
    expect(n.actionType, 'deep_link');
  });
}
