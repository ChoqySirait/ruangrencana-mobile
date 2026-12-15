import 'package:ruangrencana/core/database/app_database.dart';
import 'package:ruangrencana/core/database/database_schema.dart';
import 'package:ruangrencana/core/errors/app_failure.dart';
import 'package:ruangrencana/core/events/app_event_bus.dart';
import 'package:ruangrencana/core/utils/clock.dart';
import 'package:ruangrencana/core/utils/date_formatter.dart';
import 'package:ruangrencana/core/utils/entity_id.dart';
import 'package:ruangrencana/features/courses/data/models/course_item.dart';
import 'package:ruangrencana/features/schedule/data/services/class_timeline_service.dart';
import 'package:sqflite/sqflite.dart';

import 'assessment_component_repository.dart';

export 'in_memory_course_repository.dart';

/// Statistik rekaman terkait suatu mata kuliah untuk perlindungan integritas akademik.
class CourseDependentStats {
  const CourseDependentStats({
    required this.scheduleCount,
    required this.assignmentCount,
    required this.componentCount,
    required this.scoreCount,
    required this.isTermActive,
  });

  final int scheduleCount;
  final int assignmentCount;
  final int componentCount;
  final int scoreCount;
  final bool isTermActive;

  /// Bernilai `true` jika mata kuliah memiliki riwayat penilaian atau berada di semester lampau.
  bool get hasAcademicHistory => scoreCount > 0 || !isTermActive;

  bool get hasDependentRecords =>
      scheduleCount > 0 ||
      assignmentCount > 0 ||
      componentCount > 0 ||
      scoreCount > 0;
}

/// Kontrak akses dan manipulasi data mata kuliah beserta delegasi komponen penilaiannya.
abstract class CourseRepository implements AssessmentComponentRepository {
  List<CourseItem> getActiveCourses();
  CourseItem? getCourseById(String id);
  Future<List<CourseItem>> getCoursesBySemester(
    int termId, {
    bool includeArchived = false,
  });
  Future<void> load();

  Future<int> insertCourse({
    required int termId,
    required String code,
    required String name,
    required int credits,
    required String lecturer,
    int? colorValue,
    String? iconKey,
  });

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
  });

  /// Menyimpan (tambah/ubah) mata kuliah sekaligus menyinkronkan seluruh sesi
  /// jadwal mingguannya secara atomik dalam satu transaksi basis data.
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
  });

  Future<CourseDependentStats> getDependentStats(String id);
  Future<void> archiveCourse(String id);
  Future<void> unarchiveCourse(String id);
  Future<void> deleteCourse(String id, {bool force = false});
}

/// Implementasi persistensi mata kuliah berbasis SQLite (`sqflite`).
class SqliteCourseRepository implements CourseRepository {
  SqliteCourseRepository({
    required this.appDatabase,
    AssessmentComponentRepository? assessmentComponentRepository,
    this.eventBus,
    this.clock = const SystemClock(),
  }) : assessmentComponentRepository =
           assessmentComponentRepository ??
           SqliteAssessmentComponentRepository(
             appDatabase: appDatabase,
             clock: clock,
           );

  final AppDatabase appDatabase;
  final AssessmentComponentRepository assessmentComponentRepository;
  final AppEventBus? eventBus;
  final Clock clock;
  final List<CourseItem> _cachedCourses = [];
  int? _activeTermId;

  @override
  List<CourseItem> getActiveCourses() {
    if (_activeTermId == null) {
      return List.unmodifiable(_cachedCourses.where((c) => !c.isArchived));
    }
    return List.unmodifiable(
      _cachedCourses.where((c) => c.termId == _activeTermId && !c.isArchived),
    );
  }

  @override
  CourseItem? getCourseById(String id) {
    for (final c in _cachedCourses) {
      if (c.id == id || c.code == id) return c;
    }
    return null;
  }

