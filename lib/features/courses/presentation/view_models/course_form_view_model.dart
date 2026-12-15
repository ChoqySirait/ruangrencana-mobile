import 'package:flutter/foundation.dart';
import 'package:ruangrencana/core/errors/error_mapper.dart';
import 'package:ruangrencana/core/utils/date_formatter.dart';
import 'package:ruangrencana/core/utils/entity_id.dart';
import 'package:ruangrencana/features/academic/grades/data/repositories/academic_repository.dart';
import 'package:ruangrencana/features/academic/terms/data/models/academic_term_item.dart';
import 'package:ruangrencana/features/courses/data/models/course_item.dart';
import 'package:ruangrencana/features/courses/data/repositories/course_repository.dart';
import 'package:ruangrencana/features/schedule/data/repositories/schedule_repository.dart';
import 'package:ruangrencana/features/schedule/data/services/class_timeline_service.dart';

/// ViewModel untuk formulir halaman penuh tambah & edit mata kuliah:
/// kode, nama, SKS (stepper), dosen, warna & ikon identitas, serta editor
/// jadwal mingguan dengan deteksi bentrok langsung.
class CourseFormViewModel extends ChangeNotifier {
  CourseFormViewModel({
    required this.courseRepository,
    required this.academicRepository,
    this.scheduleRepository,
    this.courseId,
  }) {
    _init();
  }

  final CourseRepository courseRepository;
  final AcademicRepository academicRepository;
  final ScheduleRepository? scheduleRepository;
  final String? courseId;

  static const int minCredits = 1;
  static const int maxCredits = 12;

  bool _isInit = false;
  bool _isLoading = false;
  String? _errorMessage;

  int? _termId;
  String _code = '';
  String _name = '';
  int _credits = 3;
  String _lecturer = '';
  int? _colorValue;
  String? _iconKey;
  final List<CourseScheduleDraft> _scheduleDrafts = [];

  bool get isEditing => courseId != null;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int? get termId => _termId;
  String get code => _code;
  String get name => _name;
  int get credits => _credits;
  String get lecturer => _lecturer;
  int? get colorValue => _colorValue;
  String? get iconKey => _iconKey;
  List<CourseScheduleDraft> get scheduleDrafts =>
      List.unmodifiable(_scheduleDrafts);

  List<AcademicTermItem> get availableSemesters =>
      academicRepository.getAllSemesters();

  void _init() {
    if (_isInit) return;
    _isInit = true;

    if (courseId != null) {
      final course = courseRepository.getCourseById(courseId!);
      if (course != null) {
        _termId = course.termId;
        _code = course.code;
        _name = course.name;
        _credits = course.sks.clamp(minCredits, maxCredits);
        _lecturer = course.lecturer;
        _colorValue = course.colorValue;
        _iconKey = course.iconKey;
      }
      final existingSchedules =
          scheduleRepository?.getSchedulesForCourse(courseId!) ?? const [];
      _scheduleDrafts
        ..clear()
        ..addAll(
          existingSchedules.map(
            (s) => CourseScheduleDraft(
              existingScheduleId: EntityId.parseInt(s.id),
              weekday: s.dayOfWeek,
              startTime: s.startTime,
              endTime: s.endTime,
              room: s.room,
              sessionType: s.sessionType,
            ),
          ),
        );
    } else {
      final active = academicRepository.getActiveSemester();
      _termId =
          active?.id ?? academicRepository.getAllSemesters().firstOrNull?.id;
    }
    notifyListeners();
  }

  void setTermId(int? id) {
    _termId = id;
    notifyListeners();
  }

  void setCode(String val) {
    if (_code == val) return;
    _code = val;
    notifyListeners();
  }

  void setName(String val) {
    if (_name == val) return;
    _name = val;
    notifyListeners();
  }

  void setCredits(int val) {
    final safe = val.clamp(minCredits, maxCredits);
    if (_credits == safe) return;
    _credits = safe;
    notifyListeners();
  }

  void incrementCredits() => setCredits(_credits + 1);
  void decrementCredits() => setCredits(_credits - 1);

  void setLecturer(String val) {
    if (_lecturer == val) return;
    _lecturer = val;
    notifyListeners();
  }

  void setColorValue(int? value) {
    if (_colorValue == value) return;
    _colorValue = value;
    notifyListeners();
  }

  void setIconKey(String? key) {
    if (_iconKey == key) return;
    _iconKey = key;
    notifyListeners();
  }

  void addScheduleDraft(CourseScheduleDraft draft) {
    _scheduleDrafts.add(draft);
    _sortDrafts();
    notifyListeners();
  }

  void updateScheduleDraft(int index, CourseScheduleDraft draft) {
    if (index < 0 || index >= _scheduleDrafts.length) return;
    _scheduleDrafts[index] = draft;
    _sortDrafts();
    notifyListeners();
  }

  void removeScheduleDraft(int index) {
    if (index < 0 || index >= _scheduleDrafts.length) return;
    _scheduleDrafts.removeAt(index);
    notifyListeners();
  }

  void _sortDrafts() {
    _scheduleDrafts.sort((a, b) {
      final d = a.weekday.compareTo(b.weekday);
      if (d != 0) return d;
      return ClassTimelineService.parseTimeToMinutes(a.startTime)
          .compareTo(ClassTimelineService.parseTimeToMinutes(b.startTime));
    });
  }

