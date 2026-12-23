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

  /// A phone that could not draw the live panda smoothly gets the still one for
  /// a week, then tries again.
  static bool get preferStill {
    final until = CacheService().read<int>(_stillUntilKey) ?? 0;
    return DateTime.now().millisecondsSinceEpoch < until;
  }

  static void rememberSlow() => CacheService().write(
        _stillUntilKey,
        DateTime.now().add(const Duration(days: 7)).millisecondsSinceEpoch,
      );

  static String stillUrl(PandaMood mood) => '$baseUrl/still/${mood.name}.webp';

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
