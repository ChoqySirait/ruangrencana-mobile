import 'package:ruangrencana/core/database/app_database.dart';
import 'package:ruangrencana/core/database/database_schema.dart';
import 'package:ruangrencana/core/errors/app_failure.dart';
import 'package:ruangrencana/core/events/app_event_bus.dart';
import 'package:ruangrencana/core/utils/academic_calculator.dart';
import 'package:ruangrencana/core/utils/clock.dart';
import 'package:ruangrencana/core/utils/entity_id.dart';

/// Kontrak akses dan manipulasi komponen penilaian serta skor nilai mata kuliah.
abstract class AssessmentComponentRepository {
  Future<int> addAssessmentComponent({
    required String courseId,
    required String name,
    required double weightPercent,
    bool isRequired = true,
    int sortOrder = 0,
    double? initialScore,
    bool validateTotalWeight = false,
  });

  Future<void> updateAssessmentComponent({
    required int componentId,
    required String name,
    required double weightPercent,
    bool isRequired = true,
    int sortOrder = 0,
    bool validateTotalWeight = false,
  });

  Future<void> deleteAssessmentComponent(int componentId);

  Future<void> recordAssessmentScore({
    required int componentId,
    required double score,
    String notes = '',
  });

  Future<void> deleteAssessmentScore(int componentId);
}

/// Implementasi SQLite untuk komponen penilaian dan skornya.
class SqliteAssessmentComponentRepository
    implements AssessmentComponentRepository {
  SqliteAssessmentComponentRepository({
    required this.appDatabase,
    this.eventBus,
    this.clock = const SystemClock(),
  });

  final AppDatabase appDatabase;
  final AppEventBus? eventBus;
  final Clock clock;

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
    _validateComponentInput(
      name: name,
      weightPercent: weightPercent,
      initialScore: initialScore,
    );

    final db = await appDatabase.database;
    final now = clock.now().toUtc().toIso8601String();
    final cId = EntityId.requireInt(
      courseId,
      code: 'COURSE_NOT_FOUND',
      message: 'Mata kuliah tidak ditemukan.',
    );

    if (validateTotalWeight) {
      final weightRow = await db.rawQuery(
        '''
        SELECT COALESCE(SUM(weight_percentage), 0) AS total_weight
        FROM ${DatabaseSchema.tableAssessmentComponents}
        WHERE course_id = ?
        ''',
        [cId],
      );
      final currentTotal =
          (weightRow.first['total_weight'] as num?)?.toDouble() ?? 0.0;
      if (currentTotal + weightPercent > 100.001) {
        throw AppFailure(
          'Total bobot penilaian tidak boleh melebihi 100%. Saat ini sudah terisi ${currentTotal.toStringAsFixed(1)}%.',
          code: 'EXCEEDS_MAX_WEIGHT',
        );
      }
    }

    final compId = await db.transaction<int>((txn) async {
      final id = await txn.insert(DatabaseSchema.tableAssessmentComponents, {
        'course_id': cId,
        'component_name': name.trim(),
        'weight_percentage': weightPercent,
        'is_required': isRequired ? 1 : 0,
        'sort_order': sortOrder,
        'created_at': now,
        'updated_at': now,
      });

      if (initialScore != null) {
        await txn.insert(DatabaseSchema.tableAssessmentScores, {
          'assessment_component_id': id,
          'score': AcademicCalculator.normalizeScore(initialScore),
          'graded_at': now,
          'notes': '',
        });
      }

      return id;
    });
    eventBus?.emit(const CoursesChanged());
    return compId;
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
    _validateComponentInput(name: name, weightPercent: weightPercent);

    final db = await appDatabase.database;
    final now = clock.now().toUtc().toIso8601String();

    final compRow = await db.query(
      DatabaseSchema.tableAssessmentComponents,
      where: 'id = ?',
      whereArgs: [componentId],
      limit: 1,
    );
    if (compRow.isEmpty) {
      throw const AppFailure(
        'Komponen penilaian tidak ditemukan.',
        code: 'COMPONENT_NOT_FOUND',
      );
    }

    final courseId = compRow.first['course_id'] as int;

    if (validateTotalWeight) {
      final weightRow = await db.rawQuery(
        '''
        SELECT COALESCE(SUM(weight_percentage), 0) AS total_weight
        FROM ${DatabaseSchema.tableAssessmentComponents}
        WHERE course_id = ? AND id != ?
        ''',
        [courseId, componentId],
      );
      final otherTotal =
          (weightRow.first['total_weight'] as num?)?.toDouble() ?? 0.0;
      if (otherTotal + weightPercent > 100.001) {
        throw AppFailure(
          'Total bobot penilaian tidak boleh melebihi 100%. Bobot komponen lain sudah ${otherTotal.toStringAsFixed(1)}%.',
          code: 'EXCEEDS_MAX_WEIGHT',
        );
      }
    }

    await db.update(
      DatabaseSchema.tableAssessmentComponents,
      {
        'component_name': name.trim(),
        'weight_percentage': weightPercent,
        'is_required': isRequired ? 1 : 0,
        'sort_order': sortOrder,
        'updated_at': now,
      },
      where: 'id = ?',
      whereArgs: [componentId],
    );
    eventBus?.emit(const CoursesChanged());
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

    final db = await appDatabase.database;
    final now = clock.now().toUtc().toIso8601String();
    final normalizedScore = AcademicCalculator.normalizeScore(score);

    await db.transaction((txn) async {
      final existing = await txn.query(
        DatabaseSchema.tableAssessmentScores,
        where: 'assessment_component_id = ?',
        whereArgs: [componentId],
        limit: 1,
      );

      if (existing.isNotEmpty) {
        await txn.update(
          DatabaseSchema.tableAssessmentScores,
          {'score': normalizedScore, 'graded_at': now, 'notes': notes},
          where: 'id = ?',
          whereArgs: [existing.first['id']],
        );
      } else {
        await txn.insert(DatabaseSchema.tableAssessmentScores, {
          'assessment_component_id': componentId,
          'score': normalizedScore,
          'graded_at': now,
          'notes': notes,
        });
      }
    });
    eventBus?.emit(const CoursesChanged());
  }

  @override
  Future<void> deleteAssessmentScore(int componentId) async {
    final db = await appDatabase.database;
    await db.delete(
      DatabaseSchema.tableAssessmentScores,
      where: 'assessment_component_id = ?',
      whereArgs: [componentId],
    );
    eventBus?.emit(const CoursesChanged());
  }

  @override
  Future<void> deleteAssessmentComponent(int componentId) async {
    await appDatabase.transaction((txn) async {
      await txn.delete(
        DatabaseSchema.tableAssessmentScores,
        where: 'assessment_component_id = ?',
        whereArgs: [componentId],
      );
      await txn.delete(
        DatabaseSchema.tableAssessmentComponents,
        where: 'id = ?',
        whereArgs: [componentId],
      );
    });
    eventBus?.emit(const CoursesChanged());
  }

  static void _validateComponentInput({
    required String name,
    required double weightPercent,
    double? initialScore,
  }) {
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
  }
}
