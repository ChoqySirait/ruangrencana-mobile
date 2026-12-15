import 'package:sqflite/sqflite.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_schema.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/events/app_event_bus.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/entity_id.dart';
import '../models/assignment_item.dart';
import '../models/assignment_subtask_item.dart';

export 'in_memory_task_repository.dart';

/// Kontrak akses dan manipulasi data tugas akademik maupun pribadi.
abstract class TaskRepository {
  List<AssignmentItem> getAllAssignments();
  List<AssignmentItem> getAssignmentsByCourse(String courseId);
  AssignmentItem? getAssignmentById(String id);
  Future<void> load();

  /// Menambahkan tugas baru dan mengembalikan entitas dengan ID definitif dari penyimpanan.
  Future<AssignmentItem> addAssignment(AssignmentItem item);

  /// Memulihkan tugas yang baru dihapus (untuk aksi Urungkan) dengan menjaga
  /// seluruh subtugas, pengingat, dan ID asli bila masih tersedia.
  Future<AssignmentItem> restoreAssignment(AssignmentItem item);

  Future<void> updateAssignment(AssignmentItem item);
  Future<void> toggleCompleted(String id);
  Future<void> markCompleted(String id);
  Future<void> reopenAssignment(String id);

  /// Memperbarui status selesai satu subtugas secara langsung tanpa menulis ulang seluruh tabel.
  Future<AssignmentItem?> toggleSubtask(
    String assignmentId,
    int subtaskId,
    bool isDone,
  );

  Future<void> deleteAssignment(String id);
}

/// Implementasi repositori tugas berbasis SQLite (`sqflite`) untuk skema v2
/// dengan pembaruan cache inkremental (tanpa me-reload seluruh tabel pada tiap mutasi — K5).
class SqliteTaskRepository implements TaskRepository {
  SqliteTaskRepository({
    required this.appDatabase,
    this.eventBus,
    this.clock = const SystemClock(),
  });

  final AppDatabase appDatabase;
  final AppEventBus? eventBus;
  final Clock clock;
  final List<AssignmentItem> _cachedAssignments = [];

  static const String _selectAssignmentColumns =
      '''
      SELECT a.id, a.course_id, a.category_id, a.title, a.description,
             a.due_at, a.priority, a.status, a.completed_at,
             a.recurrence_rule, a.recurrence_parent_id,
             a.created_at, a.updated_at,
             c.course_name, c.course_code, c.color_value AS course_color_value,
             tc.name AS category_name, tc.color_value AS category_color_value,
             tc.icon_key AS category_icon_key
      FROM ${DatabaseSchema.tableAssignments} a
      LEFT JOIN ${DatabaseSchema.tableCourses} c ON c.id = a.course_id
      LEFT JOIN ${DatabaseSchema.tableTaskCategories} tc ON tc.id = a.category_id
  ''';

  @override
  List<AssignmentItem> getAllAssignments() {
    final sorted = List<AssignmentItem>.from(_cachedAssignments)
      ..sort(compareDueDatesNullableLast);
    return List.unmodifiable(sorted);
  }

  @override
  List<AssignmentItem> getAssignmentsByCourse(String courseId) {
    return getAllAssignments()
        .where((item) => item.courseId == courseId)
        .toList(growable: false);
  }

  @override
  AssignmentItem? getAssignmentById(String id) {
    for (final item in _cachedAssignments) {
      if (item.id == id) return item;
    }
    return null;
  }

  @override
  Future<void> load() async {
    final db = await appDatabase.database;

    final rows = await db.rawQuery('''
      $_selectAssignmentColumns
      ORDER BY a.due_at IS NULL ASC, a.due_at ASC, a.id ASC
    ''');

    final subtaskRows = await db.query(
      DatabaseSchema.tableAssignmentSubtasks,
      orderBy: 'sort_order ASC, id ASC',
    );
    final subtasksByAssignment = <int, List<AssignmentSubtaskItem>>{};
    for (final sr in subtaskRows) {
      final aId = sr['assignment_id'] as int;
      subtasksByAssignment
          .putIfAbsent(aId, () => [])
          .add(_mapSubtaskRow(sr, aId));
    }

    final reminderRows = await db.query(
      DatabaseSchema.tableAssignmentReminders,
      orderBy: 'offset_minutes DESC',
    );
    final remindersByAssignment = <int, List<int>>{};
    for (final rr in reminderRows) {
      final aId = rr['assignment_id'] as int;
      remindersByAssignment
          .putIfAbsent(aId, () => [])
          .add(rr['offset_minutes'] as int);
    }

    final loaded = rows
        .map((r) {
          final idInt = r['id'] as int;
          return _mapAssignmentRow(
            r,
            subtasks: subtasksByAssignment[idInt] ?? const [],
            reminders: remindersByAssignment[idInt] ?? const [],
          );
        })
        .toList(growable: false);

    _cachedAssignments
      ..clear()
      ..addAll(loaded);
  }

