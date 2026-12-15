import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/errors/error_mapper.dart';
import '../../../../core/events/app_event_bus.dart';
import '../../../../core/settings/app_settings.dart';
import '../../../../core/settings/settings_repository.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../academic/terms/data/models/academic_term_item.dart';
import '../../../academic/terms/data/repositories/term_repository.dart';
import '../../../schedule/data/models/schedule_item.dart';
import '../../../schedule/data/repositories/schedule_repository.dart';
import '../../../schedule/data/services/class_timeline_service.dart';
import '../../../tasks/data/models/assignment_item.dart';
import '../../../tasks/data/repositories/task_repository.dart';
import '../../data/models/academic_event_item.dart';
import '../../data/repositories/academic_event_repository.dart';

/// Mode tampilan halaman Kalender Akademik.
enum CalendarViewMode {
  month('Bulan'),
  week('Minggu');

  const CalendarViewMode(this.label);
  final String label;
}

/// ViewModel untuk Kalender Akademik 2.0:
/// menyatukan jadwal kuliah (dalam rentang semester & menyembunyikan kelas saat
/// hari libur), tenggat tugas berwarna mata kuliah, serta CRUD agenda akademik
/// dengan pola optimistic update + Urungkan.
class CalendarViewModel extends ChangeNotifier {
  CalendarViewModel({
    required this.taskRepository,
    required this.scheduleRepository,
    this.academicEventRepository,
    this.termRepository,
    this.settingsRepository,
    this.eventBus,
    this.clock = const SystemClock(),
    DateTime? initialDate,
  }) {
    final now = (initialDate ?? clock.now()).toLocal();
    _focusedMonth = DateTime(now.year, now.month, 1);
    _selectedDate = DateTime(now.year, now.month, now.day);
    _eventSub = eventBus?.stream.listen(_handleEvent);
  }

  final TaskRepository taskRepository;
  final ScheduleRepository scheduleRepository;
  final AcademicEventRepository? academicEventRepository;
  final TermRepository? termRepository;
  final SettingsRepository? settingsRepository;
  final AppEventBus? eventBus;
  final Clock clock;

  StreamSubscription<AppEvent>? _eventSub;
  bool _disposed = false;

  late DateTime _focusedMonth;
  late DateTime _selectedDate;
  CalendarViewMode _viewMode = CalendarViewMode.month;
  String? _errorMessage;

  // Overlay optimistic per ID untuk CRUD agenda akademik.
  final Map<int, AcademicEventItem> _optimisticUpserts = {};
  final Set<int> _optimisticDeletions = {};
  int _tempIdSeed = -1;

  DateTime get focusedMonth => _focusedMonth;
  DateTime get selectedDate => _selectedDate;
  CalendarViewMode get viewMode => _viewMode;
  String? get errorMessage => _errorMessage;

  int get weekStartsOn => settingsRepository?.current.weekStartsOn ?? 1;
  bool get use24HourFormat =>
      settingsRepository?.current.use24HourFormat ?? true;

  List<int> get activeWeekdays {
    final configured = settingsRepository?.current.activeWeekdays;
    return (configured != null && configured.isNotEmpty)
        ? configured
        : AppSettings.defaultActiveWeekdays;
  }

  List<int> get weekdayHeaderOrder => weekStartsOn == 7
      ? const [7, 1, 2, 3, 4, 5, 6]
      : const [1, 2, 3, 4, 5, 6, 7];

  AcademicTermItem? get activeTerm => termRepository?.getActiveSemester();
  List<AcademicTermItem> get allTerms =>
      termRepository?.getAllSemesters() ?? const [];

  /// Seluruh agenda akademik aktif termasuk overlay optimistic.
  List<AcademicEventItem> get allEvents {
    final base = academicEventRepository?.getAllEvents() ?? const [];
    final merged = <AcademicEventItem>[];
    final seen = <int>{};
    for (final item in base) {
      if (_optimisticDeletions.contains(item.id)) continue;
      merged.add(_optimisticUpserts[item.id] ?? item);
      seen.add(item.id);
    }
    for (final entry in _optimisticUpserts.entries) {
      if (!seen.contains(entry.key) &&
          !_optimisticDeletions.contains(entry.key)) {
        merged.add(entry.value);
      }
    }
    merged.sort((a, b) {
      final s = a.startDate.compareTo(b.startDate);
      if (s != 0) return s;
      final e = a.endDate.compareTo(b.endDate);
      return e != 0 ? e : a.id.compareTo(b.id);
    });
    return List.unmodifiable(merged);
  }

