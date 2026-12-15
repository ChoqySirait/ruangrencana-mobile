import '../../../../core/utils/date_formatter.dart';

const Object _sentinel = Object();

/// Jenis sesi perkuliahan mingguan (kolom `session_type` di `class_schedules`).
enum ScheduleSessionType {
  lecture('lecture', 'Kuliah'),
  lab('lab', 'Praktikum'),
  tutorial('tutorial', 'Responsi'),
  other('other', 'Lainnya');

  const ScheduleSessionType(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static ScheduleSessionType fromDb(String? value) {
    return switch (value) {
      'lab' => ScheduleSessionType.lab,
      'tutorial' => ScheduleSessionType.tutorial,
      'other' => ScheduleSessionType.other,
      _ => ScheduleSessionType.lecture,
    };
  }
}

/// Model satu sesi jadwal perkuliahan mingguan.
class ScheduleItem {
  const ScheduleItem({
    required this.id,
    required this.courseId,
    required this.courseCode,
    required this.courseName,
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
    required this.room,
    required this.sks,
    required this.lecturer,
    this.isActiveTerm = true,
    this.sessionType = ScheduleSessionType.lecture,
    this.courseColorValue,
    this.courseIconKey,
  });

  final String id;
  final String courseId;
  final String courseCode;
  final String courseName;

  /// Hari kuliah: 1 = Senin, 2 = Selasa, ..., 7 = Minggu.
  final int dayOfWeek;
  final String startTime;
  final String endTime;
  final String room;
  final int sks;
  final String lecturer;
  final bool isActiveTerm;
  final ScheduleSessionType sessionType;

  /// Warna identitas mata kuliah hasil join dari tabel `courses`.
  final int? courseColorValue;

  /// Kunci ikon mata kuliah hasil join dari tabel `courses`.
  final String? courseIconKey;

  String get timeRange => '$startTime - $endTime';

  /// Memformat rentang jam sesuai preferensi 24 jam / 12 jam pengguna.
  String formattedTimeRange({bool use24Hour = true}) {
    final start = DateFormatter.formatTimeString(
      startTime,
      use24Hour: use24Hour,
    );
    final end = DateFormatter.formatTimeString(endTime, use24Hour: use24Hour);
    return '$start – $end';
  }

  ScheduleItem copyWith({
    String? id,
    String? courseId,
    String? courseCode,
    String? courseName,
    int? dayOfWeek,
    String? startTime,
    String? endTime,
    String? room,
    int? sks,
    String? lecturer,
    bool? isActiveTerm,
    ScheduleSessionType? sessionType,
    Object? courseColorValue = _sentinel,
    Object? courseIconKey = _sentinel,
  }) {
    return ScheduleItem(
      id: id ?? this.id,
      courseId: courseId ?? this.courseId,
      courseCode: courseCode ?? this.courseCode,
      courseName: courseName ?? this.courseName,
      dayOfWeek: dayOfWeek ?? this.dayOfWeek,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      room: room ?? this.room,
      sks: sks ?? this.sks,
      lecturer: lecturer ?? this.lecturer,
      isActiveTerm: isActiveTerm ?? this.isActiveTerm,
      sessionType: sessionType ?? this.sessionType,
      courseColorValue: identical(courseColorValue, _sentinel)
          ? this.courseColorValue
          : courseColorValue as int?,
      courseIconKey: identical(courseIconKey, _sentinel)
          ? this.courseIconKey
          : courseIconKey as String?,
    );
  }
}
