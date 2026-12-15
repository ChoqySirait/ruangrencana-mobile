const Object _sentinel = Object();

/// Model kategori tugas (tabel `task_categories`).
class TaskCategoryItem {
  const TaskCategoryItem({
    required this.id,
    required this.name,
    this.colorValue,
    this.iconKey,
    this.sortOrder = 0,
    this.isSystem = false,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String name;
  final int? colorValue;
  final String? iconKey;
  final int sortOrder;
  final bool isSystem;
  final DateTime createdAt;
  final DateTime updatedAt;

  TaskCategoryItem copyWith({
    int? id,
    String? name,
    Object? colorValue = _sentinel,
    Object? iconKey = _sentinel,
    int? sortOrder,
    bool? isSystem,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return TaskCategoryItem(
      id: id ?? this.id,
      name: name ?? this.name,
      colorValue: identical(colorValue, _sentinel)
          ? this.colorValue
          : colorValue as int?,
      iconKey: identical(iconKey, _sentinel)
          ? this.iconKey
          : iconKey as String?,
      sortOrder: sortOrder ?? this.sortOrder,
      isSystem: isSystem ?? this.isSystem,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
