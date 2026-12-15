import 'package:flutter/foundation.dart';

import '../../../../core/utils/clock.dart';
import '../../data/models/assignment_item.dart';
import '../../data/models/assignment_subtask_item.dart';
import '../../data/repositories/task_repository.dart';

/// ViewModel untuk daftar tugas, pencarian, filter status, pengurutan,
/// serta operasi CRUD tugas akademik maupun pribadi.
class TasksViewModel extends ChangeNotifier {
  TasksViewModel({
    required this.repository,
    this.onDataChanged,
    this.clock = const SystemClock(),
  });

  final TaskRepository repository;
  final VoidCallback? onDataChanged;
  final Clock clock;

  AssignmentFilter _selectedFilter = AssignmentFilter.all;
  AssignmentSort _selectedSort = AssignmentSort.dueSoonest;
  String _searchQuery = '';
  bool _isLoading = false;
  String? _errorMessage;

  AssignmentFilter get selectedFilter => _selectedFilter;
  AssignmentSort get selectedSort => _selectedSort;
  String get searchQuery => _searchQuery;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  List<AssignmentItem> get allAssignments => repository.getAllAssignments();

  /// Mengembalikan daftar tugas yang telah disaring berdasarkan pencarian,
  /// filter status (mendatang, terlambat, selesai), dan diurutkan sesuai preferensi pengguna.
  List<AssignmentItem> get filteredAssignments {
    final now = clock.now();
    var items = _filterBySearch(allAssignments);

    items = switch (_selectedFilter) {
      AssignmentFilter.all => items,
      AssignmentFilter.upcoming =>
        items
            .where((item) => item.statusAt(now) == AssignmentStatus.upcoming)
            .toList(growable: false),
      AssignmentFilter.overdue =>
        items
            .where((item) => item.statusAt(now) == AssignmentStatus.overdue)
            .toList(growable: false),
      AssignmentFilter.completed =>
        items
            .where((item) => item.statusAt(now) == AssignmentStatus.completed)
            .toList(growable: false),
    };

    final sorted = List<AssignmentItem>.from(items);
    switch (_selectedSort) {
      case AssignmentSort.dueSoonest:
        sorted.sort(_compareDueDatesNullableLast);
        break;
      case AssignmentSort.priorityHighest:
        sorted.sort((a, b) {
          final priorityDiff = b.priority.rank.compareTo(a.priority.rank);
          if (priorityDiff != 0) return priorityDiff;
          return _compareDueDatesNullableLast(a, b);
        });
        break;
      case AssignmentSort.courseName:
        sorted.sort((a, b) {
          final nameDiff = a.displayContext.toLowerCase().compareTo(
            b.displayContext.toLowerCase(),
          );
          if (nameDiff != 0) return nameDiff;
          return _compareDueDatesNullableLast(a, b);
        });
        break;
      case AssignmentSort.newest:
        sorted.sort((a, b) {
          final epoch = DateTime.fromMillisecondsSinceEpoch(0);
          final timeA = a.createdAt ?? a.dueDate ?? epoch;
          final timeB = b.createdAt ?? b.dueDate ?? epoch;
          return timeB.compareTo(timeA);
        });
        break;
    }

    return List.unmodifiable(sorted);
  }

  /// Menghitung jumlah tugas untuk setiap filter status (dengan memperhitungkan pencarian aktif).
  int countForFilter(AssignmentFilter filter) {
    final now = clock.now();
    final items = _filterBySearch(allAssignments);

    return switch (filter) {
      AssignmentFilter.all => items.length,
      AssignmentFilter.upcoming =>
        items.where((i) => i.statusAt(now) == AssignmentStatus.upcoming).length,
      AssignmentFilter.overdue =>
        items.where((i) => i.statusAt(now) == AssignmentStatus.overdue).length,
      AssignmentFilter.completed =>
        items
            .where((i) => i.statusAt(now) == AssignmentStatus.completed)
            .length,
    };
  }

  AssignmentItem? findById(String id) => repository.getAssignmentById(id);

  void setFilter(AssignmentFilter filter) {
    if (_selectedFilter == filter) return;
    _selectedFilter = filter;
    notifyListeners();
  }

  void setSort(AssignmentSort sort) {
    if (_selectedSort == sort) return;
    _selectedSort = sort;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void clearSearch() {
    if (_searchQuery.isEmpty) return;
    _searchQuery = '';
    notifyListeners();
  }

  Future<void> refresh() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await repository.load();
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> toggleCompleted(String id) async {
    try {
      await repository.toggleCompleted(id);
      notifyListeners();
      onDataChanged?.call();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> markCompleted(String id) async {
    try {
      await repository.markCompleted(id);
      notifyListeners();
      onDataChanged?.call();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> reopenAssignment(String id) async {
    try {
      await repository.reopenAssignment(id);
      notifyListeners();
      onDataChanged?.call();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<AssignmentItem?> saveNewAssignment({
    required String title,
    String? courseId,
    String courseName = '',
    String courseCode = '',
    int? categoryId,
    DateTime? dueDate,
    required AssignmentPriority priority,
    String notes = '',
    List<AssignmentSubtaskItem> subtasks = const [],
    List<int> reminderOffsets = const [],
    TaskRecurrenceRule? recurrenceRule,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final now = clock.now();
      final newItem = AssignmentItem(
        id: '',
        title: title.trim(),
        courseId: (courseId != null && courseId.trim().isNotEmpty)
            ? courseId.trim()
            : null,
        courseName: courseName,
        courseCode: courseCode,
        categoryId: categoryId,
        dueDate: dueDate,
        priority: priority,
        notes: notes.trim(),
        subtasks: subtasks,
        reminderOffsets: reminderOffsets,
        recurrenceRule: recurrenceRule,
        createdAt: now,
        updatedAt: now,
      );
      final saved = await repository.addAssignment(newItem);
      onDataChanged?.call();
      return saved;
    } catch (e) {
      _errorMessage = e.toString();
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> saveEditedAssignment(AssignmentItem updated) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final itemToSave = updated.copyWith(updatedAt: clock.now());
      await repository.updateAssignment(itemToSave);
      onDataChanged?.call();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> deleteAssignment(String id) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await repository.deleteAssignment(id);
      onDataChanged?.call();
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  List<AssignmentItem> _filterBySearch(List<AssignmentItem> source) {
    if (_searchQuery.trim().isEmpty) return source;
    final query = _searchQuery.trim().toLowerCase();
    return source
        .where((item) {
          final titleMatch = item.title.toLowerCase().contains(query);
          final notesMatch = item.notes.toLowerCase().contains(query);
          final courseNameMatch = item.courseName.toLowerCase().contains(query);
          final courseCodeMatch = item.courseCode.toLowerCase().contains(query);
          final categoryMatch = (item.categoryName ?? '')
              .toLowerCase()
              .contains(query);
          return titleMatch ||
              notesMatch ||
              courseNameMatch ||
              courseCodeMatch ||
              categoryMatch;
        })
        .toList(growable: false);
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
