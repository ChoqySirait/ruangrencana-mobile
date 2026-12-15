import 'package:ruangrencana/core/database/app_database.dart';
import 'package:ruangrencana/core/errors/app_failure.dart';
import 'package:ruangrencana/core/events/app_event_bus.dart';
import 'package:ruangrencana/core/settings/settings_repository.dart';
import 'package:ruangrencana/core/utils/academic_calculator.dart';
import 'package:ruangrencana/core/utils/clock.dart';
import 'package:ruangrencana/features/academic/scales/data/models/grading_scale_item.dart';
import 'package:ruangrencana/features/academic/scales/data/repositories/grading_scale_repository.dart';
import 'package:ruangrencana/features/academic/terms/data/models/academic_term_item.dart';
import 'package:ruangrencana/features/academic/terms/data/repositories/term_repository.dart';
import 'package:ruangrencana/features/courses/data/repositories/course_repository.dart';

import '../models/academic_overview.dart';
import '../services/academic_overview_service.dart';

/// Kontrak fasad akses data ringkasan nilai, performa akademik, semester, dan skala nilai.
///
/// Catatan arsitektur (F01): tanggung jawab konkret telah dipecah ke
/// [TermRepository], [GradingScaleRepository], dan [AcademicOverviewService].
/// Kontrak [AcademicRepository] dipertahankan sementara sebagai fasad kompatibilitas
/// dan dapat dihapus bertahap setelah seluruh ViewModel bermigrasi ke repositori spesifik.
abstract class AcademicRepository {
  AcademicOverview getAcademicOverview();
  List<GradeScaleRule> getActiveGradingScale();
  Future<void> load();

  // Operasi CRUD Semester Akademik (delegasi ke TermRepository)
  List<AcademicTermItem> getAllSemesters();
  AcademicTermItem? getActiveSemester();
  AcademicTermItem? getSemesterById(int id);

  Future<int> createSemester({
    required String academicYear,
    required String semesterName,
    required int semesterNumber,
    DateTime? startDate,
    DateTime? endDate,
    int? gradingScaleId,
    bool makeActive = false,
  });

  Future<void> updateSemester({
    required int id,
    required String academicYear,
    required String semesterName,
    required int semesterNumber,
    DateTime? startDate,
    DateTime? endDate,
    int? gradingScaleId,
  });

  Future<void> setActiveSemester(int id);
  Future<void> deleteSemester(int id);

  // Operasi CRUD Profil Skala Nilai (delegasi ke GradingScaleRepository)
  List<GradingScaleItem> getAllGradingScales();
  GradingScaleItem? getGradingScaleById(int id);
  GradingScaleItem? getDefaultGradingScale();
  Future<List<AcademicTermItem>> getTermsUsingScale(int scaleId);

  Future<int> createGradingScale({
    required String name,
    bool isDefault = false,
    List<GradeScaleRule>? initialRanges,
  });

  Future<void> updateGradingScale({
    required int id,
    required String name,
    bool isDefault = false,
    List<GradeScaleRule>? ranges,
  });

  Future<void> setDefaultGradingScale(int id);
  Future<void> deleteGradingScale(int id);
  Future<int> duplicateGradingScale({
    required int sourceScaleId,
    required String newName,
  });

  Future<void> assignGradingScaleToSemester({
    required int termId,
    required int scaleId,
  });

  Future<void> setGradingScaleRanges({
    required int scaleId,
    required List<GradeScaleRule> rules,
  });

  Future<int> addGradingScaleRange({
    required int scaleId,
    required double minScore,
    required double maxScore,
    required String letter,
    required double gradePoint,
  });

  Future<void> deleteGradingScaleRange(int rangeId);
}