  @override
  Future<void> load() async {
    final db = await appDatabase.database;
    final activeTerms = await db.query(
      DatabaseSchema.tableAcademicTerms,
      where: 'is_active = 1',
      limit: 1,
    );
    _activeTermId = activeTerms.isNotEmpty
        ? activeTerms.first['id'] as int
        : null;

    final courseRows = await db.query(
      DatabaseSchema.tableCourses,
      where: 'archived_at IS NULL',
      orderBy: 'course_code ASC',
    );
    final loaded = await _hydrateCourses(db, courseRows);

    _cachedCourses
      ..clear()
      ..addAll(loaded);
  }

  @override
  Future<List<CourseItem>> getCoursesBySemester(
    int termId, {
    bool includeArchived = false,
  }) async {
    final db = await appDatabase.database;
    final whereClause = includeArchived
        ? 'academic_term_id = ?'
        : 'academic_term_id = ? AND archived_at IS NULL';

    final courseRows = await db.query(
      DatabaseSchema.tableCourses,
      where: whereClause,
      whereArgs: [termId],
      orderBy: 'course_code ASC',
    );
    return _hydrateCourses(db, courseRows);
  }

  Future<List<CourseItem>> _hydrateCourses(
    DatabaseExecutor db,
    List<Map<String, Object?>> courseRows,
  ) async {
    final result = <CourseItem>[];

    for (final row in courseRows) {
      final courseId = row['id'] as int;

      final schedRows = await db.query(
        DatabaseSchema.tableClassSchedules,
        where: 'course_id = ?',
        whereArgs: [courseId],
        orderBy: 'weekday ASC, start_time ASC',
      );

      var room = 'Ruang Kelas';
      var scheduleLabel = 'Jadwal belum ditentukan';
      if (schedRows.isNotEmpty) {
        final first = schedRows.first;
        final weekday = first['weekday'] as int;
        final start = first['start_time'] as String;
        final end = first['end_time'] as String;
        room = (first['classroom'] as String?) ?? room;
        scheduleLabel = '${DateFormatter.fullDayName(weekday)}, $start - $end';
      }

      final compRows = await db.rawQuery(
        '''
        SELECT c.id AS comp_id, c.component_name, c.weight_percentage,
               c.is_required, c.sort_order, s.score, s.notes
        FROM ${DatabaseSchema.tableAssessmentComponents} c
        LEFT JOIN ${DatabaseSchema.tableAssessmentScores} s
          ON s.assessment_component_id = c.id
        WHERE c.course_id = ?
        ORDER BY c.sort_order ASC, c.id ASC
        ''',
        [courseId],
      );

      final components = compRows
          .map((c) {
            final scoreVal = c['score'];
            return CourseAssessmentComponent(
              id: c['comp_id'] as int,
              name: c['component_name'] as String,
              weightPercent: (c['weight_percentage'] as num).toDouble(),
              isMandatory: (c['is_required'] as int) == 1,
              score: scoreVal != null ? (scoreVal as num).toDouble() : null,
              sortOrder: (c['sort_order'] as int?) ?? 0,
              notes: (c['notes'] as String?) ?? '',
            );
          })
          .toList(growable: false);

      result.add(
        CourseItem(
          id: EntityId.fromInt(courseId),
          code: row['course_code'] as String,
          name: row['course_name'] as String,
          sks: row['credits'] as int,
          lecturer: (row['lecturer_name'] as String?) ?? '',
          room: room,
          scheduleLabel: scheduleLabel,
          assessmentComponents: components,
          termId: (row['academic_term_id'] as int?) ?? 0,
          isArchived: row['archived_at'] != null,
          colorValue: row['color_value'] as int?,
          iconKey: row['icon_key'] as String?,
        ),
      );
    }

    return result;
  }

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
    validateCourseInput(code: code, name: name, credits: credits);

    final db = await appDatabase.database;
    final now = clock.now().toUtc().toIso8601String();
    final trimmedCode = code.trim();

