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
    saves++;
    CacheService().write(_key('unsent'), true);
    adopt(look);
  }

  /// Keeps a [look] that is in the account already.
  static void adopt(PandaLook look) {
    final notifier = saved;
    CacheService().write(_key('look'), jsonEncode(look.toJson()));
    notifier.value = look;
  }

  /// Grows with every look the learner saves here.
  static int saves = 0;

  /// The last look saved here is not in the account yet.
  static bool get isUnsent =>
      CacheService().read<bool>(_key('unsent')) ?? false;
  static void markSent() => CacheService().remove(_key('unsent'));

  static String get owner => _owner;
  static bool get hasAccount =>
      debugHasAccount ?? SupabaseService().currentUser != null;

  @visibleForTesting
  static bool? debugHasAccount;

  Map<String, Object?> toJson() => {'items': items, 'room': room};

  /// null when it is not a look.
  static PandaLook? fromJson(Object? json) {
    try {
      final map = json as Map;
      return PandaLook(
        items: Map<String, String>.from(map['items'] as Map),
        room: map['room'] as String,
      );
    } catch (_) {
      return null;
    }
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

  /// What events and gifts gave the learner, as last heard from the server, so
  /// it is there without a connection too.
  static Set<String> get owned => _readIds('owned');

  static void keepOwned(Set<String> ids) =>
      CacheService().write(_key('owned'), jsonEncode(ids.toList()));

  /// The events whose prize the learner has seen in the panda's room.
  static Set<String> get seenEvents => _readIds('seen');
  static final ValueNotifier<int> seenChanges = ValueNotifier(0);

  static void markSeen(Iterable<String> events) {
    final before = seenEvents;
    final all = {...before, ...events};
    if (all.length == before.length) return;
    CacheService().write(_key('seen'), jsonEncode(all.toList()));
    seenChanges.value++;
  }

  static Set<String> _readIds(String what) {
    try {
      return Set<String>.from(
          jsonDecode(CacheService().read<String>(_key(what)) ?? '') as List);
    } catch (_) {
      return const {};
    }
  }

  static PandaLook _read(String owner) {
    try {
      return fromJson(jsonDecode(
              CacheService().read<String>(_key('look', owner)) ?? '')) ??
          const PandaLook();
    } catch (_) {
      return const PandaLook();
    }
  }

  @visibleForTesting
  static void debugForget({bool stored = true}) {
    if (stored) {
      CacheService().remove(_key('look'));
      CacheService().remove(_key('best'));
      CacheService().remove(_key('owned'));
      CacheService().remove(_key('seen'));
      CacheService().remove(_key('unsent'));
    }
    _readFor = null;
  }
}
