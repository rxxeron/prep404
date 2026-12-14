import 'dart:convert';
import '../errors/app_logger.dart';
import '../services/cache_service.dart';
import '../services/supabase_service.dart';
import '../utils/app_sorter.dart';

class DivisionModel {
  final String id;
  final String nameEn;
  final String nameBn;
  final String? code;

  const DivisionModel({
    required this.id,
    required this.nameEn,
    required this.nameBn,
    this.code,
  });

  factory DivisionModel.fromJson(Map<String, dynamic> json) {
    final nameEn = (json['name_en'] as String? ??
            json['divisionName'] as String? ??
            json['name'] as String? ??
            '')
        .trim();
    final nameBn = (json['name_bn'] as String? ??
            json['divisionNameBn'] as String? ??
            '')
        .trim();
    final rawId = json['id']?.toString().trim();
    final id = (rawId != null && rawId.isNotEmpty) ? rawId : nameEn;
    return DivisionModel(
      id: id,
      nameEn: nameEn.isNotEmpty ? nameEn : id,
      nameBn: nameBn,
      code: json['code']?.toString() ?? json['divisionCode']?.toString(),
    );
  }
}

class DistrictModel {
  final String id;
  final String divisionId;
  final String nameEn;
  final String nameBn;

  const DistrictModel({
    required this.id,
    required this.divisionId,
    required this.nameEn,
    required this.nameBn,
  });

  factory DistrictModel.fromJson(Map<String, dynamic> json) {
    final nameEn = (json['name_en'] as String? ??
            json['districtName'] as String? ??
            json['name'] as String? ??
            '')
        .trim();
    final nameBn = (json['name_bn'] as String? ??
            json['districtNameBn'] as String? ??
            '')
        .trim();
    final rawId = json['id']?.toString().trim();
    final id = (rawId != null && rawId.isNotEmpty) ? rawId : nameEn;
    return DistrictModel(
      id: id,
      divisionId: (json['division_id']?.toString() ??
              json['divisionId']?.toString() ??
              json['division']?.toString() ??
              '')
          .trim(),
      nameEn: nameEn.isNotEmpty ? nameEn : id,
      nameBn: nameBn,
    );
  }
}

class InstitutionModel {
  final String id;
  final String eiin;
  final String nameEn;
  final String? nameBn;
  final bool isCollege;
  final bool isSchool;
  final bool isMadrasa;
  final String? board;
  final String? area;
  final String? district;

  const InstitutionModel({
    required this.id,
    required this.eiin,
    required this.nameEn,
    this.nameBn,
    required this.isCollege,
    required this.isSchool,
    this.isMadrasa = false,
    this.board,
    this.area,
    this.district,
  });

  factory InstitutionModel.fromJson(Map<String, dynamic> json) {
    return InstitutionModel(
      id: json['id']?.toString() ?? 'inst_${json['eiin']}',
      eiin: json['eiin'] as String? ?? json['board_type'] as String? ?? '',
      nameEn: json['name_en'] as String? ?? json['name'] as String? ?? '',
      nameBn: json['name_bn'] as String?,
      isCollege: json['is_college'] as bool? ?? false,
      isSchool: json['is_school'] as bool? ?? false,
      isMadrasa: json['is_madrasa'] as bool? ?? false,
      board: json['board_type'] as String?,
      area: json['area'] as String?,
      district: json['district'] as String?,
    );
  }
}

class EnglishMediumInstitutionModel {
  final String id;
  final String name;
  final String district;
  final String area;
  final String institutionType;
  final String boardType;
  final bool isCollege;
  final bool isSchool;
  final bool isCambridge;
  final bool isEdexcel;
  final String? website;
  final String? email;

  const EnglishMediumInstitutionModel({
    required this.id,
    required this.name,
    required this.district,
    required this.area,
    required this.institutionType,
    required this.boardType,
    required this.isCollege,
    required this.isSchool,
    required this.isCambridge,
    required this.isEdexcel,
    this.website,
    this.email,
  });

  factory EnglishMediumInstitutionModel.fromJson(Map<String, dynamic> json) {
    final bType = json['board_type'] as String? ?? json['board'] as String? ?? 'Cambridge International';
    return EnglishMediumInstitutionModel(
      id: json['id']?.toString() ?? '',
      name: json['name'] as String? ?? '',
      district: json['district'] as String? ?? '',
      area: json['area'] as String? ?? '',
      institutionType: json['institution_type'] as String? ?? 'School',
      boardType: bType,
      isCollege: json['is_college'] as bool? ?? false,
      isSchool: json['is_school'] as bool? ?? true,
      isCambridge: json['is_cambridge'] as bool? ?? bType.toLowerCase().contains('cambridge'),
      isEdexcel: json['is_edexcel'] as bool? ?? bType.toLowerCase().contains('edexcel'),
      website: json['website'] as String?,
      email: json['email'] as String?,
    );
  }

