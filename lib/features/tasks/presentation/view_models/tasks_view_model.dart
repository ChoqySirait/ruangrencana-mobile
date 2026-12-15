import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/errors/error_mapper.dart';
import '../../../../core/events/app_event_bus.dart';
import '../../../../core/settings/app_settings.dart';
import '../../../../core/settings/settings_repository.dart';
import '../../../../core/utils/clock.dart';
import '../../data/models/assignment_item.dart';
import '../../data/models/assignment_subtask_item.dart';
import '../../data/models/task_category_item.dart';
import '../../data/models/task_filter_state.dart';
import '../../data/repositories/task_category_repository.dart';
import '../../data/repositories/task_repository.dart';
import '../../data/services/task_list_organizer.dart';
import '../../data/services/task_recurrence_calculator.dart';

/// ViewModel untuk daftar tugas 2.0: optimistic update dengan rollback aman,
/// memoisasi hasil filter/urutan/pengelompokan, debounce pencarian ~250 ms,
/// preferensi pengaturan tugas, recurrence otomatis, serta operasi CRUD tugas & subtugas.
class TasksViewModel extends ChangeNotifier {
  TasksViewModel({
    required this.repository,
    this.categoryRepository,
    this.settingsRepository,
    this.eventBus,
    this.clock = const SystemClock(),
  }) {
    final initialSettings = _settings;
    _selectedSort = initialSettings.defaultTaskSort;
    _groupingMode = initialSettings.defaultTaskGrouping;
    _lastDefaultSort = initialSettings.defaultTaskSort;
    _lastDefaultGrouping = initialSettings.defaultTaskGrouping;
    _eventSub = eventBus?.stream.listen(_handleEvent);
  }

  static const Duration searchDebounceDuration = Duration(milliseconds: 250);

  final TaskRepository repository;
  final TaskCategoryRepository? categoryRepository;
  final SettingsRepository? settingsRepository;
  final AppEventBus? eventBus;
  final Clock clock;

  StreamSubscription<AppEvent>? _eventSub;
  Timer? _searchDebounceTimer;
  bool _disposed = false;

  TaskFilterState _filterState = const TaskFilterState();
  late AssignmentSort _selectedSort;
  late TaskGroupingMode _groupingMode;
  late AssignmentSort _lastDefaultSort;
  late TaskGroupingMode _lastDefaultGrouping;

  String _searchQuery = '';
  bool _showHiddenCompleted = false;
  bool _isLoading = false;
  String? _errorMessage;

  // Overlay optimistic per ID agar mutasi cepat berurutan tidak saling menimpa.
  final Map<String, AssignmentItem> _optimisticUpserts = {};
  final Set<String> _optimisticDeletions = {};

  // Grup yang sedang diciutkan; grup Selesai default terciut.
  final Set<String> _collapsedGroupIds = {TaskTimeBucket.completed.groupId};

  // Cache memoisasi
  bool _cacheValid = false;
  List<AssignmentItem> _memoAll = const [];
  OrganizedTasksResult _memoOrganized = const OrganizedTasksResult(
    filtered: [],
    groups: [],
    filterCounts: {},
    hiddenCompletedCount: 0,
  );

  AppSettings get _settings =>
      settingsRepository?.current ?? AppSettings.defaults;

  TaskFilterState get filterState => _filterState;
  AssignmentFilter get selectedFilter => _filterState.status;
  AssignmentSort get selectedSort => _selectedSort;
  TaskGroupingMode get groupingMode => _groupingMode;
  String get searchQuery => _searchQuery;
  bool get showHiddenCompleted => _showHiddenCompleted;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int get urgentThresholdHours => _settings.urgentThresholdHours;
  int? get hideCompletedAfterDays => _settings.hideCompletedAfterDays;
  bool get use24HourFormat => _settings.use24HourFormat;
  List<int> get defaultReminderOffsets => _settings.defaultReminderOffsets;

  List<TaskCategoryItem> get categories =>
      categoryRepository?.getAllCategories() ?? const [];

  List<AssignmentItem> get allAssignments {
    _ensureComputed();
    return _memoAll;
  }

  List<AssignmentItem> get filteredAssignments {
    _ensureComputed();
    return _memoOrganized.filtered;
  }

  List<TaskGroup> get groupedAssignments {
    _ensureComputed();
    return _memoOrganized.groups;
  }

  int get hiddenCompletedCount {
    _ensureComputed();
    return _memoOrganized.hiddenCompletedCount;
  }

  int countForFilter(AssignmentFilter filter) {
    _ensureComputed();
    return _memoOrganized.filterCounts[filter] ?? 0;
  }

  bool isGroupCollapsed(String groupId) {
    if (groupId == TaskTimeBucket.completed.groupId &&
        _filterState.status == AssignmentFilter.completed) {
      return false;
    }
    return _collapsedGroupIds.contains(groupId);
  }

