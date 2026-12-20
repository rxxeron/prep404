import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/university_target.dart';
import '../network/resilient_api_client.dart';
import '../repositories/app_bootstrap_repository.dart';
import 'cache_service.dart';

/// Section pattern for a specific university examination
class UniversitySectionPattern {
  final String name;
  final String marks;
  final int progress; // 0..100
  final int weight; // % contribution to overall admission chance
  final Color color;
  final String chapters;

  const UniversitySectionPattern({
    required this.name,
    required this.marks,
    required this.progress,
    required this.weight,
    required this.color,
    required this.chapters,
  });

  factory UniversitySectionPattern.fromJson(
    Map<String, dynamic> json, [
    Color defaultColor = const Color(0xFFFF7A36),
  ]) {
    Color parsedColor = defaultColor;
    try {
      final hex = json['color']?.toString().replaceAll('#', '');
      if (hex != null && hex.isNotEmpty) {
        parsedColor = Color(int.parse('FF$hex', radix: 16));
      }
    } catch (_) {
      parsedColor = defaultColor;
    }
    // /api/v2/catalog/blueprints sends {subjectCode, subjectName, count} (count = questions); unknown marks stay
    // empty rather than a made-up "25 Marks"
    final questions = json['questions'] ?? json['count'];
    final rawMarks = json['marks']?.toString();
    final formattedMarks = rawMarks != null
        ? (rawMarks.contains('Mark') ? rawMarks : '$rawMarks Marks')
        : (questions != null ? '$questions Questions' : '');

    return UniversitySectionPattern(
      name: (json['name'] ?? json['subjectName'] ?? json['subjectCode'])?.toString() ?? 'Section',
      marks: formattedMarks,
      progress: (json['progress'] as num?)?.toInt() ?? 0,
      weight: (json['weight'] as num?)?.toInt() ?? 25,
      color: parsedColor,
      chapters: (json['topics'] is List)
          ? (json['topics'] as List).join(', ')
          : (json['chapters']?.toString() ?? ''),
    );
  }

  double get calculatedContribution => (weight * progress) / 100.0;
}

/// A node on the Admission Hiking Mountain
enum HikingNodeType { completed, active, locked, summit }

class HikingTrailNode {
  final String id;
  final String label;
  final String subtitle;
  final HikingNodeType type;
  final double xPercent;
  final double yPercent;
  final String? unlockCondition;
  final List<String> coveredTopics;

  const HikingTrailNode({
    required this.id,
    required this.label,
    required this.subtitle,
    required this.type,
    required this.xPercent,
    required this.yPercent,
    this.unlockCondition,
    this.coveredTopics = const [],
  });

  factory HikingTrailNode.fromJson(Map<String, dynamic> json) {
    final tStr = json['type']?.toString().toLowerCase() ?? 'locked';
    HikingNodeType nodeType = HikingNodeType.locked;
    if (tStr == 'completed') {
      nodeType = HikingNodeType.completed;
    } else if (tStr == 'active') {
      nodeType = HikingNodeType.active;
    } else if (tStr == 'summit') {
      nodeType = HikingNodeType.summit;
    }
    final rawTopics = json['coveredTopics'];
    return HikingTrailNode(
      id: json['id']?.toString() ?? 'node',
      label: json['label']?.toString() ?? 'Camp',
      subtitle: json['subtitle']?.toString() ?? '',
      type: nodeType,
      xPercent: (json['xPercent'] as num?)?.toDouble() ?? 50.0,
      yPercent: (json['yPercent'] as num?)?.toDouble() ?? 50.0,
      unlockCondition: json['unlockCondition']?.toString(),
      coveredTopics: rawTopics is List
          ? rawTopics.map((e) => e.toString()).toList()
          : const [],
    );
  }
}

/// Leaderboard candidate entry
class UniversityLeaderboardEntry {
  final String rank;
  final String name;
  final String score;
  final String badge;

  const UniversityLeaderboardEntry({
    required this.rank,
    required this.name,
    required this.score,
    required this.badge,
  });
}

