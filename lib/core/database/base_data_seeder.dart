import 'package:sqflite/sqflite.dart';

import 'database_schema.dart';

/// Seeder data referensi wajib non-pribadi yang selalu dibutuhkan oleh aplikasi
/// (baik pada instalasi bersih maupun pasca-migrasi/reset data contoh):
/// 1. Satu profil skala konversi nilai default.
/// 2. Tujuh kategori tugas sistem default.
abstract final class BaseDataSeeder {
  static const List<({String name, String iconKey})> defaultTaskCategories = [
    (name: 'Tugas', iconKey: 'assignment'),
    (name: 'Kuis', iconKey: 'quiz'),
    (name: 'Praktikum', iconKey: 'science'),
    (name: 'Proyek', iconKey: 'folder'),
    (name: 'Ujian', iconKey: 'school'),
    (name: 'Organisasi', iconKey: 'groups'),
    (name: 'Pribadi', iconKey: 'person'),
  ];

  static const List<({double min, double max, String letter, double point})>
  defaultGradingRanges = [
    (min: 85.0, max: 100.0, letter: 'A', point: 4.00),
    (min: 80.0, max: 84.99, letter: 'A-', point: 3.70),
    (min: 75.0, max: 79.99, letter: 'B+', point: 3.30),
    (min: 70.0, max: 74.99, letter: 'B', point: 3.00),
    (min: 65.0, max: 69.99, letter: 'B-', point: 2.70),
    (min: 60.0, max: 64.99, letter: 'C+', point: 2.30),
    (min: 55.0, max: 59.99, letter: 'C', point: 2.00),
    (min: 45.0, max: 54.99, letter: 'D', point: 1.00),
    (min: 0.0, max: 44.99, letter: 'E', point: 0.00),
  ];

  /// Menjamin seluruh data referensi wajib tersedia secara idempotent.
  static Future<void> ensureBaseData(
    DatabaseExecutor db, {
    DateTime? now,
  }) async {
    await ensureDefaultGradingScale(db, now: now);
    await ensureDefaultTaskCategories(db, now: now);
  }

  /// Menjamin minimal satu skala konversi nilai default tersedia.
  static Future<int> ensureDefaultGradingScale(
    DatabaseExecutor db, {
    DateTime? now,
  }) async {
    final existing = await db.query(
      DatabaseSchema.tableGradingScales,
      columns: ['id'],
      orderBy: 'is_default DESC, id ASC',
      limit: 1,
    );
    if (existing.isNotEmpty) {
      return existing.first['id'] as int;
    }

    final timestamp = (now ?? DateTime.now()).toUtc().toIso8601String();
    final scaleId = await db.insert(DatabaseSchema.tableGradingScales, {
      'scale_name': 'Skala 4.00 Standar (Dapat Dikonfigurasi)',
      'is_default': 1,
      'created_at': timestamp,
      'updated_at': timestamp,
    });

    for (final range in defaultGradingRanges) {
      await db.insert(DatabaseSchema.tableGradingScaleRanges, {
        'grading_scale_id': scaleId,
        'minimum_score': range.min,
        'maximum_score': range.max,
        'letter_grade': range.letter,
        'grade_point': range.point,
      });
    }
    return scaleId;
  }

  /// Menjamin tujuh kategori tugas sistem default tersedia secara idempotent.
  static Future<void> ensureDefaultTaskCategories(
    DatabaseExecutor db, {
    DateTime? now,
  }) async {
    final timestamp = (now ?? DateTime.now()).toUtc().toIso8601String();
    for (var i = 0; i < defaultTaskCategories.length; i++) {
      final category = defaultTaskCategories[i];
      await db.insert(DatabaseSchema.tableTaskCategories, {
        'name': category.name,
        'color_value': null,
        'icon_key': category.iconKey,
        'sort_order': i,
        'is_system': 1,
        'created_at': timestamp,
        'updated_at': timestamp,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
  }
}
