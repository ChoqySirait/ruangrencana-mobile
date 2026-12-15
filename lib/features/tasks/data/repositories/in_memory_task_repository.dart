import '../../../../core/events/app_event_bus.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/entity_id.dart';
import '../models/assignment_item.dart';
import '../models/assignment_subtask_item.dart';
import 'task_repository.dart';

/// Implementasi in-memory untuk pengujian terisolasi.
class InMemoryTaskRepository implements TaskRepository {
  InMemoryTaskRepository({this.eventBus, this.clock = const SystemClock()});

  final AppEventBus? eventBus;
  final Clock clock;
  final List<AssignmentItem> _assignments = [];
  int _nextId = 1;
  int _nextSubtaskId = 1;

  @override
  List<AssignmentItem> getAllAssignments() {
    final sorted = List<AssignmentItem>.from(_assignments)
      ..sort(SqliteTaskRepository.compareDueDatesNullableLast);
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
    SqliteTaskRepository.validateAssignment(item);
    final assignedId = EntityId.parseInt(item.id) ?? _nextId++;
    if (assignedId >= _nextId) _nextId = assignedId + 1;
    final idStr = EntityId.fromInt(assignedId);
    final saved = item.copyWith(
      id: idStr,
      subtasks: _assignSubtaskIds(idStr, item.subtasks),
    );
    _assignments.add(saved);
    eventBus?.emit(const TasksChanged());
    return saved;
  }

  @override
  Future<AssignmentItem> restoreAssignment(AssignmentItem item) async {
    SqliteTaskRepository.validateAssignment(item);
    final existingIdx = _assignments.indexWhere((i) => i.id == item.id);
    if (existingIdx != -1) {
      _assignments[existingIdx] = item;
      eventBus?.emit(const TasksChanged());
      return item;
    }
    return addAssignment(item);
  }

  @override
  Future<void> updateAssignment(AssignmentItem item) async {
    SqliteTaskRepository.validateAssignment(item);
    final index = _assignments.indexWhere((i) => i.id == item.id);
    if (index != -1) {
      _assignments[index] = item.copyWith(
        subtasks: _assignSubtaskIds(item.id, item.subtasks),
      );
      eventBus?.emit(const TasksChanged());
    }
  }

  @override
  Future<void> toggleCompleted(String id) async {
    final item = getAssignmentById(id);
    if (item == null) return;
    final nextCompleted = !item.isCompleted;
    final updated = item.copyWith(
      isCompleted: nextCompleted,
      completedAt: nextCompleted ? clock.now() : null,
      updatedAt: clock.now(),
    );
    await updateAssignment(updated);
  }

  @override
  Future<void> markCompleted(String id) async {
    final item = getAssignmentById(id);
    if (item == null || item.isCompleted) return;
    final updated = item.copyWith(
      isCompleted: true,
      completedAt: clock.now(),
      updatedAt: clock.now(),
    );
    await updateAssignment(updated);
  }

  @override
  Future<void> reopenAssignment(String id) async {
    final item = getAssignmentById(id);
    if (item == null || !item.isCompleted) return;
    final updated = item.copyWith(
      isCompleted: false,
      completedAt: null,
      updatedAt: clock.now(),
    );
    await updateAssignment(updated);
  }

  @override
  Future<AssignmentItem?> toggleSubtask(
    String assignmentId,
    int subtaskId,
    bool isDone,
  ) async {
    final index = _assignments.indexWhere((i) => i.id == assignmentId);
    if (index == -1) return null;
    final current = _assignments[index];
    final now = clock.now();
    final updatedSubtasks = current.subtasks
        .map(
          (sub) => sub.id == subtaskId
              ? sub.copyWith(isDone: isDone, updatedAt: now)
              : sub,
        )
        .toList(growable: false);
    final updated = current.copyWith(
      subtasks: List.unmodifiable(updatedSubtasks),
      updatedAt: now,
    );
    _assignments[index] = updated;
    eventBus?.emit(const TasksChanged());
    return updated;
  }

  @override
  Future<void> deleteAssignment(String id) async {
    _assignments.removeWhere((i) => i.id == id);
    eventBus?.emit(const TasksChanged());
  }

  List<AssignmentSubtaskItem> _assignSubtaskIds(
    String assignmentId,
    List<AssignmentSubtaskItem> subtasks,
  ) {
    final result = <AssignmentSubtaskItem>[];
    for (var i = 0; i < subtasks.length; i++) {
      final sub = subtasks[i];
      if (sub.title.trim().isEmpty) continue;
      final subId = sub.id > 0 ? sub.id : _nextSubtaskId++;
      if (subId >= _nextSubtaskId) _nextSubtaskId = subId + 1;
      result.add(
        sub.copyWith(
          id: subId,
          assignmentId: assignmentId,
          title: sub.title.trim(),
          sortOrder: i,
        ),
      );
    }
    return List.unmodifiable(result);
  }
}