/// Complete University Admission Blueprint & State (100% Server-Driven)
class UniversityRoadmapData {
  final String key;
  final String shortCode;
  final String fullName;
  final String department;
  final String? logoUrl;
  final int summitScore;
  final String totalMarksInfo;
  final String durationInfo;
  final LinearGradient gradient;
  final String dailyExamTitle;
  final String dailyExamDesc;
  final String dailyExamParticipants;
  final String userRank;
  final List<UniversitySectionPattern> sections;
  final List<HikingTrailNode> hikingNodes;
  final List<UniversityLeaderboardEntry> leaderboard;

  const UniversityRoadmapData({
    required this.key,
    required this.shortCode,
    required this.fullName,
    required this.department,
    this.logoUrl,
    required this.summitScore,
    required this.totalMarksInfo,
    required this.durationInfo,
    required this.gradient,
    required this.dailyExamTitle,
    required this.dailyExamDesc,
    required this.dailyExamParticipants,
    required this.userRank,
    required this.sections,
    required this.hikingNodes,
    required this.leaderboard,
  });
}

/// Central Service providing University Roadmaps, Sections, and Hiking Trails.
/// 100% database & Gateway API-driven via `/api/v1/admission-plan/patterns` and `/api/v1/app/bootstrap`.
/// Zero hardcoded university branding or synthetic enrollment counts.
class UniversityRoadmapService {
  static final UniversityRoadmapService _instance =
      UniversityRoadmapService._internal();
  factory UniversityRoadmapService() => _instance;
  UniversityRoadmapService._internal() {
    _hydrateFromCacheSync();
  }

  static const List<Color> _sectionPalette = [
    Color(0xFFFF7A36),
    Color(0xFFFFD166),
    Color(0xFF542747),
    Color(0xFF10B981),
    Color(0xFF3B82F6),
  ];

  final ValueNotifier<String> activeUniversityKey =
      ValueNotifier<String>('brac');

  final Map<String, UniversityRoadmapData> _catalog = {};
  final Map<String, List<Map<String, dynamic>>> _rawPatternsByUni = {};