    final termCheck = await db.query(
      DatabaseSchema.tableAcademicTerms,
      where: 'id = ?',
      whereArgs: [termId],
      limit: 1,
    );
    if (termCheck.isEmpty) {
      throw const AppFailure(
        'Semester akademik tidak valid atau tidak ditemukan.',
        code: 'INVALID_TERM',
      );
    }

    final duplicate = await db.query(
      DatabaseSchema.tableCourses,
      where: 'academic_term_id = ? AND LOWER(course_code) = LOWER(?)',
      whereArgs: [termId, trimmedCode],
      limit: 1,
    );
    if (duplicate.isNotEmpty) {
      throw AppFailure(
        'Kode mata kuliah "$trimmedCode" sudah terdaftar pada semester ini.',
        code: 'DUPLICATE_COURSE_CODE',
      );
    }

    final id = await db.insert(DatabaseSchema.tableCourses, {
      'academic_term_id': termId,
      'course_code': trimmedCode,
      'course_name': name.trim(),
      'credits': credits,
      'lecturer_name': lecturer.trim(),
      'color_value': colorValue,
      'icon_key': iconKey,
      'created_at': now,
      'updated_at': now,
    });

    await load();
    eventBus?.emit(const CoursesChanged());
    return id;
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
    validateCourseInput(code: code, name: name, credits: credits);

    final db = await appDatabase.database;
    final now = clock.now().toUtc().toIso8601String();
    final cId = EntityId.requireInt(
      id,
      code: 'COURSE_NOT_FOUND',
      message: 'Mata kuliah tidak ditemukan.',
    );
    final trimmedCode = code.trim();

    final currentRows = await db.query(
      DatabaseSchema.tableCourses,
      where: 'id = ?',
      whereArgs: [cId],
      limit: 1,
    );
    if (currentRows.isEmpty) {
      throw const AppFailure(
        'Mata kuliah tidak ditemukan.',
        code: 'COURSE_NOT_FOUND',
      );
    }

    final targetTermId =
        termId ?? (currentRows.first['academic_term_id'] as int);

    final duplicate = await db.query(
      DatabaseSchema.tableCourses,
      where:
          'academic_term_id = ? AND LOWER(course_code) = LOWER(?) AND id != ?',
      whereArgs: [targetTermId, trimmedCode, cId],
      limit: 1,
    );
    if (duplicate.isNotEmpty) {
      throw AppFailure(
        'Kode mata kuliah "$trimmedCode" sudah terdaftar pada semester ini.',
        code: 'DUPLICATE_COURSE_CODE',
      );
    }

    final updateData = <String, Object?>{
      'course_code': trimmedCode,
      'course_name': name.trim(),
      'credits': credits,
      'lecturer_name': lecturer.trim(),
      'updated_at': now,
    };
    if (termId != null) {
      updateData['academic_term_id'] = termId;
    }
    if (updateAppearance) {
      updateData['color_value'] = colorValue;
      updateData['icon_key'] = iconKey;
    }

    await db.update(
      DatabaseSchema.tableCourses,
      updateData,
      where: 'id = ?',
      whereArgs: [cId],
    );

    await load();
    eventBus?.emit(const CoursesChanged());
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
    validateCourseInput(code: code, name: name, credits: credits);
    for (final s in schedules) {
      if (s.weekday < 1 || s.weekday > 7) {
        throw const AppFailure(
          'Hari perkuliahan tidak valid (harus 1 sampai 7).',
          code: 'INVALID_WEEKDAY',
        );
      }
      final sMin = ClassTimelineService.parseTimeToMinutes(s.startTime);
      final eMin = ClassTimelineService.parseTimeToMinutes(s.endTime);
      if (sMin >= eMin) {
        throw const AppFailure(
          'Jam selesai perkuliahan harus lebih lambat dari jam mulai.',
          code: 'INVALID_TIME_RANGE',
        );
      }
    }

