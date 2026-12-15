import 'package:sqflite/sqflite.dart';

import '../../errors/app_failure.dart';
import '../base_data_seeder.dart';
import '../database_migrations.dart';
import '../database_schema.dart';

/// Migrasi skema SQLite dari versi 1 ke versi 2.
///
/// Perubahan yang diterapkan pada data pengguna v1 secara aman:
/// - Menambahkan kolom warna & ikon pada `courses`.
/// - Menambahkan `nickname`, `email`, dan `avatar_color` pada `student_profiles`,
///   memindahkan `email` dari `app_preferences` lalu menghapus kunci lama.
/// - Menambahkan `session_type` pada `class_schedules`.
/// - Membuat tabel `task_categories` dan men-seed kategori default.
/// - Melakukan table rebuild pada `assignments` agar `course_id` dan `due_at`
///   nullable, `status` dipetakan ke `open|completed`, serta menormalisasi
///   stempel waktu ke ISO-8601 UTC.
/// - Membuat tabel `assignment_subtasks`, `assignment_reminders`, dan
///   `academic_events` beserta seluruh indeks baru.
/// - Memverifikasi `PRAGMA foreign_key_check` kosong.
class MigrationV1ToV2 extends DatabaseMigration {
  const MigrationV1ToV2();

  @override
  int get fromVersion => 1;

  @override
  int get toVersion => 2;

  @override
  Future<void> migrate(DatabaseExecutor db) async {
    // 1. Tambah kolom warna & ikon pada courses
    await db.execute(
      'ALTER TABLE ${DatabaseSchema.tableCourses} ADD COLUMN color_value INTEGER;',
    );
    await db.execute(
      'ALTER TABLE ${DatabaseSchema.tableCourses} ADD COLUMN icon_key TEXT;',
    );

    // 2. Tambah nickname, email, avatar_color pada student_profiles & migrasikan email
    await db.execute(
      "ALTER TABLE ${DatabaseSchema.tableStudentProfiles} ADD COLUMN nickname TEXT NOT NULL DEFAULT '';",
    );
    await db.execute(
      "ALTER TABLE ${DatabaseSchema.tableStudentProfiles} ADD COLUMN email TEXT NOT NULL DEFAULT '';",
    );
    await db.execute(
      'ALTER TABLE ${DatabaseSchema.tableStudentProfiles} ADD COLUMN avatar_color INTEGER;',
    );

    final emailRows = await db.query(
      DatabaseSchema.tableAppPreferences,
      columns: ['preference_value'],
      where: 'preference_key = ?',
      whereArgs: ['email'],
      limit: 1,
    );
    if (emailRows.isNotEmpty) {
      final legacyEmail = (emailRows.first['preference_value'] as String? ?? '')
          .trim();
      if (legacyEmail.isNotEmpty) {
        await db.update(DatabaseSchema.tableStudentProfiles, {
          'email': legacyEmail,
        });
      }
      await db.delete(
        DatabaseSchema.tableAppPreferences,
        where: 'preference_key = ?',
        whereArgs: ['email'],
      );
    }

    // 3. Tambah session_type pada class_schedules
    await db.execute(
      "ALTER TABLE ${DatabaseSchema.tableClassSchedules} ADD COLUMN session_type TEXT NOT NULL DEFAULT 'lecture' CHECK (session_type IN ('lecture', 'lab', 'tutorial', 'other'));",
    );

    // 4. Buat tabel task_categories + indeks + seed kategori default
    await db.execute(DatabaseSchema.createTableTaskCategories);
    await db.execute(
      'CREATE INDEX idx_task_categories_sort_order ON ${DatabaseSchema.tableTaskCategories}(sort_order);',
    );
    await BaseDataSeeder.ensureDefaultTaskCategories(db);

    // 5. Rebuild tabel assignments (course_id & due_at nullable, status open|completed)
    await _rebuildAssignmentsTable(db);

    // 6. Buat tabel baru pasca-rename assignments agar FK menunjuk tabel final
    await db.execute(DatabaseSchema.createTableAssignmentSubtasks);
    await db.execute(DatabaseSchema.createTableAssignmentReminders);
    await db.execute(DatabaseSchema.createTableAcademicEvents);

    await db.execute(
      'CREATE INDEX idx_assignment_subtasks_assignment ON ${DatabaseSchema.tableAssignmentSubtasks}(assignment_id);',
    );
    await db.execute(
      'CREATE INDEX idx_assignment_reminders_assignment ON ${DatabaseSchema.tableAssignmentReminders}(assignment_id);',
    );
    await db.execute(
      'CREATE INDEX idx_academic_events_term ON ${DatabaseSchema.tableAcademicEvents}(academic_term_id);',
    );
    await db.execute(
      'CREATE INDEX idx_academic_events_dates ON ${DatabaseSchema.tableAcademicEvents}(start_date, end_date);',
    );

    // 7. Pastikan data dasar wajib (skala default) tetap ada
    await BaseDataSeeder.ensureDefaultGradingScale(db);

    // 8. Verifikasi integritas referensial pasca-migrasi
    final fkViolations = await db.rawQuery('PRAGMA foreign_key_check;');
    if (fkViolations.isNotEmpty) {
      throw AppFailure(
        'Pemeriksaan foreign key gagal setelah migrasi v1 ke v2 (${fkViolations.length} pelanggaran).',
        code: 'DB_FOREIGN_KEY_VIOLATION',
      );
    }
  }