  void setViewMode(CalendarViewMode mode) {
    if (_viewMode == mode) return;
    _viewMode = mode;
    _safeNotify();
  }

  void toggleViewMode() {
    setViewMode(
      _viewMode == CalendarViewMode.month
          ? CalendarViewMode.week
          : CalendarViewMode.month,
    );
  }

  void selectDate(DateTime date) {
    _selectedDate = DateTime(date.year, date.month, date.day);
    if (_selectedDate.year != _focusedMonth.year ||
        _selectedDate.month != _focusedMonth.month) {
      _focusedMonth = DateTime(_selectedDate.year, _selectedDate.month, 1);
    }
    _safeNotify();
  }

  void setFocusedMonth(DateTime month) {
    final normalized = DateTime(month.year, month.month, 1);
    if (_focusedMonth.year == normalized.year &&
        _focusedMonth.month == normalized.month) {
      return;
    }
    _focusedMonth = normalized;
    _safeNotify();
  }

  void previousMonth() {
    setFocusedMonth(DateTime(_focusedMonth.year, _focusedMonth.month - 1, 1));
  }

  void nextMonth() {
    setFocusedMonth(DateTime(_focusedMonth.year, _focusedMonth.month + 1, 1));
  }

  void goToToday() {
    final now = clock.now().toLocal();
    _focusedMonth = DateTime(now.year, now.month, 1);
    _selectedDate = DateTime(now.year, now.month, now.day);
    _safeNotify();
  }

  /// Awal minggu untuk [date] sesuai preferensi `weekStartsOn` (Senin/Minggu).
  DateTime startOfWeek(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    final offset = weekStartsOn == 7 ? day.weekday % 7 : day.weekday - 1;
    return DateTime(day.year, day.month, day.day - offset);
  }

  bool isDateWithinActiveTerm(DateTime date) {
    return ClassTimelineService.isDateWithinTerm(date, activeTerm);
  }

  List<AcademicEventItem> getEventsForDate(DateTime date) {
    return allEvents.where((e) => e.coversDate(date)).toList(growable: false);
  }

  bool isHolidayOn(DateTime date) {
    return getEventsForDate(date)
        .any((e) => e.eventType == AcademicEventType.holiday);
  }

  AcademicEventItem? getHolidayOn(DateTime date) {
    for (final e in getEventsForDate(date)) {
      if (e.eventType == AcademicEventType.holiday) return e;
    }
    return null;
  }

  /// Mengembalikan agenda UTS/UAS yang mencakup [date] (untuk pita ujian kalender).
  AcademicEventItem? getExamEventOn(DateTime date) {
    for (final e in getEventsForDate(date)) {
      if (e.eventType == AcademicEventType.examMid ||
          e.eventType == AcademicEventType.examFinal) {
        return e;
      }
    }
    return null;
  }

  /// Jadwal perkuliahan pada tanggal [date]: hanya tampil bila berada dalam
  /// rentang tanggal semester aktif, hari termasuk hari kuliah aktif, dan bukan hari libur.
  List<ScheduleItem> getSchedulesForDate(DateTime date) {
    if (!isDateWithinActiveTerm(date)) return const [];
    if (isHolidayOn(date)) return const [];
    if (!activeWeekdays.contains(date.weekday)) return const [];
    return scheduleRepository.getSchedulesForDay(date.weekday);
  }

  /// Daftar tugas yang memiliki tenggat pada tanggal tersebut (berdasarkan waktu lokal).
  List<AssignmentItem> getAssignmentsForDate(DateTime date) {
    return taskRepository
        .getAllAssignments()
        .where((item) {
          final due = item.dueDate;
          if (due == null) return false;
          final dueLocal = due.toLocal();
          return dueLocal.year == date.year &&
              dueLocal.month == date.month &&
              dueLocal.day == date.day;
        })
        .toList(growable: false);
  }

  List<AcademicEventItem> get selectedDateEvents =>
      getEventsForDate(_selectedDate);
  List<ScheduleItem> get selectedDateSchedules =>
      getSchedulesForDate(_selectedDate);
  List<AssignmentItem> get selectedDateAssignments =>
      getAssignmentsForDate(_selectedDate);

  bool get isSelectedDateHoliday => isHolidayOn(_selectedDate);
  bool get isSelectedDateWithinTerm => isDateWithinActiveTerm(_selectedDate);

  int get totalEventsOnSelectedDate =>
      selectedDateEvents.length +
      selectedDateSchedules.length +
      selectedDateAssignments.length;