/// Fasad implementasi SQLite yang menyatukan [TermRepository],
/// [GradingScaleRepository], dan [AcademicOverviewService].
class SqliteAcademicRepository implements AcademicRepository {
  SqliteAcademicRepository({
    required this.appDatabase,
    required this.courseRepository,
    TermRepository? termRepository,
    GradingScaleRepository? gradingScaleRepository,
    AcademicOverviewService? overviewService,
    SettingsRepository? settingsRepository,
    AppEventBus? eventBus,
    Clock clock = const SystemClock(),
  }) : termRepository =
           termRepository ??
           SqliteTermRepository(
             appDatabase: appDatabase,
             eventBus: eventBus,
             clock: clock,
           ),
       gradingScaleRepository =
           gradingScaleRepository ??
           SqliteGradingScaleRepository(
             appDatabase: appDatabase,
             eventBus: eventBus,
             clock: clock,
           ) {
    this.overviewService =
        overviewService ??
        AcademicOverviewService(
          appDatabase: appDatabase,
          termRepository: this.termRepository,
          gradingScaleRepository: this.gradingScaleRepository,
          courseRepository: courseRepository,
          settingsRepository: settingsRepository,
        );
  }

  final AppDatabase appDatabase;
  final CourseRepository courseRepository;
  final TermRepository termRepository;
  final GradingScaleRepository gradingScaleRepository;
  late final AcademicOverviewService overviewService;

  @override
  Future<void> load() async {
    await termRepository.load();
    await gradingScaleRepository.load();
    await overviewService.load();
  }

  @override
  AcademicOverview getAcademicOverview() => overviewService.buildOverview();

  @override
  List<GradeScaleRule> getActiveGradingScale() =>
      overviewService.getActiveGradingScale();

  @override
  List<AcademicTermItem> getAllSemesters() => termRepository.getAllSemesters();

  @override
  AcademicTermItem? getActiveSemester() => termRepository.getActiveSemester();

  @override
  AcademicTermItem? getSemesterById(int id) =>
      termRepository.getSemesterById(id);

  @override
  Future<int> createSemester({
    required String academicYear,
    required String semesterName,
    required int semesterNumber,
    DateTime? startDate,
    DateTime? endDate,
    int? gradingScaleId,
    bool makeActive = false,
  }) async {
    final id = await termRepository.createSemester(
      academicYear: academicYear,
      semesterName: semesterName,
      semesterNumber: semesterNumber,
      startDate: startDate,
      endDate: endDate,
      gradingScaleId: gradingScaleId,
      makeActive: makeActive,
    );
    await courseRepository.load();
    await load();
    return id;
  }

  @override
  Future<void> updateSemester({
    required int id,
    required String academicYear,
    required String semesterName,
    required int semesterNumber,
    DateTime? startDate,
    DateTime? endDate,
    int? gradingScaleId,
  }) async {
    await termRepository.updateSemester(
      id: id,
      academicYear: academicYear,
      semesterName: semesterName,
      semesterNumber: semesterNumber,
      startDate: startDate,
      endDate: endDate,
      gradingScaleId: gradingScaleId,
    );
    await courseRepository.load();
    await load();
  }

  @override
  Future<void> setActiveSemester(int id) async {
    await termRepository.setActiveSemester(id);
    await courseRepository.load();
    await load();
  }

  @override
  Future<void> deleteSemester(int id) async {
    await termRepository.deleteSemester(id);
    await load();
  }

  @override
  List<GradingScaleItem> getAllGradingScales() =>
      gradingScaleRepository.getAllGradingScales();

  @override
  GradingScaleItem? getGradingScaleById(int id) =>
      gradingScaleRepository.getGradingScaleById(id);

  @override
  GradingScaleItem? getDefaultGradingScale() =>
      gradingScaleRepository.getDefaultGradingScale();

  @override
  Future<List<AcademicTermItem>> getTermsUsingScale(int scaleId) =>
      termRepository.getTermsUsingScale(scaleId);

  @override
  Future<int> createGradingScale({
    required String name,
    bool isDefault = false,
    List<GradeScaleRule>? initialRanges,
  }) async {
    final id = await gradingScaleRepository.createGradingScale(
      name: name,
      isDefault: isDefault,
      initialRanges: initialRanges,
    );
    await overviewService.load();
    return id;
  }

