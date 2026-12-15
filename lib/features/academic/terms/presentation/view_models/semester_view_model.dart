import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:ruangrencana/core/errors/error_mapper.dart';
import 'package:ruangrencana/core/events/app_event_bus.dart';
import 'package:ruangrencana/features/academic/grades/data/repositories/academic_repository.dart';
import 'package:ruangrencana/features/academic/terms/data/models/academic_term_item.dart';

/// ViewModel untuk manajemen semester akademik (melihat daftar, aktivasi, tambah, edit, hapus).
class SemesterViewModel extends ChangeNotifier {
  SemesterViewModel({required this.repository, this.eventBus}) {
    refresh();
    _eventSub = eventBus?.stream.listen(_handleEvent);
  }

  final AcademicRepository repository;
  final AppEventBus? eventBus;

  StreamSubscription<AppEvent>? _eventSub;
  bool _disposed = false;

  List<AcademicTermItem> _semesters = const [];
  AcademicTermItem? _activeSemester;
  bool _isLoading = false;
  String? _errorMessage;

  List<AcademicTermItem> get semesters => _semesters;
  AcademicTermItem? get activeSemester => _activeSemester;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Daftar semester lampau (selesai atau tidak aktif).
  List<AcademicTermItem> get historicalSemesters =>
      _semesters.where((s) => !s.isActive).toList(growable: false);

  void refresh() {
    if (_disposed) return;
    _semesters = repository.getAllSemesters();
    _activeSemester = repository.getActiveSemester();
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> setActiveSemester(int id) async {
    _isLoading = true;
    _errorMessage = null;
    _safeNotify();

    try {
      await repository.setActiveSemester(id);
      refresh();
      return true;
    } catch (e, st) {
      AppLogger.error(
        'SemesterViewModel',
        'Gagal mengaktifkan semester',
        e,
        st,
      );
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal mengaktifkan semester. Silakan coba lagi.',
      );
      return false;
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<int?> createSemester({
    required String academicYear,
    required String semesterName,
    required int semesterNumber,
    DateTime? startDate,
    DateTime? endDate,
    int? gradingScaleId,
    bool makeActive = false,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _safeNotify();

    try {
      final newId = await repository.createSemester(
        academicYear: academicYear,
        semesterName: semesterName,
        semesterNumber: semesterNumber,
        startDate: startDate,
        endDate: endDate,
        gradingScaleId: gradingScaleId,
        makeActive: makeActive,
      );
      refresh();
      return newId;
    } catch (e, st) {
      AppLogger.error('SemesterViewModel', 'Gagal membuat semester', e, st);
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal membuat semester baru. Periksa isian lalu coba lagi.',
      );
      return null;
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<bool> updateSemester({
    required int id,
    required String academicYear,
    required String semesterName,
    required int semesterNumber,
    DateTime? startDate,
    DateTime? endDate,
    int? gradingScaleId,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _safeNotify();

    try {
      await repository.updateSemester(
        id: id,
        academicYear: academicYear,
        semesterName: semesterName,
        semesterNumber: semesterNumber,
        startDate: startDate,
        endDate: endDate,
        gradingScaleId: gradingScaleId,
      );
      refresh();
      return true;
    } catch (e, st) {
      AppLogger.error('SemesterViewModel', 'Gagal memperbarui semester', e, st);
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal memperbarui data semester. Silakan coba lagi.',
      );
      return false;
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<bool> deleteSemester(int id) async {
    _isLoading = true;
    _errorMessage = null;
    _safeNotify();

    try {
      await repository.deleteSemester(id);
      refresh();
      return true;
    } catch (e, st) {
      AppLogger.error('SemesterViewModel', 'Gagal menghapus semester', e, st);
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal menghapus semester. Silakan coba lagi.',
      );
      return false;
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<void> _handleEvent(AppEvent event) async {
    try {
      switch (event) {
        case TermChanged():
        case CoursesChanged():
        case GradingScaleChanged():
          await repository.load();
          refresh();
        case DataReloaded():
          refresh();
        case TasksChanged():
        case SchedulesChanged():
        case SettingsChanged():
        case ProfileChanged():
        case DayChanged():
        case AppResumed():
          break;
      }
    } catch (e, st) {
      AppLogger.error(
        'SemesterViewModel',
        'Gagal menyegarkan daftar semester',
        e,
        st,
      );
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
