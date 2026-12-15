import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/errors/error_mapper.dart';
import '../../../../core/events/app_event_bus.dart';
import '../../../../core/settings/settings_repository.dart';
import '../../../../core/utils/clock.dart';
import '../../data/models/schedule_item.dart';
import '../../data/repositories/schedule_repository.dart';

/// ViewModel untuk halaman Jadwal Kuliah mingguan.
class ScheduleViewModel extends ChangeNotifier {
  ScheduleViewModel({
    required this.repository,
    this.settingsRepository,
    this.eventBus,
    this.clock = const SystemClock(),
    int? initialDayOfWeek,
  }) {
    final days = activeWeekdays;
    final desired = initialDayOfWeek ?? clock.now().weekday;
    _selectedDayOfWeek = days.contains(desired) ? desired : days.first;
    _eventSub = eventBus?.stream.listen(_handleEvent);
  }

  final ScheduleRepository repository;
  final SettingsRepository? settingsRepository;
  final AppEventBus? eventBus;
  final Clock clock;

  StreamSubscription<AppEvent>? _eventSub;
  bool _disposed = false;
  late int _selectedDayOfWeek;

  /// Daftar hari kuliah default bila [settingsRepository] tidak disediakan.
  static const List<int> activeDays = [1, 2, 3, 4, 5, 6];

  /// Daftar hari kuliah aktif sesuai pengaturan pengguna (termasuk Sabtu/Minggu).
  List<int> get activeWeekdays {
    final configured = settingsRepository?.current.activeWeekdays;
    if (configured != null && configured.isNotEmpty) {
      return configured;
    }
    return activeDays;
  }

  int get selectedDayOfWeek => _selectedDayOfWeek;

  bool get hasAnySchedule => repository.getAllSchedules().isNotEmpty;

  List<ScheduleItem> get schedulesForSelectedDay =>
      repository.getSchedulesForDay(_selectedDayOfWeek);

  int classCountForDay(int dayOfWeek) =>
      repository.getSchedulesForDay(dayOfWeek).length;

  int get totalSksForSelectedDay =>
      schedulesForSelectedDay.fold<int>(0, (sum, item) => sum + item.sks);

  void selectDay(int dayOfWeek) {
    if (_selectedDayOfWeek == dayOfWeek) return;
    _selectedDayOfWeek = dayOfWeek;
    notifyListeners();
  }

  Future<void> refresh() async {
    try {
      await repository.load();
      _syncSelectedDayWithActiveWeekdays();
      if (!_disposed) {
        notifyListeners();
      }
    } catch (e, st) {
      AppLogger.error('ScheduleViewModel', 'Gagal memuat ulang jadwal', e, st);
    }
  }

  void _syncSelectedDayWithActiveWeekdays() {
    final days = activeWeekdays;
    if (!days.contains(_selectedDayOfWeek)) {
      _selectedDayOfWeek = days.first;
    }
  }

  Future<void> _handleEvent(AppEvent event) async {
    switch (event) {
      case SchedulesChanged():
      case CoursesChanged():
      case TermChanged():
        await refresh();
      case SettingsChanged():
      case DataReloaded():
        _syncSelectedDayWithActiveWeekdays();
        if (!_disposed) {
          notifyListeners();
        }
      case DayChanged():
        if (!_disposed) {
          notifyListeners();
        }
      case TasksChanged():
      case GradingScaleChanged():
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
