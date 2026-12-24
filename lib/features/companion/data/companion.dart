import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../core/repositories/app_bootstrap_repository.dart';
import '../../../core/services/cache_service.dart';

/// How the panda feels. Effort fills its energy, not marks, and low energy
/// only ever means sleepy.
enum PandaMood { sleepy, happy, glowing }

/// What the panda needs to know about the learner, from `/api/v2/me/today`.
@immutable
class PandaDay {
  final int streak;
  final int doneMinutes;
  final int goalMinutes;
  final int due;

  const PandaDay({
    required this.streak,
    required this.doneMinutes,
    required this.goalMinutes,
    required this.due,
  });

  /// The same sum the panda page uses, so the still picture matches it.
  int get energy {
    final streakPart = (streak * 2).clamp(0, 20);
    final goalPart = goalMinutes <= 0
        ? 0.0
        : 45 * (doneMinutes / goalMinutes).clamp(0.0, 1.0);
    return (25 + streakPart + goalPart + (due == 0 ? 10 : 0)).round();
  }

  /// A panda that is always in high spirits, for the moments that celebrate.
  const PandaDay.celebrating({this.streak = 0})
      : doneMinutes = 1,
        goalMinutes = 1,
        due = 0;

  PandaMood get mood => energy >= 80
      ? PandaMood.glowing
      : energy >= 40
          ? PandaMood.happy
          : PandaMood.sleepy;

  Map<String, Object?> toMessage() => {
        'type': 'progress',
        'streak': streak,
        'done': doneMinutes,
        'target': goalMinutes,
        'due': due,
      };

  @override
  bool operator ==(Object other) =>
      other is PandaDay &&
      other.streak == streak &&
      other.doneMinutes == doneMinutes &&
      other.goalMinutes == goalMinutes &&
      other.due == due;

  @override
  int get hashCode => Object.hash(streak, doneMinutes, goalMinutes, due);
}

/// Something to ask of the live panda. Each new one is done once, as soon as
/// the panda is ready.
class PandaAct {
  final List<Map<String, Object?>> messages;

  PandaAct._(this.messages);

  /// The content on the server decides what the panda does for [event].
  PandaAct.react(String event)
      : this._([
          {'type': 'react', 'event': event}
        ]);

  /// A named move, or an outfit put on with a happy wiggle. With [turn] it
  /// spins right round, to show what is on its back.
  PandaAct.show({String? move, String? outfit, bool turn = false})
      : this._([
          if (outfit != null) {'type': 'wear', 'id': outfit},
          if (move != null)
            {'type': 'play', 'id': move}
          else
            {'type': 'react', 'event': turn ? 'answer_three' : 'new_look'},
        ]);

  /// Looks towards a point: -1 to 1, from left to right and bottom to top.
  PandaAct.look(double x, double y)
      : this._([
          {'type': 'look', 'x': x, 'y': y}
        ]);
}

/// What a study streak teaches the panda, the same as its content on the
/// server.
class PandaReward {
  final int days;
  final String en;
  final String bn;
  final String? move;
  final String? outfit;
  final bool onBack;

  const PandaReward._(this.days, this.en, this.bn,
      {this.move, this.outfit, this.onBack = false});

  static const List<PandaReward> all = [
    PandaReward._(3, 'School bag', 'স্কুল ব্যাগ',
        outfit: 'bag_school', onBack: true),
    PandaReward._(7, 'Side flip', 'সাইড ফ্লিপ', move: 'sideflip'),
    PandaReward._(14, 'Backflip', 'ব্যাকফ্লিপ', move: 'backflip'),
    PandaReward._(30, 'Graduation cap', 'গ্র্যাজুয়েশন ক্যাপ',
        outfit: 'cap_graduate'),
    PandaReward._(60, 'Golden scarf', 'সোনালি স্কার্ফ', outfit: 'scarf_gold'),
  ];