  void toggleGroupCollapsed(String groupId) {
    if (!_collapsedGroupIds.remove(groupId)) {
      _collapsedGroupIds.add(groupId);
    }
    _safeNotify();
  }

  AssignmentItem? findById(String id) {
    if (_optimisticDeletions.contains(id)) return null;
    return _optimisticUpserts[id] ?? repository.getAssignmentById(id);
  }

  void setFilter(AssignmentFilter filter) {
    if (_filterState.status == filter) return;
    _filterState = _filterState.copyWith(status: filter);
    _invalidateAndNotify();
  }

  void applyFilterState(TaskFilterState next) {
    if (_filterState == next) return;
    _filterState = next;
    _invalidateAndNotify();
  }

  void clearCourseFilter() {
    if (_filterState.courseId == null) return;
    _filterState = _filterState.copyWith(courseId: null);
    _invalidateAndNotify();
  }

  void clearCategoryFilter() {
    if (_filterState.categoryId == null) return;
    _filterState = _filterState.copyWith(categoryId: null);
    _invalidateAndNotify();
  }

  void clearPriorityFilter() {
    if (_filterState.priority == null) return;
    _filterState = _filterState.copyWith(priority: null);
    _invalidateAndNotify();
  }

  void resetFilters() {
    if (!_filterState.hasAnyFilter) return;
    _filterState = const TaskFilterState();
    _invalidateAndNotify();
  }

  void setSort(AssignmentSort sort) {
    if (_selectedSort == sort) return;
    _selectedSort = sort;
    _invalidateAndNotify();
  }

  void setGroupingMode(TaskGroupingMode mode) {
    if (_groupingMode == mode) return;
    _groupingMode = mode;
    _invalidateAndNotify();
  }

  void toggleShowHiddenCompleted() {
    _showHiddenCompleted = !_showHiddenCompleted;
    _invalidateAndNotify();
  }

  void setSearchQuery(String query) {
    _searchDebounceTimer?.cancel();
    if (query.trim().isEmpty) {
      if (_searchQuery.isEmpty) return;
      _searchQuery = '';
      _invalidateAndNotify();
      return;
    }
    _searchDebounceTimer = Timer(searchDebounceDuration, () {
      if (_disposed || _searchQuery == query) return;
      _searchQuery = query;
      _invalidateAndNotify();
    });
  }

  void clearSearch() {
    _searchDebounceTimer?.cancel();
    if (_searchQuery.isEmpty) return;
    _searchQuery = '';
    _invalidateAndNotify();
  }

  Future<void> refresh() async {
    _isLoading = true;
    _errorMessage = null;
    _safeNotify();

    try {
      await Future.wait([
        repository.load(),
        if (categoryRepository != null) categoryRepository!.load(),
      ]);
      _cacheValid = false;
    } catch (e, st) {
      AppLogger.error('TasksViewModel', 'Gagal memuat daftar tugas', e, st);
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal memuat daftar tugas. Silakan tarik untuk menyegarkan.',
      );
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<TaskCompletionResult> toggleCompleted(String id) async {
    final current = findById(id);
    if (current == null) {
      return const TaskCompletionResult(
        succeeded: false,
        isNowCompleted: false,
        errorMessage: 'Tugas tidak ditemukan.',
      );
    }
    return current.isCompleted ? reopenAssignment(id) : markCompleted(id);
  }

  Future<TaskCompletionResult> markCompleted(String id) async {
    final current = findById(id);
    if (current == null) {
      return const TaskCompletionResult(
        succeeded: false,
        isNowCompleted: false,
        errorMessage: 'Tugas tidak ditemukan.',
      );
    }
    if (current.isCompleted) {
      return const TaskCompletionResult(succeeded: true, isNowCompleted: true);
    }

    final now = clock.now();
    _optimisticUpserts[id] = current.copyWith(
      isCompleted: true,
      completedAt: now,
      updatedAt: now,
    );
    _errorMessage = null;
    _invalidateAndNotify();

    try {
      await repository.markCompleted(id);
      _optimisticUpserts.remove(id);

      AssignmentItem? generatedNext;
      final nextInstance = TaskRecurrenceCalculator.buildNextInstance(
        current,
        now: now,
      );
      if (nextInstance != null) {
        generatedNext = await repository.addAssignment(nextInstance);
      }

      _invalidateAndNotify();
      return TaskCompletionResult(
        succeeded: true,
        isNowCompleted: true,
        generatedNextTask: generatedNext,
      );
    } catch (e, st) {
      _optimisticUpserts.remove(id);
      AppLogger.error('TasksViewModel', 'Gagal menandai tugas selesai', e, st);
      final msg = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal menandai tugas selesai. Perubahan dikembalikan.',
      );
      _errorMessage = msg;
      _invalidateAndNotify();
      return TaskCompletionResult(
        succeeded: false,
        isNowCompleted: false,
        errorMessage: msg,
      );
    }
  }

