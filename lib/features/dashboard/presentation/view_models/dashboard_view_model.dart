import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/errors/error_mapper.dart';
import '../../../../core/events/app_event_bus.dart';
import '../../../../core/utils/clock.dart';
import '../../data/models/dashboard_summary.dart';
import '../../data/repositories/dashboard_repository.dart';

/// ViewModel untuk halaman Beranda.
///
/// Berlangganan [AppEventBus] untuk menyegarkan ringkasan otomatis saat data
/// di fitur lain berubah, saat aplikasi kembali dari background, atau berganti hari.
class DashboardViewModel extends ChangeNotifier {
  DashboardViewModel({
    required this.repository,
    this.eventBus,
    this.clock = const SystemClock(),
  }) {
    _summary = repository.loadDashboard(referenceTime: clock.now());
    _eventSub = eventBus?.stream.listen(_handleEvent);
  }

  final DashboardRepository repository;
  final AppEventBus? eventBus;
  final Clock clock;

  StreamSubscription<AppEvent>? _eventSub;
  bool _disposed = false;

  late DashboardSummary _summary;
  DashboardSummary get summary => _summary;

  String get greetingPrefix {
    final hour = clock.now().hour;
    if (hour < 11) return 'Selamat pagi';
    if (hour < 15) return 'Selamat siang';
    if (hour < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  void refresh() {
    if (_disposed) return;
    _summary = repository.loadDashboard(referenceTime: clock.now());
    notifyListeners();
  }

  Future<void> _handleEvent(AppEvent event) async {
    try {
      switch (event) {
        case TermChanged():
          await repository.reloadSources(
            profile: true,
            schedule: true,
            tasks: true,
            academic: true,
          );
          refresh();
        case CoursesChanged():
          await repository.reloadSources(
            schedule: true,
            tasks: true,
            academic: true,
          );
          refresh();
        case GradingScaleChanged():
          await repository.reloadSources(academic: true);
          refresh();
        case SchedulesChanged():
        case TasksChanged():
        case ProfileChanged():
        case SettingsChanged():
        case DayChanged():
        case AppResumed():
        case DataReloaded():
          refresh();
      }
    } catch (e, st) {
      AppLogger.error(
        'DashboardViewModel',
        'Gagal menyegarkan Beranda pasca-event ${event.runtimeType}',
        e,
        st,
      );
    }
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_eventSub?.cancel());
    super.dispose();
  }
}
