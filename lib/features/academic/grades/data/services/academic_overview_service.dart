import '../../../../../core/database/app_database.dart';
import '../../../../../core/database/database_schema.dart';
import '../../../../../core/settings/settings_repository.dart';
import '../../../../../core/utils/academic_calculator.dart';
import '../../../../../core/utils/entity_id.dart';
import '../../../../courses/data/repositories/course_repository.dart';
import '../../../scales/data/models/grading_scale_item.dart';
import '../../../scales/data/repositories/grading_scale_repository.dart';
import '../../../terms/data/repositories/term_repository.dart';
import '../models/academic_overview.dart';

/// Layanan agregasi ringkasan performa akademik (IPS sementara, IPS resmi,
/// IPK kumulatif, progres SKS, serta riwayat semester lampau).
class AcademicOverviewService {
  AcademicOverviewService({
    required this.appDatabase,
    required this.termRepository,
    required this.gradingScaleRepository,
    required this.courseRepository,
    this.settingsRepository,
  });

  final AppDatabase appDatabase;
  final TermRepository termRepository;
  final GradingScaleRepository gradingScaleRepository;
  final CourseRepository courseRepository;
  final SettingsRepository? settingsRepository;

  final List<SemesterGpaRecord> _historicalSemesters = [];
  int _targetGraduationSks = 144;

  /// Daftar aturan skala nilai yang berlaku untuk semester aktif saat ini.
  List<GradeScaleRule> getActiveGradingScale() {
    final scale = _resolveActiveScale();
    return List.unmodifiable(scale?.rules ?? const []);
  }

  /// Nama skala nilai aktif yang sedang dipakai.
  String get activeScaleName =>
      _resolveActiveScale()?.name ?? 'Skala 4.00 Standar (Dapat Dikonfigurasi)';

  /// Label semester aktif yang sedang ditampilkan.
  String get activeSemesterLabel {
    final activeTerm = termRepository.getActiveSemester();
    if (activeTerm != null) return activeTerm.fullLabel;
    final all = termRepository.getAllSemesters();
    if (all.isNotEmpty) return all.last.fullLabel;
    return 'Belum ada semester';
  }

  /// Memuat riwayat semester lampau dan target SKS kelulusan dari SQLite.
  Future<void> load() async {
    final db = await appDatabase.database;

    // 1. Target SKS kelulusan dari preferensi (akan diselaraskan dengan SettingsRepository di Gelombang B)
    final prefRows = await db.query(
      DatabaseSchema.tableAppPreferences,
      where: 'preference_key IN (?, ?)',
      whereArgs: ['academic.target_graduation_sks', 'target_graduation_sks'],
    );
    final prefMap = {
      for (final r in prefRows)
        r['preference_key'] as String: r['preference_value'] as String,
    };
    final rawTarget =
        prefMap['academic.target_graduation_sks'] ??
        prefMap['target_graduation_sks'];
    if (rawTarget != null) {
      _targetGraduationSks = int.tryParse(rawTarget) ?? 144;
    }

    // 2. Hitung riwayat semester lampau secara otoritatif dari academic_terms + courses
    final pastTerms = termRepository
        .getAllSemesters()
        .where((t) => !t.isActive)
        .toList(growable: false);

    _historicalSemesters.clear();

    for (final term in pastTerms) {
      final termRules =
          gradingScaleRepository
              .getGradingScaleById(term.gradingScaleId)
              ?.rules ??
          getActiveGradingScale();

      final termCourses = await db.query(
        DatabaseSchema.tableCourses,
        where: 'academic_term_id = ? AND archived_at IS NULL',
        whereArgs: [term.id],
      );
      if (termCourses.isEmpty) continue;

      var termTotalSks = 0;
      var termPassedSks = 0;
      final termWeightedPoints = <WeightedGradePoint>[];
      final historicalCourseRecords = <HistoricalCourseGradeRecord>[];

      for (final cRow in termCourses) {
        final cId = cRow['id'] as int;
        final cCode = cRow['course_code'] as String;
        final cName = cRow['course_name'] as String;
        final sks = cRow['credits'] as int;
        termTotalSks += sks;

        final compRows = await db.rawQuery(
          '''
          SELECT c.weight_percentage, c.is_required, s.score
          FROM ${DatabaseSchema.tableAssessmentComponents} c
          LEFT JOIN ${DatabaseSchema.tableAssessmentScores} s
            ON s.assessment_component_id = c.id
          WHERE c.course_id = ?
          ''',
          [cId],
        );

        final components = compRows
            .map((cr) {
              final sVal = cr['score'];
              return AssessmentComponentInput(
                name: '',
                weightPercent: (cr['weight_percentage'] as num).toDouble(),
                isMandatory: (cr['is_required'] as int) == 1,
                score: sVal != null ? (sVal as num).toDouble() : null,
              );
            })
            .toList(growable: false);

        final calc = AcademicCalculator.calculateCourseGrade(components);
        final score = calc.provisionalAverage;
        final rule = score != null
            ? AcademicCalculator.resolveGradeRule(score, termRules)
            : null;
        final letter = rule?.letter ?? '-';
        final gradePoint = rule?.gradePoint ?? 0.0;

        if (score != null && rule != null) {
          termWeightedPoints.add(
            WeightedGradePoint(sks: sks, gradePoint: gradePoint),
          );
          if (gradePoint > 0.0) {
            termPassedSks += sks;
          }
        }

        historicalCourseRecords.add(
          HistoricalCourseGradeRecord(
            courseId: EntityId.fromInt(cId),
            courseCode: cCode,
            courseName: cName,
            sks: sks,
            score: score,
            letterGrade: letter,
            gradePoint: gradePoint,
            isFinalReady: calc.isFinalReady,
            colorValue: cRow['color_value'] as int?,
            iconKey: cRow['icon_key'] as String?,
          ),
        );
      }

      final termIps = AcademicCalculator.calculateWeightedGpa(
        termWeightedPoints,
      );
      _historicalSemesters.add(
        SemesterGpaRecord(
          semesterLabel: 'Sem ${term.semesterNumber}',
          sks: termTotalSks,
          passedSks: termPassedSks,
          ips: termIps,
          termId: term.id,
          academicYear: term.academicYear,
          courses: historicalCourseRecords,
        ),
      );
    }
  }