  @override
  Future<AssignmentItem> addAssignment(AssignmentItem item) async {
    validateAssignment(item);
    final db = await appDatabase.database;
    final now = clock.now().toUtc().toIso8601String();

    final resolvedCourseId = await _resolveValidatedCourseId(db, item.courseId);
    final parentId = EntityId.parseInt(item.recurrenceParentId);

    final insertedId = await db.transaction<int>((txn) async {
      final id = await txn.insert(DatabaseSchema.tableAssignments, {
        'course_id': resolvedCourseId,
        'category_id': item.categoryId,
        'title': item.title.trim(),
        'description': item.notes.trim(),
        'due_at': item.dueDate?.toUtc().toIso8601String(),
        'priority': _priorityToDb(item.priority),
        'status': item.isCompleted ? 'completed' : 'open',
        'completed_at': item.isCompleted
            ? (item.completedAt?.toUtc().toIso8601String() ?? now)
            : null,
        'recurrence_rule': item.recurrenceRule?.toJsonString(),
        'recurrence_parent_id': parentId,
        'created_at': item.createdAt?.toUtc().toIso8601String() ?? now,
        'updated_at': now,
      });

      await _replaceSubtasks(txn, id, item.subtasks, now);
      await _replaceReminders(txn, id, item.reminderOffsets);
      return id;
    });

    final saved =
        await _fetchSingleAssignment(db, insertedId) ??
        item.copyWith(id: EntityId.fromInt(insertedId));
    _upsertCacheItem(saved);
    eventBus?.emit(const TasksChanged());
    return saved;
  }

  @override
  Future<AssignmentItem> restoreAssignment(AssignmentItem item) async {
    validateAssignment(item);
    final db = await appDatabase.database;
    final now = clock.now().toUtc().toIso8601String();

    final resolvedCourseId = await _existingIdOrNull(
      db,
      DatabaseSchema.tableCourses,
      EntityId.parseInt(item.courseId),
    );
    final resolvedCategoryId = await _existingIdOrNull(
      db,
      DatabaseSchema.tableTaskCategories,
      item.categoryId,
    );
    final resolvedParentId = await _existingIdOrNull(
      db,
      DatabaseSchema.tableAssignments,
      EntityId.parseInt(item.recurrenceParentId),
    );
    final preferredId = EntityId.parseInt(item.id);

    final insertedId = await db.transaction<int>((txn) async {
      var canReuseId = false;
      if (preferredId != null) {
        final clash = await txn.query(
          DatabaseSchema.tableAssignments,
          columns: ['id'],
          where: 'id = ?',
          whereArgs: [preferredId],
          limit: 1,
        );
        canReuseId = clash.isEmpty;
      }

      final values = <String, Object?>{
        if (canReuseId) 'id': preferredId,
        'course_id': resolvedCourseId,
        'category_id': resolvedCategoryId,
        'title': item.title.trim(),
        'description': item.notes.trim(),
        'due_at': item.dueDate?.toUtc().toIso8601String(),
        'priority': _priorityToDb(item.priority),
        'status': item.isCompleted ? 'completed' : 'open',
        'completed_at': item.isCompleted
            ? (item.completedAt?.toUtc().toIso8601String() ?? now)
            : null,
        'recurrence_rule': item.recurrenceRule?.toJsonString(),
        'recurrence_parent_id': resolvedParentId,
        'created_at': item.createdAt?.toUtc().toIso8601String() ?? now,
        'updated_at': item.updatedAt?.toUtc().toIso8601String() ?? now,
      };

      final id = await txn.insert(DatabaseSchema.tableAssignments, values);
      await _replaceSubtasks(txn, id, item.subtasks, now);
      await _replaceReminders(txn, id, item.reminderOffsets);
      return id;
    });

    final restored =
        await _fetchSingleAssignment(db, insertedId) ??
        item.copyWith(id: EntityId.fromInt(insertedId));
    _upsertCacheItem(restored);
    eventBus?.emit(const TasksChanged());
    return restored;
  }

