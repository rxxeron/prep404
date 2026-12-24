import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../core/services/cache_service.dart';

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

  // ---- kept on this device

  static const String _key = 'companion_look';

  static final ValueNotifier<PandaLook> saved = ValueNotifier(_read());

  static void save(PandaLook look) {
    CacheService()
        .write(_key, jsonEncode({'items': look.items, 'room': look.room}));
    saved.value = look;
  }

  /// The best streak seen on this device, so nothing earned is ever locked
  /// again, also without a connection.
  static int get bestStreak => CacheService().read<int>(_bestKey) ?? 0;

  static void keepBestStreak(int days) => CacheService().write(_bestKey, days);

  static const String _bestKey = 'companion_best_streak';

  static PandaLook _read() {
    try {
      final raw = jsonDecode(CacheService().read<String>(_key) ?? '');
      return PandaLook(
        items: Map<String, String>.from(raw['items'] as Map),
        room: raw['room'] as String,
      );
    } catch (_) {
      return const PandaLook();
    }
  }
}
