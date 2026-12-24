import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'companion.dart';

enum PandaThingKind { outfit, room, move }

/// Something the panda can wear, live in or do.
@immutable
class PandaThing {
  final String id;
  final PandaThingKind kind;

  /// Where an outfit goes: head, face, ears, scarf, hand, back or chest.
  final String place;
  final String en;
  final String bn;

  /// The best streak that earns it; 0 is for everyone.
  final int days;

  /// Only from an event or as a gift: the server says who has it.
  final bool given;

  /// The wall of a room, as 0xFFRRGGBB.
  final int? wall;

  const PandaThing({
    required this.id,
    required this.kind,
    required this.en,
    required this.bn,
    this.place = '',
    this.days = 0,
    this.given = false,
    this.wall,
  });

  bool isEarned(int bestStreak, [Set<String> owned = const {}]) =>
      owned.contains(id) || (!given && bestStreak >= days);
}

/// What the panda's content on the server offers. New things appear here
/// without an app release.
class PandaCatalog {
  final List<PandaThing> things;

  const PandaCatalog(this.things);

  Iterable<PandaThing> of(PandaThingKind kind) =>
      things.where((t) => t.kind == kind);

  Set<String> get ids => {for (final t in things) t.id};

  PandaThing? find(String id) {
    for (final t in things) {
      if (t.id == id) return t;
    }
    return null;
  }

  /// Reads a content pack. Anything unknown or unfinished is left out.
  static PandaCatalog read(Object? pack) {
    final things = <PandaThing>[];
    void add(Object? group, PandaThingKind kind) {
      if (group is! Map) return;
      for (final e in group.entries) {
        final v = e.value;
        final name = v is Map ? v['name'] : null;
        if (v is! Map || name is! Map || name['en'] is! String) continue;
        // Without `get` it is for everyone, as in the panda's own page.
        final get = v['get'];
        if (get != null && get is! Map) continue;
        final by = get is Map ? get['by'] : 'free';
        final days = get is Map ? get['days'] : null;
        final given = by == 'event' || by == 'gift';
        if (by != 'free' && !given && !(by == 'streak' && days is num)) {
          continue;
        }
        final place = v['slot'];
        if (kind == PandaThingKind.outfit && place is! String) continue;
        final en = name['en'] as String;
        final bn = name['bn'];
        things.add(PandaThing(
          id: '${e.key}',
          kind: kind,
          place: place is String ? place : '',
          en: en,
          bn: bn is String && bn.isNotEmpty ? bn : en,
          days: by == 'streak' ? (days as num).toInt() : 0,
          given: given,
          wall: _colour(v['wall']),
        ));
      }
    }

    if (pack is Map) {
      add(pack['items'], PandaThingKind.outfit);
      add(pack['rooms'], PandaThingKind.room);
      add(pack['moves'], PandaThingKind.move);
    }
    things.sort((a, b) => a.days.compareTo(b.days));
    return PandaCatalog(things);
  }

  static int? _colour(Object? hex) =>
      hex is String && RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(hex)
          ? 0xFF000000 | int.parse(hex.substring(1), radix: 16)
          : null;

  static Future<PandaCatalog>? _fetched;

  /// null when it cannot be reached; asking again tries again.
  static Future<PandaCatalog?> fetch() async {
    try {
      return await (_fetched ??= _load());
    } catch (_) {
      _fetched = null;
      return null;
    }
  }

  static Future<PandaCatalog> _load() async {
    Future<Object?> json(Uri url) async {
      final res = await http.get(url).timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) throw StateError('${res.statusCode}');
      return jsonDecode(utf8.decode(res.bodyBytes));
    }

    final at = Uri.parse('${Companion.baseUrl}/content/manifest.json');
    final manifest = await json(at);
    final file = (manifest as Map)['pack'] as String;
    final catalog = read(await json(at.resolve(file)));
    if (catalog.things.isEmpty) throw StateError('empty');
    return catalog;
  }

  @visibleForTesting
  static void debugSet(PandaCatalog? catalog) =>
      _fetched = catalog == null ? null : Future.value(catalog);
}
