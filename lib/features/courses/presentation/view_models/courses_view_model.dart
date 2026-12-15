import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:ruangrencana/core/errors/error_mapper.dart';
import 'package:ruangrencana/core/events/app_event_bus.dart';
import 'package:ruangrencana/features/academic/grades/data/repositories/academic_repository.dart';
import 'package:ruangrencana/features/academic/terms/data/models/academic_term_item.dart';
import 'package:ruangrencana/features/courses/data/models/course_item.dart';
import 'package:ruangrencana/features/courses/data/repositories/course_repository.dart';

/// ViewModel untuk daftar mata kuliah dengan penyaringan berbasis semester dan status arsip.
class CoursesViewModel extends ChangeNotifier {
  CoursesViewModel({
    required this.courseRepository,
    required this.academicRepository,
    this.eventBus,
  }) {
    _selectedTermId = academicRepository.getActiveSemester()?.id;
    _eventSub = eventBus?.stream.listen(_handleEvent);
  }

  final CourseRepository courseRepository;
  final AcademicRepository academicRepository;
  final AppEventBus? eventBus;

  StreamSubscription<AppEvent>? _eventSub;
  bool _disposed = false;

  int? _selectedTermId;
  bool _showArchived = false;
  String _searchQuery = '';
  List<CourseItem> _courses = const [];
  bool _isLoading = false;
  String? _errorMessage;

  int? get selectedTermId => _selectedTermId;
  bool get showArchived => _showArchived;
  String get searchQuery => _searchQuery;
  List<CourseItem> get courses => _courses;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  List<AcademicTermItem> get availableSemesters =>
      academicRepository.getAllSemesters();

  AcademicTermItem? get activeSemester =>
      academicRepository.getActiveSemester();

  AcademicTermItem? get currentSelectedSemester {
    if (_selectedTermId == null) return activeSemester;
    return academicRepository.getSemesterById(_selectedTermId!);
  }

  Future<void> loadCourses() async {
    _isLoading = true;
    _errorMessage = null;
    _safeNotify();

    try {
      final termId = _selectedTermId ?? activeSemester?.id;
      if (termId == null) {
        _courses = const [];
      } else {
        final fetched = await courseRepository.getCoursesBySemester(
          termId,
          includeArchived: true,
        );

        _courses = fetched
            .where((c) {
              if (!_showArchived && c.isArchived) return false;
              if (_showArchived && !c.isArchived) return false;
              if (_searchQuery.isNotEmpty) {
                final q = _searchQuery.toLowerCase();
                final matchCode = c.code.toLowerCase().contains(q);
                final matchName = c.name.toLowerCase().contains(q);
                final matchLecturer = c.lecturer.toLowerCase().contains(q);
                return matchCode || matchName || matchLecturer;
              }
              return true;
            })
            .toList(growable: false);
      }
    } catch (e, st) {
      AppLogger.error('CoursesViewModel', 'Gagal memuat mata kuliah', e, st);
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal memuat daftar mata kuliah. Silakan coba lagi.',
      );
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  void selectSemester(int? termId) {
    _selectedTermId = termId;
    unawaited(loadCourses());
  }

  void toggleShowArchived() {
    _showArchived = !_showArchived;
    unawaited(loadCourses());
  }

  void setSearchQuery(String query) {
    _searchQuery = query.trim();
    unawaited(loadCourses());
  }

  Future<bool> archiveCourse(String id) async {
    try {
      await courseRepository.archiveCourse(id);
      await loadCourses();
      return true;
    } catch (e, st) {
      AppLogger.error(
        'CoursesViewModel',
        'Gagal mengarsipkan mata kuliah',
        e,
        st,
      );
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal mengarsipkan mata kuliah. Silakan coba lagi.',
      );
      _safeNotify();
      return false;
    }
  }

  Future<bool> unarchiveCourse(String id) async {
    try {
      await courseRepository.unarchiveCourse(id);
      await loadCourses();
      return true;
    } catch (e, st) {
      AppLogger.error(
        'CoursesViewModel',
        'Gagal membuka arsip mata kuliah',
        e,
        st,
      );
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal membuka arsip mata kuliah. Silakan coba lagi.',
      );
      _safeNotify();
      return false;
    }
  }

  Future<bool> deleteCourse(String id, {bool force = false}) async {
    try {
      await courseRepository.deleteCourse(id, force: force);
      await loadCourses();
      return true;
    } catch (e, st) {
      AppLogger.error('CoursesViewModel', 'Gagal menghapus mata kuliah', e, st);
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal menghapus mata kuliah. Silakan coba lagi.',
      );
      _safeNotify();
      return false;
    }
  }

  Future<void> _handleEvent(AppEvent event) async {
    switch (event) {
      case TermChanged():
        await courseRepository.load();
        _selectedTermId = academicRepository.getActiveSemester()?.id;
        await loadCourses();
      case CoursesChanged():
      case SchedulesChanged():
        await loadCourses();
      case DataReloaded():
        _selectedTermId = academicRepository.getActiveSemester()?.id;
        await loadCourses();
      case TasksChanged():
      case GradingScaleChanged():
      case SettingsChanged():
      case ProfileChanged():
      case DayChanged():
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