  static LinearGradient parseGradientHex(List<dynamic>? hexList) {
    final colors = <Color>[];
    if (hexList != null) {
      for (final h in hexList) {
        final clean = h.toString().replaceAll('#', '').trim();
        if (clean.length == 6) {
          final val = int.tryParse('FF$clean', radix: 16);
          if (val != null) colors.add(Color(val));
        }
      }
    }
    if (colors.length < 2) {
      return const LinearGradient(
        colors: [Color(0xFF542747), Color(0xFF7A3667), Color(0xFFFF7A36)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );
    }
    return LinearGradient(
      colors: colors,
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
  }

  void setActiveUniversity(String key) {
    final lower = key.toLowerCase().trim();
    if (_catalog.containsKey(lower)) {
      activeUniversityKey.value = lower;
    } else if (_catalog.isNotEmpty) {
      final match = _catalog.keys.firstWhere(
        (k) => k.contains(lower) || lower.contains(k),
        orElse: () => _catalog.keys.first,
      );
      activeUniversityKey.value = match;
    }
  }

  UniversityRoadmapData get currentRoadmap =>
      getRoadmap(activeUniversityKey.value);

  UniversityRoadmapData getRoadmap(String key) {
    final lower = key.toLowerCase().trim();
    if (_catalog.containsKey(lower)) return _catalog[lower]!;
    if (_catalog.isNotEmpty) return _catalog.values.first;
    return const UniversityRoadmapData(
      key: 'uni',
      shortCode: 'UNI',
      fullName: 'University Admission',
      department: 'Admission Preparation',
      summitScore: 0,
      totalMarksInfo: '',
      durationInfo: '',
      gradient: LinearGradient(
        colors: [Color(0xFF542747), Color(0xFF7A3667), Color(0xFFFF7A36)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      dailyExamTitle: 'Daily Live Test',
      dailyExamDesc: 'Official Pattern Admission Test',
      dailyExamParticipants: 'Live Arena',
      userRank: 'Unranked',
      sections: [],
      hikingNodes: [],
      leaderboard: [],
    );
  }

  List<UniversityRoadmapData> get allRoadmaps => _catalog.values.toList();

  List<UniversitySectionPattern> getSectionsForProgram(
    String uniKey,
    DisciplineCategory category,
  ) {
    final lowerUni = uniKey.toLowerCase().trim();
    final patterns = _rawPatternsByUni[lowerUni] ?? [];

    if (patterns.isNotEmpty) {
      final matchedPattern = patterns.firstWhere((p) {
        final slug = (p['patternSlug'] ?? p['slug'] ?? '').toString().toLowerCase();
        final name = (p['patternName'] ?? '').toString().toLowerCase();
        switch (category) {
          case DisciplineCategory.business:
            return slug.contains('bba') || slug.contains('bus') || name.contains('bus');
          case DisciplineCategory.pharmacy:
            return slug.contains('pharm') || slug.contains('bio') || name.contains('pharm');
          case DisciplineCategory.architecture:
            return slug.contains('arch') || name.contains('arch');
          case DisciplineCategory.lawAndArts:
            return slug.contains('law') || slug.contains('hum') || name.contains('law');
          case DisciplineCategory.engineering:
            return slug.contains('eng') || slug.contains('cse') || name.contains('eng');
        }
      }, orElse: () => patterns.first);

      final rawSections = matchedPattern['sections'] as List? ?? [];
      if (rawSections.isNotEmpty) {
        final result = <UniversitySectionPattern>[];
        for (var i = 0; i < rawSections.length; i++) {
          final s = rawSections[i];
          if (s is Map) {
            final color = _sectionPalette[i % _sectionPalette.length];
            result.add(
              UniversitySectionPattern.fromJson(
                Map<String, dynamic>.from(s),
                color,
              ),
            );
          }
        }
        if (result.isNotEmpty) return result;
      }
    }

    return getRoadmap(lowerUni).sections;
  }

  List<UniversityRoadmapData> getRoadmapsForTargets(List<String> targetKeys) {
    if (targetKeys.isEmpty) return allRoadmaps;
    final lowerKeys = targetKeys.map((k) => k.toLowerCase().trim()).toSet();
    final filtered = _catalog.values.where((r) {
      return lowerKeys.contains(r.key.toLowerCase()) ||
          lowerKeys.contains(r.shortCode.toLowerCase()) ||
          lowerKeys.any((tk) => r.key.contains(tk) || tk.contains(r.key));
    }).toList();
    return filtered.isNotEmpty ? filtered : allRoadmaps;
  }

  void ensureActiveTarget(List<String> targetKeys) {
    if (targetKeys.isEmpty || _catalog.isEmpty) return;
    final lowerKeys = targetKeys.map((k) => k.toLowerCase().trim()).toList();
    final current = activeUniversityKey.value.toLowerCase();

    final isAlreadyTarget = lowerKeys.contains(current) ||
        lowerKeys.any((tk) => current.contains(tk) || tk.contains(current));
    if (!isAlreadyTarget) {
      final match = _catalog.keys.firstWhere(
        (k) =>
            lowerKeys.contains(k) ||
            lowerKeys.any((tk) => k.contains(tk) || tk.contains(k)),
        orElse: () => _catalog.keys.first,
      );
      activeUniversityKey.value = match;
    }
  }

  void _hydrateFromCacheSync() {
    final cached = CacheService().read<String>('cached_admission_patterns');
    if (cached != null) {
      try {
        final body = jsonDecode(cached);
        if (body is Map<String, dynamic> && body['patterns'] is List) {
          _applyPatternsJson(body['patterns'] as List);
        }
      } catch (_) {}
    }
    if (_catalog.isEmpty) {
      final rawUnis = AppBootstrapRepository().rawUniversities;
      if (rawUnis.isNotEmpty) {
        _hydrateFromBootstrapUniversities(rawUnis);
      }
    }
  }

  /// Synchronize university roadmaps and blueprints via API Gateway (no direct Supabase queries)
  Future<void> syncFromDatabase() async {
    await AppBootstrapRepository().fetchBootstrap();
    final rawUnis = AppBootstrapRepository().rawUniversities;
    if (rawUnis.isNotEmpty) {
      _hydrateFromBootstrapUniversities(rawUnis);
    }
    await syncFromApi();
  }

  /// Synchronize university admission patterns from the Gateway `/api/v2/catalog/blueprints`
  Future<void> syncFromApi() async {
    try {
      final res = await ResilientApiClient()
          .getWithFallback('/api/v2/catalog/blueprints');
      if (res != null && res.statusCode >= 200 && res.statusCode < 300) {
        final body = jsonDecode(res.body);
        final list = body is Map<String, dynamic>
            ? (body['blueprints'] ?? body['patterns'])
            : null;
        if (list is List) {
          CacheService().write('cached_admission_patterns', res.body);
          _applyPatternsJson(list);
          return;
        }
      }
    } catch (_) {}

    _hydrateFromCacheSync();
  }

  /// Reads a figure sent as a number or a numeric string; anything else is unknown.
  static num? _figure(dynamic v) => v is num ? v : num.tryParse('$v');

  /// '40 Marks', '42.5 Marks', or '' while the figure is unknown.
  static String _label(num? v, String unit) =>
      v == null ? '' : '${v % 1 == 0 ? v.toInt() : v} $unit';

  void _hydrateFromBootstrapUniversities(List<Map<String, dynamic>> rawUnis) {
    for (final u in rawUnis) {
      final code = (u['code'] ?? '').toString().toLowerCase();
      final slug = (u['slug'] ?? '').toString().toLowerCase();
      final key = slug.isNotEmpty
          ? slug
          : (code.endsWith('u') && code.length > 3
              ? code.substring(0, code.length - 1)
              : code);
      if (key.isEmpty) continue;

      final patterns = u['admission_test_patterns'] as List? ?? [];
      final sections = <UniversitySectionPattern>[];
      // Unknown stays unknown: a made-up 100 marks / 60 mins contradicts the real test beside it.
      num? totalMarks;
      num? durationMins;
      if (patterns.isNotEmpty && patterns.first is Map) {
        final p0 = patterns.first as Map;
        totalMarks = _figure(p0['totalMarks'] ?? p0['total_marks']);
        durationMins = _figure(p0['durationMinutes'] ?? p0['duration_minutes']);
        final rawSec = p0['sections'] as List? ?? [];
        for (var i = 0; i < rawSec.length; i++) {
          if (rawSec[i] is Map) {
            sections.add(
              UniversitySectionPattern.fromJson(
                Map<String, dynamic>.from(rawSec[i] as Map),
                _sectionPalette[i % _sectionPalette.length],
              ),
            );
          }
        }
      }

      final shortCode = (u['shortName'] ?? u['short_name'] ?? u['code'] ?? key.toUpperCase()).toString();
      final existing = _catalog[key];
      _catalog[key] = UniversityRoadmapData(
        key: key,
        shortCode: shortCode,
        fullName: (u['fullName'] ?? u['full_name'] ?? shortCode).toString(),
        department: (u['defaultDepartmentLabel'] ?? u['default_department_label'] ?? 'Admission Preparation').toString(),
        logoUrl: (u['logoUrl'] ?? u['logo_url'])?.toString(),
        summitScore: existing?.summitScore ?? 0,
        totalMarksInfo: totalMarks == null ? (existing?.totalMarksInfo ?? '') : _label(totalMarks, 'Marks'),
        durationInfo: durationMins == null ? (existing?.durationInfo ?? '') : _label(durationMins, 'Mins'),
        gradient: parseGradientHex(u['themeGradientHex'] as List? ?? u['theme_gradient_hex'] as List?),
        dailyExamTitle: existing?.dailyExamTitle ?? '$shortCode Daily Model Test',
        dailyExamDesc: existing?.dailyExamDesc ?? (durationMins == null ? '$shortCode Official Pattern' : '$shortCode Official Pattern • ${_label(durationMins, 'Mins')}'),
        dailyExamParticipants: existing?.dailyExamParticipants ?? 'Live $shortCode Arena Open',
        userRank: existing?.userRank ?? 'Unranked',
        sections: sections.isNotEmpty ? sections : (existing?.sections ?? const []),
        hikingNodes: existing?.hikingNodes ?? const [],
        leaderboard: existing?.leaderboard ?? const [],
      );
    }
  }

  void _applyPatternsJson(List patterns) {
    _rawPatternsByUni.clear();

    for (final p in patterns) {
      if (p is! Map) continue;
      final pMap = Map<String, dynamic>.from(p);
      // the API names the university institution_code; universityCode is the older field name
      final uniCode = (pMap['universityCode'] ?? pMap['institutionCode'] ?? pMap['institution_code'] ?? '')
          .toString()
          .toLowerCase();
      final uniSlug = (pMap['universitySlug'] ?? '').toString().toLowerCase();
      final key = uniSlug.isNotEmpty
          ? uniSlug
          : (uniCode.endsWith('u') && uniCode.length > 3
              ? uniCode.substring(0, uniCode.length - 1)
              : uniCode);
      if (key.isEmpty) continue;

      _rawPatternsByUni.putIfAbsent(key, () => []).add(pMap);
      if (uniCode.isNotEmpty && uniCode != key) {
        _rawPatternsByUni.putIfAbsent(uniCode, () => []).add(pMap);
      }

      final rawSections = pMap['sections'] as List? ?? [];
      final sections = <UniversitySectionPattern>[];
      for (var i = 0; i < rawSections.length; i++) {
        final s = rawSections[i];
        if (s is Map) {
          final color = _sectionPalette[i % _sectionPalette.length];
          sections.add(
            UniversitySectionPattern.fromJson(
              Map<String, dynamic>.from(s),
              color,
            ),
          );
        }
      }

      final rawNodes = pMap['hikingNodes'] as List? ?? [];
      final hikingNodes = rawNodes
          .whereType<Map>()
          .map((n) => HikingTrailNode.fromJson(Map<String, dynamic>.from(n)))
          .toList();

      final totalMarks = _figure(pMap['totalMarks']);
      final durationMinutes = _figure(pMap['durationMinutes']);
      final shortCode = (pMap['shortName'] ?? pMap['universityCode'] ?? key.toUpperCase()).toString();
      final existing = _catalog[key];

      _catalog[key] = UniversityRoadmapData(
        key: key,
        shortCode: shortCode,
        fullName: (pMap['fullName'] ?? existing?.fullName ?? shortCode).toString(),
        department: (pMap['defaultDepartmentLabel'] ?? existing?.department ?? 'Admission Preparation').toString(),
        logoUrl: pMap['logoUrl']?.toString() ?? existing?.logoUrl,
        summitScore: existing?.summitScore ?? 0,
        totalMarksInfo: _label(totalMarks, 'Marks'),
        durationInfo: _label(durationMinutes, 'Mins'),
        gradient: parseGradientHex(pMap['themeGradientHex'] as List?),
        dailyExamTitle: (pMap['dailyExamTitle'] ?? existing?.dailyExamTitle ?? '$shortCode Daily Model Test').toString(),
        dailyExamDesc: (pMap['dailyExamDesc'] ?? existing?.dailyExamDesc ?? (durationMinutes == null ? '$shortCode Official Pattern' : '$shortCode Official Pattern • ${_label(durationMinutes, 'Mins')}')).toString(),
        dailyExamParticipants: (pMap['dailyExamParticipants'] ?? existing?.dailyExamParticipants ?? 'Live $shortCode Arena Open').toString(),
        userRank: existing?.userRank ?? 'Unranked',
        sections: sections.isNotEmpty ? sections : (existing?.sections ?? const []),
        hikingNodes: hikingNodes.isNotEmpty ? hikingNodes : (existing?.hikingNodes ?? const []),
        leaderboard: existing?.leaderboard ?? const [],
      );
    }
  }
}