  InstitutionModel toInstitutionModel() {
    return InstitutionModel(
      id: id,
      eiin: boardType,
      nameEn: name,
      nameBn: '$area, $district',
      isCollege: isCollege,
      isSchool: isSchool,
      board: boardType,
      area: area,
      district: district,
    );
  }
}

/// Dynamic Institution & Administrative Geographic Repository
class InstitutionRepository {
  static final InstitutionRepository _instance = InstitutionRepository._internal();
  factory InstitutionRepository() => _instance;
  InstitutionRepository._internal();

  final SupabaseService _supabase = SupabaseService();
  final CacheService _cache = CacheService();

  /// Get all 8 Divisions from database (Network-First with local cache fallback)
  Future<List<DivisionModel>> getDivisions() async {
    const cacheKey = 'geo_divisions';

    // 1. Try Live API fetch first
    try {
      final raw = await _supabase.fetchDivisions();
      final models = raw
          .map(DivisionModel.fromJson)
          .where((d) => d.nameEn.isNotEmpty || d.nameBn.isNotEmpty)
          .toList();
      if (models.isNotEmpty) {
        _cache.write(cacheKey, jsonEncode(raw));
        return AppSorter.sortBy<DivisionModel>(
          models,
          (d) => d.nameEn.isNotEmpty ? d.nameEn : d.nameBn,
        );
      }
    } catch (e) {
      AppLogger.warn('Failed to fetch live divisions from database, attempting cache', e);
    }

    // 2. Offline / Network error fallback to local cache
    final cached = _cache.read<String>(cacheKey);
    if (cached != null) {
      try {
        final list = (jsonDecode(cached) as List).cast<Map<String, dynamic>>();
        final models = list
            .map(DivisionModel.fromJson)
            .where((d) => d.nameEn.isNotEmpty || d.nameBn.isNotEmpty)
            .toList();
        if (models.isNotEmpty) {
          return AppSorter.sortBy<DivisionModel>(
            models,
            (d) => d.nameEn.isNotEmpty ? d.nameEn : d.nameBn,
          );
        }
      } catch (_) {}
    }

    return [];
  }

  /// Get Districts by Division from database (Network-First with local cache fallback)
  Future<List<DistrictModel>> getDistricts({String? divisionId}) async {
    final cacheKey = 'geo_districts_${divisionId ?? 'all'}';

    // 1. Try Live API fetch first
    try {
      final raw = await _supabase.fetchDistricts(divisionId: divisionId);
      final models = raw
          .map(DistrictModel.fromJson)
          .where((d) => d.nameEn.isNotEmpty || d.nameBn.isNotEmpty)
          .toList();
      if (models.isNotEmpty) {
        _cache.write(cacheKey, jsonEncode(raw));
        return AppSorter.sortBy<DistrictModel>(
          models,
          (d) => d.nameEn.isNotEmpty ? d.nameEn : d.nameBn,
        );
      }
    } catch (e) {
      AppLogger.warn('Failed to fetch live districts from database for $divisionId, attempting cache', e);
    }

    // 2. Offline / Network error fallback to local cache
    final cached = _cache.read<String>(cacheKey);
    if (cached != null) {
      try {
        final list = (jsonDecode(cached) as List).cast<Map<String, dynamic>>();
        final models = list
            .map(DistrictModel.fromJson)
            .where((d) => d.nameEn.isNotEmpty || d.nameBn.isNotEmpty)
            .toList();
        if (models.isNotEmpty) {
          return AppSorter.sortBy<DistrictModel>(
            models,
            (d) => d.nameEn.isNotEmpty ? d.nameEn : d.nameBn,
          );
        }
      } catch (e) {
        AppLogger.warn('Failed to parse cached districts for $divisionId', e);
      }
    }

    return [];
  }

