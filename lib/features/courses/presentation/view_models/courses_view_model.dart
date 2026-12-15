import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:ruangrencana/core/errors/error_mapper.dart';
import 'package:ruangrencana/core/events/app_event_bus.dart';
import 'package:ruangrencana/core/utils/academic_calculator.dart';
import 'package:ruangrencana/features/academic/grades/data/repositories/academic_repository.dart';
import 'package:ruangrencana/features/academic/terms/data/models/academic_term_item.dart';
import 'package:ruangrencana/features/courses/data/models/course_item.dart';
import 'package:ruangrencana/features/courses/data/repositories/course_repository.dart';
import 'package:ruangrencana/features/tasks/data/models/assignment_item.dart';
import 'package:ruangrencana/features/tasks/data/repositories/task_repository.dart';

/// Opsi pengurutan daftar mata kuliah.
enum CourseSortOption {
  name('Nama'),
  code('Kode'),
  sksDesc('SKS');

  const CourseSortOption(this.label);
  final String label;
}

/// ViewModel untuk Daftar Mata Kuliah 2.0:
/// filter semester, pencarian, pengurutan Nama/Kode/SKS, pemisahan aktif & arsip,
/// jumlah tugas aktif per mata kuliah, huruf mutu sementara, serta optimistic archive.
class CoursesViewModel extends ChangeNotifier {
  CoursesViewModel({
    required this.courseRepository,
    required this.academicRepository,
    this.taskRepository,
    this.eventBus,
  }) {
    _selectedTermId = academicRepository.getActiveSemester()?.id;
    _eventSub = eventBus?.stream.listen(_handleEvent);
    unawaited(loadCourses());
  }

  final CourseRepository courseRepository;
  final AcademicRepository academicRepository;
  final TaskRepository? taskRepository;
  final AppEventBus? eventBus;

  StreamSubscription<AppEvent>? _eventSub;
  bool _disposed = false;

  int? _selectedTermId;
  CourseSortOption _sortOption = CourseSortOption.code;
  String _searchQuery = '';
  List<CourseItem> _allTermCourses = const [];
  bool _isLoading = false;
  String? _errorMessage;

  // Overlay optimistic per ID (seperti F04) untuk arsip/buka arsip & hapus.
  final Map<String, bool> _optimisticArchiveOverrides = {};
  final Set<String> _optimisticDeletions = {};

  int? get selectedTermId => _selectedTermId;
  CourseSortOption get sortOption => _sortOption;
  String get searchQuery => _searchQuery;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Daftar mata kuliah aktif yang cocok dengan pencarian & urutan saat ini.
  List<CourseItem> get activeCourses => _filteredSorted(archived: false);

  /// Daftar mata kuliah arsip yang cocok dengan pencarian & urutan saat ini.
  List<CourseItem> get archivedCourses => _filteredSorted(archived: true);

  /// Kompatibilitas balik untuk kode lama yang membaca `courses`.
  List<CourseItem> get courses => activeCourses;

  List<AcademicTermItem> get availableSemesters =>
      academicRepository.getAllSemesters();

  AcademicTermItem? get activeSemester =>
      academicRepository.getActiveSemester();

  AcademicTermItem? get currentSelectedSemester {
    if (_selectedTermId == null) return activeSemester;
    return academicRepository.getSemesterById(_selectedTermId!);
  }

  /// Jumlah tugas yang masih terbuka (belum selesai) untuk mata kuliah [courseId].
  int activeTaskCountFor(String courseId) {
    final repo = taskRepository;
    if (repo == null) return 0;
    return repo
        .getAssignmentsByCourse(courseId)
        .where((t) => t.status != AssignmentStatus.completed)
        .length;
  }

  /// Mengembalikan huruf mutu berdasarkan nilai sementara/akhir [course].
  String? letterGradeFor(CourseItem course) {
    final score = course.gradeCalculation.provisionalAverage;
    if (score == null) return null;
    final rule = AcademicCalculator.resolveGradeRule(
      score,
      academicRepository.getActiveGradingScale(),
    );
    return rule?.letter;
  }

  List<CourseItem> _filteredSorted({required bool archived}) {
    final q = _searchQuery.toLowerCase();
    final list = _allTermCourses
        .where((c) {
          if (_optimisticDeletions.contains(c.id)) return false;
          final effectiveArchived =
              _optimisticArchiveOverrides[c.id] ?? c.isArchived;
          if (effectiveArchived != archived) return false;
          if (q.isNotEmpty) {
            return c.code.toLowerCase().contains(q) ||
                c.name.toLowerCase().contains(q) ||
                c.lecturer.toLowerCase().contains(q);
          }
          return true;
        })
        .map((c) {
          final override = _optimisticArchiveOverrides[c.id];
          return override != null ? c.copyWith(isArchived: override) : c;
        })
        .toList();

    list.sort((a, b) {
      return switch (_sortOption) {
        CourseSortOption.name => a.name.toLowerCase().compareTo(
          b.name.toLowerCase(),
        ),
        CourseSortOption.code => a.code.toLowerCase().compareTo(
          b.code.toLowerCase(),
        ),
        CourseSortOption.sksDesc => () {
          final sksCmp = b.sks.compareTo(a.sks);
          return sksCmp != 0
              ? sksCmp
              : a.name.toLowerCase().compareTo(b.name.toLowerCase());
        }(),
      };
    });
    return List.unmodifiable(list);
  }

  Future<void> loadCourses() async {
    _isLoading = true;
    _errorMessage = null;
    _safeNotify();

    try {
      final termId = _selectedTermId ?? activeSemester?.id;
      if (termId == null) {
        _allTermCourses = const [];
      } else {
        _allTermCourses = await courseRepository.getCoursesBySemester(
          termId,
          includeArchived: true,
        );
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
    if (_selectedTermId == termId) return;
    _selectedTermId = termId;
    unawaited(loadCourses());
  }

  void setSortOption(CourseSortOption option) {
    if (_sortOption == option) return;
    _sortOption = option;
    _safeNotify();
  }

  void setSearchQuery(String query) {
    final trimmed = query.trim();
    if (_searchQuery == trimmed) return;
    _searchQuery = trimmed;
    _safeNotify();
  }

  Future<bool> archiveCourse(String id) async {
    _optimisticArchiveOverrides[id] = true;
    _errorMessage = null;
    _safeNotify();
    try {
      await courseRepository.archiveCourse(id);
      _optimisticArchiveOverrides.remove(id);
      await loadCourses();
      return true;
    } catch (e, st) {
      _optimisticArchiveOverrides.remove(id);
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
    _optimisticArchiveOverrides[id] = false;
    _errorMessage = null;
    _safeNotify();
    try {
      await courseRepository.unarchiveCourse(id);
      _optimisticArchiveOverrides.remove(id);
      await loadCourses();
      return true;
    } catch (e, st) {
      _optimisticArchiveOverrides.remove(id);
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
    _optimisticDeletions.add(id);
    _errorMessage = null;
    _safeNotify();
    try {
      await courseRepository.deleteCourse(id, force: force);
      _optimisticDeletions.remove(id);
      await loadCourses();
      return true;
    } catch (e, st) {
      _optimisticDeletions.remove(id);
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
      case TasksChanged():
      case GradingScaleChanged():
        _safeNotify();
      case DataReloaded():
        _selectedTermId = academicRepository.getActiveSemester()?.id;
        await loadCourses();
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