    final db = await appDatabase.database;
    final now = clock.now().toUtc().toIso8601String();
    final trimmedCode = code.trim();

    final savedCourseId = await db.transaction<int>((txn) async {
      final termCheck = await txn.query(
        DatabaseSchema.tableAcademicTerms,
        where: 'id = ?',
        whereArgs: [termId],
        limit: 1,
      );
      if (termCheck.isEmpty) {
        throw const AppFailure(
          'Semester akademik tidak valid atau tidak ditemukan.',
          code: 'INVALID_TERM',
        );
      }

      late final int courseIntId;
      if (existingCourseId == null) {
        final dup = await txn.query(
          DatabaseSchema.tableCourses,
          where: 'academic_term_id = ? AND LOWER(course_code) = LOWER(?)',
          whereArgs: [termId, trimmedCode],
          limit: 1,
        );
        if (dup.isNotEmpty) {
          throw AppFailure(
            'Kode mata kuliah "$trimmedCode" sudah terdaftar pada semester ini.',
            code: 'DUPLICATE_COURSE_CODE',
          );
        }
        courseIntId = await txn.insert(DatabaseSchema.tableCourses, {
          'academic_term_id': termId,
          'course_code': trimmedCode,
          'course_name': name.trim(),
          'credits': credits,
          'lecturer_name': lecturer.trim(),
          'color_value': colorValue,
          'icon_key': iconKey,
          'created_at': now,
          'updated_at': now,
        });
      } else {
        courseIntId = EntityId.requireInt(
          existingCourseId,
          code: 'COURSE_NOT_FOUND',
          message: 'Mata kuliah tidak ditemukan.',
        );
        final dup = await txn.query(
          DatabaseSchema.tableCourses,
          where: 'academic_term_id = ? AND LOWER(course_code) = LOWER(?) AND id != ?',
          whereArgs: [termId, trimmedCode, courseIntId],
          limit: 1,
        );
        if (dup.isNotEmpty) {
          throw AppFailure(
            'Kode mata kuliah "$trimmedCode" sudah terdaftar pada semester ini.',
            code: 'DUPLICATE_COURSE_CODE',
          );
        }
        await txn.update(
          DatabaseSchema.tableCourses,
          {
            'academic_term_id': termId,
            'course_code': trimmedCode,
            'course_name': name.trim(),
            'credits': credits,
            'lecturer_name': lecturer.trim(),
            'color_value': colorValue,
            'icon_key': iconKey,
            'updated_at': now,
          },
          where: 'id = ?',
          whereArgs: [courseIntId],
        );
      }

      // Sinkronisasi sesi jadwal mingguan dalam transaksi yang sama
      final existingRows = await txn.query(
        DatabaseSchema.tableClassSchedules,
        columns: ['id'],
        where: 'course_id = ?',
        whereArgs: [courseIntId],
      );
      final existingIds = existingRows.map((r) => r['id'] as int).toSet();
      final keptIds = <int>{};

      for (final draft in schedules) {
        final roomText = draft.room.trim().isEmpty
            ? 'Ruang Kelas'
            : draft.room.trim();
        final existingId = draft.existingScheduleId;
        if (existingId != null && existingIds.contains(existingId)) {
          keptIds.add(existingId);
          await txn.update(
            DatabaseSchema.tableClassSchedules,
            {
              'weekday': draft.weekday,
              'start_time': draft.startTime.trim(),
              'end_time': draft.endTime.trim(),
              'classroom': roomText,
              'session_type': draft.sessionType.dbValue,
              'updated_at': now,
            },
            where: 'id = ?',
            whereArgs: [existingId],
          );
        } else {
          final insertedId = await txn.insert(
            DatabaseSchema.tableClassSchedules,
            {
              'course_id': courseIntId,
              'weekday': draft.weekday,
              'start_time': draft.startTime.trim(),
              'end_time': draft.endTime.trim(),
              'classroom': roomText,
              'session_type': draft.sessionType.dbValue,
              'created_at': now,
              'updated_at': now,
            },
          );
          keptIds.add(insertedId);
        }
      }

      for (final oldId in existingIds.difference(keptIds)) {
        await txn.delete(
          DatabaseSchema.tableClassSchedules,
          where: 'id = ?',
          whereArgs: [oldId],
        );
      }

      return courseIntId;
    });

