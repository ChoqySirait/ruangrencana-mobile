import 'package:sqflite/sqflite.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/database/database_schema.dart';
import '../../../../../core/errors/app_failure.dart';
import '../../../../../core/events/app_event_bus.dart';
import '../../../../../core/utils/clock.dart';
import '../models/academic_term_item.dart';

/// Kontrak akses dan manipulasi data semester akademik (`academic_terms`).
abstract class TermRepository {
  List<AcademicTermItem> getAllSemesters();
  AcademicTermItem? getActiveSemester();
  AcademicTermItem? getSemesterById(int id);
  Future<List<AcademicTermItem>> getTermsUsingScale(int scaleId);
  Future<void> load();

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
  Future<void> assignGradingScaleToSemester({
    required int termId,
    required int scaleId,
  });
}

/// Implementasi SQLite untuk manajemen semester akademik.
class SqliteTermRepository implements TermRepository {
  SqliteTermRepository({
    required this.appDatabase,
    this.eventBus,
    this.clock = const SystemClock(),
  });

  final AppDatabase appDatabase;
  final AppEventBus? eventBus;
  final Clock clock;
  final List<AcademicTermItem> _cachedSemesters = [];

  @override
  List<AcademicTermItem> getAllSemesters() =>
      List.unmodifiable(_cachedSemesters);

  @override
  AcademicTermItem? getActiveSemester() {
    for (final term in _cachedSemesters) {
      if (term.isActive) return term;
    }
    return null;
  }

  @override
  AcademicTermItem? getSemesterById(int id) {
    for (final term in _cachedSemesters) {
      if (term.id == id) return term;
    }
    return null;
  }

  @override
  Future<List<AcademicTermItem>> getTermsUsingScale(int scaleId) async {
    return _cachedSemesters
        .where((t) => t.gradingScaleId == scaleId)
        .toList(growable: false);
  }

  @override
  Future<void> load() async {
    final db = await appDatabase.database;
    final termRows = await db.rawQuery('''
      SELECT t.*,
        (SELECT COUNT(*) FROM ${DatabaseSchema.tableCourses} c
         WHERE c.academic_term_id = t.id AND c.archived_at IS NULL) AS course_count,
        (SELECT COALESCE(SUM(c.credits), 0) FROM ${DatabaseSchema.tableCourses} c
         WHERE c.academic_term_id = t.id AND c.archived_at IS NULL) AS total_credits
      FROM ${DatabaseSchema.tableAcademicTerms} t
      ORDER BY t.semester_number ASC
    ''');

    _cachedSemesters
      ..clear()
      ..addAll(
        termRows.map((r) {
          final startStr = r['start_date'] as String?;
          final endStr = r['end_date'] as String?;
          return AcademicTermItem(
            id: r['id'] as int,
            academicYear: r['academic_year'] as String,
            semesterName: r['semester_name'] as String,
            semesterNumber: r['semester_number'] as int,
            startDate: startStr != null ? DateTime.tryParse(startStr) : null,
            endDate: endStr != null ? DateTime.tryParse(endStr) : null,
            gradingScaleId: r['grading_scale_id'] as int,
            isActive: (r['is_active'] as int) == 1,
            createdAt: DateTime.parse(r['created_at'] as String),
            updatedAt: DateTime.parse(r['updated_at'] as String),
            courseCount: (r['course_count'] as int?) ?? 0,
            totalCredits: (r['total_credits'] as int?) ?? 0,
          );
        }),
      );
  }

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
    final db = await appDatabase.database;
    final termId = await db.transaction<int>((txn) {
      return insertTermInTransaction(
        txn,
        academicYear: academicYear,
        semesterName: semesterName,
        semesterNumber: semesterNumber,
        startDate: startDate,
        endDate: endDate,
        gradingScaleId: gradingScaleId,
        makeActive: makeActive,
      );
    });

