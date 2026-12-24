import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../core/services/cache_service.dart';
import '../../../core/services/supabase_service.dart';

/// What the panda has on, one thing in each place, and its room.
@immutable
class PandaLook {
  static const String defaultRoom = 'room_study';

  /// Place (head, face, scarf ...) to the id of what is there.
  final Map<String, String> items;
  final String room;

  const PandaLook({this.items = const {}, this.room = defaultRoom});

  bool has(String id) => room == id || items.containsValue(id);

  /// Puts [id] on, or takes it off when it is on already.
  PandaLook toggle(String place, String id) => PandaLook(
        items: items[place] == id
            ? ({...items}..remove(place))
            : {...items, place: id},
        room: room,
      );

  PandaLook inRoom(String id) => PandaLook(items: items, room: id);

  /// Without anything that is not in [ids]: it may be gone from the server.
  PandaLook only(Set<String> ids) => PandaLook(
        items: {
          for (final e in items.entries)
            if (ids.contains(e.value)) e.key: e.value
        },
        room: ids.contains(room) ? room : defaultRoom,
      );

  Map<String, Object?> toMessage() =>
      {'type': 'dress', 'items': items.values.toList(), 'room': room};

  @override
  bool operator ==(Object other) =>
      other is PandaLook && other.room == room && mapEquals(other.items, items);

  @override
  int get hashCode => Object.hash(
      room, Object.hashAllUnordered([for (final e in items.entries) '$e']));

  // ---- kept on this device, for each learner apart. Signing out keeps it.

  static String get _owner => SupabaseService().currentUser?.id ?? 'guest';
  static String _key(String what, [String? owner]) =>
      '${CacheService.pandaPrefix}${owner ?? _owner}_$what';

  static String? _readFor;
  static final ValueNotifier<PandaLook> _saved =
      ValueNotifier(const PandaLook());

  /// The look of whoever is signed in now.
  static ValueNotifier<PandaLook> get saved {
    final owner = _owner;
    if (_readFor != owner) {
      _readFor = owner;
      _saved.value = _read(owner);
    }
    return _saved;
  }

  static void save(PandaLook look) {
    final notifier = saved;
    CacheService().write(
        _key('look'), jsonEncode({'items': look.items, 'room': look.room}));
    notifier.value = look;
  }

  /// The best streak seen on this device, so nothing earned is ever locked
  /// again, also without a connection.
  static int get bestStreak => CacheService().read<int>(_key('best')) ?? 0;

  /// Keeps [days] when it is a new best, and gives the best there is.
  static int keepBestStreak(int days) {
    final best = bestStreak;
    if (days <= best) return best;
    CacheService().write(_key('best'), days);
    return days;
  }

  static PandaLook _read(String owner) {
    try {
      final raw =
          jsonDecode(CacheService().read<String>(_key('look', owner)) ?? '');
      return PandaLook(
        items: Map<String, String>.from(raw['items'] as Map),
        room: raw['room'] as String,
      );
    } catch (_) {
      return const PandaLook();
    }
  }

  @visibleForTesting
  static void debugForget({bool stored = true}) {
    if (stored) {
      CacheService().remove(_key('look'));
      CacheService().remove(_key('best'));
    }
    _readFor = null;
  }
}