  /// Search institutions dynamically from database (all 39,223 records)
  Future<List<InstitutionModel>> searchInstitutions(
    String query, {
    bool isHsc = true,
    bool? collegesOnly,
    int limit = 50,
  }) async {
    final hsc = collegesOnly ?? isHsc;
    final trimmed = query.trim();

    // Check cache for initial empty query
    final cacheKey = 'inst_preload_${hsc ? 'hsc' : 'ssc'}';
    if (trimmed.isEmpty) {
      final cached = _cache.read<String>(cacheKey);
      if (cached != null) {
        try {
          final list = (jsonDecode(cached) as List).cast<Map<String, dynamic>>();
          if (list.isNotEmpty) {
            final models = list.map(InstitutionModel.fromJson).toList();
            return AppSorter.sortBy<InstitutionModel>(models, (i) => i.nameEn);
          }
        } catch (_) {}
      }
    }

    try {
      final raw = await _supabase.searchInstitutions(trimmed, isHsc: hsc, limit: limit);
      if (raw.isNotEmpty) {
        if (trimmed.isEmpty) {
          _cache.write(cacheKey, jsonEncode(raw));
        }
        final models = raw.map(InstitutionModel.fromJson).toList();
        return AppSorter.sortBy<InstitutionModel>(models, (i) => i.nameEn);
      }
    } catch (_) {}

    return [];
  }

  /// Search English Medium institutions dynamically from database
  Future<List<EnglishMediumInstitutionModel>> searchEnglishMediumInstitutions(
    String query, {
    bool isCollege = false,
    String? board,
    int limit = 250,
  }) async {
    final trimmed = query.trim();
    final cacheKey = 'em_inst_preload_${isCollege ? 'college' : 'school'}_${board ?? 'all'}';
    if (trimmed.isEmpty) {
      final cached = _cache.read<String>(cacheKey);
      if (cached != null) {
        try {
          final list = (jsonDecode(cached) as List).cast<Map<String, dynamic>>();
          if (list.isNotEmpty) {
            final models = list.map(EnglishMediumInstitutionModel.fromJson).toList();
            return AppSorter.sortBy<EnglishMediumInstitutionModel>(models, (i) => i.name);
          }
        } catch (_) {}
      }
    }

    try {
      final raw = await _supabase.searchEnglishMediumInstitutions(
        trimmed,
        isCollege: isCollege,
        board: board,
        limit: limit,
      );
      if (raw.isNotEmpty) {
        if (trimmed.isEmpty) {
          _cache.write(cacheKey, jsonEncode(raw));
        }
        final models = raw.map(EnglishMediumInstitutionModel.fromJson).toList();
        return AppSorter.sortBy<EnglishMediumInstitutionModel>(models, (i) => i.name);
      }
    } catch (_) {}

    return [];
  }

  /// Fetch active effective academic admission year from relational database (Network-First)
  Future<int> getEffectiveAdmissionYear() async {
    const cacheKey = 'relational_admission_year';
    try {
      final year = await _supabase.fetchEffectiveAdmissionYear();
      _cache.write(cacheKey, year.toString());
      return year;
    } catch (_) {}

    final cached = _cache.read<String>(cacheKey);
    if (cached != null) {
      final val = int.tryParse(cached);
      if (val != null) return val;
    }
    return 2026;
  }

  /// Fetch distinct curriculum examination boards from relational English Medium database (Network-First)
  Future<List<String>> getEnglishMediumBoards() async {
    const cacheKey = 'relational_em_boards';
    try {
      final boards = await _supabase.fetchEnglishMediumBoards();
      if (boards.isNotEmpty) {
        final sorted = AppSorter.sortStrings(boards);
        _cache.write(cacheKey, jsonEncode(sorted));
        return sorted;
      }
    } catch (_) {}

    final cached = _cache.read<String>(cacheKey);
    if (cached != null) {
      try {
        final list = (jsonDecode(cached) as List).cast<String>();
        if (list.isNotEmpty) return AppSorter.sortStrings(list);
      } catch (_) {}
    }
    return ['Cambridge International', 'Pearson Edexcel'];
  }

  /// Relationally compute valid SSC passing years from database admission cycle year
  List<String> getSscPassingYears(int baseYear) {
    final list = List.generate(6, (i) => (baseYear - 2 - i).toString());
    return AppSorter.sortStrings(list);
  }