  Future<TaskCompletionResult> reopenAssignment(String id) async {
    final current = findById(id);
    if (current == null) {
      return const TaskCompletionResult(
        succeeded: false,
        isNowCompleted: false,
        errorMessage: 'Tugas tidak ditemukan.',
      );
    }
    if (!current.isCompleted) {
      return const TaskCompletionResult(succeeded: true, isNowCompleted: false);
    }

    final now = clock.now();
    _optimisticUpserts[id] = current.copyWith(
      isCompleted: false,
      completedAt: null,
      updatedAt: now,
    );
    _errorMessage = null;
    _invalidateAndNotify();

    try {
      await repository.reopenAssignment(id);
      _optimisticUpserts.remove(id);
      _invalidateAndNotify();
      return const TaskCompletionResult(succeeded: true, isNowCompleted: false);
    } catch (e, st) {
      _optimisticUpserts.remove(id);
      AppLogger.error('TasksViewModel', 'Gagal membuka kembali tugas', e, st);
      final msg = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal membuka kembali tugas. Perubahan dikembalikan.',
      );
      _errorMessage = msg;
      _invalidateAndNotify();
      return TaskCompletionResult(
        succeeded: false,
        isNowCompleted: true,
        errorMessage: msg,
      );
    }
  }

  /// Mengurungkan penyelesaian tugas: membuka kembali tugas asal dan menghapus
  /// instans tugas berulang berikutnya bila baru saja otomatis dibuat.
  Future<bool> undoCompletion(String id, {String? generatedNextTaskId}) async {
    final reopened = await reopenAssignment(id);
    if (!reopened.succeeded) return false;
    if (generatedNextTaskId != null) {
      await deleteAssignment(generatedNextTaskId);
    }
    return true;
  }

  Future<bool> toggleSubtask(String assignmentId, int subtaskId) async {
    final current = findById(assignmentId);
    if (current == null) return false;
    final idx = current.subtasks.indexWhere((s) => s.id == subtaskId);
    if (idx == -1) return false;

    final nextDone = !current.subtasks[idx].isDone;
    final now = clock.now();
    _optimisticUpserts[assignmentId] = current.copyWith(
      subtasks: List.unmodifiable([
        for (final s in current.subtasks)
          s.id == subtaskId ? s.copyWith(isDone: nextDone, updatedAt: now) : s,
      ]),
      updatedAt: now,
    );
    _errorMessage = null;
    _invalidateAndNotify();

    try {
      await repository.toggleSubtask(assignmentId, subtaskId, nextDone);
      _optimisticUpserts.remove(assignmentId);
      _invalidateAndNotify();
      return true;
    } catch (e, st) {
      _optimisticUpserts.remove(assignmentId);
      AppLogger.error('TasksViewModel', 'Gagal memperbarui subtugas', e, st);
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal memperbarui subtugas. Perubahan dikembalikan.',
      );
      _invalidateAndNotify();
      return false;
    }
  }

  Future<AssignmentItem?> saveNewAssignment({
    required String title,
    String? courseId,
    String courseName = '',
    String courseCode = '',
    int? courseColorValue,
    int? categoryId,
    DateTime? dueDate,
    required AssignmentPriority priority,
    String notes = '',
    List<AssignmentSubtaskItem> subtasks = const [],
    List<int> reminderOffsets = const [],
    TaskRecurrenceRule? recurrenceRule,
    String? recurrenceParentId,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _safeNotify();

    try {
      final now = clock.now();
      final category = categoryId != null
          ? categoryRepository?.getCategoryById(categoryId)
          : null;
      final newItem = AssignmentItem(
        id: '',
        title: title.trim(),
        courseId: (courseId != null && courseId.trim().isNotEmpty)
            ? courseId.trim()
            : null,
        courseName: courseName,
        courseCode: courseCode,
        courseColorValue: courseColorValue,
        categoryId: categoryId,
        categoryName: category?.name,
        categoryColorValue: category?.colorValue,
        categoryIconKey: category?.iconKey,
        dueDate: dueDate,
        priority: priority,
        notes: notes.trim(),
        subtasks: subtasks,
        reminderOffsets: dueDate == null ? const [] : reminderOffsets,
        recurrenceRule: dueDate == null ? null : recurrenceRule,
        recurrenceParentId: recurrenceParentId,
        createdAt: now,
        updatedAt: now,
      );
      final saved = await repository.addAssignment(newItem);
      _cacheValid = false;
      return saved;
    } catch (e, st) {
      AppLogger.error('TasksViewModel', 'Gagal menyimpan tugas baru', e, st);
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal menyimpan tugas baru. Periksa isian lalu coba lagi.',
      );
      return null;
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<bool> saveEditedAssignment(AssignmentItem updated) async {
    final itemToSave = updated.copyWith(
      updatedAt: clock.now(),
      reminderOffsets: updated.dueDate == null
          ? const []
          : updated.reminderOffsets,
      recurrenceRule: updated.dueDate == null ? null : updated.recurrenceRule,
    );
    _optimisticUpserts[updated.id] = itemToSave;
    _errorMessage = null;
    _invalidateAndNotify();

    try {
      await repository.updateAssignment(itemToSave);
      _optimisticUpserts.remove(updated.id);
      _invalidateAndNotify();
      return true;
    } catch (e, st) {
      _optimisticUpserts.remove(updated.id);
      AppLogger.error('TasksViewModel', 'Gagal memperbarui tugas', e, st);
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal menyimpan perubahan tugas. Perubahan dikembalikan.',
      );
      _invalidateAndNotify();
      return false;
    }
  }

  Future<AssignmentItem?> deleteAssignment(String id) async {
    final snapshot = findById(id);
    if (snapshot == null) return null;

    _optimisticDeletions.add(id);
    _errorMessage = null;
    _invalidateAndNotify();

    try {
      await repository.deleteAssignment(id);
      _optimisticDeletions.remove(id);
      _invalidateAndNotify();
      return snapshot;
    } catch (e, st) {
      _optimisticDeletions.remove(id);
      AppLogger.error('TasksViewModel', 'Gagal menghapus tugas', e, st);
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal menghapus tugas. Data tugas dikembalikan.',
      );
      _invalidateAndNotify();
      return null;
    }
  }

  Future<bool> restoreAssignment(AssignmentItem item) async {
    _optimisticDeletions.remove(item.id);
    _optimisticUpserts[item.id] = item;
    _errorMessage = null;
    _invalidateAndNotify();

    try {
      await repository.restoreAssignment(item);
      _optimisticUpserts.remove(item.id);
      _invalidateAndNotify();
      return true;
    } catch (e, st) {
      _optimisticUpserts.remove(item.id);
      AppLogger.error('TasksViewModel', 'Gagal memulihkan tugas', e, st);
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal memulihkan tugas. Silakan coba lagi.',
      );
      _invalidateAndNotify();
      return false;
    }
  }

  void _ensureComputed() {
    if (_cacheValid) return;

    final baseList = repository.getAllAssignments();
    final effective = <AssignmentItem>[];
    final seenIds = <String>{};
    for (final item in baseList) {
      if (_optimisticDeletions.contains(item.id)) continue;
      effective.add(_optimisticUpserts[item.id] ?? item);
      seenIds.add(item.id);
    }
    for (final entry in _optimisticUpserts.entries) {
      if (!seenIds.contains(entry.key) &&
          !_optimisticDeletions.contains(entry.key)) {
        effective.add(entry.value);
      }
    }
    _memoAll = List.unmodifiable(effective);

    _memoOrganized = TaskListOrganizer.organize(
      source: _memoAll,
      filterState: _filterState,
      searchQuery: _searchQuery,
      sort: _selectedSort,
      groupingMode: _groupingMode,
      categories: categories,
      now: clock.now(),
      hideCompletedAfterDays: hideCompletedAfterDays,
      showHiddenCompleted: _showHiddenCompleted,
    );
    _cacheValid = true;
  }

  Future<void> _handleEvent(AppEvent event) async {
    switch (event) {
      case TasksChanged(:final categoriesChanged):
        if (categoriesChanged) {
          await refresh();
        } else {
          _invalidateAndNotify();
        }
      case CoursesChanged():
      case TermChanged():
        await refresh();
      case SettingsChanged():
        final nextSettings = _settings;
        if (nextSettings.defaultTaskSort != _lastDefaultSort) {
          _selectedSort = nextSettings.defaultTaskSort;
          _lastDefaultSort = nextSettings.defaultTaskSort;
        }
        if (nextSettings.defaultTaskGrouping != _lastDefaultGrouping) {
          _groupingMode = nextSettings.defaultTaskGrouping;
          _lastDefaultGrouping = nextSettings.defaultTaskGrouping;
        }
        _invalidateAndNotify();
      case DayChanged():
      case AppResumed():
      case DataReloaded():
        _invalidateAndNotify();
      case SchedulesChanged():
      case GradingScaleChanged():
      case ProfileChanged():
        break;
    }
  }

  void _invalidateAndNotify() {
    _cacheValid = false;
    _safeNotify();
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _searchDebounceTimer?.cancel();
    unawaited(_eventSub?.cancel());
    super.dispose();
  }
}
