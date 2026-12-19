import 'dart:convert';
import '../models/university_target.dart';
import '../network/resilient_api_client.dart';
import '../services/cache_service.dart';
import '../services/supabase_service.dart';
import 'university_roadmap_service.dart';

/// Preparation horizon options anchored to upcoming admission dates
enum PlanHorizon {
  tenDays(10, '10-Day Speed Sprint', 'High-Intensity Blitz • 2.0 Tests/Day'),
  fifteenDays(15, '15-Day High-Yield', 'Accelerated Push • ~1.1 Tests/Day'),
  thirtyDays(30, '30-Day Benchmark', 'Relaxed & Balanced • 1 Test / 2-3 Days'),
  twoMonths(60, '2-Month Foundation', 'Deep Foundation • 1 Test / 5 Days');

  final int days;
  final String title;
  final String subtitle;
  const PlanHorizon(this.days, this.title, this.subtitle);
}

/// The 4 distinct MCQ testing preparation pillars
enum PlanPreparationPillar {
  all('All Plan Tests', 'Comprehensive Drill List'),
  overall('Overall Preparation', 'Full Simulation Admission Mocks'),
  sectionWise('Section-wise', 'Faculty Mark Weightage Pattern'),
  subjectWise('Subject-wise', 'Math, English & Science Tests'),
  topicWise('Topic-wise', 'High-Yield Chapter Speed Drills');

  final String title;
  final String subtitle;
  const PlanPreparationPillar(this.title, this.subtitle);
}

/// Individual actionable MCQ exam item in the student's plan
class AdmissionPlanItem {
  final String id;
  final String slug;
  final String title;
  final String subtitle;
  final PlanPreparationPillar pillar;
  final int dayNumber;
  final String? sessionSlot;
  final String displayDay;
  final int totalQuestions;
  final int durationMinutes;
  final double totalMarks;
  final double negativeMark;
  final String difficulty;
  final bool isCompleted;

  const AdmissionPlanItem({
    required this.id,
    required this.slug,
    required this.title,
    required this.subtitle,
    required this.pillar,
    required this.dayNumber,
    this.sessionSlot,
    this.displayDay = '',
    required this.totalQuestions,
    required this.durationMinutes,
    required this.totalMarks,
    this.negativeMark = 0.0,
    this.difficulty = 'Standard',
    this.isCompleted = false,
  });

  factory AdmissionPlanItem.fromJson(Map<String, dynamic> json) {
    PlanPreparationPillar pillar = PlanPreparationPillar.topicWise;
    final pillarStr = json['pillar']?.toString().toLowerCase() ?? '';
    if (pillarStr.contains('subject')) {
      pillar = PlanPreparationPillar.subjectWise;
    } else if (pillarStr.contains('section')) {
      pillar = PlanPreparationPillar.sectionWise;
    } else if (pillarStr.contains('overall')) {
      pillar = PlanPreparationPillar.overall;
    }

    final dayNum = (json['dayNumber'] as num?)?.toInt() ?? 1;
    final rawDisplay = json['displayDay']?.toString();

    return AdmissionPlanItem(
      id: json['id']?.toString() ?? '',
      slug: json['slug']?.toString() ?? json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'MCQ Test',
      subtitle: json['subtitle']?.toString() ?? 'Drill Test',
      pillar: pillar,
      dayNumber: dayNum,
      sessionSlot: json['sessionSlot']?.toString(),
      displayDay: (rawDisplay != null && rawDisplay.isNotEmpty)
          ? rawDisplay
          : 'Day $dayNum',
      totalQuestions: (json['totalQuestions'] as num?)?.toInt() ?? 25,
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 25,
      totalMarks: (json['totalMarks'] as num?)?.toDouble() ?? 25.0,
      negativeMark: (json['negativeMark'] as num?)?.toDouble() ?? 0.0,
      difficulty: json['difficulty']?.toString() ?? 'Standard',
      isCompleted: json['isCompleted'] == true,
    );
  }

