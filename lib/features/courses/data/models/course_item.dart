import 'package:ruangrencana/core/utils/academic_calculator.dart';
import 'package:ruangrencana/features/schedule/data/models/schedule_item.dart';

const Object _sentinel = Object();

/// Draft sesi jadwal mingguan yang disunting bersama formulir mata kuliah.
class CourseScheduleDraft {
  const CourseScheduleDraft({
    this.existingScheduleId,
    required this.weekday,
    required this.startTime,
    required this.endTime,
    required this.room,
    this.sessionType = ScheduleSessionType.lecture,
  });

  final int? existingScheduleId;
  final int weekday;
  final String startTime;
  final String endTime;
  final String room;
  final ScheduleSessionType sessionType;

  CourseScheduleDraft copyWith({
    Object? existingScheduleId = _sentinel,
    int? weekday,
    String? startTime,
    String? endTime,
    String? room,
    ScheduleSessionType? sessionType,
  }) {
    return CourseScheduleDraft(
      existingScheduleId: identical(existingScheduleId, _sentinel)
          ? this.existingScheduleId
          : existingScheduleId as int?,
      weekday: weekday ?? this.weekday,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      room: room ?? this.room,
      sessionType: sessionType ?? this.sessionType,
    );
  }
}

/// Model komponen penilaian mata kuliah yang tersimpan di basis data SQLite.
class CourseAssessmentComponent extends AssessmentComponentInput {
  const CourseAssessmentComponent({
    this.id = 0,
    required super.name,
    required super.weightPercent,
    super.score,
    super.isMandatory = true,
    this.sortOrder = 0,
    this.notes = '',
  });

  final int id;
  final int sortOrder;
  final String notes;

  CourseAssessmentComponent copyWith({
    int? id,
    String? name,
    double? weightPercent,
    Object? score = _sentinel,
    bool? isMandatory,
    int? sortOrder,
    String? notes,
  }) {
    return CourseAssessmentComponent(
      id: id ?? this.id,
      name: name ?? this.name,
      weightPercent: weightPercent ?? this.weightPercent,
      score: identical(score, _sentinel) ? this.score : score as double?,
      isMandatory: isMandatory ?? this.isMandatory,
      sortOrder: sortOrder ?? this.sortOrder,
      notes: notes ?? this.notes,
    );
  }
}

/// Model data mata kuliah pada semester akademik.
class CourseItem {
  const CourseItem({
    required this.id,
    required this.code,
    required this.name,
    required this.sks,
    required this.lecturer,
    required this.room,
    required this.scheduleLabel,
    required this.assessmentComponents,
    this.termId = 0,
    this.isArchived = false,
    this.colorValue,
    this.iconKey,
  });

  final String id;
  final String code;
  final String name;
  final int sks;
  final String lecturer;
  final String room;
  final String scheduleLabel;
  final List<CourseAssessmentComponent> assessmentComponents;
  final int termId;
  final bool isArchived;

  /// Warna identitas mata kuliah (ARGB integer); `null` memakai warna deterministik
  /// dari hash kode mata kuliah pada lapisan tema.
  final int? colorValue;

  /// Kunci ikon mata kuliah opsional dari set ikon akademik.
  final String? iconKey;

  /// Menghitung status nilai sementara maupun akhir melalui [AcademicCalculator].
  CourseGradeCalculation get gradeCalculation =>
      AcademicCalculator.calculateCourseGrade(assessmentComponents);

  CourseItem copyWith({
    String? id,
    String? code,
    String? name,
    int? sks,
    String? lecturer,
    String? room,
    String? scheduleLabel,
    List<CourseAssessmentComponent>? assessmentComponents,
    int? termId,
    bool? isArchived,
    Object? colorValue = _sentinel,
    Object? iconKey = _sentinel,
  }) {
    return CourseItem(
      id: id ?? this.id,
      code: code ?? this.code,
      name: name ?? this.name,
      sks: sks ?? this.sks,
      lecturer: lecturer ?? this.lecturer,
      room: room ?? this.room,
      scheduleLabel: scheduleLabel ?? this.scheduleLabel,
      assessmentComponents: assessmentComponents ?? this.assessmentComponents,
      termId: termId ?? this.termId,
      isArchived: isArchived ?? this.isArchived,
      colorValue: identical(colorValue, _sentinel)
          ? this.colorValue
          : colorValue as int?,
      iconKey: identical(iconKey, _sentinel)
          ? this.iconKey
          : iconKey as String?,
    );
  }
}
