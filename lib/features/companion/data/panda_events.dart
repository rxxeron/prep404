import 'package:flutter/foundation.dart';

/// One thing to do in an event, counted by the server.
@immutable
class PandaTask {
  /// questions, goalDays or reviews.
  final String count;
  final int goal;
  final int done;

  const PandaTask(this.count, {required this.goal, required this.done});
}

/// A running event: study tasks, and one thing for the panda as the prize.
@immutable
class PandaEvent {
  final String id;
  final String en;
  final String bn;
  final String prize;
  final List<PandaTask> tasks;
  final bool done;

  /// 1 on its last day.
  final int daysLeft;

  const PandaEvent({
    required this.id,
    required this.en,
    required this.bn,
    required this.prize,
    required this.tasks,
    required this.done,
    required this.daysLeft,
  });

  Iterable<PandaTask> get open => tasks.where((t) => t.done < t.goal);

  /// The one event Home mentions: a prize the learner has not [seen] yet, else
  /// the unfinished one that ends first.
  static PandaEvent? forHome(List<PandaEvent> events, Set<String> seen) {
    for (final e in events) {
      if (e.done && !seen.contains(e.id)) return e;
    }
    PandaEvent? next;
    for (final e in events) {
      if (e.done || e.open.isEmpty) continue;
      if (next == null || e.daysLeft < next.daysLeft) next = e;
    }
    return next;
  }
}

/// What `GET /api/v2/me/panda` says: which events run, and what the learner
/// was given.
@immutable
class PandaGiven {
  final Set<String> owned;
  final List<PandaEvent> events;

  const PandaGiven({this.owned = const {}, this.events = const []});

  static const _counts = {'questions', 'goalDays', 'reviews'};

  /// An event this app cannot show completely is left out.
  static PandaGiven read(Map<String, dynamic> json) {
    final today = DateTime.tryParse('${json['day']}T00:00:00Z');
    final events = <PandaEvent>[];
    for (final e in (json['events'] as List? ?? const []).whereType<Map>()) {
      final name = e['name'];
      final ends = DateTime.tryParse('${e['endsOn']}T00:00:00Z');
      final prize = e['prize'];
      final raw = e['tasks'];
      if (name is! Map ||
          name['en'] is! String ||
          prize is! String ||
          ends == null ||
          today == null ||
          raw is! List) {
        continue;
      }
      final tasks = [
        for (final t in raw)
          if (t is Map &&
              _counts.contains(t['count']) &&
              t['goal'] is num &&
              (t['goal'] as num) > 0)
            PandaTask(t['count'] as String,
                goal: (t['goal'] as num).toInt(),
                done: (t['done'] as num?)?.toInt() ?? 0)
      ];
      if (tasks.isEmpty || tasks.length != raw.length) continue;
      final en = name['en'] as String;
      final bn = name['bn'];
      events.add(PandaEvent(
        id: '${e['id']}',
        en: en,
        bn: bn is String && bn.isNotEmpty ? bn : en,
        prize: prize,
        tasks: tasks,
        done: e['done'] == true,
        daysLeft: ends.difference(today).inDays + 1,
      ));
    }
    return PandaGiven(
      owned: {
        for (final o in (json['owned'] as List? ?? const []).whereType<Map>())
          if (o['id'] is String) o['id'] as String
      },
      events: events,
    );
  }
}