  Future<void> _rebuildAssignmentsTable(DatabaseExecutor db) async {
    const tempTable = 'assignments_v2';

    await db.execute('''
      CREATE TABLE $tempTable (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        course_id INTEGER NULL REFERENCES ${DatabaseSchema.tableCourses}(id) ON DELETE SET NULL,
        category_id INTEGER NULL REFERENCES ${DatabaseSchema.tableTaskCategories}(id) ON DELETE SET NULL,
        title TEXT NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        due_at TEXT NULL,
        priority TEXT NOT NULL CHECK (priority IN ('low', 'medium', 'high')),
        status TEXT NOT NULL CHECK (status IN ('open', 'completed')),
        completed_at TEXT NULL,
        recurrence_rule TEXT NULL,
        recurrence_parent_id INTEGER NULL REFERENCES ${DatabaseSchema.tableAssignments}(id) ON DELETE SET NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      );
    ''');

    final existingRows = await db.query(
      DatabaseSchema.tableAssignments,
      orderBy: 'id ASC',
    );

    for (final row in existingRows) {
      final legacyStatus = row['status'] as String? ?? 'upcoming';
      final normalizedStatus = legacyStatus == 'completed'
          ? 'completed'
          : 'open';

      await db.insert(tempTable, {
        'id': row['id'],
        'course_id': row['course_id'],
        'category_id': null,
        'title': row['title'],
        'description': row['description'] ?? '',
        'due_at': _normalizeIsoUtc(row['due_at'] as String?),
        'priority': row['priority'],
        'status': normalizedStatus,
        'completed_at': _normalizeIsoUtc(row['completed_at'] as String?),
        'recurrence_rule': null,
        'recurrence_parent_id': null,
        'created_at':
            _normalizeIsoUtc(row['created_at'] as String?) ??
            DateTime.now().toUtc().toIso8601String(),
        'updated_at':
            _normalizeIsoUtc(row['updated_at'] as String?) ??
            DateTime.now().toUtc().toIso8601String(),
      });
    }

    await db.execute('DROP TABLE ${DatabaseSchema.tableAssignments};');
    await db.execute(
      'ALTER TABLE $tempTable RENAME TO ${DatabaseSchema.tableAssignments};',
    );

    for (final indexSql in DatabaseSchema.createAssignmentIndexes) {
      await db.execute(indexSql);
    }
  }

  /// Menormalisasi string ISO-8601 lama (yang mungkin belum memakai suffix UTC)
  /// menjadi format ISO-8601 UTC yang konsisten.
  String? _normalizeIsoUtc(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final parsed = DateTime.tryParse(raw.trim());
    if (parsed == null) return raw;
    return parsed.toUtc().toIso8601String();
  }
}
