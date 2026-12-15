import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/errors/error_mapper.dart';
import '../../../../core/events/app_event_bus.dart';
import '../../../../core/utils/clock.dart';
import '../../data/models/schedule_item.dart';
import '../../data/repositories/schedule_repository.dart';

/// ViewModel untuk halaman Jadwal Kuliah mingguan.
class ScheduleViewModel extends ChangeNotifier {
  ScheduleViewModel({
    required this.repository,
    this.eventBus,
    this.clock = const SystemClock(),
    int? initialDayOfWeek,
  }) : _selectedDayOfWeek = _normalizeWeekday(
         initialDayOfWeek ?? clock.now().weekday,
       ) {
    _eventSub = eventBus?.stream.listen(_handleEvent);
  }

  final ScheduleRepository repository;
  final AppEventBus? eventBus;
  final Clock clock;

  StreamSubscription<AppEvent>? _eventSub;
  bool _disposed = false;
  int _selectedDayOfWeek;

  /// Daftar hari kuliah aktif sementara (kustomisasi penuh termasuk Minggu di F05).
  static const List<int> activeDays = [1, 2, 3, 4, 5, 6];

  int get selectedDayOfWeek => _selectedDayOfWeek;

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
      if (!_disposed) {
        notifyListeners();
      }
    } catch (e, st) {
      AppLogger.error('ScheduleViewModel', 'Gagal memuat ulang jadwal', e, st);
    }
  }

  Future<void> _handleEvent(AppEvent event) async {
    switch (event) {
      case SchedulesChanged():
      case CoursesChanged():
      case TermChanged():
        await refresh();
      case DayChanged():
        if (!_disposed) {
          notifyListeners();
        }
      case TasksChanged():
      case GradingScaleChanged():
      case SettingsChanged():
      case ProfileChanged():
      case AppResumed():
        break;
    }
  }

  static int _normalizeWeekday(int weekday) {
    if (weekday < 1 || weekday > 6) return 1;
    return weekday;
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_eventSub?.cancel());
    super.dispose();
  }
}