  /// The newest one a learner with this best streak has earned.
  static PandaReward? newest(int bestStreak) =>
      all.where((r) => r.days <= bestStreak).lastOrNull;

  PandaAct get act => PandaAct.show(move: move, outfit: outfit, turn: onBack);
}

/// The Prep404 panda: where its files live and whether it is shown.
///
/// Its pictures, 3D model and content are served from [baseUrl], never from
/// this repository. Turn it off for everyone with the public app-config key
/// `feature.panda` = false (PUT /api/v2/management/app-config/:key).
class Companion {
  Companion._();

  static const String baseUrl = String.fromEnvironment(
    'PANDA_BASE_URL',
    defaultValue: 'https://panda.prep404.app',
  );

  static const String _shownKey = 'companion_shown';
  static const String _stillUntilKey = 'companion_still_until';

  static final ValueNotifier<int> _switched = ValueNotifier<int>(0);

  /// Fires when [isOn] may have changed: the learner's switch, or new settings
  /// from the server.
  static final Listenable changes =
      Listenable.merge([_switched, AppBootstrapRepository.changes]);

  /// The learner's own switch in Settings. On until they turn it off.
  static bool get shown => CacheService().read<bool>(_shownKey) ?? true;

  static void setShown(bool on) {
    CacheService().write(_shownKey, on);
    _switched.value++;
  }

  static bool get allowed => AppBootstrapRepository().isPandaAllowed;

  static bool get isOn => allowed && shown;

  /// Asks again whether the panda is allowed, for an app left open for long.
  static Future<void> recheck() => AppBootstrapRepository()
      .fetchBootstrap(maxAge: const Duration(minutes: 15));

  /// A device that could not draw the live panda smoothly gets the still one for
  /// a day, then tries again: it may only have been busy.
  static bool get preferStill {
    final until = CacheService().read<int>(_stillUntilKey) ?? 0;
    return DateTime.now().millisecondsSinceEpoch < until;
  }

  static void rememberSlow() => CacheService().write(
        _stillUntilKey,
        DateTime.now().add(const Duration(days: 1)).millisecondsSinceEpoch,
      );

  /// True the first time it is asked for this [thing]; [value] is then kept.
  static bool firstTime(String thing, Object value) {
    final key = 'companion_seen_$thing';
    if (CacheService().read<String>(key) == '$value') return false;
    CacheService().write(key, '$value');
    return true;
  }

  static String pageUrl({bool inRoom = false}) =>
      '$baseUrl/companion.html${inRoom ? '?room=1' : ''}';

  /// A small picture of something it can wear, or of a room.
  static String thumbUrl(String id) => '$baseUrl/thumb/$id.webp';

  /// The panda's picture in a [pose], a mood or `sleeping`, or a layer for it
  /// with [thing] on.
  static String stillUrl(String pose, [String? thing]) =>
      '$baseUrl/still/$pose${thing == null ? '' : '/$thing'}.webp';

  /// The sky behind it on Home: morning, afternoon or night.
  static String skyUrl(String time) => '$baseUrl/sky/$time.webp';

  // ---- short clips for practice

  static final Map<String, Future<Uint8List?>> _files = {};

  /// Fetched once and kept, so the clip can start the moment it is needed.
  static Future<Uint8List?> clip({required bool right, bool still = false}) {
    final name = '${right ? 'right' : 'wrong'}${still ? '_still' : ''}';
    return _files[name] ??= _fetch(name);
  }

  static Future<Uint8List?> _fetch(String name) async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/clip/$name.webp'))
          .timeout(const Duration(seconds: 12));
      if (res.statusCode == 200 && res.bodyBytes.isNotEmpty) {
        return res.bodyBytes;
      }
    } catch (_) {}
    _files.remove(name);
    return null;
  }

  @visibleForTesting
  static void debugSetClip(String name, Uint8List? bytes) =>
      _files[name] = Future.value(bytes);
}
