import 'assignment_item.dart';
import 'assignment_subtask_item.dart';

const Object _sentinel = Object();

/// Sentinel nilai filter mata kuliah untuk menyaring tugas pribadi (tanpa mata kuliah).
const String kPersonalCourseFilterValue = '__personal__';

/// State filter lanjutan pada halaman Tugas 2.0.
class TaskFilterState {
  const TaskFilterState({
    this.status = AssignmentFilter.all,
    this.courseId,
    this.categoryId,
    this.priority,
  });

  final AssignmentFilter status;

  /// `null` = semua mata kuliah, [kPersonalCourseFilterValue] = hanya tugas pribadi,
  /// nilai lainnya = ID mata kuliah spesifik.
  final String? courseId;
  final int? categoryId;
  final AssignmentPriority? priority;

  bool get isPersonalOnly => courseId == kPersonalCourseFilterValue;

  bool get hasAdvancedFilters =>
      courseId != null || categoryId != null || priority != null;

  bool get hasAnyFilter => status != AssignmentFilter.all || hasAdvancedFilters;

  int get advancedFilterCount {
    var count = 0;
    if (courseId != null) count++;
    if (categoryId != null) count++;
    if (priority != null) count++;
    return count;
  }

  TaskFilterState copyWith({
    AssignmentFilter? status,
    Object? courseId = _sentinel,
    Object? categoryId = _sentinel,
    Object? priority = _sentinel,
  }) {
    return TaskFilterState(
      status: status ?? this.status,
      courseId: identical(courseId, _sentinel)
          ? this.courseId
          : courseId as String?,
      categoryId: identical(categoryId, _sentinel)
          ? this.categoryId
          : categoryId as int?,
      priority: identical(priority, _sentinel)
          ? this.priority
          : priority as AssignmentPriority?,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is TaskFilterState &&
        other.status == status &&
        other.courseId == courseId &&
        other.categoryId == categoryId &&
        other.priority == priority;
  }

  @override
  int get hashCode => Object.hash(status, courseId, categoryId, priority);
}

/// Kelompok waktu standar untuk mode pengelompokan `TaskGroupingMode.byDueBucket`.
enum TaskTimeBucket {
  overdue('bucket:overdue', 'Terlambat'),
  today('bucket:today', 'Hari ini'),
  tomorrow('bucket:tomorrow', 'Besok'),
  thisWeek('bucket:this_week', 'Minggu ini'),
  later('bucket:later', 'Nanti'),
  noDueDate('bucket:no_due_date', 'Tanpa tenggat'),
  completed('completed', 'Selesai');

  const TaskTimeBucket(this.groupId, this.label);

  final String groupId;
  final String label;
}

/// Penanda gaya warna header grup tugas.
enum TaskGroupAccent {
  danger,
  warning,
  primary,
  success,
  neutral,
  course,
  category,
}

/// Satu grup tampilan daftar tugas pada halaman Tugas 2.0.
class TaskGroup {
  const TaskGroup({
    required this.id,
    required this.title,
    required this.items,
    this.accent = TaskGroupAccent.neutral,
    this.courseCode,
    this.colorValue,
    this.iconKey,
    this.isCompletedGroup = false,
  });

  final String id;
  final String title;
  final List<AssignmentItem> items;
  final TaskGroupAccent accent;
  final String? courseCode;
  final int? colorValue;
  final String? iconKey;
  final bool isCompletedGroup;
}

/// Hasil aksi centang / selesaikan tugas untuk menampilkan umpan balik & Urungkan.
class TaskCompletionResult {
  const TaskCompletionResult({
    required this.succeeded,
    required this.isNowCompleted,
    this.generatedNextTask,
    this.errorMessage,
  });

  final bool succeeded;
  final bool isNowCompleted;

  /// Instans tugas berikutnya yang otomatis dibuat bila tugas berulang diselesaikan.
  final AssignmentItem? generatedNextTask;
  final String? errorMessage;
}

/// Draft data tugas yang diteruskan dari tambah cepat, duplikat, atau detail mata kuliah
/// menuju halaman form penuh (`TaskFormView`).
class TaskFormDraft {
  const TaskFormDraft({
    this.title = '',
    this.courseId,
    this.categoryId,
    this.dueDate,
    this.hasExplicitDueDate = false,
    this.priority = AssignmentPriority.medium,
    this.notes = '',
    this.subtasks = const [],
    this.reminderOffsets,
    this.recurrenceRule,
  });

  final String title;
  final String? courseId;
  final int? categoryId;
  final DateTime? dueDate;

  /// Bernilai `true` apabila [dueDate] (termasuk `null` = tanpa tenggat)
  /// memang sudah dipilih pengguna di tambah cepat atau disalin dari duplikat.
  final bool hasExplicitDueDate;
  final AssignmentPriority priority;
  final String notes;
  final List<AssignmentSubtaskItem> subtasks;
  final List<int>? reminderOffsets;
  final TaskRecurrenceRule? recurrenceRule;
}