  @override
  Future<void> updateAssignment(AssignmentItem item) async {
    validateAssignment(item);
    final db = await appDatabase.database;
    final now = clock.now().toUtc().toIso8601String();
    final numericId = EntityId.requireInt(
      item.id,
      code: 'ASSIGNMENT_NOT_FOUND',
      message: 'Tugas tidak ditemukan.',
    );

    final resolvedCourseId = await _resolveValidatedCourseId(db, item.courseId);
    final parentId = EntityId.parseInt(item.recurrenceParentId);

    await db.transaction((txn) async {
      final affected = await txn.update(
        DatabaseSchema.tableAssignments,
        {
          'course_id': resolvedCourseId,
          'category_id': item.categoryId,
          'title': item.title.trim(),
          'description': item.notes.trim(),
          'due_at': item.dueDate?.toUtc().toIso8601String(),
          'priority': _priorityToDb(item.priority),
          'status': item.isCompleted ? 'completed' : 'open',
          'completed_at': item.isCompleted
              ? (item.completedAt?.toUtc().toIso8601String() ?? now)
              : null,
          'recurrence_rule': item.recurrenceRule?.toJsonString(),
          'recurrence_parent_id': parentId,
          'updated_at': now,
        },
        where: 'id = ?',
        whereArgs: [numericId],
      );

      if (affected == 0) {
        throw const AppFailure(
          'Tugas tidak ditemukan.',
          code: 'ASSIGNMENT_NOT_FOUND',
        );
      }

      await _replaceSubtasks(txn, numericId, item.subtasks, now);
      await _replaceReminders(txn, numericId, item.reminderOffsets);
    });

    final saved = await _fetchSingleAssignment(db, numericId);
    if (saved != null) {
      _upsertCacheItem(saved);
    }
    eventBus?.emit(const TasksChanged());
  }

  @override
  Future<void> toggleCompleted(String id) async {
    final item = getAssignmentById(id);
    if (item == null) return;
    await _setCompletionStatus(id, !item.isCompleted);
  }

  @override
  Future<void> markCompleted(String id) async {
    final item = getAssignmentById(id);
    if (item == null || item.isCompleted) return;
    await _setCompletionStatus(id, true);
  }

  @override
  Future<void> reopenAssignment(String id) async {
    final item = getAssignmentById(id);
    if (item == null || !item.isCompleted) return;
    await _setCompletionStatus(id, false);
  }

  @override
  Future<AssignmentItem?> toggleSubtask(
    String assignmentId,
    int subtaskId,
    bool isDone,
  ) async {
    final db = await appDatabase.database;
    final numericId = EntityId.requireInt(
      assignmentId,
      code: 'ASSIGNMENT_NOT_FOUND',
      message: 'Tugas tidak ditemukan.',
    );
    final nowIso = clock.now().toUtc().toIso8601String();

    await db.transaction((txn) async {
      await txn.update(
        DatabaseSchema.tableAssignmentSubtasks,
        {'is_done': isDone ? 1 : 0, 'updated_at': nowIso},
        where: 'id = ? AND assignment_id = ?',
        whereArgs: [subtaskId, numericId],
      );
      await txn.update(
        DatabaseSchema.tableAssignments,
        {'updated_at': nowIso},
        where: 'id = ?',
        whereArgs: [numericId],
      );
    });

    final updated = await _fetchSingleAssignment(db, numericId);
    if (updated != null) {
      _upsertCacheItem(updated);
    }
    eventBus?.emit(const TasksChanged());
    return updated;
  }

  @override
  Future<void> deleteAssignment(String id) async {
    final db = await appDatabase.database;
    final numericId = EntityId.requireInt(
      id,
      code: 'ASSIGNMENT_NOT_FOUND',
      message: 'Tugas tidak ditemukan.',
    );

    await db.delete(
      DatabaseSchema.tableAssignments,
      where: 'id = ?',
      whereArgs: [numericId],
    );
    _removeCacheItem(id);
    eventBus?.emit(const TasksChanged());
  }

