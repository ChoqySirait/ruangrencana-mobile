import 'assignment_subtask_item.dart';

const Object _sentinel = Object();

/// Tingkat prioritas tugas.
enum AssignmentPriority {
  low('Rendah'),
  medium('Sedang'),
  high('Tinggi');

  const AssignmentPriority(this.label);

  final String label;

  int get rank => switch (this) {
    AssignmentPriority.high => 3,
    AssignmentPriority.medium => 2,
    AssignmentPriority.low => 1,
  };
}

/// Status tugas yang dihitung secara dinamis untuk tampilan maupun filter.
enum AssignmentStatus {
  upcoming('Mendatang'),
  overdue('Terlambat'),
  completed('Selesai');

  const AssignmentStatus(this.label);

  final String label;
}

/// Filter daftar tugas pada halaman Tugas.
enum AssignmentFilter {
  all('Semua'),
  upcoming('Mendatang'),
  overdue('Terlambat'),
  completed('Selesai');

  const AssignmentFilter(this.label);

  final String label;
}

/// Opsi pengurutan daftar tugas.
enum AssignmentSort {
  dueSoonest('Tenggat Terdekat'),
  priorityHighest('Prioritas Tertinggi'),
  courseName('Nama Mata Kuliah'),
  newest('Tanggal Terbaru');

  const AssignmentSort(this.label);

  final String label;
}

/// Model data tugas akademik maupun pribadi (skema v2).
class AssignmentItem {
  const AssignmentItem({
    required this.id,
    required this.title,
    this.courseId,
    this.courseName = '',
    this.courseCode = '',
    this.courseColorValue,
    this.categoryId,
    this.categoryName,
    this.categoryColorValue,
    this.categoryIconKey,
    this.dueDate,
    required this.priority,
    this.isCompleted = false,
    this.notes = '',
    this.subtasks = const [],
    this.reminderOffsets = const [],
    this.recurrenceRule,
    this.recurrenceParentId,
    this.createdAt,
    this.updatedAt,
    this.completedAt,
  });

  final String id;
  final String title;

  /// ID mata kuliah terkait; `null` berarti tugas pribadi / non-mata kuliah.
  final String? courseId;
  final String courseName;
  final String courseCode;
  final int? courseColorValue;

  final int? categoryId;
  final String? categoryName;
  final int? categoryColorValue;
  final String? categoryIconKey;

  /// Tenggat tugas; `null` berarti tugas tanpa tenggat (tidak pernah terlambat).
  final DateTime? dueDate;
  final AssignmentPriority priority;
  final bool isCompleted;
  final String notes;
  final List<AssignmentSubtaskItem> subtasks;

  /// Daftar offset pengingat dalam menit sebelum [dueDate].
  final List<int> reminderOffsets;
  final TaskRecurrenceRule? recurrenceRule;
  final String? recurrenceParentId;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? completedAt;

  /// Bernilai `true` apabila tugas tidak terikat mata kuliah mana pun.
  bool get isPersonal => courseId == null;

  /// Label konteks singkat (kode + nama matkul, nama kategori, atau "Pribadi").
  String get displayContext {
    if (!isPersonal) {
      if (courseCode.isNotEmpty && courseName.isNotEmpty) {
        return '$courseCode — $courseName';
      }
      if (courseName.isNotEmpty) return courseName;
      if (courseCode.isNotEmpty) return courseCode;
    }
    if (categoryName != null && categoryName!.trim().isNotEmpty) {
      return categoryName!.trim();
    }
    return 'Pribadi';
  }

  AssignmentStatus statusAt(DateTime reference) {
    if (isCompleted) {
      return AssignmentStatus.completed;
    }
    final due = dueDate;
    if (due != null && due.toUtc().isBefore(reference.toUtc())) {
      return AssignmentStatus.overdue;
    }
    return AssignmentStatus.upcoming;
  }

  bool isOverdueAt(DateTime reference) {
    final due = dueDate;
    return !isCompleted &&
        due != null &&
        due.toUtc().isBefore(reference.toUtc());
  }

  /// Menandai tugas sebagai mendesak jika belum selesai, memiliki tenggat,
  /// dan terlambat atau tenggatnya dalam [thresholdHours] jam ke depan.
  bool isUrgentAt(DateTime reference, {int thresholdHours = 48}) {
    final due = dueDate;
    if (isCompleted || due == null) {
      return false;
    }
    final hoursRemaining = due.toUtc().difference(reference.toUtc()).inHours;
    return hoursRemaining <= thresholdHours;
  }