    await load();
    eventBus?.emit(const TermChanged());
    return termId;
  }

  /// Menyisipkan baris semester pada tabel `academic_terms` di dalam transaksi
  /// yang sudah dibuka (misalnya saat commit atomik onboarding).
  Future<int> insertTermInTransaction(
    DatabaseExecutor txn, {
    required String academicYear,
    required String semesterName,
    required int semesterNumber,
    DateTime? startDate,
    DateTime? endDate,
    int? gradingScaleId,
    bool makeActive = false,
  }) async {
    _validateSemesterInput(
      academicYear: academicYear,
      semesterName: semesterName,
      semesterNumber: semesterNumber,
      startDate: startDate,
      endDate: endDate,
    );

    final now = clock.now().toUtc().toIso8601String();
    final scaleId = gradingScaleId ?? await _resolveDefaultScaleId(txn);

    if (makeActive) {
      await txn.update(DatabaseSchema.tableAcademicTerms, {
        'is_active': 0,
        'updated_at': now,
      });
    }

    return txn.insert(DatabaseSchema.tableAcademicTerms, {
      'academic_year': academicYear.trim(),
      'semester_name': semesterName.trim(),
      'semester_number': semesterNumber,
      'start_date': startDate?.toIso8601String().substring(0, 10),
      'end_date': endDate?.toIso8601String().substring(0, 10),
      'grading_scale_id': scaleId,
      'is_active': makeActive ? 1 : 0,
      'created_at': now,
      'updated_at': now,
    });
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
    _validateSemesterInput(
      academicYear: academicYear,
      semesterName: semesterName,
      semesterNumber: semesterNumber,
      startDate: startDate,
      endDate: endDate,
    );

    final db = await appDatabase.database;
    final now = clock.now().toUtc().toIso8601String();

    final updateData = <String, Object?>{
      'academic_year': academicYear.trim(),
      'semester_name': semesterName.trim(),
      'semester_number': semesterNumber,
      'start_date': startDate?.toIso8601String().substring(0, 10),
      'end_date': endDate?.toIso8601String().substring(0, 10),
      'updated_at': now,
    };
    if (gradingScaleId != null) {
      updateData['grading_scale_id'] = gradingScaleId;
    }

    final affected = await db.update(
      DatabaseSchema.tableAcademicTerms,
      updateData,
      where: 'id = ?',
      whereArgs: [id],
    );
    if (affected == 0) {
      throw const AppFailure(
        'Semester akademik tidak ditemukan.',
        code: 'SEMESTER_NOT_FOUND',
      );
    }

    await load();
    eventBus?.emit(const TermChanged());
  }

  @override
  Future<void> setActiveSemester(int id) async {
    final db = await appDatabase.database;
    final now = clock.now().toUtc().toIso8601String();

    await db.transaction((txn) async {
      final term = await txn.query(
        DatabaseSchema.tableAcademicTerms,
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (term.isEmpty) {
        throw const AppFailure(
          'Semester target tidak ditemukan.',
          code: 'SEMESTER_NOT_FOUND',
        );
      }

      await txn.update(DatabaseSchema.tableAcademicTerms, {
        'is_active': 0,
        'updated_at': now,
      });
      await txn.update(
        DatabaseSchema.tableAcademicTerms,
        {'is_active': 1, 'updated_at': now},
        where: 'id = ?',
        whereArgs: [id],
      );
    });

    await load();
    eventBus?.emit(const TermChanged());
  }

  @override
  Future<void> deleteSemester(int id) async {
    final db = await appDatabase.database;

    final termRows = await db.query(
      DatabaseSchema.tableAcademicTerms,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (termRows.isEmpty) {
      throw const AppFailure(
        'Semester tidak ditemukan.',
        code: 'SEMESTER_NOT_FOUND',
      );
    }

    if ((termRows.first['is_active'] as int) == 1) {
      throw const AppFailure(
        'Semester aktif tidak dapat dihapus. Aktifkan semester lain terlebih dahulu sebelum menghapus.',
        code: 'CANNOT_DELETE_ACTIVE_SEMESTER',
      );
    }

    final courseCount =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM ${DatabaseSchema.tableCourses} WHERE academic_term_id = ?',
            [id],
          ),
        ) ??
        0;
    if (courseCount > 0) {
      throw AppFailure(
        'Semester tidak dapat dihapus karena masih memuat $courseCount mata kuliah.',
        code: 'SEMESTER_CONTAINS_COURSES',
      );
    }

    await db.delete(
      DatabaseSchema.tableAcademicTerms,
      where: 'id = ?',
      whereArgs: [id],
    );

    await load();
    eventBus?.emit(const TermChanged());
  }

  @override
  Future<void> assignGradingScaleToSemester({
    required int termId,
    required int scaleId,
  }) async {
    final db = await appDatabase.database;
    final now = clock.now().toUtc().toIso8601String();

    final scaleCheck = await db.query(
      DatabaseSchema.tableGradingScales,
      columns: ['id'],
      where: 'id = ?',
      whereArgs: [scaleId],
      limit: 1,
    );
    if (scaleCheck.isEmpty) {
      throw const AppFailure(
        'Skala nilai tidak ditemukan.',
        code: 'SCALE_NOT_FOUND',
      );
    }

    final affected = await db.update(
      DatabaseSchema.tableAcademicTerms,
      {'grading_scale_id': scaleId, 'updated_at': now},
      where: 'id = ?',
      whereArgs: [termId],
    );
    if (affected == 0) {
      throw const AppFailure(
        'Semester akademik tidak ditemukan.',
        code: 'SEMESTER_NOT_FOUND',
      );
    }

    await load();
    eventBus?.emit(const TermChanged());
  }

  Future<int> _resolveDefaultScaleId(DatabaseExecutor db) async {
    final rows = await db.query(
      DatabaseSchema.tableGradingScales,
      columns: ['id'],
      orderBy: 'is_default DESC, id ASC',
      limit: 1,
    );
    if (rows.isEmpty) {
      throw const AppFailure(
        'Belum ada skala penilaian default yang tersedia.',
        code: 'SCALE_NOT_FOUND',
      );
    }
    return rows.first['id'] as int;
  }

  static void _validateSemesterInput({
    required String academicYear,
    required String semesterName,
    required int semesterNumber,
    DateTime? startDate,
    DateTime? endDate,
  }) {
    if (academicYear.trim().isEmpty) {
      throw const AppFailure(
        'Tahun akademik tidak boleh kosong.',
        code: 'INVALID_ACADEMIC_YEAR',
      );
    }
    if (semesterName.trim().isEmpty) {
      throw const AppFailure(
        'Nama semester tidak boleh kosong.',
        code: 'INVALID_SEMESTER_NAME',
      );
    }
    if (semesterNumber <= 0) {
      throw const AppFailure(
        'Nomor semester harus bernilai positif (minimal 1).',
        code: 'INVALID_SEMESTER_NUMBER',
      );
    }
    if (startDate != null && endDate != null && startDate.isAfter(endDate)) {
      throw const AppFailure(
        'Tanggal mulai semester harus lebih awal dari tanggal selesai.',
        code: 'INVALID_DATE_RANGE',
      );
    }
  }
}

