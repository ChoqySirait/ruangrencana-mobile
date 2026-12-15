import '../../../../core/utils/date_formatter.dart';
import '../models/assignment_item.dart';
import '../models/assignment_subtask_item.dart';

/// Fungsi murni penghitungan jadwal & instans berikutnya untuk tugas berulang.
///
/// Tidak memiliki ketergantungan Flutter atau IO sehingga siap diuji secara
/// terisolasi di Fase 11 (termasuk kasus akhir bulan, tahun kabisat, batas `until`,
/// dan konsistensi jam zona waktu lokal).
abstract final class TaskRecurrenceCalculator {
  /// Mengembalikan jumlah hari dalam bulan [month] (1..12) pada [year].
  static int daysInMonth(int year, int month) {
    // Hari ke-0 bulan berikutnya dalam DateTime Dart = hari terakhir bulan ini.
    return DateTime(year, month + 1, 0).day;
  }

  /// Menghitung tanggal & jam tenggat berikutnya dalam **waktu lokal** berdasarkan
  /// [currentDue] dan [rule].
  ///
  /// Mengembalikan `null` apabila tanggal berikutnya melampaui batas `rule.until`.
  static DateTime? nextDueDate(DateTime currentDue, TaskRecurrenceRule rule) {
    final local = currentDue.toLocal();

    final DateTime candidate;
    switch (rule.frequency) {
      case TaskRecurrenceFrequency.weekly:
        candidate = DateTime(
          local.year,
          local.month,
          local.day + 7,
          local.hour,
          local.minute,
          local.second,
        );
      case TaskRecurrenceFrequency.biweekly:
        candidate = DateTime(
          local.year,
          local.month,
          local.day + 14,
          local.hour,
          local.minute,
          local.second,
        );
      case TaskRecurrenceFrequency.monthly:
        final nextMonthZeroBased =
            local.month; // month is 1-based -> +1 = 0-based index
        final targetYear = local.year + (nextMonthZeroBased ~/ 12);
        final targetMonth = (nextMonthZeroBased % 12) + 1;
        final maxDay = daysInMonth(targetYear, targetMonth);
        final clampedDay = local.day > maxDay ? maxDay : local.day;
        candidate = DateTime(
          targetYear,
          targetMonth,
          clampedDay,
          local.hour,
          local.minute,
          local.second,
        );
    }

    final until = rule.until;
    if (until != null) {
      final untilLocal = until.toLocal();
      final untilEndOfDay = DateTime(
        untilLocal.year,
        untilLocal.month,
        untilLocal.day,
        23,
        59,
        59,
      );
      if (candidate.isAfter(untilEndOfDay)) {
        return null;
      }
    }

    return candidate;
  }

  /// Membangun tepat **satu** instans tugas berikutnya saat [completedTask]
  /// diselesaikan: menyalin judul, mata kuliah, kategori, prioritas, pengingat,
  /// catatan, aturan pengulangan, mereset status seluruh subtugas menjadi belum
  /// selesai, dan menautkan `recurrenceParentId` ke induk asal.
  static AssignmentItem? buildNextInstance(
    AssignmentItem completedTask, {
    required DateTime now,
  }) {
    final rule = completedTask.recurrenceRule;
    final dueDate = completedTask.dueDate;
    if (rule == null || dueDate == null) return null;

    final nextDue = nextDueDate(dueDate, rule);
    if (nextDue == null) return null;

    final resetSubtasks = completedTask.subtasks
        .map(
          (sub) => AssignmentSubtaskItem(
            id: 0,
            assignmentId: '',
            title: sub.title,
            isDone: false,
            sortOrder: sub.sortOrder,
            createdAt: now,
            updatedAt: now,
          ),
        )
        .toList(growable: false);

    return AssignmentItem(
      id: '',
      title: completedTask.title,
      courseId: completedTask.courseId,
      courseName: completedTask.courseName,
      courseCode: completedTask.courseCode,
      courseColorValue: completedTask.courseColorValue,
      categoryId: completedTask.categoryId,
      categoryName: completedTask.categoryName,
      categoryColorValue: completedTask.categoryColorValue,
      categoryIconKey: completedTask.categoryIconKey,
      dueDate: nextDue,
      priority: completedTask.priority,
      isCompleted: false,
      notes: completedTask.notes,
      subtasks: List.unmodifiable(resetSubtasks),
      reminderOffsets: List.unmodifiable(completedTask.reminderOffsets),
      recurrenceRule: rule,
      recurrenceParentId: completedTask.recurrenceParentId ?? completedTask.id,
      createdAt: now,
      updatedAt: now,
      completedAt: null,
    );
  }

  /// Menghasilkan keterangan ramah Bahasa Indonesia untuk aturan pengulangan.
  static String describeRule(TaskRecurrenceRule rule) {
    final until = rule.until;
    if (until == null) {
      return rule.frequency.label;
    }
    return '${rule.frequency.label} hingga ${DateFormatter.shortDate(until)}';
  }
}
