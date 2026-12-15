import '../../../../core/utils/clock.dart';
import '../../../academic/terms/data/models/academic_term_item.dart';
import '../../../calendar/data/models/academic_event_item.dart';
import '../models/schedule_item.dart';

/// Informasi kelas yang sedang berlangsung saat ini.
class OngoingClassInfo {
  const OngoingClassInfo({
    required this.schedule,
    required this.startDateTime,
    required this.endDateTime,
    required this.progress,
    required this.remainingMinutes,
    required this.elapsedMinutes,
  });

  final ScheduleItem schedule;
  final DateTime startDateTime;
  final DateTime endDateTime;

  /// Progres berjalannya kelas dalam rentang `0.0` hingga `1.0`.
  final double progress;

  /// Sisa durasi kelas dalam menit (minimal 0).
  final int remainingMinutes;

  /// Durasi yang telah berjalan dalam menit (minimal 0).
  final int elapsedMinutes;
}

/// Informasi kelas berikutnya dalam rentang hingga 7 hari ke depan.
class UpcomingClassInfo {
  const UpcomingClassInfo({
    required this.schedule,
    required this.occurrenceDate,
    required this.startDateTime,
    required this.endDateTime,
    required this.startsInMinutes,
    required this.daysFromToday,
  });

  final ScheduleItem schedule;

  /// Tanggal kalender lokal terjadinya kelas berikutnya (tanpa komponen jam).
  final DateTime occurrenceDate;
  final DateTime startDateTime;
  final DateTime endDateTime;

  /// Menit menuju waktu mulai kelas.
  final int startsInMinutes;

  /// Selisih hari kalender dari hari ini (`0` = hari ini, `1` = besok, dst.).
  final int daysFromToday;

  bool get isToday => daysFromToday == 0;
  bool get isTomorrow => daysFromToday == 1;
}

/// Status ringkas waktu kelas relatif terhadap saat evaluasi.
class ClassTimelineSnapshot {
  const ClassTimelineSnapshot({
    required this.evaluatedAt,
    required this.isWithinActiveTerm,
    required this.isTodayHoliday,
    required this.isTodayActiveWeekday,
    this.todayHolidayEvent,
    this.currentClass,
    this.ongoingClasses = const [],
    this.nextClass,
  });

  final DateTime evaluatedAt;

  /// Bernilai `true` bila hari ini berada di dalam rentang tanggal semester aktif
  /// (atau semester aktif tidak membatasi tanggal mulai/selesai).
  final bool isWithinActiveTerm;

  /// Bernilai `true` bila terdapat agenda akademik bertipe libur pada hari ini.
  final bool isTodayHoliday;

  /// Bernilai `true` bila hari ini termasuk dalam `activeWeekdays`.
  final bool isTodayActiveWeekday;

  final AcademicEventItem? todayHolidayEvent;

  /// Kelas utama yang sedang berlangsung sekarang (`null` bila tidak ada).
  final OngoingClassInfo? currentClass;

  /// Seluruh kelas yang sedang berlangsung (lebih dari 1 jika terjadi bentrok).
  final List<OngoingClassInfo> ongoingClasses;

  /// Kelas berikutnya dalam 7 hari ke depan yang menghormati hari aktif,
  /// rentang tanggal semester, serta hari libur.
  final UpcomingClassInfo? nextClass;

  bool get hasOngoingConflict => ongoingClasses.length > 1;
}

/// Satu entri dalam daftar timeline harian: sesi kelas atau jeda istirahat.
sealed class DayTimelineEntry {
  const DayTimelineEntry({
    required this.startMinutes,
    required this.endMinutes,
  });

  final int startMinutes;
  final int endMinutes;
}

/// Entri sesi kelas pada timeline harian.
final class ClassTimelineEntry extends DayTimelineEntry {
  const ClassTimelineEntry({
    required this.schedule,
    required super.startMinutes,
    required super.endMinutes,
    this.conflictingWith = const [],
  });

  final ScheduleItem schedule;

  /// Daftar sesi lain pada hari yang sama yang waktunya tumpang tindih.
  final List<ScheduleItem> conflictingWith;

  bool get isConflicting => conflictingWith.isNotEmpty;
  int get durationMinutes => (endMinutes - startMinutes).clamp(0, 1440);
}