  /// Mendeteksi konflik jadwal secara langsung (baik terhadap jadwal mata kuliah
  /// lain di semester yang sama maupun sesama sesi draft pada formulir ini).
  Future<List<String>> findConflictsForSlot({
    required int weekday,
    required String startTime,
    required String endTime,
    int? ignoreDraftIndex,
    bool use24HourFormat = true,
  }) async {
    final labels = <String>[];
    final targetStart = ClassTimelineService.parseTimeToMinutes(startTime);
    final targetEnd = ClassTimelineService.parseTimeToMinutes(endTime);
    if (targetStart >= targetEnd) return const [];

    // 1. Cek bentrok antar-sesi pada formulir ini sendiri
    for (var i = 0; i < _scheduleDrafts.length; i++) {
      if (ignoreDraftIndex != null && i == ignoreDraftIndex) continue;
      final other = _scheduleDrafts[i];
      if (other.weekday != weekday) continue;
      final oStart = ClassTimelineService.parseTimeToMinutes(other.startTime);
      final oEnd = ClassTimelineService.parseTimeToMinutes(other.endTime);
      if (ClassTimelineService.intervalsOverlap(
        targetStart,
        targetEnd,
        oStart,
        oEnd,
      )) {
        final sFmt = DateFormatter.formatTimeString(
          other.startTime,
          use24Hour: use24HourFormat,
        );
        final eFmt = DateFormatter.formatTimeString(
          other.endTime,
          use24Hour: use24HourFormat,
        );
        labels.add('Sesi lain mata kuliah ini ($sFmt – $eFmt)');
      }
    }

    // 2. Cek bentrok terhadap jadwal eksisting di basis data
    if (scheduleRepository != null) {
      try {
        final existing = await scheduleRepository!.findConflictingSchedules(
          weekday: weekday,
          startTime: startTime,
          endTime: endTime,
          courseId: EntityId.parseInt(courseId),
        );
        for (final item in existing) {
          // Lewati jadwal milik mata kuliah yang sama karena sudah dicek lewat draft
          if (courseId != null && item.courseId == courseId) continue;
          labels.add(
            '${item.courseCode} — ${item.courseName} (${item.formattedTimeRange(use24Hour: use24HourFormat)})',
          );
        }
      } catch (e, st) {
        AppLogger.error(
          'CourseFormViewModel',
          'Gagal memeriksa bentrok jadwal saat mengisi form',
          e,
          st,
        );
      }
    }

    return labels;
  }

  /// Pengecekan sinkron cepat untuk menampilkan penanda bentrok di kartu sesi draft.
  bool isDraftConflicting(int index) {
    if (index < 0 || index >= _scheduleDrafts.length) return false;
    final target = _scheduleDrafts[index];
    final tStart = ClassTimelineService.parseTimeToMinutes(target.startTime);
    final tEnd = ClassTimelineService.parseTimeToMinutes(target.endTime);

    for (var i = 0; i < _scheduleDrafts.length; i++) {
      if (i == index) continue;
      final other = _scheduleDrafts[i];
      if (other.weekday != target.weekday) continue;
      if (ClassTimelineService.intervalsOverlap(
        tStart,
        tEnd,
        ClassTimelineService.parseTimeToMinutes(other.startTime),
        ClassTimelineService.parseTimeToMinutes(other.endTime),
      )) {
        return true;
      }
    }

    final repo = scheduleRepository;
    if (repo != null) {
      for (final item in repo.getSchedulesForDay(target.weekday)) {
        if (courseId != null && item.courseId == courseId) continue;
        if (ClassTimelineService.intervalsOverlap(
          tStart,
          tEnd,
          ClassTimelineService.parseTimeToMinutes(item.startTime),
          ClassTimelineService.parseTimeToMinutes(item.endTime),
        )) {
          return true;
        }
      }
    }
    return false;
  }

  Future<bool> save() async {
    if (_termId == null) {
      _errorMessage = 'Silakan pilih semester akademik.';
      notifyListeners();
      return false;
    }
    if (_code.trim().isEmpty) {
      _errorMessage = 'Kode mata kuliah tidak boleh kosong.';
      notifyListeners();
      return false;
    }
    if (_name.trim().isEmpty) {
      _errorMessage = 'Nama mata kuliah tidak boleh kosong.';
      notifyListeners();
      return false;
    }
    if (_credits <= 0) {
      _errorMessage = 'SKS harus lebih besar dari 0.';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await courseRepository.saveCourseWithSchedules(
        existingCourseId: courseId,
        termId: _termId!,
        code: _code,
        name: _name,
        credits: _credits,
        lecturer: _lecturer,
        colorValue: _colorValue,
        iconKey: _iconKey,
        schedules: _scheduleDrafts,
      );
      await scheduleRepository?.load();
      return true;
    } catch (e, st) {
      AppLogger.error(
        'CourseFormViewModel',
        'Gagal menyimpan mata kuliah',
        e,
        st,
      );
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal menyimpan mata kuliah. Periksa isian lalu coba lagi.',
      );
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
