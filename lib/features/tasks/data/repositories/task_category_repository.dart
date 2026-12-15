import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_schema.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/events/app_event_bus.dart';
import '../../../../core/utils/clock.dart';
import '../models/task_category_item.dart';

/// Kontrak akses dan manipulasi kategori tugas (`task_categories`).
abstract class TaskCategoryRepository {
  List<TaskCategoryItem> getAllCategories();
  TaskCategoryItem? getCategoryById(int id);
  Future<void> load();

  Future<int> createCategory({
    required String name,
    int? colorValue,
    String? iconKey,
  });

  Future<void> updateCategory({
    required int id,
    required String name,
    int? colorValue,
    String? iconKey,
    int? sortOrder,
  });

  Future<void> reorderCategories(List<int> orderedIds);
  Future<int> countAssignmentsInCategory(int id);
  Future<void> deleteCategory(int id);
}

/// Implementasi SQLite untuk manajemen kategori tugas.
class SqliteTaskCategoryRepository implements TaskCategoryRepository {
  SqliteTaskCategoryRepository({
    required this.appDatabase,
    this.eventBus,
    this.clock = const SystemClock(),
  });

  final AppDatabase appDatabase;
  final AppEventBus? eventBus;
  final Clock clock;
  final List<TaskCategoryItem> _cached = [];

  @override
  List<TaskCategoryItem> getAllCategories() => List.unmodifiable(_cached);

  @override
  TaskCategoryItem? getCategoryById(int id) {
    for (final cat in _cached) {
      if (cat.id == id) return cat;
    }
    return null;
  }

  @override
  Future<void> load() async {
    final db = await appDatabase.database;
    final rows = await db.query(
      DatabaseSchema.tableTaskCategories,
      orderBy: 'sort_order ASC, id ASC',
    );
    _cached
      ..clear()
      ..addAll(
        rows.map(
          (r) => TaskCategoryItem(
            id: r['id'] as int,
            name: r['name'] as String,
            colorValue: r['color_value'] as int?,
            iconKey: r['icon_key'] as String?,
            sortOrder: (r['sort_order'] as int?) ?? 0,
            isSystem: (r['is_system'] as int? ?? 0) == 1,
            createdAt: DateTime.parse(r['created_at'] as String).toLocal(),
            updatedAt: DateTime.parse(r['updated_at'] as String).toLocal(),
          ),
        ),
      );
  }

  @override
  Future<int> createCategory({
    required String name,
    int? colorValue,
    String? iconKey,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const AppFailure(
        'Nama kategori tidak boleh kosong.',
        code: 'INVALID_CATEGORY_NAME',
      );
    }

    final db = await appDatabase.database;
    final duplicate = await db.query(
      DatabaseSchema.tableTaskCategories,
      columns: ['id'],
      where: 'LOWER(name) = LOWER(?)',
      whereArgs: [trimmed],
      limit: 1,
    );
    if (duplicate.isNotEmpty) {
      throw AppFailure(
        'Kategori "$trimmed" sudah ada.',
        code: 'DUPLICATE_CATEGORY_NAME',
      );
    }

    final now = clock.now().toUtc().toIso8601String();
    final nextOrder = _cached.isEmpty
        ? 0
        : _cached.map((c) => c.sortOrder).reduce((a, b) => a > b ? a : b) + 1;

    final id = await db.insert(DatabaseSchema.tableTaskCategories, {
      'name': trimmed,
      'color_value': colorValue,
      'icon_key': iconKey,
      'sort_order': nextOrder,
      'is_system': 0,
      'created_at': now,
      'updated_at': now,
    });

    await load();
    eventBus?.emit(const TasksChanged(categoriesChanged: true));
    return id;
  }

  @override
  Future<void> updateCategory({
    required int id,
    required String name,
    int? colorValue,
    String? iconKey,
    int? sortOrder,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const AppFailure(
        'Nama kategori tidak boleh kosong.',
        code: 'INVALID_CATEGORY_NAME',
      );
    }

    final db = await appDatabase.database;
    final duplicate = await db.query(
      DatabaseSchema.tableTaskCategories,
      columns: ['id'],
      where: 'LOWER(name) = LOWER(?) AND id != ?',
      whereArgs: [trimmed, id],
      limit: 1,
    );
    if (duplicate.isNotEmpty) {
      throw AppFailure(
        'Kategori "$trimmed" sudah ada.',
        code: 'DUPLICATE_CATEGORY_NAME',
      );
    }

    final now = clock.now().toUtc().toIso8601String();
    final values = <String, Object?>{
      'name': trimmed,
      'color_value': colorValue,
      'icon_key': iconKey,
      'updated_at': now,
    };
    if (sortOrder != null) {
      values['sort_order'] = sortOrder;
    }

    final affected = await db.update(
      DatabaseSchema.tableTaskCategories,
      values,
      where: 'id = ?',
      whereArgs: [id],
    );
    if (affected == 0) {
      throw const AppFailure(
        'Kategori tidak ditemukan.',
        code: 'CATEGORY_NOT_FOUND',
      );
    }
    await load();
    eventBus?.emit(const TasksChanged(categoriesChanged: true));
  }

