import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/events/app_event_bus.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../schedule/data/models/schedule_item.dart';
import '../../../schedule/data/repositories/schedule_repository.dart';
import '../../../tasks/data/models/assignment_item.dart';
import '../../../tasks/data/repositories/task_repository.dart';

/// ViewModel untuk Kalender Akademik.
/// Mengintegrasikan jadwal perkuliahan mingguan aktif dan tenggat tugas
/// dari basis data SQLite secara dinamis tanpa duplikasi entitas.
class CalendarViewModel extends ChangeNotifier {
  CalendarViewModel({
    required this.taskRepository,
    required this.scheduleRepository,
    this.eventBus,
    this.clock = const SystemClock(),
    DateTime? initialDate,
  }) {
    final now = initialDate ?? clock.now();
    _focusedMonth = DateTime(now.year, now.month, 1);
    _selectedDate = DateTime(now.year, now.month, now.day);
    _eventSub = eventBus?.stream.listen(_handleEvent);
  }

  final TaskRepository taskRepository;
  final ScheduleRepository scheduleRepository;
  final AppEventBus? eventBus;
  final Clock clock;

  StreamSubscription<AppEvent>? _eventSub;
  bool _disposed = false;

  late DateTime _focusedMonth;
  late DateTime _selectedDate;

  DateTime get focusedMonth => _focusedMonth;
  DateTime get selectedDate => _selectedDate;

  void selectDate(DateTime date) {
    _selectedDate = DateTime(date.year, date.month, date.day);
    if (_selectedDate.year != _focusedMonth.year ||
        _selectedDate.month != _focusedMonth.month) {
      _focusedMonth = DateTime(_selectedDate.year, _selectedDate.month, 1);
    }
    notifyListeners();
  }

  void previousMonth() {
    _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month - 1, 1);
    notifyListeners();
  }

  void nextMonth() {
    _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1, 1);
    notifyListeners();
  }

  void goToToday() {
    final now = clock.now();
    _focusedMonth = DateTime(now.year, now.month, 1);
    _selectedDate = DateTime(now.year, now.month, now.day);
    notifyListeners();
  }

  /// Jadwal perkuliahan pada tanggal tertentu (berdasarkan hari dalam seminggu: weekday 1-7).
  List<ScheduleItem> getSchedulesForDate(DateTime date) {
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

  bool hasClassesOnDate(DateTime date) => getSchedulesForDate(date).isNotEmpty;

  bool hasAssignmentsOnDate(DateTime date) =>
      getAssignmentsForDate(date).isNotEmpty;

  List<ScheduleItem> get selectedDateSchedules =>
      getSchedulesForDate(_selectedDate);

  List<AssignmentItem> get selectedDateAssignments =>
      getAssignmentsForDate(_selectedDate);

  int get totalEventsOnSelectedDate =>
      selectedDateSchedules.length + selectedDateAssignments.length;

  /// Nama bulan dan tahun dalam bahasa Indonesia (`intl` `id_ID`).
  String get focusedMonthName => DateFormatter.monthYear(_focusedMonth);

  void _handleEvent(AppEvent event) {
    if (_disposed) return;
    switch (event) {
      case TasksChanged():
      case SchedulesChanged():
      case CoursesChanged():
      case TermChanged():
      case DayChanged():
      case DataReloaded():
        notifyListeners();
      case GradingScaleChanged():
      case SettingsChanged():
      case ProfileChanged():
      case AppResumed():
        break;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_eventSub?.cancel());
    super.dispose();
  }
}
