import '../../../../../core/database/app_database.dart';
import '../../../../../core/database/database_schema.dart';
import '../../../../../core/errors/app_failure.dart';
import '../../../../../core/events/app_event_bus.dart';
import '../../../../../core/utils/academic_calculator.dart';
import '../../../../../core/utils/clock.dart';
import '../models/grading_scale_item.dart';

export 'in_memory_grading_scale_repository.dart';

/// Kontrak akses dan manipulasi data profil skala konversi nilai.
abstract class GradingScaleRepository {
  List<GradingScaleItem> getAllGradingScales();
  GradingScaleItem? getGradingScaleById(int id);
  GradingScaleItem? getDefaultGradingScale();
  Future<void> load();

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

/// Implementasi SQLite untuk manajemen profil skala konversi nilai.
class SqliteGradingScaleRepository implements GradingScaleRepository {
  SqliteGradingScaleRepository({
    required this.appDatabase,
    this.eventBus,
    this.clock = const SystemClock(),
  });

  final AppDatabase appDatabase;
  final AppEventBus? eventBus;
  final Clock clock;
  final List<GradingScaleItem> _cachedScales = [];

  @override
  List<GradingScaleItem> getAllGradingScales() =>
      List.unmodifiable(_cachedScales);

  @override
  GradingScaleItem? getGradingScaleById(int id) {
    for (final s in _cachedScales) {
      if (s.id == id) return s;
    }
    return null;
  }

  @override
  GradingScaleItem? getDefaultGradingScale() {
    for (final s in _cachedScales) {
      if (s.isDefault) return s;
    }
    return _cachedScales.firstOrNull;
  }

  @override
  Future<void> load() async {
    final db = await appDatabase.database;
    final loadedScales = <GradingScaleItem>[];
    final scaleRows = await db.query(
      DatabaseSchema.tableGradingScales,
      orderBy: 'is_default DESC, scale_name ASC',
    );

    for (final sRow in scaleRows) {
      final sId = sRow['id'] as int;
      final rangeRows = await db.query(
        DatabaseSchema.tableGradingScaleRanges,
        where: 'grading_scale_id = ?',
        whereArgs: [sId],
        orderBy: 'minimum_score DESC',
      );

      final ranges = rangeRows
          .map(
            (r) => GradingScaleRangeItem(
              id: r['id'] as int,
              gradingScaleId: r['grading_scale_id'] as int,
              minimumScore: (r['minimum_score'] as num).toDouble(),
              maximumScore: (r['maximum_score'] as num).toDouble(),
              letterGrade: r['letter_grade'] as String,
              gradePoint: (r['grade_point'] as num).toDouble(),
            ),
          )
          .toList(growable: false);

      final countRow = await db.rawQuery(
        'SELECT COUNT(*) AS count FROM ${DatabaseSchema.tableAcademicTerms} WHERE grading_scale_id = ?',
        [sId],
      );
      final usage = (countRow.first['count'] as int?) ?? 0;

      loadedScales.add(
        GradingScaleItem(
          id: sId,
          name: sRow['scale_name'] as String,
          isDefault: (sRow['is_default'] as int) == 1,
          ranges: ranges,
          usageCount: usage,
          createdAt: DateTime.parse(sRow['created_at'] as String),
          updatedAt: DateTime.parse(sRow['updated_at'] as String),
        ),
      );
    }

    _cachedScales
      ..clear()
      ..addAll(loadedScales);
  }

  @override
  Future<int> createGradingScale({
    required String name,
    bool isDefault = false,
    List<GradeScaleRule>? initialRanges,
  }) async {
    if (name.trim().isEmpty) {
      throw const AppFailure(
        'Nama profil skala nilai tidak boleh kosong.',
        code: 'INVALID_SCALE_NAME',
      );
    }

    if (initialRanges != null && initialRanges.isNotEmpty) {
      final valResult = AcademicCalculator.validateGradingScale(initialRanges);
      if (!valResult.isValid) {
        throw AppFailure(valResult.errors.first, code: 'INVALID_GRADING_SCALE');
      }
    }

    final db = await appDatabase.database;
    final now = clock.now().toUtc().toIso8601String();

    final newId = await db.transaction<int>((txn) async {
      if (isDefault) {
        await txn.update(DatabaseSchema.tableGradingScales, {
          'is_default': 0,
          'updated_at': now,
        });
      }

      final id = await txn.insert(DatabaseSchema.tableGradingScales, {
        'scale_name': name.trim(),
        'is_default': isDefault ? 1 : 0,
        'created_at': now,
        'updated_at': now,
      });

      if (initialRanges != null) {
        for (final r in initialRanges) {
          await txn.insert(DatabaseSchema.tableGradingScaleRanges, {
            'grading_scale_id': id,
            'minimum_score': r.minScore,
            'maximum_score': r.maxScore,
            'letter_grade': r.letter.trim(),
            'grade_point': r.gradePoint,
          });
        }
      }

      return id;
    });

    await load();
    eventBus?.emit(const GradingScaleChanged());
    return newId;
  }