  @override
  Future<void> reorderCategories(List<int> orderedIds) async {
    final db = await appDatabase.database;
    final now = clock.now().toUtc().toIso8601String();
    await db.transaction((txn) async {
      for (var i = 0; i < orderedIds.length; i++) {
        await txn.update(
          DatabaseSchema.tableTaskCategories,
          {'sort_order': i, 'updated_at': now},
          where: 'id = ?',
          whereArgs: [orderedIds[i]],
        );
      }
    });
    await load();
    eventBus?.emit(const TasksChanged(categoriesChanged: true));
  }

  @override
  Future<int> countAssignmentsInCategory(int id) async {
    final db = await appDatabase.database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS count FROM ${DatabaseSchema.tableAssignments} WHERE category_id = ?',
      [id],
    );
    return (rows.first['count'] as int?) ?? 0;
  }

  @override
  Future<void> deleteCategory(int id) async {
    final existing = getCategoryById(id);
    if (existing == null) {
      throw const AppFailure(
        'Kategori tidak ditemukan.',
        code: 'CATEGORY_NOT_FOUND',
      );
    }
    if (existing.isSystem) {
      throw const AppFailure(
        'Kategori sistem bawaan tidak dapat dihapus, tetapi nama dan warnanya tetap bisa diubah.',
        code: 'CANNOT_DELETE_SYSTEM_CATEGORY',
      );
    }

    final db = await appDatabase.database;
    await db.delete(
      DatabaseSchema.tableTaskCategories,
      where: 'id = ?',
      whereArgs: [id],
    );
    await load();
    eventBus?.emit(const TasksChanged(categoriesChanged: true));
  }
}

/// Implementasi in-memory untuk pengujian terisolasi.
class InMemoryTaskCategoryRepository implements TaskCategoryRepository {
  InMemoryTaskCategoryRepository({
    this.eventBus,
    this.clock = const SystemClock(),
  });

  final AppEventBus? eventBus;
  final Clock clock;
  final List<TaskCategoryItem> _categories = [];

  @override
  List<TaskCategoryItem> getAllCategories() => List.unmodifiable(_categories);

  @override
  TaskCategoryItem? getCategoryById(int id) {
    for (final c in _categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  @override
  Future<void> load() async {}

  @override
  Future<int> createCategory({
    required String name,
    int? colorValue,
    String? iconKey,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const AppFailure(
        'Nama kategori tidak boleh kosong.',
        code: 'INVALID_CATEGORY_NAME',
      );
    }
    if (_categories.any((c) => c.name.toLowerCase() == trimmed.toLowerCase())) {
      throw AppFailure(
        'Kategori "$trimmed" sudah ada.',
        code: 'DUPLICATE_CATEGORY_NAME',
      );
    }
    final now = clock.now();
    final id = _categories.isEmpty
        ? 1
        : _categories.map((e) => e.id).reduce((a, b) => a > b ? a : b) + 1;
    _categories.add(
      TaskCategoryItem(
        id: id,
        name: trimmed,
        colorValue: colorValue,
        iconKey: iconKey,
        sortOrder: _categories.length,
        createdAt: now,
        updatedAt: now,
      ),
    );
    return id;
  }

  @override
  Future<void> updateCategory({
    required int id,
    required String name,
    int? colorValue,
    String? iconKey,
    int? sortOrder,
  }) async {
    final index = _categories.indexWhere((c) => c.id == id);
    if (index == -1) {
      throw const AppFailure(
        'Kategori tidak ditemukan.',
        code: 'CATEGORY_NOT_FOUND',
      );
    }
    _categories[index] = _categories[index].copyWith(
      name: name.trim(),
      colorValue: colorValue,
      iconKey: iconKey,
      sortOrder: sortOrder ?? _categories[index].sortOrder,
      updatedAt: clock.now(),
    );
  }

  @override
  Future<void> reorderCategories(List<int> orderedIds) async {
    for (var i = 0; i < orderedIds.length; i++) {
      final index = _categories.indexWhere((c) => c.id == orderedIds[i]);
      if (index != -1) {
        _categories[index] = _categories[index].copyWith(sortOrder: i);
      }
    }
    _categories.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
  }

  @override
  Future<int> countAssignmentsInCategory(int id) async => 0;

  @override
  Future<void> deleteCategory(int id) async {
    final existing = getCategoryById(id);
    if (existing == null) {
      throw const AppFailure(
        'Kategori tidak ditemukan.',
        code: 'CATEGORY_NOT_FOUND',
      );
    }
    if (existing.isSystem) {
      throw const AppFailure(
        'Kategori sistem bawaan tidak dapat dihapus.',
        code: 'CANNOT_DELETE_SYSTEM_CATEGORY',
      );
    }
    _categories.removeWhere((c) => c.id == id);
  }
}