  /// Menyusun objek [AcademicOverview] berdasarkan data semester, mata kuliah aktif,
  /// skala nilai aktif, dan riwayat semester lampau.
  AcademicOverview buildOverview({int? targetGraduationSksOverride}) {
    final activeCourses = courseRepository.getActiveCourses();
    final activeRules = getActiveGradingScale();
    final courseSummaries = <CourseGradeSummary>[];
    final weightedProvisionalPoints = <WeightedGradePoint>[];
    final weightedOfficialPoints = <WeightedGradePoint>[];
    var activeSks = 0;
    var activePassedSks = 0;

    for (final course in activeCourses) {
      activeSks += course.sks;
      final calc = course.gradeCalculation;
      final scoreForMapping = calc.provisionalAverage ?? 0;
      final rule = AcademicCalculator.resolveGradeRule(
        scoreForMapping,
        activeRules,
      );

      final letter = calc.provisionalAverage == null
          ? '-'
          : (rule?.letter ?? '-');
      final gradePoint = calc.provisionalAverage == null
          ? 0.0
          : (rule?.gradePoint ?? 0.0);

      courseSummaries.add(
        CourseGradeSummary(
          course: course,
          calculation: calc,
          letterGrade: letter,
          gradePoint: gradePoint,
        ),
      );

      if (calc.provisionalAverage != null) {
        weightedProvisionalPoints.add(
          WeightedGradePoint(sks: course.sks, gradePoint: gradePoint),
        );
      }

      if (calc.isFinalReady && calc.provisionalAverage != null) {
        weightedOfficialPoints.add(
          WeightedGradePoint(sks: course.sks, gradePoint: gradePoint),
        );
        if (gradePoint > 0.0) {
          activePassedSks += course.sks;
        }
      }
    }

    final provisionalIps = AcademicCalculator.calculateWeightedGpa(
      weightedProvisionalPoints,
    );
    final officialIps = AcademicCalculator.calculateWeightedGpa(
      weightedOfficialPoints,
    );

    final allCumulativeWeighted = <WeightedGradePoint>[
      for (final sem in _historicalSemesters)
        WeightedGradePoint(sks: sem.sks, gradePoint: sem.ips),
      ...weightedOfficialPoints,
    ];
    final cumulativeIpk = AcademicCalculator.calculateWeightedGpa(
      allCumulativeWeighted,
    );

    final completedSksBeforeActive = _historicalSemesters.fold<int>(
      0,
      (sum, sem) => sum + sem.effectivePassedSks,
    );

    return AcademicOverview(
      activeSemesterLabel: activeSemesterLabel,
      activeSks: activeSks,
      completedSksBeforeActive: completedSksBeforeActive,
      targetGraduationSks:
          targetGraduationSksOverride ??
          settingsRepository?.current.targetGraduationSks ??
          _targetGraduationSks,
      provisionalIps: provisionalIps,
      officialIps: officialIps,
      cumulativeIpk: cumulativeIpk,
      hasProvisionalIpsData: weightedProvisionalPoints.isNotEmpty,
      hasCumulativeIpkData: allCumulativeWeighted.isNotEmpty,
      activePassedSks: activePassedSks,
      historicalSemesters: List.unmodifiable(_historicalSemesters),
      courseGrades: courseSummaries,
      gradingScale: activeRules,
      gradingScaleName: activeScaleName,
    );
  }

  GradingScaleItem? _resolveActiveScale() {
    final activeTerm = termRepository.getActiveSemester();
    final scaleId =
        activeTerm?.gradingScaleId ??
        termRepository.getAllSemesters().lastOrNull?.gradingScaleId;
    if (scaleId != null) {
      final matched = gradingScaleRepository.getGradingScaleById(scaleId);
      if (matched != null) return matched;
    }
    return gradingScaleRepository.getDefaultGradingScale();
  }
}
