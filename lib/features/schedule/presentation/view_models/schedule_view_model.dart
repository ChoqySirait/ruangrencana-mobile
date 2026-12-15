import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/errors/error_mapper.dart';
import '../../../../core/events/app_event_bus.dart';
import '../../../../core/settings/app_settings.dart';
import '../../../../core/settings/settings_repository.dart';
import '../../../../core/utils/clock.dart';
import '../../../academic/terms/data/models/academic_term_item.dart';
import '../../../academic/terms/data/repositories/term_repository.dart';
import '../../../calendar/data/repositories/academic_event_repository.dart';
import '../../data/models/schedule_item.dart';
import '../../data/repositories/schedule_repository.dart';
import '../../data/services/class_timeline_service.dart';

/// ViewModel untuk halaman Jadwal Kuliah 2.0 (tampilan Hari timeline & Minggu
/// timetable), terintegrasi dengan [ClassTimelineService], preferensi jadwal,
/// agenda hari libur, serta pembaruan waktu langsung.
class ScheduleViewModel extends ChangeNotifier {
  ScheduleViewModel({
    required this.repository,
    this.settingsRepository,
    this.academicEventRepository,
    this.termRepository,
    this.eventBus,
    this.clock = const SystemClock(),
    ClassTimelineService? timelineService,
    int? initialDayOfWeek,
    bool enableLiveTicker = true,
  }) : _timelineService =
           timelineService ?? ClassTimelineService(clock: clock) {
    _lastSettingsDefaultView =
        settingsRepository?.current.scheduleDefaultView ??
        ScheduleDefaultView.day;
    _viewMode = _lastSettingsDefaultView;

    final days = activeWeekdays;
    final desired = initialDayOfWeek ?? clock.now().toLocal().weekday;
    _selectedDayOfWeek = days.contains(desired) ? desired : days.first;

    _eventSub = eventBus?.stream.listen(_handleEvent);
    if (enableLiveTicker) {
      _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
        if (!_disposed) {
          notifyListeners();
        }
      });
    }
  }

  final ScheduleRepository repository;
  final SettingsRepository? settingsRepository;
  final AcademicEventRepository? academicEventRepository;
  final TermRepository? termRepository;
  final AppEventBus? eventBus;
  final Clock clock;
  final ClassTimelineService _timelineService;

  StreamSubscription<AppEvent>? _eventSub;
  Timer? _ticker;
  bool _disposed = false;
  late int _selectedDayOfWeek;
  late ScheduleDefaultView _viewMode;
  late ScheduleDefaultView _lastSettingsDefaultView;
  String? _errorMessage;

  /// Daftar hari kuliah default bila [settingsRepository] tidak disediakan.
  static const List<int> activeDays = [1, 2, 3, 4, 5, 6];

  /// Daftar hari kuliah aktif terurut sesuai `weekStartsOn` (Senin/Minggu).
  List<int> get activeWeekdays {
    final configured = settingsRepository?.current.activeWeekdays;
    final rawDays = (configured != null && configured.isNotEmpty)
        ? configured
        : activeDays;
    return ClassTimelineService.orderedWeekdays(
      activeWeekdays: rawDays,
      weekStartsOn: weekStartsOn,
    );
  }

  int get weekStartsOn => settingsRepository?.current.weekStartsOn ?? 1;
  bool get use24HourFormat =>
      settingsRepository?.current.use24HourFormat ?? true;
  ScheduleDefaultView get viewMode => _viewMode;
  String? get errorMessage => _errorMessage;

  DateTime get now => clock.now().toLocal();
  int get todayWeekday => now.weekday;
  int get selectedDayOfWeek => _selectedDayOfWeek;

  int get selectedDayIndex {
    final idx = activeWeekdays.indexOf(_selectedDayOfWeek);
    return idx >= 0 ? idx : 0;
  }

  bool get isSelectedDayToday => _selectedDayOfWeek == todayWeekday;
  bool get isTodayInActiveWeekdays => activeWeekdays.contains(todayWeekday);

  AcademicTermItem? get activeTerm => termRepository?.getActiveSemester();

  bool get hasAnySchedule =>
      repository.getAllSchedules().any((item) => item.isActiveTerm);

  /// Snapshot status kelas berlangsung & kelas berikutnya untuk waktu sekarang.
  ClassTimelineSnapshot get timelineSnapshot {
    return _timelineService.evaluate(
      schedules: repository.getAllSchedules(),
      activeWeekdays: activeWeekdays,
      activeTerm: activeTerm,
      academicEvents: academicEventRepository?.getAllEvents() ?? const [],
      now: now,
    );
  }

  List<ScheduleItem> schedulesForDay(int dayOfWeek) {
    return repository.getSchedulesForDay(dayOfWeek);
  }

  List<ScheduleItem> get schedulesForSelectedDay =>
      schedulesForDay(_selectedDayOfWeek);

  List<DayTimelineEntry> timelineEntriesForDay(int dayOfWeek) {
    return ClassTimelineService.buildDayTimeline(schedulesForDay(dayOfWeek));
  }

  Set<String> conflictingIdsForDay(int dayOfWeek) {
    return ClassTimelineService.findConflictingScheduleIds(
      schedulesForDay(dayOfWeek),
    );
  }

  bool hasConflictOnDay(int dayOfWeek) =>
      conflictingIdsForDay(dayOfWeek).isNotEmpty;

  bool get hasAnyConflict => activeWeekdays.any(hasConflictOnDay);

  int classCountForDay(int dayOfWeek) => schedulesForDay(dayOfWeek).length;

  int totalSksForDay(int dayOfWeek) =>
      schedulesForDay(dayOfWeek).fold<int>(0, (sum, item) => sum + item.sks);

  int get totalSksForSelectedDay => totalSksForDay(_selectedDayOfWeek);

  void selectDay(int dayOfWeek) {
    if (_selectedDayOfWeek == dayOfWeek) return;
    _selectedDayOfWeek = dayOfWeek;
    _safeNotify();
  }

  void selectDayByIndex(int index) {
    final days = activeWeekdays;
    if (index < 0 || index >= days.length) return;
    selectDay(days[index]);
  }

  void selectToday() {
    final days = activeWeekdays;
    final target = days.contains(todayWeekday) ? todayWeekday : days.first;
    final changed = _selectedDayOfWeek != target;
    _selectedDayOfWeek = target;
    if (changed) {
      _safeNotify();
    }
  }

  void setViewMode(ScheduleDefaultView mode) {
    if (_viewMode == mode) return;
    _viewMode = mode;
    _safeNotify();
  }

  void toggleViewMode() {
    setViewMode(
      _viewMode == ScheduleDefaultView.day
          ? ScheduleDefaultView.week
          : ScheduleDefaultView.day,
    );
  }

  Future<List<ScheduleItem>> checkConflict({
    required int weekday,
    required String startTime,
    required String endTime,
    int? courseId,
  }) async {
    try {
      return await repository.findConflictingSchedules(
        weekday: weekday,
        startTime: startTime,
        endTime: endTime,
        courseId: courseId,
      );
    } catch (e, st) {
      AppLogger.error(
        'ScheduleViewModel',
        'Gagal memeriksa bentrok jadwal',
        e,
        st,
      );
      return const [];
    }
  }

  Future<bool> quickAddSchedule({
    required int courseId,
    required int weekday,
    required String startTime,
    required String endTime,
    required String classroom,
    ScheduleSessionType sessionType = ScheduleSessionType.lecture,
  }) async {
    _errorMessage = null;
    try {
      await repository.addSchedule(
        courseId: courseId,
        weekday: weekday,
        startTime: startTime,
        endTime: endTime,
        classroom: classroom,
        sessionType: sessionType,
      );
      if (activeWeekdays.contains(weekday)) {
        _selectedDayOfWeek = weekday;
      }
      _safeNotify();
      return true;
    } catch (e, st) {
      AppLogger.error(
        'ScheduleViewModel',
        'Gagal menambah jadwal cepat',
        e,
        st,
      );
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal menyimpan jadwal kelas. Periksa jam lalu coba lagi.',
      );
      _safeNotify();
      return false;
    }
  }

  Future<void> refresh() async {
    try {
      await repository.load();
      _syncSelectedDayWithActiveWeekdays();
      _safeNotify();
    } catch (e, st) {
      AppLogger.error('ScheduleViewModel', 'Gagal memuat ulang jadwal', e, st);
    }
  }

  void _syncSelectedDayWithActiveWeekdays() {
    final days = activeWeekdays;
    if (!days.contains(_selectedDayOfWeek)) {
      _selectedDayOfWeek = days.contains(todayWeekday)
          ? todayWeekday
          : days.first;
    }
  }

  Future<void> _handleEvent(AppEvent event) async {
    switch (event) {
      case SchedulesChanged():
      case CoursesChanged():
      case TermChanged():
        await refresh();
      case SettingsChanged():
        final nextDefault =
            settingsRepository?.current.scheduleDefaultView ??
            ScheduleDefaultView.day;
        if (nextDefault != _lastSettingsDefaultView) {
          _lastSettingsDefaultView = nextDefault;
          _viewMode = nextDefault;
        }
        _syncSelectedDayWithActiveWeekdays();
        _safeNotify();
      case DataReloaded():
        _syncSelectedDayWithActiveWeekdays();
        _safeNotify();
      case DayChanged():
      case AppResumed():
        _safeNotify();
      case TasksChanged():
      case GradingScaleChanged():
      case ProfileChanged():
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
    _ticker?.cancel();
    unawaited(_eventSub?.cancel());
    super.dispose();
  }
}