  /// Nama bulan dan tahun dalam Bahasa Indonesia (`intl` `id_ID`).
  String get focusedMonthName => DateFormatter.monthYear(_focusedMonth);

  // --- CRUD Agenda Akademik (Optimistic) ---

  Future<bool> createEvent({
    int? academicTermId,
    required String title,
    required AcademicEventType eventType,
    required DateTime startDate,
    required DateTime endDate,
    String notes = '',
  }) async {
    final repo = academicEventRepository;
    if (repo == null) return false;

    final tempId = _tempIdSeed--;
    final now = clock.now();
    _optimisticUpserts[tempId] = AcademicEventItem(
      id: tempId,
      academicTermId: academicTermId,
      title: title.trim(),
      eventType: eventType,
      startDate: DateTime(startDate.year, startDate.month, startDate.day),
      endDate: DateTime(endDate.year, endDate.month, endDate.day),
      notes: notes.trim(),
      createdAt: now,
      updatedAt: now,
    );
    _errorMessage = null;
    _safeNotify();

    try {
      await repo.createEvent(
        academicTermId: academicTermId,
        title: title,
        eventType: eventType,
        startDate: startDate,
        endDate: endDate,
        notes: notes,
      );
      _optimisticUpserts.remove(tempId);
      _safeNotify();
      return true;
    } catch (e, st) {
      _optimisticUpserts.remove(tempId);
      AppLogger.error(
        'CalendarViewModel',
        'Gagal membuat agenda akademik',
        e,
        st,
      );
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback:
            'Gagal menyimpan agenda akademik. Periksa isian lalu coba lagi.',
      );
      _safeNotify();
      return false;
    }
  }

  Future<bool> updateEvent({
    required int id,
    int? academicTermId,
    required String title,
    required AcademicEventType eventType,
    required DateTime startDate,
    required DateTime endDate,
    String notes = '',
  }) async {
    final repo = academicEventRepository;
    if (repo == null) return false;

    final now = clock.now();
    final previous = allEvents.where((e) => e.id == id).firstOrNull;
    _optimisticUpserts[id] = AcademicEventItem(
      id: id,
      academicTermId: academicTermId,
      title: title.trim(),
      eventType: eventType,
      startDate: DateTime(startDate.year, startDate.month, startDate.day),
      endDate: DateTime(endDate.year, endDate.month, endDate.day),
      notes: notes.trim(),
      createdAt: previous?.createdAt ?? now,
      updatedAt: now,
    );
    _errorMessage = null;
    _safeNotify();

    try {
      await repo.updateEvent(
        id: id,
        academicTermId: academicTermId,
        title: title,
        eventType: eventType,
        startDate: startDate,
        endDate: endDate,
        notes: notes,
      );
      _optimisticUpserts.remove(id);
      _safeNotify();
      return true;
    } catch (e, st) {
      _optimisticUpserts.remove(id);
      AppLogger.error(
        'CalendarViewModel',
        'Gagal mengubah agenda akademik',
        e,
        st,
      );
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal memperbarui agenda akademik. Silakan coba lagi.',
      );
      _safeNotify();
      return false;
    }
  }

  Future<bool> deleteEvent(int id) async {
    final repo = academicEventRepository;
    if (repo == null) return false;

    _optimisticDeletions.add(id);
    _errorMessage = null;
    _safeNotify();

    try {
      await repo.deleteEvent(id);
      _optimisticDeletions.remove(id);
      _safeNotify();
      return true;
    } catch (e, st) {
      _optimisticDeletions.remove(id);
      AppLogger.error(
        'CalendarViewModel',
        'Gagal menghapus agenda akademik',
        e,
        st,
      );
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal menghapus agenda akademik. Silakan coba lagi.',
      );
      _safeNotify();
      return false;
    }
  }

  Future<bool> restoreEvent(AcademicEventItem item) {
    return createEvent(
      academicTermId: item.academicTermId,
      title: item.title,
      eventType: item.eventType,
      startDate: item.startDate,
      endDate: item.endDate,
      notes: item.notes,
    );
  }

  void _handleEvent(AppEvent event) {
    if (_disposed) return;
    switch (event) {
      case TasksChanged():
      case SchedulesChanged():
      case CoursesChanged():
      case TermChanged():
      case SettingsChanged():
      case DayChanged():
      case DataReloaded():
        _safeNotify();
      case GradingScaleChanged():
      case ProfileChanged():
      case AppResumed():
        break;
    }
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_eventSub?.cancel());
    super.dispose();
  }
}
