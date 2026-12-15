import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:ruangrencana/core/errors/error_mapper.dart';
import 'package:ruangrencana/core/events/app_event_bus.dart';
import 'package:ruangrencana/core/utils/academic_calculator.dart';
import 'package:ruangrencana/core/utils/entity_id.dart';
import 'package:ruangrencana/features/academic/grades/data/repositories/academic_repository.dart';
import 'package:ruangrencana/features/courses/data/models/course_item.dart';
import 'package:ruangrencana/features/courses/data/repositories/course_repository.dart';
import 'package:ruangrencana/features/schedule/data/models/schedule_item.dart';
import 'package:ruangrencana/features/schedule/data/repositories/schedule_repository.dart';
import 'package:ruangrencana/features/schedule/data/services/class_timeline_service.dart';
import 'package:ruangrencana/features/tasks/data/models/assignment_item.dart';
import 'package:ruangrencana/features/tasks/data/repositories/task_repository.dart';

/// ViewModel untuk layar Detail Mata Kuliah: informasi kelas, jadwal mingguan,
/// komponen penilaian, pencatatan nilai, dan daftar tugas terkait.
class CourseDetailViewModel extends ChangeNotifier {
  CourseDetailViewModel({
    required this.courseId,
    required this.courseRepository,
    required this.taskRepository,
    required this.academicRepository,
    required this.scheduleRepository,
    this.eventBus,
  }) {
    load();
    _eventSub = eventBus?.stream.listen(_handleEvent);
  }

  final String courseId;
  final CourseRepository courseRepository;
  final TaskRepository taskRepository;
  final AcademicRepository academicRepository;
  final ScheduleRepository scheduleRepository;
  final AppEventBus? eventBus;

  StreamSubscription<AppEvent>? _eventSub;
  bool _disposed = false;

  CourseItem? _course;
  List<ScheduleItem> _schedules = const [];
  List<AssignmentItem> _assignments = const [];
  GradeScaleRule? _resolvedGradeRule;
  String? _errorMessage;
  bool _isLoading = false;
  final Set<String> _optimisticDeletedScheduleIds = {};

  CourseItem? get course => _course;
  List<ScheduleItem> get schedules => _schedules
      .where((s) => !_optimisticDeletedScheduleIds.contains(s.id))
      .toList(growable: false);
  List<AssignmentItem> get assignments => _assignments;
  GradeScaleRule? get resolvedGradeRule => _resolvedGradeRule;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _isLoading;

  /// Label semester akademik tempat mata kuliah ini terdaftar.
  String? get semesterLabel {
    final c = _course;
    if (c == null) return null;
    return academicRepository.getSemesterById(c.termId)?.fullLabel;
  }

  /// Himpunan ID jadwal milik mata kuliah ini yang bentrok dengan sesi lain.
  Set<String> get conflictingScheduleIds {
    final visible = schedules;
    final conflicts = <String>{};
    final checkedDays = <int>{};
    for (final s in visible) {
      if (checkedDays.add(s.dayOfWeek)) {
        final dayAll = scheduleRepository.getSchedulesForDay(s.dayOfWeek);
        final dayConflicts = ClassTimelineService.findConflictingScheduleIds(
          dayAll,
        );
        for (final item in visible.where((v) => v.dayOfWeek == s.dayOfWeek)) {
          if (dayConflicts.contains(item.id)) {
            conflicts.add(item.id);
          }
        }
      }
    }
    return conflicts;
  }

