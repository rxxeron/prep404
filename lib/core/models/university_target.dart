import '../repositories/app_bootstrap_repository.dart';
import '../utils/app_sorter.dart';
import '../widgets/university_logo.dart';

/// Academic Medium for Bangladeshi Students
enum StudentMedium {
  bangla,
  english;

  String get displayName =>
      this == StudentMedium.bangla ? 'Bangla Medium (NCTB)' : 'English Medium';
}

/// Version stream for Bangla Medium (NCTB)
enum NctbVersion {
  bangla,
  english;

  String get displayName => this == NctbVersion.bangla
      ? 'NCTB Bangla Version'
      : 'NCTB English Version';
}

/// Curriculum stream for English Medium
enum EnglishCurriculum {
  cambridge,
  edexcel;

  String get displayName => this == EnglishCurriculum.cambridge
      ? 'Cambridge (CAIE)'
      : 'Pearson Edexcel';
}

/// Discipline / Major category in Private Universities
enum DisciplineCategory {
  engineering, // CSE, EEE, ECE, Civil
  business, // BBA, Economics, Accounting
  pharmacy, // Pharmacy, Bio-sciences
  architecture, // Architecture, Design
  lawAndArts // Law, English, Media
}

/// University Discipline definition
class UniversityDiscipline {
  final String id;
  final String name;
  final String department;
  final DisciplineCategory category;
  final List<String> examSections;

  const UniversityDiscipline({
    required this.id,
    required this.name,
    this.department = '',
    required this.category,
    required this.examSections,
  });
}

/// Information about an upcoming semester admission cycle and examination slots
class AdmissionCycleInfo {
  final String id;
  final String season;
  final int academicYear;
  final int slotNumber;
  final String slotTitle;
  final DateTime? applicationDeadline;
  final DateTime? examDate;
  final String examTime;
  final String applicationFee;
  final String venue;
  final String notes;
  final String status;

  const AdmissionCycleInfo({
    required this.id,
    required this.season,
    required this.academicYear,
    this.slotNumber = 1,
    this.slotTitle = '',
    this.applicationDeadline,
    this.examDate,
    this.examTime = '',
    this.applicationFee = 'TBA',
    this.venue = '',
    this.notes = '',
    this.status = 'upcoming',
  });
}

/// Dynamic Private University Model (100% Server-Driven via API Gateway)
class PrivateUniversity {
  final String id;
  final String code;
  final String fullName;
  final String location;
  final String? _logoUrl;
  final DateTime estimatedExamDate;
  final List<UniversityDiscipline> disciplines;
  final String examFormatType;
  final String examPatternSummary;
  final List<AdmissionCycleInfo> admissionCycles;
  final List<String> themeGradientHex;
  final String accentColorHex;
  final String defaultDepartmentLabel;

  const PrivateUniversity({
    required this.id,
    required this.code,
    required this.fullName,
    required this.location,
    String? logoUrl,
    required this.estimatedExamDate,
    required this.disciplines,
    this.examFormatType = 'faculty_wide',
    this.examPatternSummary = '',
    this.admissionCycles = const [],
    this.themeGradientHex = const ['#542747', '#7A3667', '#FF7A36'],
    this.accentColorHex = '#FF7A36',
    this.defaultDepartmentLabel = 'Faculty of Engineering & Sciences',
  }) : _logoUrl = logoUrl;

  String? get logoUrl =>
      _logoUrl ??
      UniversityLogo.officialLogos[code.toLowerCase()] ??
      UniversityLogo.officialLogos[id.toLowerCase()];