/// Implementasi in-memory untuk pengujian terisolasi.
class InMemoryTermRepository implements TermRepository {
  InMemoryTermRepository({this.eventBus, this.clock = const SystemClock()});

  final AppEventBus? eventBus;
  final Clock clock;
  final List<AcademicTermItem> _semesters = [];

  @override
  List<AcademicTermItem> getAllSemesters() => List.unmodifiable(_semesters);

  @override
  AcademicTermItem? getActiveSemester() {
    for (final s in _semesters) {
      if (s.isActive) return s;
    }
    return null;
  }

  @override
  AcademicTermItem? getSemesterById(int id) {
    for (final s in _semesters) {
      if (s.id == id) return s;
    }
    return null;
  }

  @override
  Future<List<AcademicTermItem>> getTermsUsingScale(int scaleId) async {
    return _semesters.where((s) => s.gradingScaleId == scaleId).toList();
  }

  @override
  Future<void> load() async {}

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
    SqliteTermRepository._validateSemesterInput(
      academicYear: academicYear,
      semesterName: semesterName,
      semesterNumber: semesterNumber,
      startDate: startDate,
      endDate: endDate,
    );

    if (makeActive) {
      for (var i = 0; i < _semesters.length; i++) {
        _semesters[i] = _semesters[i].copyWith(isActive: false);
      }
    }