  void load() {
    if (_disposed) return;
    _course = courseRepository.getCourseById(courseId);
    if (_course != null) {
      _assignments = taskRepository.getAssignmentsByCourse(courseId);
      _schedules = scheduleRepository.getSchedulesForCourse(courseId);
      final score = _course!.gradeCalculation.provisionalAverage;
      if (score != null) {
        _resolvedGradeRule = AcademicCalculator.resolveGradeRule(
          score,
          academicRepository.getActiveGradingScale(),
        );
      } else {
        _resolvedGradeRule = null;
      }
    }
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> archiveCourse() async {
    try {
      await courseRepository.archiveCourse(courseId);
      load();
      return true;
    } catch (e, st) {
      AppLogger.error(
        'CourseDetailViewModel',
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

  Future<bool> unarchiveCourse() async {
    try {
      await courseRepository.unarchiveCourse(courseId);
      load();
      return true;
    } catch (e, st) {
      AppLogger.error(
        'CourseDetailViewModel',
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

  Future<bool> deleteCourse({bool force = false}) async {
    try {
      await courseRepository.deleteCourse(courseId, force: force);
      return true;
    } catch (e, st) {
      AppLogger.error(
        'CourseDetailViewModel',
        'Gagal menghapus mata kuliah',
        e,
        st,
      );
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal menghapus mata kuliah. Silakan coba lagi.',
      );
      _safeNotify();
      return false;
    }
  }

  // --- Operasi Jadwal Kuliah ---

  Future<List<ScheduleItem>> checkScheduleConflict({
    required int weekday,
    required String startTime,
    required String endTime,
    int? excludeScheduleId,
  }) async {
    try {
      return await scheduleRepository.findConflictingSchedules(
        weekday: weekday,
        startTime: startTime,
        endTime: endTime,
        excludeScheduleId: excludeScheduleId,
        courseId: EntityId.parseInt(courseId),
      );
    } catch (e, st) {
      AppLogger.warn(
        'CourseDetailViewModel',
        'Pemeriksaan konflik jadwal gagal; mengembalikan daftar kosong',
        e,
      );
      AppLogger.error(
        'CourseDetailViewModel',
        'Detail error pemeriksaan konflik jadwal',
        e,
        st,
      );
      return const [];
    }
  }

  Future<bool> addSchedule({
    required int weekday,
    required String startTime,
    required String endTime,
    required String classroom,
    ScheduleSessionType sessionType = ScheduleSessionType.lecture,
  }) async {
    final cId = EntityId.parseInt(courseId);
    if (cId == null) {
      _errorMessage = 'ID mata kuliah tidak valid.';
      _safeNotify();
      return false;
    }

    try {
      _isLoading = true;
      _safeNotify();
      await scheduleRepository.addSchedule(
        courseId: cId,
        weekday: weekday,
        startTime: startTime,
        endTime: endTime,
        classroom: classroom,
        sessionType: sessionType,
      );
      await courseRepository.load();
      load();
      return true;
    } catch (e, st) {
      AppLogger.error('CourseDetailViewModel', 'Gagal menambah jadwal', e, st);
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal menyimpan jadwal kuliah. Periksa jam lalu coba lagi.',
      );
      return false;
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<bool> updateSchedule({
    required int scheduleId,
    required int weekday,
    required String startTime,
    required String endTime,
    required String classroom,
    ScheduleSessionType sessionType = ScheduleSessionType.lecture,
  }) async {
    try {
      _isLoading = true;
      _safeNotify();
      await scheduleRepository.updateSchedule(
        scheduleId: scheduleId,
        weekday: weekday,
        startTime: startTime,
        endTime: endTime,
        classroom: classroom,
        sessionType: sessionType,
      );
      await courseRepository.load();
      load();
      return true;
    } catch (e, st) {
      AppLogger.error('CourseDetailViewModel', 'Gagal mengubah jadwal', e, st);
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal memperbarui jadwal kuliah. Silakan coba lagi.',
      );
      return false;
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<bool> deleteSchedule(int scheduleId) async {
    final key = EntityId.fromInt(scheduleId);
    _optimisticDeletedScheduleIds.add(key);
    _errorMessage = null;
    _safeNotify();
    try {
      await scheduleRepository.deleteSchedule(scheduleId);
      await courseRepository.load();
      _optimisticDeletedScheduleIds.remove(key);
      load();
      return true;
    } catch (e, st) {
      _optimisticDeletedScheduleIds.remove(key);
      AppLogger.error('CourseDetailViewModel', 'Gagal menghapus jadwal', e, st);
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal menghapus jadwal kuliah. Silakan coba lagi.',
      );
      _safeNotify();
      return false;
    }
  }

  /// Memulihkan sesi jadwal yang baru saja dihapus (aksi Urungkan).
  Future<bool> restoreSchedule(ScheduleItem schedule) {
    return addSchedule(
      weekday: schedule.dayOfWeek,
      startTime: schedule.startTime,
      endTime: schedule.endTime,
      classroom: schedule.room,
      sessionType: schedule.sessionType,
    );
  }

  // --- Operasi Komponen Penilaian & Skor ---

  Future<bool> addAssessmentComponent({
    required String name,
    required double weightPercent,
    bool isRequired = true,
    int sortOrder = 0,
    double? initialScore,
  }) async {
    try {
      _isLoading = true;
      _safeNotify();
      await courseRepository.addAssessmentComponent(
        courseId: courseId,
        name: name,
        weightPercent: weightPercent,
        isRequired: isRequired,
        sortOrder: sortOrder,
        initialScore: initialScore,
        validateTotalWeight: true,
      );
      load();
      return true;
    } catch (e, st) {
      AppLogger.error(
        'CourseDetailViewModel',
        'Gagal menambah komponen penilaian',
        e,
        st,
      );
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal menambah komponen penilaian. Silakan coba lagi.',
      );
      return false;
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<bool> updateAssessmentComponent({
    required int componentId,
    required String name,
    required double weightPercent,
    bool isRequired = true,
    int sortOrder = 0,
  }) async {
    try {
      _isLoading = true;
      _safeNotify();
      await courseRepository.updateAssessmentComponent(
        componentId: componentId,
        name: name,
        weightPercent: weightPercent,
        isRequired: isRequired,
        sortOrder: sortOrder,
        validateTotalWeight: true,
      );
      load();
      return true;
    } catch (e, st) {
      AppLogger.error(
        'CourseDetailViewModel',
        'Gagal memperbarui komponen penilaian',
        e,
        st,
      );
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal memperbarui komponen penilaian. Silakan coba lagi.',
      );
      return false;
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<bool> deleteAssessmentComponent(int componentId) async {
    try {
      _isLoading = true;
      _safeNotify();
      await courseRepository.deleteAssessmentComponent(componentId);
      load();
      return true;
    } catch (e, st) {
      AppLogger.error(
        'CourseDetailViewModel',
        'Gagal menghapus komponen penilaian',
        e,
        st,
      );
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal menghapus komponen penilaian. Silakan coba lagi.',
      );
      return false;
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<bool> recordScore({
    required int componentId,
    required double score,
    String notes = '',
  }) async {
    try {
      _isLoading = true;
      _safeNotify();
      await courseRepository.recordAssessmentScore(
        componentId: componentId,
        score: score,
        notes: notes,
      );
      load();
      return true;
    } catch (e, st) {
      AppLogger.error('CourseDetailViewModel', 'Gagal menyimpan skor', e, st);
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal menyimpan skor penilaian. Silakan coba lagi.',
      );
      return false;
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<bool> deleteScore(int componentId) async {
    try {
      _isLoading = true;
      _safeNotify();
      await courseRepository.deleteAssessmentScore(componentId);
      load();
      return true;
    } catch (e, st) {
      AppLogger.error('CourseDetailViewModel', 'Gagal menghapus skor', e, st);
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal menghapus skor penilaian. Silakan coba lagi.',
      );
      return false;
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<void> _handleEvent(AppEvent event) async {
    switch (event) {
      case CoursesChanged():
      case SchedulesChanged():
      case TasksChanged():
      case GradingScaleChanged():
      case DataReloaded():
        load();
      case TermChanged():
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
