import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../core/utils/dhaka_time.dart';
import 'companion.dart';
import 'panda_time.dart';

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

  /// A festival's: the first and last day it is open, as `2027-02-15`.
  final String? opens;
  final String? closes;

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
    this.opens,
    this.closes,
    this.wall,
  });

  /// Stands in the room instead of being worn.
  bool get isFurniture => furniture.contains(place);
  static const furniture = {'left', 'right', 'wall'};

  /// A festival thing whose days have not come yet.
  bool get isSoon =>
      opens != null && opens!.compareTo(DhakaTime.dateKey(PandaTime.clock)) > 0;

  bool isEarned(int bestStreak, [Set<String> owned = const {}]) =>
      owned.contains(id) || (!given && !isSoon && bestStreak >= days);
}

/// What the panda's content on the server offers. New things appear here
/// without an app release.
class PandaCatalog {
  final List<PandaThing> things;

  const PandaCatalog(this.things);

  Iterable<PandaThing> of(PandaThingKind kind) =>
      things.where((t) => t.kind == kind);

  /// What can be on now; a festival room that is still to come cannot.
  Set<String> get ids => {
        for (final t in things)
          if (!t.isSoon) t.id
      };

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
        final open = by == 'dates' ? _open((get as Map)['dates']) : null;
        if (by != 'free' &&
            !given &&
            open == null &&
            !(by == 'streak' && days is num)) {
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
          opens: open?.$1,
          closes: open?.$2,
          wall: _colour(v['wall']),
        ));
      }
    }

    if (pack is Map) {
      add(pack['items'], PandaThingKind.outfit);
      add(pack['rooms'], PandaThingKind.room);
      add(pack['moves'], PandaThingKind.move);
    }
    // A festival first: it is only here for a week.
    int order(PandaThing t) => t.closes != null ? -1 : t.days;
    things.sort((a, b) => order(a).compareTo(order(b)));
    return PandaCatalog(things);
  }

  static const _soonDays = 14;

  /// The days it is open now or opens within two weeks; null when neither.
  static (String, String)? _open(Object? dates) {
    if (dates is! List) return null;
    final today = DhakaTime.dateKey(PandaTime.clock);
    final soon =
        DhakaTime.dateKey(PandaTime.clock.add(const Duration(days: _soonDays)));
    final day = RegExp(r'^\d{4}-\d{2}-\d{2}$');
    for (final d in dates) {
      if (d is! List || d.length != 2) continue;
      final (from, to) = ('${d[0]}', '${d[1]}');
      if (!day.hasMatch(from) || !day.hasMatch(to)) continue;
      if (to.compareTo(today) >= 0 && from.compareTo(soon) <= 0) {
        return (from, to);
      }
    }
    return null;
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