  @override
  Future<void> updateGradingScale({
    required int id,
    required String name,
    bool isDefault = false,
    List<GradeScaleRule>? ranges,
  }) async {
    if (name.trim().isEmpty) {
      throw const AppFailure(
        'Nama profil skala nilai tidak boleh kosong.',
        code: 'INVALID_SCALE_NAME',
      );
    }

    if (ranges != null) {
      final valResult = AcademicCalculator.validateGradingScale(ranges);
      if (!valResult.isValid) {
        throw AppFailure(valResult.errors.first, code: 'INVALID_GRADING_SCALE');
      }
    }

    final db = await appDatabase.database;
    final now = clock.now().toUtc().toIso8601String();

    await db.transaction((txn) async {
      if (isDefault) {
        await txn.update(DatabaseSchema.tableGradingScales, {
          'is_default': 0,
          'updated_at': now,
        });
      }

      await txn.update(
        DatabaseSchema.tableGradingScales,
        {
          'scale_name': name.trim(),
          'is_default': isDefault ? 1 : 0,
          'updated_at': now,
        },
        where: 'id = ?',
        whereArgs: [id],
      );

      if (ranges != null) {
        await txn.delete(
          DatabaseSchema.tableGradingScaleRanges,
          where: 'grading_scale_id = ?',
          whereArgs: [id],
        );
        for (final r in ranges) {
          await txn.insert(DatabaseSchema.tableGradingScaleRanges, {
            'grading_scale_id': id,
            'minimum_score': r.minScore,
            'maximum_score': r.maxScore,
            'letter_grade': r.letter.trim(),
            'grade_point': r.gradePoint,
          });
        }
      }
    });

    await load();
    eventBus?.emit(const GradingScaleChanged());
  }

  @override
  Future<void> setDefaultGradingScale(int id) async {
    final scale = getGradingScaleById(id);
    if (scale == null) {
      throw const AppFailure(
        'Skala nilai tidak ditemukan.',
        code: 'SCALE_NOT_FOUND',
      );
    }

    final db = await appDatabase.database;
    final now = clock.now().toUtc().toIso8601String();

    await db.transaction((txn) async {
      await txn.update(DatabaseSchema.tableGradingScales, {
        'is_default': 0,
        'updated_at': now,
      });
      await txn.update(
        DatabaseSchema.tableGradingScales,
        {'is_default': 1, 'updated_at': now},
        where: 'id = ?',
        whereArgs: [id],
      );
    });

    await load();
    eventBus?.emit(const GradingScaleChanged());
  }

  @override
  Future<void> deleteGradingScale(int id) async {
    final scale = getGradingScaleById(id);
    if (scale == null) {
      throw const AppFailure(
        'Skala nilai tidak ditemukan.',
        code: 'SCALE_NOT_FOUND',
      );
    }

    if (scale.isDefault) {
      throw const AppFailure(
        'Skala nilai bawaan (default) tidak dapat dihapus. Silakan tentukan skala lain sebagai default terlebih dahulu.',
        code: 'CANNOT_DELETE_DEFAULT',
      );
    }

    final db = await appDatabase.database;
    final countRow = await db.rawQuery(
      'SELECT COUNT(*) AS count FROM ${DatabaseSchema.tableAcademicTerms} WHERE grading_scale_id = ?',
      [id],
    );
    final count = (countRow.first['count'] as int?) ?? 0;
    if (count > 0) {
      throw AppFailure(
        'Skala nilai ini sedang digunakan oleh $count semester akademik dan tidak dapat dihapus.',
        code: 'SCALE_IN_USE',
      );
    }

    await db.delete(
      DatabaseSchema.tableGradingScales,
      where: 'id = ?',
      whereArgs: [id],
    );

    await load();
    eventBus?.emit(const GradingScaleChanged());
  }

  @override
  Future<int> duplicateGradingScale({
    required int sourceScaleId,
    required String newName,
  }) async {
    final source = getGradingScaleById(sourceScaleId);
    if (source == null) {
      throw const AppFailure(
        'Skala sumber tidak ditemukan.',
        code: 'SCALE_NOT_FOUND',
      );
    }

    return createGradingScale(
      name: newName,
      isDefault: false,
      initialRanges: source.rules,
    );
  }

  @override
  Future<void> setGradingScaleRanges({
    required int scaleId,
    required List<GradeScaleRule> rules,
  }) async {
    final valResult = AcademicCalculator.validateGradingScale(rules);
    if (!valResult.isValid) {
      throw AppFailure(valResult.errors.first, code: 'INVALID_GRADING_SCALE');
    }

    final db = await appDatabase.database;
    final now = clock.now().toUtc().toIso8601String();

    await db.transaction((txn) async {
      await txn.delete(
        DatabaseSchema.tableGradingScaleRanges,
        where: 'grading_scale_id = ?',
        whereArgs: [scaleId],
      );

      for (final r in rules) {
        await txn.insert(DatabaseSchema.tableGradingScaleRanges, {
          'grading_scale_id': scaleId,
          'minimum_score': r.minScore,
          'maximum_score': r.maxScore,
          'letter_grade': r.letter.trim(),
          'grade_point': r.gradePoint,
        });
      }

      await txn.update(
        DatabaseSchema.tableGradingScales,
        {'updated_at': now},
        where: 'id = ?',
        whereArgs: [scaleId],
      );
    });

    await load();
    eventBus?.emit(const GradingScaleChanged());
  }

  @override
  Future<int> addGradingScaleRange({
    required int scaleId,
    required double minScore,
    required double maxScore,
    required String letter,
    required double gradePoint,
  }) async {
    final db = await appDatabase.database;
    final id = await db.insert(DatabaseSchema.tableGradingScaleRanges, {
      'grading_scale_id': scaleId,
      'minimum_score': minScore,
      'maximum_score': maxScore,
      'letter_grade': letter.trim(),
      'grade_point': gradePoint,
    });

    await load();
    eventBus?.emit(const GradingScaleChanged());
    return id;
  }

  @override
  Future<void> deleteGradingScaleRange(int rangeId) async {
    final db = await appDatabase.database;
    await db.delete(
      DatabaseSchema.tableGradingScaleRanges,
      where: 'id = ?',
      whereArgs: [rangeId],
    );

    await load();
    eventBus?.emit(const GradingScaleChanged());
  }
}