  Future<void> _setCompletionStatus(String id, bool completed) async {
    final db = await appDatabase.database;
    final numericId = EntityId.requireInt(
      id,
      code: 'ASSIGNMENT_NOT_FOUND',
      message: 'Tugas tidak ditemukan.',
    );
    final now = clock.now();
    final nowIso = now.toUtc().toIso8601String();

    final affected = await db.update(
      DatabaseSchema.tableAssignments,
      {
        'status': completed ? 'completed' : 'open',
        'completed_at': completed ? nowIso : null,
        'updated_at': nowIso,
      },
      where: 'id = ?',
      whereArgs: [numericId],
    );
    if (affected == 0) {
      throw const AppFailure(
        'Tugas tidak ditemukan.',
        code: 'ASSIGNMENT_NOT_FOUND',
      );
    }

    final idx = _cachedAssignments.indexWhere((e) => e.id == id);
    if (idx != -1) {
      _cachedAssignments[idx] = _cachedAssignments[idx].copyWith(
        isCompleted: completed,
        completedAt: completed ? now : null,
        updatedAt: now,
      );
    } else {
      final fetched = await _fetchSingleAssignment(db, numericId);
      if (fetched != null) _upsertCacheItem(fetched);
    }
    eventBus?.emit(const TasksChanged());
  }

  /// Memuat ulang tepat satu entitas tugas beserta subtugas dan pengingatnya
  /// untuk pembaruan cache inkremental (K5).
  Future<AssignmentItem?> _fetchSingleAssignment(
    DatabaseExecutor db,
    int numericId,
  ) async {
    final rows = await db.rawQuery(
      '$_selectAssignmentColumns WHERE a.id = ? LIMIT 1',
      [numericId],
    );
    if (rows.isEmpty) return null;

    final subtaskRows = await db.query(
      DatabaseSchema.tableAssignmentSubtasks,
      where: 'assignment_id = ?',
      whereArgs: [numericId],
      orderBy: 'sort_order ASC, id ASC',
    );
    final reminderRows = await db.query(
      DatabaseSchema.tableAssignmentReminders,
      where: 'assignment_id = ?',
      whereArgs: [numericId],
      orderBy: 'offset_minutes DESC',
    );

    return _mapAssignmentRow(
      rows.first,
      subtasks: subtaskRows
          .map((sr) => _mapSubtaskRow(sr, numericId))
          .toList(growable: false),
      reminders: reminderRows
          .map((rr) => rr['offset_minutes'] as int)
          .toList(growable: false),
    );
  }

  void _upsertCacheItem(AssignmentItem item) {
    final idx = _cachedAssignments.indexWhere((e) => e.id == item.id);
    if (idx != -1) {
      _cachedAssignments[idx] = item;
    } else {
      _cachedAssignments.add(item);
    }
  }

  void _removeCacheItem(String id) {
    _cachedAssignments.removeWhere((e) => e.id == id);
  }

  AssignmentItem _mapAssignmentRow(
    Map<String, Object?> r, {
    required List<AssignmentSubtaskItem> subtasks,
    required List<int> reminders,
  }) {
    final idInt = r['id'] as int;
    final rawCourseId = r['course_id'] as int?;
    final rawParentId = r['recurrence_parent_id'] as int?;
    final priority = switch (r['priority'] as String?) {
      'high' => AssignmentPriority.high,
      'medium' => AssignmentPriority.medium,
      _ => AssignmentPriority.low,
    };

    return AssignmentItem(
      id: EntityId.fromInt(idInt),
      title: r['title'] as String,
      courseId: rawCourseId != null ? EntityId.fromInt(rawCourseId) : null,
      courseName: (r['course_name'] as String?) ?? '',
      courseCode: (r['course_code'] as String?) ?? '',
      courseColorValue: r['course_color_value'] as int?,
      categoryId: r['category_id'] as int?,
      categoryName: r['category_name'] as String?,
      categoryColorValue: r['category_color_value'] as int?,
      categoryIconKey: r['category_icon_key'] as String?,
      dueDate: _parseOptionalLocal(r['due_at'] as String?),
      priority: priority,
      isCompleted: (r['status'] as String?) == 'completed',
      notes: (r['description'] as String?) ?? '',
      subtasks: List.unmodifiable(subtasks),
      reminderOffsets: List.unmodifiable(reminders),
      recurrenceRule: TaskRecurrenceRule.tryParseJson(
        r['recurrence_rule'] as String?,
      ),
      recurrenceParentId: rawParentId != null
          ? EntityId.fromInt(rawParentId)
          : null,
      createdAt: _parseOptionalLocal(r['created_at'] as String?),
      updatedAt: _parseOptionalLocal(r['updated_at'] as String?),
      completedAt: _parseOptionalLocal(r['completed_at'] as String?),
    );
  }