  @override
  Future<void> updateGradingScale({
    required int id,
    required String name,
    bool isDefault = false,
    List<GradeScaleRule>? ranges,
  }) async {
    await gradingScaleRepository.updateGradingScale(
      id: id,
      name: name,
      isDefault: isDefault,
      ranges: ranges,
    );
    await overviewService.load();
  }

  @override
  Future<void> setDefaultGradingScale(int id) async {
    await gradingScaleRepository.setDefaultGradingScale(id);
    await overviewService.load();
  }

  @override
  Future<void> deleteGradingScale(int id) async {
    await gradingScaleRepository.deleteGradingScale(id);
    await overviewService.load();
  }

  @override
  Future<int> duplicateGradingScale({
    required int sourceScaleId,
    required String newName,
  }) async {
    final id = await gradingScaleRepository.duplicateGradingScale(
      sourceScaleId: sourceScaleId,
      newName: newName,
    );
    await overviewService.load();
    return id;
  }

  @override
  Future<void> assignGradingScaleToSemester({
    required int termId,
    required int scaleId,
  }) async {
    await termRepository.assignGradingScaleToSemester(
      termId: termId,
      scaleId: scaleId,
    );
    await load();
  }

  @override
  Future<void> setGradingScaleRanges({
    required int scaleId,
    required List<GradeScaleRule> rules,
  }) async {
    await gradingScaleRepository.setGradingScaleRanges(
      scaleId: scaleId,
      rules: rules,
    );
    await overviewService.load();
  }

  @override
  Future<int> addGradingScaleRange({
    required int scaleId,
    required double minScore,
    required double maxScore,
    required String letter,
    required double gradePoint,
  }) async {
    final id = await gradingScaleRepository.addGradingScaleRange(
      scaleId: scaleId,
      minScore: minScore,
      maxScore: maxScore,
      letter: letter,
      gradePoint: gradePoint,
    );
    await overviewService.load();
    return id;
  }

  @override
  Future<void> deleteGradingScaleRange(int rangeId) async {
    await gradingScaleRepository.deleteGradingScaleRange(rangeId);
    await overviewService.load();
  }
}

/// Fasad in-memory untuk pengujian terisolasi.
class InMemoryAcademicRepository implements AcademicRepository {
  InMemoryAcademicRepository({
    required this.courseRepository,
    Clock clock = const SystemClock(),
  }) : termRepository = InMemoryTermRepository(clock: clock) {
    gradingScaleRepository = InMemoryGradingScaleRepository(
      clock: clock,
      isScaleInUse: (scaleId) => termRepository.getAllSemesters().any(
        (s) => s.gradingScaleId == scaleId,
      ),
    );
  }

  static const List<GradeScaleRule> sampleScale =
      InMemoryGradingScaleRepository.sampleRules;

  final CourseRepository courseRepository;
  final InMemoryTermRepository termRepository;
  late final InMemoryGradingScaleRepository gradingScaleRepository;

  @override
  List<GradeScaleRule> getActiveGradingScale() =>
      gradingScaleRepository.getDefaultGradingScale()?.rules ?? sampleScale;

  @override
  AcademicOverview getAcademicOverview() {
    return AcademicOverview(
      activeSemesterLabel:
          termRepository.getActiveSemester()?.fullLabel ??
          'Semester 4 • Genap 2025/2026',
      activeSks: 20,
      completedSksBeforeActive: 60,
      targetGraduationSks: 144,
      provisionalIps: 3.65,
      officialIps: 3.65,
      cumulativeIpk: 3.69,
      activePassedSks: 20,
      historicalSemesters: const [],
      courseGrades: const [],
      gradingScale: getActiveGradingScale(),
      gradingScaleName:
          gradingScaleRepository.getDefaultGradingScale()?.name ??
          'Contoh Skala In-Memory',
    );
  }

  @override
  Future<void> load() async {}

  @override
  List<AcademicTermItem> getAllSemesters() => termRepository.getAllSemesters();

  @override
  AcademicTermItem? getActiveSemester() => termRepository.getActiveSemester();

  @override
  AcademicTermItem? getSemesterById(int id) =>
      termRepository.getSemesterById(id);

