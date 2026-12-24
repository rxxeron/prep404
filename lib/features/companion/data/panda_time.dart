import 'package:flutter/foundation.dart';

import 'panda_look.dart';

/// The panda on Home has a morning, an afternoon and a night, by the clock of
/// the learner's own device. What it does then is in its content; here is only
/// which time it is, and what it puts on for the still picture.
enum PandaTime {
  /// With a cup of tea.
  morning({'hand': 'tea_cup'}),
  afternoon({}),

  /// Asleep, in its nightcap.
  night({'head': 'cap_night'});

  const PandaTime(this._extras);
  final Map<String, String> _extras;

  static const _morningAt = 5, _afternoonAt = 12, _nightAt = 18;

  @visibleForTesting
  static DateTime Function()? debugNow;

  static DateTime get _clock => (debugNow ?? DateTime.now)();
  static PandaTime get now => at(_clock);

  static PandaTime at(DateTime t) => t.hour < _morningAt || t.hour >= _nightAt
      ? night
      : t.hour < _afternoonAt
          ? morning
          : afternoon;

  /// How long until the next one starts.
  static Duration get untilNext {
    final t = _clock;
    final hour = [_morningAt, _afternoonAt, _nightAt, _morningAt + 24]
        .firstWhere((h) => h > t.hour);
    return DateTime(t.year, t.month, t.day, hour).difference(t);
  }

  bool get asleep => this == night;

  /// The learner's own things come first; this only fills an empty place.
  PandaLook on(PandaLook look) =>
      PandaLook(items: {..._extras, ...look.items}, room: look.room);
}