    final now = clock.now();
    final newId = _semesters.isEmpty
        ? 1
        : _semesters.map((e) => e.id).reduce((a, b) => a > b ? a : b) + 1;
    _semesters.add(
      AcademicTermItem(
        id: newId,
        academicYear: academicYear.trim(),
        semesterName: semesterName.trim(),
        semesterNumber: semesterNumber,
        startDate: startDate,
        endDate: endDate,
        gradingScaleId: gradingScaleId ?? 1,
        isActive: makeActive || _semesters.isEmpty,
        createdAt: now,
        updatedAt: now,
      ),
    );
    eventBus?.emit(const TermChanged());
    return newId;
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
    SqliteTermRepository._validateSemesterInput(
      academicYear: academicYear,
      semesterName: semesterName,
      semesterNumber: semesterNumber,
      startDate: startDate,
      endDate: endDate,
    );
    final index = _semesters.indexWhere((s) => s.id == id);
    if (index == -1) {
      throw const AppFailure(
        'Semester tidak ditemukan.',
        code: 'SEMESTER_NOT_FOUND',
      );
    }
    _semesters[index] = _semesters[index].copyWith(
      academicYear: academicYear.trim(),
      semesterName: semesterName.trim(),
      semesterNumber: semesterNumber,
      startDate: startDate,
      endDate: endDate,
      gradingScaleId: gradingScaleId ?? _semesters[index].gradingScaleId,
      updatedAt: clock.now(),
    );
    eventBus?.emit(const TermChanged());
  }

  @override
  Future<void> setActiveSemester(int id) async {
    final index = _semesters.indexWhere((s) => s.id == id);
    if (index == -1) {
      throw const AppFailure(
        'Semester target tidak ditemukan.',
        code: 'SEMESTER_NOT_FOUND',
      );
    }
    for (var i = 0; i < _semesters.length; i++) {
      _semesters[i] = _semesters[i].copyWith(isActive: _semesters[i].id == id);
    }
    eventBus?.emit(const TermChanged());
  }

  @override
  Future<void> deleteSemester(int id) async {
    final term = getSemesterById(id);
    if (term == null) {
      throw const AppFailure(
        'Semester tidak ditemukan.',
        code: 'SEMESTER_NOT_FOUND',
      );
    }
    if (term.isActive) {
      throw const AppFailure(
        'Semester aktif tidak dapat dihapus.',
        code: 'CANNOT_DELETE_ACTIVE_SEMESTER',
      );
    }
    _semesters.removeWhere((s) => s.id == id);
    eventBus?.emit(const TermChanged());
  }

  @override
  Future<void> assignGradingScaleToSemester({
    required int termId,
    required int scaleId,
  }) async {
    final index = _semesters.indexWhere((s) => s.id == termId);
    if (index == -1) {
      throw const AppFailure(
        'Semester tidak ditemukan.',
        code: 'SEMESTER_NOT_FOUND',
      );
    }
    _semesters[index] = _semesters[index].copyWith(
      gradingScaleId: scaleId,
      updatedAt: clock.now(),
    );
    eventBus?.emit(const TermChanged());
  }
}