  /// Relationally compute HSC batches linked directly to the selected SSC year
  List<String> getHscBatchesForSscYear(String? sscYear, int baseYear) {
    if (sscYear != null && sscYear.isNotEmpty) {
      final ssc = int.tryParse(sscYear);
      if (ssc != null) {
        final regularBatch = ssc + 2;
        final secondTimerBatch = ssc + 1;
        final regularShort = (regularBatch % 100).toString().padLeft(2, '0');
        final secondShort = (secondTimerBatch % 100).toString().padLeft(2, '0');

        final list = <String>[];
        if (regularBatch >= baseYear) {
          list.add("HSC '$regularShort (Appearing)");
        } else {
          list.add("HSC '$regularShort");
        }
        list.add("HSC '$secondShort (2nd Time)");
        return AppSorter.sortStrings(list);
      }
    }
    final curShort = ((baseYear - 1) % 100).toString().padLeft(2, '0');
    final nextShort = (baseYear % 100).toString().padLeft(2, '0');
    final prevShort = ((baseYear - 2) % 100).toString().padLeft(2, '0');
    return AppSorter.sortStrings([
      "HSC '$curShort",
      "HSC '$nextShort (Appearing)",
      "HSC '$prevShort (2nd Time)",
    ]);
  }

  /// Relationally compute valid O-Level passing years from database admission cycle year
  List<String> getOLevelPassingYears(int baseYear) {
    final list = List.generate(6, (i) => (baseYear - 2 - i).toString());
    return AppSorter.sortStrings(list);
  }

  /// Relationally compute A-Level batches linked directly to selected O-Level year
  List<String> getALevelBatchesForOLevelYear(String? oLevelYear, int baseYear) {
    if (oLevelYear != null && oLevelYear.isNotEmpty) {
      final oL = int.tryParse(oLevelYear);
      if (oL != null) {
        final regularBatch = oL + 2;
        final secondTimerBatch = oL + 1;
        final regularShort = (regularBatch % 100).toString().padLeft(2, '0');
        final secondShort = (secondTimerBatch % 100).toString().padLeft(2, '0');

        final list = <String>[];
        if (regularBatch >= baseYear) {
          list.add("A-Level '$regularShort (Appearing)");
        } else {
          list.add("A-Level '$regularShort");
        }
        list.add("A-Level '$secondShort (2nd Time)");
        return AppSorter.sortStrings(list);
      }
    }
    final curShort = ((baseYear - 1) % 100).toString().padLeft(2, '0');
    final nextShort = (baseYear % 100).toString().padLeft(2, '0');
    final prevShort = ((baseYear - 2) % 100).toString().padLeft(2, '0');
    return AppSorter.sortStrings([
      "A-Level '$curShort",
      "A-Level '$nextShort (Appearing)",
      "A-Level '$prevShort (2nd Time)",
    ]);
  }

  /// Relational NCTB transition rules: HSC streams permitted from SSC stream
  List<String> getEligibleHscGroups(String? sscGroup) {
    if (sscGroup == 'Humanities') {
      return ['Humanities'];
    }
    if (sscGroup == 'Business Studies') {
      return AppSorter.sortStrings(['Business Studies', 'Humanities']);
    }
    return AppSorter.sortStrings(['Science', 'Business Studies', 'Humanities']);
  }

  /// Fetch dynamic SSC passing years from database `academic_batches` table (Network-First)
  Future<List<String>> getDynamicSscPassingYears(int baseYear) async {
    const cacheKey = 'db_ssc_passing_years';
    try {
      final rows = await _supabase.fetchAcademicBatches(examLevel: 'SSC');
      if (rows.isNotEmpty) {
        final years = rows.map((r) => r['batch_name'].toString()).toList();
        final sorted = AppSorter.sortStrings(years);
        _cache.write(cacheKey, jsonEncode(sorted));
        return sorted;
      }
    } catch (_) {}

    final cached = _cache.read<String>(cacheKey);
    if (cached != null) {
      try {
        final list = (jsonDecode(cached) as List).cast<String>();
        if (list.isNotEmpty) return AppSorter.sortStrings(list);
      } catch (_) {}
    }
    return getSscPassingYears(baseYear);
  }

  /// Fetch all dynamic active HSC batches from database `academic_batches` table (Network-First)
  Future<List<String>> getDynamicHscBatches(int baseYear) async {
    const cacheKey = 'db_all_hsc_batches';
    try {
      final rows = await _supabase.fetchAcademicBatches(examLevel: 'HSC');
      if (rows.isNotEmpty) {
        final batches = rows.map((r) => r['batch_name'].toString()).toList();
        final sorted = AppSorter.sortStrings(batches);
        _cache.write(cacheKey, jsonEncode(sorted));
        return sorted;
      }
    } catch (_) {}

    final cached = _cache.read<String>(cacheKey);
    if (cached != null) {
      try {
        final list = (jsonDecode(cached) as List).cast<String>();
        if (list.isNotEmpty) return AppSorter.sortStrings(list);
      } catch (_) {}
    }
    return getAllHscBatches(baseYear);
  }