/// Entri jeda/istirahat antar-kelas pada timeline harian.
final class BreakTimelineEntry extends DayTimelineEntry {
  const BreakTimelineEntry({
    required super.startMinutes,
    required super.endMinutes,
    required this.durationMinutes,
  });

  final int durationMinutes;
}

/// Layanan logika murni untuk menghitung kelas sedang berlangsung, kelas
/// berikutnya (hingga 7 hari ke depan), jeda antar-kelas, serta bentrok jadwal.
///
/// Dirancang bebas ketergantungan UI agar dapat dipakai bersama oleh fitur
/// Jadwal (F05), Beranda (F07), dan Notifikasi (F08).
class ClassTimelineService {
  const ClassTimelineService({this.clock = const SystemClock()});

  final Clock clock;

  /// Mengonversi teks jam `HH:mm` menjadi jumlah menit sejak tengah malam.
  static int parseTimeToMinutes(String hhmm) {
    final parts = hhmm.trim().split(':');
    if (parts.length != 2) return 0;
    final h = int.tryParse(parts[0]) ?? 0;
    final m = int.tryParse(parts[1]) ?? 0;
    return (h.clamp(0, 23) * 60) + m.clamp(0, 59);
  }

  /// Mengonversi menit sejak tengah malam ke string `HH:mm`.
  static String formatMinutesToHHmm(int totalMinutes) {
    final safe = totalMinutes.clamp(0, 23 * 60 + 59);
    final h = (safe ~/ 60).toString().padLeft(2, '0');
    final m = (safe % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }

  /// Memformat durasi menit menjadi label ringkas Bahasa Indonesia
  /// (mis. `"45 m"`, `"1 j"`, `"1 j 30 m"`).
  static String formatDuration(int minutes) {
    if (minutes <= 0) return '0 m';
    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    if (hours == 0) return '$mins m';
    if (mins == 0) return '$hours j';
    return '$hours j $mins m';
  }

  /// Mengurutkan [activeWeekdays] sesuai [weekStartsOn] (`1` = Senin, `7` = Minggu).
  static List<int> orderedWeekdays({
    required List<int> activeWeekdays,
    int weekStartsOn = 1,
  }) {
    final baseOrder = weekStartsOn == 7
        ? const [7, 1, 2, 3, 4, 5, 6]
        : const [1, 2, 3, 4, 5, 6, 7];
    final validSet = activeWeekdays.where((d) => d >= 1 && d <= 7).toSet();
    final targetSet = validSet.isEmpty ? const {1, 2, 3, 4, 5} : validSet;
    return baseOrder
        .where((day) => targetSet.contains(day))
        .toList(growable: false);
  }

  /// Memeriksa apakah [date] berada dalam rentang tanggal semester [term]
  /// secara inklusif. Bila [term] null atau tanggal mulai/selesai belum diatur,
  /// bagian batas yang kosong dianggap tidak membatasi.
  static bool isDateWithinTerm(DateTime date, AcademicTermItem? term) {
    if (term == null) return true;
    final target = DateTime(date.year, date.month, date.day);
    if (term.startDate != null) {
      final start = DateTime(
        term.startDate!.year,
        term.startDate!.month,
        term.startDate!.day,
      );
      if (target.isBefore(start)) return false;
    }
    if (term.endDate != null) {
      final end = DateTime(
        term.endDate!.year,
        term.endDate!.month,
        term.endDate!.day,
      );
      if (target.isAfter(end)) return false;
    }
    return true;
  }

  /// Mencari agenda hari libur pertama yang mencakup [date].
  static AcademicEventItem? findHolidayOn(
    DateTime date,
    List<AcademicEventItem> events,
  ) {
    for (final event in events) {
      if (event.eventType == AcademicEventType.holiday &&
          event.coversDate(date)) {
        return event;
      }
    }
    return null;
  }

  /// Memeriksa apakah dua rentang menit `[startA, endA)` dan `[startB, endB)`
  /// saling tumpang tindih.
  static bool intervalsOverlap(int startA, int endA, int startB, int endB) {
    return startA < endB && startB < endA;
  }

  /// Mengembalikan peta `scheduleId -> daftar sesi yang bentrok` untuk satu hari.
  static Map<String, List<ScheduleItem>> buildConflictMap(
    List<ScheduleItem> daySchedules,
  ) {
    final map = <String, List<ScheduleItem>>{};
    for (var i = 0; i < daySchedules.length; i++) {
      final a = daySchedules[i];
      final aStart = parseTimeToMinutes(a.startTime);
      final aEnd = parseTimeToMinutes(a.endTime);
      for (var j = i + 1; j < daySchedules.length; j++) {
        final b = daySchedules[j];
        final bStart = parseTimeToMinutes(b.startTime);
        final bEnd = parseTimeToMinutes(b.endTime);
        if (intervalsOverlap(aStart, aEnd, bStart, bEnd)) {
          map.putIfAbsent(a.id, () => []).add(b);
          map.putIfAbsent(b.id, () => []).add(a);
        }
      }
    }
    return map.map((key, value) => MapEntry(key, List.unmodifiable(value)));
  }

  /// Mengembalikan himpunan ID jadwal yang bentrok pada satu hari.
  static Set<String> findConflictingScheduleIds(
    List<ScheduleItem> daySchedules,
  ) {
    return buildConflictMap(daySchedules).keys.toSet();
  }

  /// Menyusun daftar timeline harian terurut lengkap dengan penanda bentrok dan
  /// jeda antar-kelas (minimal [minBreakMinutes] menit).
  static List<DayTimelineEntry> buildDayTimeline(
    List<ScheduleItem> daySchedules, {
    int minBreakMinutes = 5,
  }) {
    if (daySchedules.isEmpty) return const [];

    final sorted = _sortSchedules(daySchedules);
    final conflictMap = buildConflictMap(sorted);
    final entries = <DayTimelineEntry>[];
    int? runningMaxEnd;

    for (final item in sorted) {
      final startMin = parseTimeToMinutes(item.startTime);
      final endMin = parseTimeToMinutes(item.endTime);

      if (runningMaxEnd != null &&
          startMin - runningMaxEnd >= minBreakMinutes) {
        entries.add(
          BreakTimelineEntry(
            startMinutes: runningMaxEnd,
            endMinutes: startMin,
            durationMinutes: startMin - runningMaxEnd,
          ),
        );
      }

      entries.add(
        ClassTimelineEntry(
          schedule: item,
          startMinutes: startMin,
          endMinutes: endMin,
          conflictingWith: conflictMap[item.id] ?? const [],
        ),
      );

      if (runningMaxEnd == null || endMin > runningMaxEnd) {
        runningMaxEnd = endMin;
      }
    }

    return List.unmodifiable(entries);
  }

  /// Mengevaluasi kelas sedang berlangsung dan kelas berikutnya pada [now]
  /// (default: `clock.now()`).
  ClassTimelineSnapshot evaluate({
    required List<ScheduleItem> schedules,
    List<int> activeWeekdays = const [1, 2, 3, 4, 5],
    AcademicTermItem? activeTerm,
    List<AcademicEventItem> academicEvents = const [],
    DateTime? now,
  }) {
    final localNow = (now ?? clock.now()).toLocal();
    final today = DateTime(localNow.year, localNow.month, localNow.day);

    final activeDaysSet = activeWeekdays.where((d) => d >= 1 && d <= 7).toSet();
    final effectiveActiveDays = activeDaysSet.isEmpty
        ? const {1, 2, 3, 4, 5}
        : activeDaysSet;

    final activeTermSchedules = schedules
        .where((s) => s.isActiveTerm)
        .toList(growable: false);

    final schedulesByDay = <int, List<ScheduleItem>>{};
    for (final item in activeTermSchedules) {
      schedulesByDay.putIfAbsent(item.dayOfWeek, () => []).add(item);
    }
    for (final key in schedulesByDay.keys.toList()) {
      schedulesByDay[key] = _sortSchedules(schedulesByDay[key]!);
    }

    final isWithinTerm = isDateWithinTerm(today, activeTerm);
    final todayHoliday = findHolidayOn(today, academicEvents);
    final isTodayHoliday = todayHoliday != null;
    final isTodayActive = effectiveActiveDays.contains(today.weekday);

    // 1. Cari kelas yang sedang berlangsung hari ini
    final ongoing = <OngoingClassInfo>[];
    if (isWithinTerm && !isTodayHoliday && isTodayActive) {
      final todayList = schedulesByDay[today.weekday] ?? const [];
      for (final item in todayList) {
        final startMin = parseTimeToMinutes(item.startTime);
        final endMin = parseTimeToMinutes(item.endTime);
        if (endMin <= startMin) continue;

        final startDt = DateTime(
          today.year,
          today.month,
          today.day,
          startMin ~/ 60,
          startMin % 60,
        );
        final endDt = DateTime(
          today.year,
          today.month,
          today.day,
          endMin ~/ 60,
          endMin % 60,
        );

        if (!localNow.isBefore(startDt) && localNow.isBefore(endDt)) {
          final totalSeconds = endDt.difference(startDt).inSeconds;
          final elapsedSeconds = localNow.difference(startDt).inSeconds;
          final remainingSeconds = endDt.difference(localNow).inSeconds;

          final progress = totalSeconds > 0
              ? (elapsedSeconds / totalSeconds).clamp(0.0, 1.0)
              : 0.0;
          final remainingMinutes = (remainingSeconds / 60).ceil().clamp(
            0,
            1440,
          );
          final elapsedMinutes = (elapsedSeconds ~/ 60).clamp(0, 1440);

          ongoing.add(
            OngoingClassInfo(
              schedule: item,
              startDateTime: startDt,
              endDateTime: endDt,
              progress: progress,
              remainingMinutes: remainingMinutes,
              elapsedMinutes: elapsedMinutes,
            ),
          );
        }
      }
    }

    // 2. Cari kelas berikutnya dalam 7 hari ke depan (termasuk sisa hari ini)
    UpcomingClassInfo? nextClass;
    final termEndDate = activeTerm?.endDate == null
        ? null
        : DateTime(
            activeTerm!.endDate!.year,
            activeTerm.endDate!.month,
            activeTerm.endDate!.day,
          );

    for (var dayOffset = 0; dayOffset <= 7; dayOffset++) {
      final candidateDate = DateTime(
        today.year,
        today.month,
        today.day + dayOffset,
      );

      if (termEndDate != null && candidateDate.isAfter(termEndDate)) {
        break;
      }
      if (!isDateWithinTerm(candidateDate, activeTerm)) {
        continue;
      }
      if (!effectiveActiveDays.contains(candidateDate.weekday)) {
        continue;
      }
      if (findHolidayOn(candidateDate, academicEvents) != null) {
        continue;
      }

      final dayList = schedulesByDay[candidateDate.weekday] ?? const [];
      for (final item in dayList) {
        final startMin = parseTimeToMinutes(item.startTime);
        final endMin = parseTimeToMinutes(item.endTime);
        if (endMin <= startMin) continue;

        final startDt = DateTime(
          candidateDate.year,
          candidateDate.month,
          candidateDate.day,
          startMin ~/ 60,
          startMin % 60,
        );
        final endDt = DateTime(
          candidateDate.year,
          candidateDate.month,
          candidateDate.day,
          endMin ~/ 60,
          endMin % 60,
        );

        if (dayOffset == 0 && !startDt.isAfter(localNow)) {
          continue;
        }

        final startsInMinutes = (startDt.difference(localNow).inSeconds / 60)
            .ceil()
            .clamp(1, 20000);
        nextClass = UpcomingClassInfo(
          schedule: item,
          occurrenceDate: candidateDate,
          startDateTime: startDt,
          endDateTime: endDt,
          startsInMinutes: startsInMinutes,
          daysFromToday: dayOffset,
        );
        break;
      }

      if (nextClass != null) break;
    }

    return ClassTimelineSnapshot(
      evaluatedAt: localNow,
      isWithinActiveTerm: isWithinTerm,
      isTodayHoliday: isTodayHoliday,
      isTodayActiveWeekday: isTodayActive,
      todayHolidayEvent: todayHoliday,
      currentClass: ongoing.isNotEmpty ? ongoing.first : null,
      ongoingClasses: List.unmodifiable(ongoing),
      nextClass: nextClass,
    );
  }

  static List<ScheduleItem> _sortSchedules(List<ScheduleItem> items) {
    final sorted = List<ScheduleItem>.from(items);
    sorted.sort((a, b) {
      final startCmp = parseTimeToMinutes(a.startTime)
          .compareTo(parseTimeToMinutes(b.startTime));
      if (startCmp != 0) return startCmp;
      final endCmp = parseTimeToMinutes(a.endTime)
          .compareTo(parseTimeToMinutes(b.endTime));
      if (endCmp != 0) return endCmp;
      return a.courseCode.compareTo(b.courseCode);
    });
    return sorted;
  }
}
