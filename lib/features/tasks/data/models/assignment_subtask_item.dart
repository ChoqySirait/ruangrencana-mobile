import 'dart:convert';

const Object _sentinel = Object();

/// Model subtugas milik satu tugas (tabel `assignment_subtasks`).
class AssignmentSubtaskItem {
  const AssignmentSubtaskItem({
    this.id = 0,
    required this.assignmentId,
    required this.title,
    this.isDone = false,
    this.sortOrder = 0,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final String assignmentId;
  final String title;
  final bool isDone;
  final int sortOrder;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  AssignmentSubtaskItem copyWith({
    int? id,
    String? assignmentId,
    String? title,
    bool? isDone,
    int? sortOrder,
    Object? createdAt = _sentinel,
    Object? updatedAt = _sentinel,
  }) {
    return AssignmentSubtaskItem(
      id: id ?? this.id,
      assignmentId: assignmentId ?? this.assignmentId,
      title: title ?? this.title,
      isDone: isDone ?? this.isDone,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: identical(createdAt, _sentinel)
          ? this.createdAt
          : createdAt as DateTime?,
      updatedAt: identical(updatedAt, _sentinel)
          ? this.updatedAt
          : updatedAt as DateTime?,
    );
  }
}

/// Frekuensi pengulangan tugas berulang.
enum TaskRecurrenceFrequency {
  weekly('weekly', 'Setiap minggu'),
  biweekly('biweekly', 'Setiap 2 minggu'),
  monthly('monthly', 'Setiap bulan');

  const TaskRecurrenceFrequency(this.jsonValue, this.label);

  final String jsonValue;
  final String label;

  static TaskRecurrenceFrequency? tryParse(String? value) {
    return switch (value) {
      'weekly' => TaskRecurrenceFrequency.weekly,
      'biweekly' => TaskRecurrenceFrequency.biweekly,
      'monthly' => TaskRecurrenceFrequency.monthly,
      _ => null,
    };
  }
}

/// Aturan pengulangan tugas dalam format JSON ringan (`recurrence_rule`).
class TaskRecurrenceRule {
  const TaskRecurrenceRule({required this.frequency, this.until});

  final TaskRecurrenceFrequency frequency;
  final DateTime? until;

  String toJsonString() {
    return jsonEncode({
      'freq': frequency.jsonValue,
      'until': until?.toUtc().toIso8601String(),
    });
  }

  static TaskRecurrenceRule? tryParseJson(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final freq = TaskRecurrenceFrequency.tryParse(decoded['freq'] as String?);
      if (freq == null) return null;
      final untilRaw = decoded['until'] as String?;
      final until = untilRaw != null ? DateTime.tryParse(untilRaw) : null;
      return TaskRecurrenceRule(frequency: freq, until: until);
    } on FormatException {
      return null;
    }
  }

  TaskRecurrenceRule copyWith({
    TaskRecurrenceFrequency? frequency,
    Object? until = _sentinel,
  }) {
    return TaskRecurrenceRule(
      frequency: frequency ?? this.frequency,
      until: identical(until, _sentinel) ? this.until : until as DateTime?,
    );
  }
}
