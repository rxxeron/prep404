import '../repositories/app_bootstrap_repository.dart';

/// Negative marking, read one way everywhere.
///
/// A missing value means "not stated", never an assumed 0.25 (QA, 21 Dec 2026: BRAC tests showed -0.25 though BRAC
/// has none). When an exam does not state it, the university's catalog value applies (its admission units'
/// `examFormat.negative_marking`, when they agree); when the catalog does not state it either, there is no penalty.
class NegativeMarking {
  /// The value the JSON states, as a positive penalty per wrong answer, or null when it states none.
  static double? stated(Map<String, dynamic> json) {
    final v = json['negativeMark'] ??
        json['negative_mark'] ??
        json['negativeMarking'] ??
        json['negative_marking'] ??
        json['negative_marks'] ??
        json['negativeMarkingPenalty'];
    if (v is num) return v.abs().toDouble();
    if (v is String) return double.tryParse(v)?.abs();
    return null;
  }

  /// The catalog's value for a university, or null when the catalog does not state one.
  /// [universities] defaults to the app's bootstrap catalog.
  static double? catalog(String? universityCode,
      {List<Map<String, dynamic>>? universities}) {
    final code = (universityCode ?? '').trim().toUpperCase();
    if (code.isEmpty) return null;
    final unis = universities ?? AppBootstrapRepository().rawUniversities;
    for (final u in unis) {
      final ids = [u['code'], u['shortName'], u['short_name']]
          .map((x) => (x ?? '').toString().toUpperCase());
      if (!ids.contains(code)) continue;
      final values = <double>{};
      for (final unit in (u['academic_units'] as List? ?? const [])) {
        if (unit is! Map) continue;
        final fmt = unit['examFormat'] ?? unit['exam_format'];
        if (fmt is Map) {
          final v = stated(Map<String, dynamic>.from(fmt));
          if (v != null) values.add(v);
        }
      }
      return values.length == 1 ? values.first : null;
    }
    return null;
  }

  /// What a test actually uses: the stated value, else the catalog's, else no penalty.
  static double resolve(Map<String, dynamic> json,
      {String? universityCode, List<Map<String, dynamic>>? universities}) {
    final code = universityCode ??
        (json['institutionCode'] ??
                json['institution_code'] ??
                json['universityCode'])
            ?.toString();
    return stated(json) ?? catalog(code, universities: universities) ?? 0.0;
  }
}
