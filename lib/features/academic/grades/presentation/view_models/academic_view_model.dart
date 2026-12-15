import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../../core/errors/error_mapper.dart';
import '../../../../../core/events/app_event_bus.dart';
import '../../data/models/academic_overview.dart';
import '../../data/repositories/academic_repository.dart';

/// ViewModel untuk halaman Akademik (ringkasan IPS, IPK, nilai mata kuliah,
/// dan progres studi).
class AcademicViewModel extends ChangeNotifier {
  AcademicViewModel({required this.repository, this.eventBus}) {
    _overview = repository.getAcademicOverview();
    _eventSub = eventBus?.stream.listen(_handleEvent);
  }

  final AcademicRepository repository;
  final AppEventBus? eventBus;

  StreamSubscription<AppEvent>? _eventSub;
  bool _disposed = false;

  late AcademicOverview _overview;
  AcademicOverview get overview => _overview;

  /// Rasio progres SKS yang telah lulus terhadap target kelulusan.
  double get sksProgressRatio {
    if (_overview.targetGraduationSks <= 0) return 0;
    return (_overview.totalPassedSks / _overview.targetGraduationSks).clamp(
      0.0,
      1.0,
    );
  }

  /// Rasio total SKS yang ditempuh (lulus lampau + aktif) terhadap target kelulusan.
  double get enrolledSksRatio {
    if (_overview.targetGraduationSks <= 0) return 0;
    return (_overview.totalEnrolledSks / _overview.targetGraduationSks).clamp(
      0.0,
      1.0,
    );
  }

  void refresh() {
    if (_disposed) return;
    _overview = repository.getAcademicOverview();
    notifyListeners();
  }

  Future<void> _handleEvent(AppEvent event) async {
    try {
      switch (event) {
        case CoursesChanged():
        case TermChanged():
        case GradingScaleChanged():
          await repository.load();
          refresh();
        case SettingsChanged():
        case DataReloaded():
          refresh();
        case TasksChanged():
        case SchedulesChanged():
        case ProfileChanged():
        case DayChanged():
        case AppResumed():
          break;
      }
    } catch (e, st) {
      AppLogger.error(
        'AcademicViewModel',
        'Gagal menyegarkan ringkasan akademik',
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
