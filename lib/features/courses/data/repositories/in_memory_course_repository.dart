import 'package:ruangrencana/core/errors/app_failure.dart';
import 'package:ruangrencana/core/utils/academic_calculator.dart';
import 'package:ruangrencana/core/utils/entity_id.dart';
import 'package:ruangrencana/features/courses/data/models/course_item.dart';

import 'course_repository.dart';

/// Implementasi in-memory [CourseRepository] untuk pengujian terisolasi.
class InMemoryCourseRepository implements CourseRepository {
  final List<CourseItem> _courses = [];

  @override
  List<CourseItem> getActiveCourses() =>
      List.unmodifiable(_courses.where((c) => !c.isArchived));

  @override
  CourseItem? getCourseById(String id) {
    for (final c in _courses) {
      if (c.id == id || c.code == id) return c;
    }
    return null;
  }

  @override
  Future<List<CourseItem>> getCoursesBySemester(
    int termId, {
    bool includeArchived = false,
  }) async {
    return _courses
        .where((c) => c.termId == termId && (includeArchived || !c.isArchived))
        .toList();
  }

  @override
  Future<void> load() async {}

  @override
  Future<int> insertCourse({
    required int termId,
    required String code,
    required String name,
    required int credits,
    required String lecturer,
    int? colorValue,
    String? iconKey,
  }) async {
    SqliteCourseRepository.validateCourseInput(
      code: code,
      name: name,
      credits: credits,
    );
    final duplicate = _courses.any(
      (c) =>
          c.termId == termId &&
          c.code.toLowerCase() == code.trim().toLowerCase(),
    );
    if (duplicate) {
      throw AppFailure(
        'Kode mata kuliah "$code" sudah terdaftar pada semester ini.',
        code: 'DUPLICATE_COURSE_CODE',
      );
    }

    final nextInt = _courses.isEmpty
        ? 1
        : _courses
                  .map((e) => EntityId.parseInt(e.id) ?? 0)
                  .reduce((a, b) => a > b ? a : b) +
              1;
    _courses.add(
      CourseItem(
        id: EntityId.fromInt(nextInt),
        code: code.trim(),
        name: name.trim(),
        sks: credits,
        lecturer: lecturer.trim(),
        room: 'Ruang Kelas',
        scheduleLabel: 'Jadwal belum ditentukan',
        assessmentComponents: const [],
        termId: termId,
        colorValue: colorValue,
        iconKey: iconKey,
      ),
    );
    return nextInt;
  }

  @override
  Future<void> updateCourse({
    required String id,
    required String code,
    required String name,
    required int credits,
    required String lecturer,
    int? termId,
    int? colorValue,
    String? iconKey,
    bool updateAppearance = false,
  }) async {
    SqliteCourseRepository.validateCourseInput(
      code: code,
      name: name,
      credits: credits,
    );
    final index = _courses.indexWhere((c) => c.id == id);
    if (index == -1) {
      throw const AppFailure(
        'Mata kuliah tidak ditemukan.',
        code: 'COURSE_NOT_FOUND',
      );
    }
    final current = _courses[index];
    final targetTerm = termId ?? current.termId;
    final duplicate = _courses.any(
      (c) =>
          c.id != id &&
          c.termId == targetTerm &&
          c.code.toLowerCase() == code.trim().toLowerCase(),
    );
    if (duplicate) {
      throw AppFailure(
        'Kode mata kuliah "$code" sudah terdaftar pada semester ini.',
        code: 'DUPLICATE_COURSE_CODE',
      );
    }

    _courses[index] = current.copyWith(
      code: code.trim(),
      name: name.trim(),
      sks: credits,
      lecturer: lecturer.trim(),
      termId: targetTerm,
      colorValue: updateAppearance ? colorValue : current.colorValue,
      iconKey: updateAppearance ? iconKey : current.iconKey,
    );
  }

  @override
  Future<int> saveCourseWithSchedules({
    String? existingCourseId,
    required int termId,
    required String code,
    required String name,
    required int credits,
    required String lecturer,
    int? colorValue,
    String? iconKey,
    required List<CourseScheduleDraft> schedules,
  }) async {
    if (existingCourseId == null) {
      return insertCourse(
        termId: termId,
        code: code,
        name: name,
        credits: credits,
        lecturer: lecturer,
        colorValue: colorValue,
        iconKey: iconKey,
      );
    }
    await updateCourse(
      id: existingCourseId,
      code: code,
      name: name,
      credits: credits,
      lecturer: lecturer,
      termId: termId,
      colorValue: colorValue,
      iconKey: iconKey,
      updateAppearance: true,
    );
    return EntityId.parseInt(existingCourseId) ?? 0;
  }

  @override
  Future<CourseDependentStats> getDependentStats(String id) async =>
      const CourseDependentStats(
        scheduleCount: 0,
        assignmentCount: 0,
        componentCount: 0,
        scoreCount: 0,
        isTermActive: true,
      );

  @override
  Future<void> archiveCourse(String id) async {
    final index = _courses.indexWhere((c) => c.id == id);
    if (index != -1) {
      _courses[index] = _courses[index].copyWith(isArchived: true);
    }
  }