  factory PrivateUniversity.fromJson(Map<String, dynamic> json) {
    final rawUnits =
        (json['academic_units'] ?? json['academicUnits'] ?? json['units']) as List? ?? [];
    final Map<String, String> unitMap = {};
    for (final u in rawUnits) {
      if (u is Map) {
        final uId = u['id']?.toString() ?? '';
        final uName = u['name']?.toString() ?? '';
        final sCode = (u['short_code'] ?? u['shortCode'] ?? u['code'])?.toString() ?? '';
        unitMap[uId] = sCode.isNotEmpty ? '$uName ($sCode)' : uName;
      }
    }

    final codeVal = json['code']?.toString() ?? 'UNI';
    final defaultDeptLabel =
        (json['default_department_label'] ?? json['defaultDepartmentLabel'])?.toString() ??
            'Faculty of Engineering & Sciences';

    final rawPrograms = (json['programs'] as List? ?? []);
    final disciplines = rawPrograms.whereType<Map>().map((p) {
      final progMap = Map<String, dynamic>.from(p);
      final unitId = (progMap['academic_unit_id'] ?? progMap['academicUnitId'])?.toString() ?? '';
      final department = unitMap[unitId] ?? '';
      final catStr = ((progMap['track_category'] ?? progMap['trackCategory'] ?? progMap['track']) as String? ?? 'engineering').toLowerCase();
      DisciplineCategory cat = DisciplineCategory.engineering;
      if (catStr.contains('business') || catStr.contains('bba') || catStr.contains('econ')) {
        cat = DisciplineCategory.business;
      } else if (catStr.contains('pharm') || catStr.contains('bio') || catStr.contains('life') || catStr.contains('health') || catStr.contains('sciences') || catStr.contains('med')) {
        cat = DisciplineCategory.pharmacy;
      } else if (catStr.contains('arch')) {
        cat = DisciplineCategory.architecture;
      } else if (catStr.contains('law') || catStr.contains('humanities') || catStr.contains('art')) {
        cat = DisciplineCategory.lawAndArts;
      }

      return UniversityDiscipline(
        id: '${json['code'] ?? json['id']}_${progMap['slug'] ?? progMap['id']}',
        name: progMap['name'] as String? ?? 'Undergraduate Program',
        department: department,
        category: cat,
        examSections: const ['General English', 'Mathematics', 'Aptitude'],
      );
    }).toList();
    if (disciplines.isEmpty) {
      disciplines.add(
        UniversityDiscipline(
          id: '${codeVal}_general',
          name: 'General Undergraduate Admission',
          department: defaultDeptLabel,
          category: DisciplineCategory.engineering,
          examSections: const ['General English', 'Mathematics', 'Aptitude'],
        ),
      );
    } else {
      disciplines.sort((a, b) => AppSorter.compareAZ09(a.name, b.name));
    }

    final rawCycles = (json['admission_cycles'] ?? json['admissionCycles']) as List? ?? [];
    final cycles = rawCycles
        .whereType<Map>()
        .where((c) {
          final status = c['status']?.toString().toLowerCase();
          return status == null || status == 'upcoming' || status == 'active';
        })
        .map((c) {
      final cMap = Map<String, dynamic>.from(c);
      final rawExamDate = (cMap['exam_date'] ?? cMap['examDate'])?.toString();
      final examDate = (rawExamDate != null && rawExamDate.isNotEmpty)
          ? DateTime.tryParse(rawExamDate)
          : null;
      final rawDeadline = (cMap['application_deadline'] ?? cMap['applicationDeadline'])?.toString();
      final appDeadline = (rawDeadline != null && rawDeadline.isNotEmpty)
          ? DateTime.tryParse(rawDeadline)
          : null;
      final rawYear = cMap['academic_year'] ?? cMap['academicYear'];
      final rawSlot = cMap['slot_number'] ?? cMap['slotNumber'];

      return AdmissionCycleInfo(
        id: cMap['id']?.toString() ?? '',
        season: cMap['season']?.toString() ?? 'Spring',
        academicYear: rawYear is int
            ? rawYear
            : int.tryParse(rawYear?.toString() ?? '2027') ?? 2027,
        slotNumber: rawSlot is int
            ? rawSlot
            : int.tryParse(rawSlot?.toString() ?? '1') ?? 1,
        slotTitle: (cMap['slot_title'] ?? cMap['slotTitle'])?.toString() ?? '',
        applicationDeadline: appDeadline,
        examDate: examDate,
        examTime: (cMap['exam_time'] ?? cMap['examTime'])?.toString() ?? '',
        applicationFee:
            (cMap['application_fee'] ?? cMap['applicationFee'])?.toString() ?? 'TBA',
        venue: cMap['venue']?.toString() ?? '',
        notes: cMap['notes']?.toString() ?? '',
        status: cMap['status']?.toString() ?? 'upcoming',
      );
    }).toList();

    cycles.sort((a, b) => a.slotNumber.compareTo(b.slotNumber));
    final firstDatedCycle = cycles.where((c) => c.examDate != null).firstOrNull;
    final estDate = firstDatedCycle?.examDate ?? DateTime.now().add(const Duration(days: 35));
    final rawGrad = (json['theme_gradient_hex'] ?? json['themeGradientHex']) as List?;

    return PrivateUniversity(
      id: (json['slug'] ?? json['id'])?.toString() ?? 'uni',
      code: codeVal,
      fullName: (json['full_name'] ?? json['fullName'] ?? json['name'])?.toString() ?? 'University',
      location: (json['campus_location'] ?? json['campusLocation'] ?? json['campus'])?.toString() ?? 'Dhaka, Bangladesh',
      logoUrl: (json['logo_url'] ?? json['logoUrl'])?.toString(),
      estimatedExamDate: estDate,
      disciplines: disciplines,
      examFormatType: (json['exam_format_type'] ?? json['examFormatType'])?.toString() ?? 'faculty_wide',
      examPatternSummary: (json['exam_pattern_summary'] ?? json['examPatternSummary'])?.toString() ?? '',
      admissionCycles: cycles,
      themeGradientHex: rawGrad != null && rawGrad.isNotEmpty
          ? rawGrad.map((e) => e.toString()).toList()
          : const ['#542747', '#7A3667', '#FF7A36'],
      accentColorHex: (json['accent_color_hex'] ?? json['accentColorHex'])?.toString() ?? '#FF7A36',
      defaultDepartmentLabel: defaultDeptLabel,
    );
  }
}

/// Dynamic University Catalog backed by `AppBootstrapRepository` (zero hardcoded universities).
class UniversityCatalog {
  static List<PrivateUniversity> get universities =>
      AppBootstrapRepository().cachedTypedUniversities;
}
