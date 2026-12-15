import 'package:sqflite/sqflite.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_schema.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/events/app_event_bus.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/entity_id.dart';
import '../models/assignment_item.dart';
import '../models/assignment_subtask_item.dart';

/// Kontrak akses dan manipulasi data tugas akademik maupun pribadi.
abstract class TaskRepository {
  List<AssignmentItem> getAllAssignments();
  List<AssignmentItem> getAssignmentsByCourse(String courseId);
  AssignmentItem? getAssignmentById(String id);
  Future<void> load();

  /// Menambahkan tugas baru dan mengembalikan entitas dengan ID definitif dari penyimpanan.
  Future<AssignmentItem> addAssignment(AssignmentItem item);
  Future<void> updateAssignment(AssignmentItem item);
  Future<void> toggleCompleted(String id);
  Future<void> markCompleted(String id);
  Future<void> reopenAssignment(String id);
  Future<void> deleteAssignment(String id);
}

/// Implementasi repositori tugas berbasis SQLite (`sqflite`) untuk skema v2.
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

  @override
  List<AssignmentItem> getAllAssignments() {
    final sorted = List<AssignmentItem>.from(_cachedAssignments)
      ..sort(_compareDueDatesNullableLast);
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
      SELECT a.id, a.course_id, a.category_id, a.title, a.description,
             a.due_at, a.priority, a.status, a.completed_at,
             a.recurrence_rule, a.recurrence_parent_id,
             a.created_at, a.updated_at,
             c.course_name, c.course_code, c.color_value AS course_color_value,
             tc.name AS category_name, tc.color_value AS category_color_value
      FROM ${DatabaseSchema.tableAssignments} a
      LEFT JOIN ${DatabaseSchema.tableCourses} c ON c.id = a.course_id
      LEFT JOIN ${DatabaseSchema.tableTaskCategories} tc ON tc.id = a.category_id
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
          .add(
            AssignmentSubtaskItem(
              id: sr['id'] as int,
              assignmentId: EntityId.fromInt(aId),
              title: sr['title'] as String,
              isDone: (sr['is_done'] as int? ?? 0) == 1,
              sortOrder: (sr['sort_order'] as int?) ?? 0,
              createdAt: _parseOptionalLocal(sr['created_at'] as String?),
              updatedAt: _parseOptionalLocal(sr['updated_at'] as String?),
            ),
          );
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
            courseId: rawCourseId != null
                ? EntityId.fromInt(rawCourseId)
                : null,
            courseName: (r['course_name'] as String?) ?? '',
            courseCode: (r['course_code'] as String?) ?? '',
            courseColorValue: r['course_color_value'] as int?,
            categoryId: r['category_id'] as int?,
            categoryName: r['category_name'] as String?,
            categoryColorValue: r['category_color_value'] as int?,
            dueDate: _parseOptionalLocal(r['due_at'] as String?),
            priority: priority,
            isCompleted: (r['status'] as String?) == 'completed',
            notes: (r['description'] as String?) ?? '',
            subtasks: List.unmodifiable(
              subtasksByAssignment[idInt] ?? const [],
            ),
            reminderOffsets: List.unmodifiable(
              remindersByAssignment[idInt] ?? const [],
            ),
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
        })
        .toList(growable: false);

    _cachedAssignments
      ..clear()
      ..addAll(loaded);
  }

  @override
  Future<AssignmentItem> addAssignment(AssignmentItem item) async {
    _validateAssignment(item);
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

    await load();
    eventBus?.emit(const TasksChanged());
    return getAssignmentById(EntityId.fromInt(insertedId)) ??
        item.copyWith(id: EntityId.fromInt(insertedId));
  }

  @override
  Future<void> updateAssignment(AssignmentItem item) async {
    _validateAssignment(item);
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

    await load();
    eventBus?.emit(const TasksChanged());
  }

  @override
  Future<void> toggleCompleted(String id) async {
    final item = getAssignmentById(id);
    if (item == null) return;

    final nextCompleted = !item.isCompleted;
    final updated = item.copyWith(
      isCompleted: nextCompleted,
      completedAt: nextCompleted ? clock.now() : null,
    );
    await updateAssignment(updated);
  }

  @override
  Future<void> markCompleted(String id) async {
    final item = getAssignmentById(id);
    if (item == null || item.isCompleted) return;

    final updated = item.copyWith(isCompleted: true, completedAt: clock.now());
    await updateAssignment(updated);
  }

  @override
  Future<void> reopenAssignment(String id) async {
    final item = getAssignmentById(id);
    if (item == null || !item.isCompleted) return;

    final updated = item.copyWith(isCompleted: false, completedAt: null);
    await updateAssignment(updated);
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
    await load();
    eventBus?.emit(const TasksChanged());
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

  static void _validateAssignment(AssignmentItem item) {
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

  static int _compareDueDatesNullableLast(AssignmentItem a, AssignmentItem b) {
    final da = a.dueDate;
    final db = b.dueDate;
    if (da == null && db == null) return a.id.compareTo(b.id);
    if (da == null) return 1;
    if (db == null) return -1;
    return da.compareTo(db);
  }
}

/// Implementasi in-memory untuk pengujian terisolasi.
class InMemoryTaskRepository implements TaskRepository {
  InMemoryTaskRepository({this.clock = const SystemClock()});

  final Clock clock;
  final List<AssignmentItem> _assignments = [];
  int _nextId = 1;

  @override
  List<AssignmentItem> getAllAssignments() {
    final sorted = List<AssignmentItem>.from(_assignments)
      ..sort(SqliteTaskRepository._compareDueDatesNullableLast);
    return List.unmodifiable(sorted);
  }

  @override
  List<AssignmentItem> getAssignmentsByCourse(String courseId) {
    return getAllAssignments()
        .where((i) => i.courseId == courseId)
        .toList(growable: false);
  }

  @override
  AssignmentItem? getAssignmentById(String id) {
    for (final i in _assignments) {
      if (i.id == id) return i;
    }
    return null;
  }

  @override
  Future<void> load() async {}

  @override
  Future<AssignmentItem> addAssignment(AssignmentItem item) async {
    SqliteTaskRepository._validateAssignment(item);
    final assignedId = EntityId.parseInt(item.id) ?? _nextId++;
    if (assignedId >= _nextId) _nextId = assignedId + 1;
    final saved = item.copyWith(id: EntityId.fromInt(assignedId));
    _assignments.add(saved);
    return saved;
  }

  @override
  Future<void> updateAssignment(AssignmentItem item) async {
    SqliteTaskRepository._validateAssignment(item);
    final index = _assignments.indexWhere((i) => i.id == item.id);
    if (index != -1) _assignments[index] = item;
  }

  @override
  Future<void> toggleCompleted(String id) async {
    final item = getAssignmentById(id);
    if (item == null) return;
    final nextCompleted = !item.isCompleted;
    final updated = item.copyWith(
      isCompleted: nextCompleted,
      completedAt: nextCompleted ? clock.now() : null,
    );
    await updateAssignment(updated);
  }

  @override
  Future<void> markCompleted(String id) async {
    final item = getAssignmentById(id);
    if (item == null || item.isCompleted) return;
    final updated = item.copyWith(isCompleted: true, completedAt: clock.now());
    await updateAssignment(updated);
  }

  @override
  Future<void> reopenAssignment(String id) async {
    final item = getAssignmentById(id);
    if (item == null || !item.isCompleted) return;
    final updated = item.copyWith(isCompleted: false, completedAt: null);
    await updateAssignment(updated);
  }

  @override
  Future<void> deleteAssignment(String id) async {
    _assignments.removeWhere((i) => i.id == id);
  }
}