  AssignmentStatus get status => statusAt(DateTime.now());
  bool get isOverdue => isOverdueAt(DateTime.now());
  bool get isUrgent => isUrgentAt(DateTime.now());

  /// Teks keterangan tenggat waktu relatif dalam bahasa Indonesia.
  String remainingTimeText([DateTime? referenceTime]) {
    if (isCompleted) return 'Selesai';
    final due = dueDate;
    if (due == null) return 'Tanpa tenggat';

    final now = referenceTime ?? DateTime.now();
    final diff = due.toUtc().difference(now.toUtc());
    if (diff.isNegative) {
      final daysPast = -diff.inDays;
      if (daysPast > 0) {
        return 'Terlambat $daysPast hari';
      }
      final hoursPast = -diff.inHours;
      if (hoursPast > 0) {
        return 'Terlambat $hoursPast jam';
      }
      return 'Terlambat baru saja';
    }
    if (diff.inDays > 1) {
      return '${diff.inDays} hari lagi';
    }
    if (diff.inDays == 1) {
      return 'Besok';
    }
    if (diff.inHours > 0) {
      return '${diff.inHours} jam lagi';
    }
    if (diff.inMinutes > 0) {
      return '${diff.inMinutes} menit lagi';
    }
    return 'Segera';
  }

  AssignmentItem copyWith({
    String? id,
    String? title,
    Object? courseId = _sentinel,
    String? courseName,
    String? courseCode,
    Object? courseColorValue = _sentinel,
    Object? categoryId = _sentinel,
    Object? categoryName = _sentinel,
    Object? categoryColorValue = _sentinel,
    Object? categoryIconKey = _sentinel,
    Object? dueDate = _sentinel,
    AssignmentPriority? priority,
    bool? isCompleted,
    String? notes,
    List<AssignmentSubtaskItem>? subtasks,
    List<int>? reminderOffsets,
    Object? recurrenceRule = _sentinel,
    Object? recurrenceParentId = _sentinel,
    Object? createdAt = _sentinel,
    Object? updatedAt = _sentinel,
    Object? completedAt = _sentinel,
  }) {
    return AssignmentItem(
      id: id ?? this.id,
      title: title ?? this.title,
      courseId: identical(courseId, _sentinel)
          ? this.courseId
          : courseId as String?,
      courseName: courseName ?? this.courseName,
      courseCode: courseCode ?? this.courseCode,
      courseColorValue: identical(courseColorValue, _sentinel)
          ? this.courseColorValue
          : courseColorValue as int?,
      categoryId: identical(categoryId, _sentinel)
          ? this.categoryId
          : categoryId as int?,
      categoryName: identical(categoryName, _sentinel)
          ? this.categoryName
          : categoryName as String?,
      categoryColorValue: identical(categoryColorValue, _sentinel)
          ? this.categoryColorValue
          : categoryColorValue as int?,
      categoryIconKey: identical(categoryIconKey, _sentinel)
          ? this.categoryIconKey
          : categoryIconKey as String?,
      dueDate: identical(dueDate, _sentinel)
          ? this.dueDate
          : dueDate as DateTime?,
      priority: priority ?? this.priority,
      isCompleted: isCompleted ?? this.isCompleted,
      notes: notes ?? this.notes,
      subtasks: subtasks ?? this.subtasks,
      reminderOffsets: reminderOffsets ?? this.reminderOffsets,
      recurrenceRule: identical(recurrenceRule, _sentinel)
          ? this.recurrenceRule
          : recurrenceRule as TaskRecurrenceRule?,
      recurrenceParentId: identical(recurrenceParentId, _sentinel)
          ? this.recurrenceParentId
          : recurrenceParentId as String?,
      createdAt: identical(createdAt, _sentinel)
          ? this.createdAt
          : createdAt as DateTime?,
      updatedAt: identical(updatedAt, _sentinel)
          ? this.updatedAt
          : updatedAt as DateTime?,
      completedAt: identical(completedAt, _sentinel)
          ? this.completedAt
          : completedAt as DateTime?,
    );
  }
}
