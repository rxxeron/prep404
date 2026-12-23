class AppNotification {
  final String id;
  final String? userId;
  final String? campaignId;
  final String title;
  final String body;
  final String? imageUrl;
  final String eventType;
  final String actionType; // 'app_open', 'deep_link', 'web_link'
  final String? targetRoute;
  final String? externalUrl;
  final List<Map<String, dynamic>> actions;
  final bool isRead;
  final DateTime? readAt;
  final DateTime createdAt;

  const AppNotification({
    required this.id,
    this.userId,
    this.campaignId,
    required this.title,
    required this.body,
    this.imageUrl,
    this.eventType = 'announcement',
    this.actionType = 'deep_link',
    this.targetRoute,
    this.externalUrl,
    this.actions = const [],
    this.isRead = false,
    this.readAt,
    required this.createdAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final List<Map<String, dynamic>> parsedActions = [];
    if (json['actions'] is List) {
      for (final a in json['actions']) {
        if (a is Map<String, dynamic>) {
          parsedActions.add(a);
        }
      }
    }

    final readAtRaw = json['readAt'] ?? json['read_at'];
    final readAt = readAtRaw != null ? DateTime.tryParse(readAtRaw.toString()) : null;
    final createdRaw = json['createdAt'] ?? json['created_at'];
    final kind = json['eventType'] ?? json['event_type'] ?? json['kind'];
    final route = mapServerRoute(
        json['targetRoute']?.toString() ?? json['target_route']?.toString());

    return AppNotification(
      id: json['id']?.toString() ?? '',
      userId: json['userId']?.toString() ?? json['user_id']?.toString(),
      campaignId:
          json['campaignId']?.toString() ?? json['campaign_id']?.toString(),
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      imageUrl: json['imageUrl']?.toString() ?? json['image_url']?.toString(),
      eventType: eventTypeForKind(kind?.toString()),
      actionType: json['actionType']?.toString() ??
          json['action_type']?.toString() ??
          (route != null
              ? 'deep_link'
              : (json['external_url'] != null ? 'web_link' : 'app_open')),
      targetRoute: route,
      externalUrl:
          json['externalUrl']?.toString() ?? json['external_url']?.toString(),
      actions: parsedActions,
      // the API sends read_at (a time, or null when unread), not a boolean
      isRead: json['isRead'] == true || json['is_read'] == true || readAt != null,
      readAt: readAt,
      createdAt: (createdRaw != null ? DateTime.tryParse(createdRaw.toString())?.toLocal() : null) ??
          DateTime.now(),
    );
  }

  /// Server `kind` -> the app's event type, which drives the icon, label and filter
  /// (the filters look for "exam", "streak", "system" in it).
  static String eventTypeForKind(String? kind) {
    switch (kind) {
      case null:
      case '':
        return 'announcement';
      case 'attempt_graded':
        return 'exam_result';
      case 'goal_reminder':
        return 'streak_reminder';
      case 'welcome':
        return 'system';
      default:
        return kind;
    }
  }

  /// Server target routes that have no screen of that name in the app.
  /// `/attempts/<id>` (a graded result) opens exam history, which then opens that attempt;
  /// `/today` opens Home, which is the Today screen. Other routes are passed through unchanged.
  static String? mapServerRoute(String? route) {
    if (route == null || route.isEmpty) return null;
    if (route.startsWith('/attempts/')) {
      final id = Uri.parse(route).pathSegments.last;
      return '/exams/history?attempt=${Uri.encodeQueryComponent(id)}';
    }
    if (route == '/today') return '/dashboard/home';
    return route;
  }

  AppNotification copyWith({
    bool? isRead,
    DateTime? readAt,
  }) {
    return AppNotification(
      id: id,
      userId: userId,
      campaignId: campaignId,
      title: title,
      body: body,
      imageUrl: imageUrl,
      eventType: eventType,
      actionType: actionType,
      targetRoute: targetRoute,
      externalUrl: externalUrl,
      actions: actions,
      isRead: isRead ?? this.isRead,
      readAt: readAt ?? this.readAt,
      createdAt: createdAt,
    );
  }
}