  @override
  Future<int> createSemester({
    required String academicYear,
    required String semesterName,
    required int semesterNumber,
    DateTime? startDate,
    DateTime? endDate,
    int? gradingScaleId,
    bool makeActive = false,
  }) => termRepository.createSemester(
    academicYear: academicYear,
    semesterName: semesterName,
    semesterNumber: semesterNumber,
    startDate: startDate,
    endDate: endDate,
    gradingScaleId: gradingScaleId,
    makeActive: makeActive,
  );

  @override
  Future<void> updateSemester({
    required int id,
    required String academicYear,
    required String semesterName,
    required int semesterNumber,
    DateTime? startDate,
    DateTime? endDate,
    int? gradingScaleId,
  }) => termRepository.updateSemester(
    id: id,
    academicYear: academicYear,
    semesterName: semesterName,
    semesterNumber: semesterNumber,
    startDate: startDate,
    endDate: endDate,
    gradingScaleId: gradingScaleId,
  );

  @override
  Future<void> setActiveSemester(int id) =>
      termRepository.setActiveSemester(id);

  @override
  Future<void> deleteSemester(int id) => termRepository.deleteSemester(id);

  @override
  List<GradingScaleItem> getAllGradingScales() =>
      gradingScaleRepository.getAllGradingScales();

  @override
  GradingScaleItem? getGradingScaleById(int id) =>
      gradingScaleRepository.getGradingScaleById(id);

  @override
  GradingScaleItem? getDefaultGradingScale() =>
      gradingScaleRepository.getDefaultGradingScale();

  @override
  Future<List<AcademicTermItem>> getTermsUsingScale(int scaleId) =>
      termRepository.getTermsUsingScale(scaleId);

  @override
  Future<int> createGradingScale({
    required String name,
    bool isDefault = false,
    List<GradeScaleRule>? initialRanges,
  }) => gradingScaleRepository.createGradingScale(
    name: name,
    isDefault: isDefault,
    initialRanges: initialRanges,
  );

  @override
  Future<void> updateGradingScale({
    required int id,
    required String name,
    bool isDefault = false,
    List<GradeScaleRule>? ranges,
  }) => gradingScaleRepository.updateGradingScale(
    id: id,
    name: name,
    isDefault: isDefault,
    ranges: ranges,
  );

  @override
  Future<void> setDefaultGradingScale(int id) =>
      gradingScaleRepository.setDefaultGradingScale(id);

  @override
  Future<void> deleteGradingScale(int id) =>
      gradingScaleRepository.deleteGradingScale(id);

  @override
  Future<int> duplicateGradingScale({
    required int sourceScaleId,
    required String newName,
  }) => gradingScaleRepository.duplicateGradingScale(
    sourceScaleId: sourceScaleId,
    newName: newName,
  );

  @override
  Future<void> assignGradingScaleToSemester({
    required int termId,
    required int scaleId,
  }) async {
    final scale = gradingScaleRepository.getGradingScaleById(scaleId);
    if (scale == null) {
      throw const AppFailure(
        'Skala nilai tidak ditemukan.',
        code: 'SCALE_NOT_FOUND',
      );
    }
    await termRepository.assignGradingScaleToSemester(
      termId: termId,
      scaleId: scaleId,
    );
  }

  @override
  Future<void> setGradingScaleRanges({
    required int scaleId,
    required List<GradeScaleRule> rules,
  }) => gradingScaleRepository.setGradingScaleRanges(
    scaleId: scaleId,
    rules: rules,
  );

  @override
  Future<int> addGradingScaleRange({
    required int scaleId,
    required double minScore,
    required double maxScore,
    required String letter,
    required double gradePoint,
  }) => gradingScaleRepository.addGradingScaleRange(
    scaleId: scaleId,
    minScore: minScore,
    maxScore: maxScore,
    letter: letter,
    gradePoint: gradePoint,
  );

  @override
  Future<void> deleteGradingScaleRange(int rangeId) =>
      gradingScaleRepository.deleteGradingScaleRange(rangeId);
}