  /// All active HSC batches fallback based on admission base year
  List<String> getAllHscBatches(int baseYear) {
    final nextShort = (baseYear % 100).toString().padLeft(2, '0');
    final curShort = ((baseYear - 1) % 100).toString().padLeft(2, '0');
    final prevShort = ((baseYear - 2) % 100).toString().padLeft(2, '0');
    final prev2Short = ((baseYear - 3) % 100).toString().padLeft(2, '0');
    return AppSorter.sortStrings([
      "HSC '$nextShort (Appearing)",
      "HSC '$curShort",
      "HSC '$curShort (2nd Time)",
      "HSC '$prevShort",
      "HSC '$prevShort (2nd Time)",
      "HSC '$prev2Short (2nd Time)",
    ]);
  }

  /// Fetch dynamic HSC batches from database `academic_batches` table optionally filtered
  Future<List<String>> getDynamicHscBatchesForSscYear(String? sscYear, int baseYear) async {
    return getDynamicHscBatches(baseYear);
  }

  /// Fetch dynamic O-Level passing years from database `academic_batches` table (Network-First)
  Future<List<String>> getDynamicOLevelPassingYears(int baseYear) async {
    const cacheKey = 'db_olevel_passing_years';
    try {
      final rows = await _supabase.fetchAcademicBatches(examLevel: 'O_LEVEL');
      if (rows.isNotEmpty) {
        final years = rows.map((r) => r['batch_name'].toString()).toList();
        final sorted = AppSorter.sortStrings(years);
        _cache.write(cacheKey, jsonEncode(sorted));
        return sorted;
      }
    } catch (_) {}

    final cached = _cache.read<String>(cacheKey);
    if (cached != null) {
      try {
        final list = (jsonDecode(cached) as List).cast<String>();
        if (list.isNotEmpty) return AppSorter.sortStrings(list);
      } catch (_) {}
    }
    return getOLevelPassingYears(baseYear);
  }

  /// Fetch all dynamic active A-Level batches from database `academic_batches` table (Network-First)
  Future<List<String>> getDynamicALevelBatches(int baseYear) async {
    const cacheKey = 'db_all_alevel_batches';
    try {
      final rows = await _supabase.fetchAcademicBatches(examLevel: 'A_LEVEL');
      if (rows.isNotEmpty) {
        final batches = rows.map((r) => r['batch_name'].toString()).toList();
        final sorted = AppSorter.sortStrings(batches);
        _cache.write(cacheKey, jsonEncode(sorted));
        return sorted;
      }
    } catch (_) {}

    final cached = _cache.read<String>(cacheKey);
    if (cached != null) {
      try {
        final list = (jsonDecode(cached) as List).cast<String>();
        if (list.isNotEmpty) return AppSorter.sortStrings(list);
      } catch (_) {}
    }
    return getAllALevelBatches(baseYear);
  }

  /// All active A-Level batches fallback based on admission base year
  List<String> getAllALevelBatches(int baseYear) {
    final nextShort = (baseYear % 100).toString().padLeft(2, '0');
    final curShort = ((baseYear - 1) % 100).toString().padLeft(2, '0');
    final prevShort = ((baseYear - 2) % 100).toString().padLeft(2, '0');
    final prev2Short = ((baseYear - 3) % 100).toString().padLeft(2, '0');
    return AppSorter.sortStrings([
      "A-Level '$nextShort (Appearing)",
      "A-Level '$curShort",
      "A-Level '$curShort (2nd Time)",
      "A-Level '$prevShort",
      "A-Level '$prevShort (2nd Time)",
      "A-Level '$prev2Short (2nd Time)",
    ]);
  }

  /// Fetch dynamic A-Level batches from database `academic_batches` table optionally filtered
  Future<List<String>> getDynamicALevelBatchesForOLevelYear(String? oLevelYear, int baseYear) async {
    return getDynamicALevelBatches(baseYear);
  }

  /// Fetch dynamic boards from database `academic_boards` table
  Future<List<String>> getDynamicAcademicBoards() async {
    const cacheKey = 'db_academic_boards';
    final cached = _cache.read<String>(cacheKey);
    if (cached != null) {
      try {
        final list = (jsonDecode(cached) as List).cast<String>();
        if (list.isNotEmpty) return AppSorter.sortStrings(list);
      } catch (_) {}
    }
    try {
      final boards = await _supabase.fetchAcademicBoards();
      if (boards.isNotEmpty) {
        final sorted = AppSorter.sortStrings(boards);
        _cache.write(cacheKey, jsonEncode(sorted));
        return sorted;
      }
    } catch (_) {}
    return getEnglishMediumBoards();
  }
}
