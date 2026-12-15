import 'dart:convert';
import '../errors/app_failure.dart';
import '../errors/app_logger.dart';
import '../models/university_target.dart';
import '../services/cache_service.dart';
import '../services/supabase_service.dart';
import '../utils/app_sorter.dart';
import 'app_bootstrap_repository.dart';

/// Dynamic Private University & Programs Catalog Repository
/// Exclusively pulls from Supabase PostgreSQL database tables: universities, academic_units, programs.
class UniversityRepository {
  static final UniversityRepository _instance = UniversityRepository._internal();
  factory UniversityRepository() => _instance;
  UniversityRepository._internal();

  final SupabaseService _supabase = SupabaseService();
  final CacheService _cache = CacheService();

  /// Fetch universities with Result pattern returning explicit typed failures
  Future<Result<List<PrivateUniversity>>> getUniversitiesResult({bool forceRefresh = false}) async {
    const cacheKey = 'db_universities_v2027_official';

    if (!forceRefresh) {
      final cached = _cache.read<String>(cacheKey);
      if (cached != null) {
        try {
          final list = (jsonDecode(cached) as List)
              .whereType<Map>()
              .map((u) => Map<String, dynamic>.from(u))
              .toList();
          if (list.isNotEmpty && AppBootstrapRepository().rawUniversities.isEmpty) {
            AppBootstrapRepository().cacheFallbackUniversities(list);
          }
          final mapped = list.map(_mapJsonToUniversity).toList();
          mapped.sort((a, b) => AppSorter.compareAZ09(a.fullName, b.fullName));
          return Result.success(mapped);
        } catch (e) {
          AppLogger.warn('Corrupted cached universities, fetching fresh', e);
        }
      }
    }

    try {
      final raw = await _supabase.fetchUniversities();
      if (raw.isNotEmpty) {
        final list = raw.map(_mapJsonToUniversity).toList();
        list.sort((a, b) => AppSorter.compareAZ09(a.fullName, b.fullName));
        _cache.write(cacheKey, jsonEncode(raw));
        return Result.success(list);
      }
    } catch (e) {
      AppLogger.warn('Unable to fetch live universities from Supabase, attempting cache fallback', e);
    }

    // Offline / fallback cache
    final cached = _cache.read<String>(cacheKey);
    if (cached != null) {
      try {
        final list = jsonDecode(cached) as List;
        final mapped = list.map((u) => _mapJsonToUniversity(u as Map<String, dynamic>)).toList();
        mapped.sort((a, b) => AppSorter.compareAZ09(a.fullName, b.fullName));
        return Result.success(mapped);
      } catch (e, st) {
        AppLogger.error('Failed to parse cached universities', e, st);
        return Result.failure<List<PrivateUniversity>>(CacheFailure('Cached universities catalog is corrupted', cause: e, stackTrace: st));
      }
    }

    return Result.failure<List<PrivateUniversity>>(const NetworkFailure('Universities catalog is currently unreachable and no cache is available.'));
  }

  /// Fetch universities with backward-compatible list return
  Future<List<PrivateUniversity>> getUniversities({bool forceRefresh = false}) async {
    final result = await getUniversitiesResult(forceRefresh: forceRefresh);
    return result.fold(
      (data) => data,
      (failure) {
        AppLogger.warn('getUniversities fallback to empty list: ${failure.message}');
        return [];
      },
    );
  }

  PrivateUniversity _mapJsonToUniversity(Map<String, dynamic> json) {
    return PrivateUniversity.fromJson(json);
  }
}