  AssignmentSubtaskItem _mapSubtaskRow(Map<String, Object?> sr, int aId) {
    return AssignmentSubtaskItem(
      id: sr['id'] as int,
      assignmentId: EntityId.fromInt(aId),
      title: sr['title'] as String,
      isDone: (sr['is_done'] as int? ?? 0) == 1,
      sortOrder: (sr['sort_order'] as int?) ?? 0,
      createdAt: _parseOptionalLocal(sr['created_at'] as String?),
      updatedAt: _parseOptionalLocal(sr['updated_at'] as String?),
    );
  }

  /// Memvalidasi [courseId] tanpa fallback diam-diam (perbaikan E4):
  /// - `null` atau kosong → tugas pribadi (`null`).
  /// - Non-kosong namun tidak valid atau tidak ditemukan di tabel `courses` → [AppFailure].
  Future<int?> _resolveValidatedCourseId(Database db, String? courseId) async {
    if (courseId == null || courseId.trim().isEmpty) {
      return null;
    }

    final parsed = EntityId.parseInt(courseId);
    if (parsed == null) {
      throw const AppFailure(
        'Mata kuliah tidak ditemukan.',
        code: 'COURSE_NOT_FOUND',
      );
    }

    final match = await db.query(
      DatabaseSchema.tableCourses,
      columns: ['id'],
      where: 'id = ?',
      whereArgs: [parsed],
      limit: 1,
    );
    if (match.isEmpty) {
      throw const AppFailure(
        'Mata kuliah tidak ditemukan.',
        code: 'COURSE_NOT_FOUND',
      );
    }
    return parsed;
  }

  Future<int?> _existingIdOrNull(Database db, String table, int? id) async {
    if (id == null) return null;
    final match = await db.query(
      table,
      columns: ['id'],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return match.isEmpty ? null : id;
  }

  Future<void> _replaceSubtasks(
    Transaction txn,
    int assignmentId,
    List<AssignmentSubtaskItem> subtasks,
    String nowIso,
  ) async {
    await txn.delete(
      DatabaseSchema.tableAssignmentSubtasks,
      where: 'assignment_id = ?',
      whereArgs: [assignmentId],
    );
    for (var i = 0; i < subtasks.length; i++) {
      final sub = subtasks[i];
      if (sub.title.trim().isEmpty) continue;
      await txn.insert(DatabaseSchema.tableAssignmentSubtasks, {
        'assignment_id': assignmentId,
        'title': sub.title.trim(),
        'is_done': sub.isDone ? 1 : 0,
        'sort_order': i,
        'created_at': sub.createdAt?.toUtc().toIso8601String() ?? nowIso,
        'updated_at': nowIso,
      });
    }
  }

  Future<void> _replaceReminders(
    Transaction txn,
    int assignmentId,
    List<int> offsets,
  ) async {
    await txn.delete(
      DatabaseSchema.tableAssignmentReminders,
      where: 'assignment_id = ?',
      whereArgs: [assignmentId],
    );
    final uniqueValid = offsets.where((m) => m >= 0).toSet();
    for (final offset in uniqueValid) {
      await txn.insert(DatabaseSchema.tableAssignmentReminders, {
        'assignment_id': assignmentId,
        'offset_minutes': offset,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
  }

  static void validateAssignment(AssignmentItem item) {
    if (item.title.trim().isEmpty) {
      throw const AppFailure(
        'Judul tugas tidak boleh kosong.',
        code: 'INVALID_ASSIGNMENT_TITLE',
      );
    }
    if (item.recurrenceRule != null && item.dueDate == null) {
      throw const AppFailure(
        'Tugas berulang harus memiliki tanggal tenggat.',
        code: 'RECURRENCE_REQUIRES_DUE_DATE',
      );
    }
  }

  static String _priorityToDb(AssignmentPriority priority) {
    return switch (priority) {
      AssignmentPriority.high => 'high',
      AssignmentPriority.medium => 'medium',
      AssignmentPriority.low => 'low',
    };
  }

  static DateTime? _parseOptionalLocal(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    return DateTime.tryParse(raw)?.toLocal();
  }

  static int compareDueDatesNullableLast(AssignmentItem a, AssignmentItem b) {
    final da = a.dueDate;
    final db = b.dueDate;
    if (da == null && db == null) return a.id.compareTo(b.id);
    if (da == null) return 1;
    if (db == null) return -1;
    return da.compareTo(db);
  }
}