  @override
  Future<void> unarchiveCourse(String id) async {
    final index = _courses.indexWhere((c) => c.id == id);
    if (index != -1) {
      _courses[index] = _courses[index].copyWith(isArchived: false);
    }
  }

  @override
  Future<void> deleteCourse(String id, {bool force = false}) async {
    _courses.removeWhere((c) => c.id == id);
  }

  @override
  Future<int> addAssessmentComponent({
    required String courseId,
    required String name,
    required double weightPercent,
    bool isRequired = true,
    int sortOrder = 0,
    double? initialScore,
    bool validateTotalWeight = false,
  }) async {
    if (name.trim().isEmpty) {
      throw const AppFailure(
        'Nama komponen penilaian tidak boleh kosong.',
        code: 'INVALID_COMPONENT_NAME',
      );
    }
    if (weightPercent <= 0.0 || weightPercent > 100.0) {
      throw const AppFailure(
        'Bobot komponen harus lebih besar dari 0% dan maksimal 100%.',
        code: 'INVALID_WEIGHT',
      );
    }
    if (initialScore != null &&
        !AcademicCalculator.isValidScore(initialScore)) {
      throw const AppFailure(
        'Skor nilai awal harus berada dalam rentang valid 0.0 sampai 100.0.',
        code: 'INVALID_SCORE',
      );
    }

    final cIndex = _courses.indexWhere((c) => c.id == courseId);
    if (cIndex == -1) return 1;

    final currentTotal = _courses[cIndex].assessmentComponents.fold<double>(
      0.0,
      (sum, comp) => sum + comp.weightPercent,
    );
    if (validateTotalWeight && currentTotal + weightPercent > 100.001) {
      throw const AppFailure(
        'Total bobot penilaian tidak boleh melebihi 100%.',
        code: 'EXCEEDS_MAX_WEIGHT',
      );
    }
    final newCompId = _courses[cIndex].assessmentComponents.length + 1;
    final updatedComps = [
      ..._courses[cIndex].assessmentComponents,
      CourseAssessmentComponent(
        id: newCompId,
        name: name.trim(),
        weightPercent: weightPercent,
        isMandatory: isRequired,
        sortOrder: sortOrder,
        score: initialScore,
      ),
    ];
    _courses[cIndex] = _courses[cIndex].copyWith(
      assessmentComponents: updatedComps,
    );
    return newCompId;
  }

  @override
  Future<void> updateAssessmentComponent({
    required int componentId,
    required String name,
    required double weightPercent,
    bool isRequired = true,
    int sortOrder = 0,
    bool validateTotalWeight = false,
  }) async {
    for (var i = 0; i < _courses.length; i++) {
      final compIdx = _courses[i].assessmentComponents.indexWhere(
        (c) => c.id == componentId,
      );
      if (compIdx == -1) continue;
      final otherTotal = _courses[i].assessmentComponents
          .where((c) => c.id != componentId)
          .fold<double>(0.0, (sum, comp) => sum + comp.weightPercent);
      if (validateTotalWeight && otherTotal + weightPercent > 100.001) {
        throw const AppFailure(
          'Total bobot penilaian tidak boleh melebihi 100%.',
          code: 'EXCEEDS_MAX_WEIGHT',
        );
      }
      final comps = [..._courses[i].assessmentComponents];
      comps[compIdx] = comps[compIdx].copyWith(
        name: name.trim(),
        weightPercent: weightPercent,
        isMandatory: isRequired,
        sortOrder: sortOrder,
      );
      _courses[i] = _courses[i].copyWith(assessmentComponents: comps);
      return;
    }
  }

  @override
  Future<void> recordAssessmentScore({
    required int componentId,
    required double score,
    String notes = '',
  }) async {
    if (!AcademicCalculator.isValidScore(score)) {
      throw const AppFailure(
        'Skor nilai harus berada dalam rentang valid 0.0 sampai 100.0.',
        code: 'INVALID_SCORE',
      );
    }
    final normalized = AcademicCalculator.normalizeScore(score);
    for (var i = 0; i < _courses.length; i++) {
      final compIdx = _courses[i].assessmentComponents.indexWhere(
        (c) => c.id == componentId,
      );
      if (compIdx == -1) continue;
      final comps = [..._courses[i].assessmentComponents];
      comps[compIdx] = comps[compIdx].copyWith(score: normalized, notes: notes);
      _courses[i] = _courses[i].copyWith(assessmentComponents: comps);
      return;
    }
  }

  @override
  Future<void> deleteAssessmentScore(int componentId) async {
    for (var i = 0; i < _courses.length; i++) {
      final compIdx = _courses[i].assessmentComponents.indexWhere(
        (c) => c.id == componentId,
      );
      if (compIdx == -1) continue;
      final comps = [..._courses[i].assessmentComponents];
      comps[compIdx] = comps[compIdx].copyWith(score: null, notes: '');
      _courses[i] = _courses[i].copyWith(assessmentComponents: comps);
      return;
    }
  }

  @override
  Future<void> deleteAssessmentComponent(int componentId) async {
    for (var i = 0; i < _courses.length; i++) {
      final comps = _courses[i].assessmentComponents
          .where((c) => c.id != componentId)
          .toList();
      _courses[i] = _courses[i].copyWith(assessmentComponents: comps);
    }
  }
}