  AdmissionPlanItem copyWith({bool? isCompleted}) {
    return AdmissionPlanItem(
      id: id,
      slug: slug,
      title: title,
      subtitle: subtitle,
      pillar: pillar,
      dayNumber: dayNumber,
      sessionSlot: sessionSlot,
      displayDay: displayDay,
      totalQuestions: totalQuestions,
      durationMinutes: durationMinutes,
      totalMarks: totalMarks,
      negativeMark: negativeMark,
      difficulty: difficulty,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}

/// A sequential academic milestone stage in the candidate's journey
class AdmissionJourneyStage {
  final int stageNumber;
  final String title;
  final String subtitle;
  final int testCount;
  final List<AdmissionPlanItem> tests;

  const AdmissionJourneyStage({
    required this.stageNumber,
    required this.title,
    required this.subtitle,
    required this.testCount,
    required this.tests,
  });

  factory AdmissionJourneyStage.fromJson(Map<String, dynamic> json) {
    final rawTests = (json['tests'] as List? ?? []);
    final tests = rawTests
        .map((t) => AdmissionPlanItem.fromJson(t as Map<String, dynamic>))
        .toList();
    return AdmissionJourneyStage(
      stageNumber: (json['stageNumber'] as num?)?.toInt() ?? 1,
      title: json['title']?.toString() ?? 'Stage',
      subtitle: json['subtitle']?.toString() ?? '',
      testCount: (json['testCount'] as num?)?.toInt() ?? tests.length,
      tests: tests,
    );
  }
}

/// Dynamic Admission Test Journey Data (100% Server-Driven via `/api/v1/admission-plan/journey`)
class AdmissionJourneyData {
  final String universityCode;
  final String universityName;
  final String? logoUrl;
  final String? campusLocation;
  final List<String> availableTracks;
  final String activeTrack;
  final DateTime examDate;
  final int daysRemaining;
  final String season;
  final int academicYear;
  final String venue;
  final int horizonDays;
  final int autoHorizonDays;
  final String pacingLabel;
  final String dailyFrequency;
  final String cadenceDescription;
  final List<UniversitySectionPattern> sections;
  final List<AdmissionJourneyStage> stages;
  final List<AdmissionPlanItem> allPlanItems;

  const AdmissionJourneyData({
    required this.universityCode,
    required this.universityName,
    this.logoUrl,
    this.campusLocation,
    required this.availableTracks,
    required this.activeTrack,
    required this.examDate,
    required this.daysRemaining,
    required this.season,
    required this.academicYear,
    required this.venue,
    required this.horizonDays,
    required this.autoHorizonDays,
    this.pacingLabel = 'Relaxed & Balanced',
    this.dailyFrequency = '1 Test / 2-3 Days',
    this.cadenceDescription = '',
    required this.sections,
    required this.stages,
    required this.allPlanItems,
  });

  factory AdmissionJourneyData.fromJson(Map<String, dynamic> json) {
    final uni = json['university'] as Map<String, dynamic>? ?? {};
    final cycle = json['upcomingCycle'] as Map<String, dynamic>? ?? {};
    final horizon = json['horizon'] as Map<String, dynamic>? ?? {};
    final rawSections = json['sections'] as List? ?? [];
    final rawStages = json['stages'] as List? ?? [];
    final rawItems = json['allPlanItems'] as List? ?? [];
    final rawTracks = json['availableTracks'] as List? ?? [];

    DateTime examDt;
    try {
      examDt = DateTime.parse(cycle['examDate']?.toString() ?? '');
    } catch (_) {
      examDt = DateTime.now().add(const Duration(days: 35));
    }

    return AdmissionJourneyData(
      universityCode: uni['code']?.toString() ?? 'UNI',
      universityName: uni['fullName']?.toString() ?? 'University',
      logoUrl: uni['logoUrl']?.toString(),
      campusLocation: uni['campusLocation']?.toString(),
      availableTracks: rawTracks.map((t) => t.toString()).toList(),
      activeTrack: json['activeTrack']?.toString() ?? 'engineering',
      examDate: examDt,
      daysRemaining: (cycle['daysRemaining'] as num?)?.toInt() ?? 30,
      season: cycle['season']?.toString() ?? 'Spring',
      academicYear: (cycle['academicYear'] as num?)?.toInt() ?? 2027,
      venue: cycle['venue']?.toString() ?? '',
      horizonDays: (horizon['days'] as num?)?.toInt() ?? 30,
      autoHorizonDays: (horizon['autoDays'] as num?)?.toInt() ?? 30,
      pacingLabel: horizon['pacingLabel']?.toString() ?? 'Relaxed & Balanced',
      dailyFrequency:
          horizon['dailyFrequency']?.toString() ?? '1 Test / 2-3 Days',
      cadenceDescription: horizon['cadenceDescription']?.toString() ?? '',
      sections: rawSections
          .map((s) =>
              UniversitySectionPattern.fromJson(s as Map<String, dynamic>))
          .toList(),
      stages: rawStages
          .map((st) =>
              AdmissionJourneyStage.fromJson(st as Map<String, dynamic>))
          .toList(),
      allPlanItems: rawItems
          .map((item) =>
              AdmissionPlanItem.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  AdmissionJourneyData copyWith({
    List<AdmissionPlanItem>? allPlanItems,
    List<AdmissionJourneyStage>? stages,
  }) {
    return AdmissionJourneyData(
      universityCode: universityCode,
      universityName: universityName,
      logoUrl: logoUrl,
      campusLocation: campusLocation,
      availableTracks: availableTracks,
      activeTrack: activeTrack,
      examDate: examDate,
      daysRemaining: daysRemaining,
      season: season,
      academicYear: academicYear,
      venue: venue,
      horizonDays: horizonDays,
      autoHorizonDays: autoHorizonDays,
      pacingLabel: pacingLabel,
      dailyFrequency: dailyFrequency,
      cadenceDescription: cadenceDescription,
      sections: sections,
      stages: stages ?? this.stages,
      allPlanItems: allPlanItems ?? this.allPlanItems,
    );
  }
}

/// Thin Server-Driven Admission Plan Service.
/// Communicates exclusively with `prep404-exam-service (:4042)` via the API Gateway (`:4040`)
/// and caches server responses locally for offline reading. Zero hardcoded drill generators.
class AdmissionPlanService {
  static final AdmissionPlanService _instance =
      AdmissionPlanService._internal();
  factory AdmissionPlanService() => _instance;
  AdmissionPlanService._internal();

  final CacheService _cache = CacheService();

  /// Fetch complete dynamic journey from `prep404-exam-service` via Gateway
  Future<AdmissionJourneyData> fetchAdmissionJourney({
    required String universityKey,
    String? category,
    int? horizonDays,
  }) async {
    final code = universityKey.trim().toUpperCase();
    final track = (category ?? 'engineering').toLowerCase();
    final days = horizonDays ?? 30;
    final cacheKey = 'journey_${code}_${track}_$days';

    // 1. Live Gateway API request (passes Bearer JWT so server joins completed exam_submissions)
    try {
      final token = SupabaseService().currentAccessToken;
      final endpoint =
          '/api/v2/me/today?institutionCode=${Uri.encodeQueryComponent(code)}&category=${Uri.encodeQueryComponent(track)}&horizon=$days';
      final response = await ResilientApiClient().getWithFallback(
        endpoint,
        headers: {
          'Accept': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
        timeout: const Duration(milliseconds: 3500),
      );
      if (response != null && response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        if (data['success'] == true ||
            data['milestones'] is List ||
            data['items'] is List) {
          _cache.write(cacheKey, response.body);
          return _enrichWithLocalCompletion(AdmissionJourneyData.fromJson(data));
        }
      }
    } catch (_) {}

    // 2. Local Disk Cache fallback when offline
    final cached = _cache.read<String>(cacheKey);
    if (cached != null) {
      try {
        final data = jsonDecode(cached) as Map<String, dynamic>;
        return _enrichWithLocalCompletion(AdmissionJourneyData.fromJson(data));
      } catch (_) {}
    }

    // 3. Empty offline state (zero synthetic/fake drill items)
    return AdmissionJourneyData(
      universityCode: code,
      universityName: code,
      availableTracks: const ['engineering', 'business', 'pharmacy', 'architecture'],
      activeTrack: track,
      examDate: getEstimatedExamDate(code),
      daysRemaining: getDaysRemaining(code),
      season: 'Spring',
      academicYear: DateTime.now().year,
      venue: 'TBA',
      horizonDays: days,
      autoHorizonDays: days,
      sections: UniversityRoadmapService()
          .getSectionsForProgram(code, DisciplineCategory.engineering),
      stages: const [],
      allPlanItems: const [],
    );
  }

  AdmissionJourneyData _enrichWithLocalCompletion(AdmissionJourneyData journey) {
    final completedIds = _getCompletedIds().toSet();
    if (completedIds.isEmpty) return journey;

    final enrichedItems = journey.allPlanItems.map((item) {
      final isDone = item.isCompleted ||
          completedIds.contains(item.id) ||
          completedIds.contains(item.slug);
      return item.copyWith(isCompleted: isDone);
    }).toList();

    final enrichedStages = journey.stages.map((stage) {
      final stageTests = stage.tests.map((item) {
        final isDone = item.isCompleted ||
            completedIds.contains(item.id) ||
            completedIds.contains(item.slug);
        return item.copyWith(isCompleted: isDone);
      }).toList();
      return AdmissionJourneyStage(
        stageNumber: stage.stageNumber,
        title: stage.title,
        subtitle: stage.subtitle,
        testCount: stageTests.length,
        tests: stageTests,
      );
    }).toList();

    return journey.copyWith(
      allPlanItems: enrichedItems,
      stages: enrichedStages,
    );
  }

  DateTime getEstimatedExamDate(String rawKey) {
    final lower = rawKey.toLowerCase().trim();
    for (final u in UniversityCatalog.universities) {
      if (u.id.toLowerCase() == lower ||
          u.code.toLowerCase() == lower ||
          lower.contains(u.id.toLowerCase())) {
        return u.estimatedExamDate;
      }
    }
    return DateTime.now().add(const Duration(days: 35));
  }

  int getDaysRemaining(String rawKey) {
    final examDate = getEstimatedExamDate(rawKey);
    final diff = examDate.difference(DateTime.now()).inDays;
    return diff > 0 ? diff : 10;
  }

  PlanHorizon getAutoHorizonForUniversity(String rawKey) {
    final days = getDaysRemaining(rawKey);
    if (days <= 12) return PlanHorizon.tenDays;
    if (days <= 20) return PlanHorizon.fifteenDays;
    if (days <= 45) return PlanHorizon.thirtyDays;
    return PlanHorizon.twoMonths;
  }

  bool isItemCompleted(String itemId) {
    return _getCompletedIds().contains(itemId);
  }

  void markItemCompleted(String itemId) {
    final completedList = _getCompletedIds().toSet()..add(itemId);
    _cache.write('completed_plan_items', completedList.toList());
  }

  List<String> _getCompletedIds() {
    final raw = _cache.read<dynamic>('completed_plan_items');
    if (raw is List) {
      return raw.map((e) => e.toString()).toList();
    }
    return const [];
  }
}