    await load();
    eventBus?.emit(const CoursesChanged());
    eventBus?.emit(const SchedulesChanged());
    return savedCourseId;
  }

  @override
  Future<void> archiveCourse(String id) async {
    final db = await appDatabase.database;
    final now = clock.now().toUtc().toIso8601String();
    final cId = EntityId.requireInt(
      id,
      code: 'COURSE_NOT_FOUND',
      message: 'Mata kuliah tidak ditemukan.',
    );

    await db.update(
      DatabaseSchema.tableCourses,
      {'archived_at': now, 'updated_at': now},
      where: 'id = ?',
      whereArgs: [cId],
    );
    await load();
    eventBus?.emit(const CoursesChanged());
  }

  @override
  Future<void> unarchiveCourse(String id) async {
    final db = await appDatabase.database;
    final now = clock.now().toUtc().toIso8601String();
    final cId = EntityId.requireInt(
      id,
      code: 'COURSE_NOT_FOUND',
      message: 'Mata kuliah tidak ditemukan.',
    );

    await db.update(
      DatabaseSchema.tableCourses,
      {'archived_at': null, 'updated_at': now},
      where: 'id = ?',
      whereArgs: [cId],
    );
    await load();
    eventBus?.emit(const CoursesChanged());
  }

  @override
  Future<CourseDependentStats> getDependentStats(String id) async {
    final db = await appDatabase.database;
    final cId = EntityId.requireInt(
      id,
      code: 'COURSE_NOT_FOUND',
      message: 'Mata kuliah tidak ditemukan.',
    );

    final courseRow = await db.rawQuery(
      '''
      SELECT c.id, t.is_active
      FROM ${DatabaseSchema.tableCourses} c
      JOIN ${DatabaseSchema.tableAcademicTerms} t ON t.id = c.academic_term_id
      WHERE c.id = ?
      ''',
      [cId],
    );
    final isTermActive = courseRow.isNotEmpty
        ? (courseRow.first['is_active'] as int) == 1
        : true;

    final schedCount =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM ${DatabaseSchema.tableClassSchedules} WHERE course_id = ?',
            [cId],
          ),
        ) ??
        0;
    final assignCount =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM ${DatabaseSchema.tableAssignments} WHERE course_id = ?',
            [cId],
          ),
        ) ??
        0;
    final compCount =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM ${DatabaseSchema.tableAssessmentComponents} WHERE course_id = ?',
            [cId],
          ),
        ) ??
        0;
    final scoreCount =
        Sqflite.firstIntValue(
          await db.rawQuery(
            '''
            SELECT COUNT(*) FROM ${DatabaseSchema.tableAssessmentScores}
            WHERE assessment_component_id IN (
              SELECT id FROM ${DatabaseSchema.tableAssessmentComponents}
              WHERE course_id = ?
            )
            ''',
            [cId],
          ),
        ) ??
        0;

    return CourseDependentStats(
      scheduleCount: schedCount,
      assignmentCount: assignCount,
      componentCount: compCount,
      scoreCount: scoreCount,
      isTermActive: isTermActive,
    );
  }

  @override
  Future<void> deleteCourse(String id, {bool force = false}) async {
    final stats = await getDependentStats(id);
    if (stats.hasAcademicHistory && !force) {
      throw const AppFailure(
        'Mata kuliah memiliki riwayat penilaian akademik. Disarankan untuk mengarsipkan mata kuliah daripada menghapus permanen.',
        code: 'COURSE_HAS_ACADEMIC_HISTORY',
      );
    }

    final cId = EntityId.requireInt(
      id,
      code: 'COURSE_NOT_FOUND',
      message: 'Mata kuliah tidak ditemukan.',
    );
    final now = clock.now().toUtc().toIso8601String();

    // Skema v2: tugas terkait diubah menjadi tugas pribadi (course_id = NULL)
    // selaras dengan ON DELETE SET NULL agar riwayat tugas pengguna tidak hilang.
    await appDatabase.transaction((txn) async {
      await txn.rawDelete(
        '''
        DELETE FROM ${DatabaseSchema.tableAssessmentScores}
        WHERE assessment_component_id IN (
          SELECT id FROM ${DatabaseSchema.tableAssessmentComponents}
          WHERE course_id = ?
        )
        ''',
        [cId],
      );
      await txn.delete(
        DatabaseSchema.tableAssessmentComponents,
        where: 'course_id = ?',
        whereArgs: [cId],
      );
      await txn.update(
        DatabaseSchema.tableAssignments,
        {'course_id': null, 'updated_at': now},
        where: 'course_id = ?',
        whereArgs: [cId],
      );
      await txn.delete(
        DatabaseSchema.tableClassSchedules,
        where: 'course_id = ?',
        whereArgs: [cId],
      );
      await txn.delete(
        DatabaseSchema.tableCourses,
        where: 'id = ?',
        whereArgs: [cId],
      );
    });

    await load();
    eventBus?.emit(const CoursesChanged());
    eventBus?.emit(const SchedulesChanged());
    eventBus?.emit(const TasksChanged());
  }

  // --- Delegasi Komponen Penilaian & Skor ke AssessmentComponentRepository ---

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
    final id = await assessmentComponentRepository.addAssessmentComponent(
      courseId: courseId,
      name: name,
      weightPercent: weightPercent,
      isRequired: isRequired,
      sortOrder: sortOrder,
      initialScore: initialScore,
      validateTotalWeight: validateTotalWeight,
    );
    await load();
    eventBus?.emit(const CoursesChanged());
    return id;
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
    await assessmentComponentRepository.updateAssessmentComponent(
      componentId: componentId,
      name: name,
      weightPercent: weightPercent,
      isRequired: isRequired,
      sortOrder: sortOrder,
      validateTotalWeight: validateTotalWeight,
    );
    await load();
    eventBus?.emit(const CoursesChanged());
  }

  @override
  Future<void> recordAssessmentScore({
    required int componentId,
    required double score,
    String notes = '',
  }) async {
    await assessmentComponentRepository.recordAssessmentScore(
      componentId: componentId,
      score: score,
      notes: notes,
    );
    await load();
    eventBus?.emit(const CoursesChanged());
  }

  @override
  Future<void> deleteAssessmentScore(int componentId) async {
    await assessmentComponentRepository.deleteAssessmentScore(componentId);
    await load();
    eventBus?.emit(const CoursesChanged());
  }

  @override
  Future<void> deleteAssessmentComponent(int componentId) async {
    await assessmentComponentRepository.deleteAssessmentComponent(componentId);
    await load();
    eventBus?.emit(const CoursesChanged());
  }

  static void validateCourseInput({
    required String code,
    required String name,
    required int credits,
  }) {
    if (code.trim().isEmpty) {
      throw const AppFailure(
        'Kode mata kuliah tidak boleh kosong.',
        code: 'INVALID_COURSE_CODE',
      );
    }
    if (name.trim().isEmpty) {
      throw const AppFailure(
        'Nama mata kuliah tidak boleh kosong.',
        code: 'INVALID_COURSE_NAME',
      );
    }
    if (credits <= 0) {
      throw const AppFailure(
        'SKS harus berupa bilangan bulat positif (minimal 1 SKS).',
        code: 'INVALID_CREDITS',
      );
    }
  }
}
