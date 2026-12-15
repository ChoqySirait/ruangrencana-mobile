const Object _sentinel = Object();

/// Jenis agenda akademik pada kalender (kolom `event_type` di `academic_events`).
enum AcademicEventType {
  examMid('exam_mid', 'UTS'),
  examFinal('exam_final', 'UAS'),
  holiday('holiday', 'Hari Libur'),
  registration('registration', 'Registrasi / KRS'),
  other('other', 'Lainnya');

  const AcademicEventType(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static AcademicEventType fromDb(String? value) {
    return switch (value) {
      'exam_mid' => AcademicEventType.examMid,
      'exam_final' => AcademicEventType.examFinal,
      'holiday' => AcademicEventType.holiday,
      'registration' => AcademicEventType.registration,
      _ => AcademicEventType.other,
    };
  }
}

/// Model agenda akademik (UTS, UAS, hari libur, registrasi KRS, dll.).
class AcademicEventItem {
  const AcademicEventItem({
    required this.id,
    this.academicTermId,
    required this.title,
    required this.eventType,
    required this.startDate,
    required this.endDate,
    this.notes = '',
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final int? academicTermId;
  final String title;
  final AcademicEventType eventType;
  final DateTime startDate;
  final DateTime endDate;
  final String notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Mengembalikan `true` bila tanggal kalender [date] berada di dalam rentang agenda.
  bool coversDate(DateTime date) {
    final target = DateTime(date.year, date.month, date.day);
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day);
    return !target.isBefore(start) && !target.isAfter(end);
  }

  AcademicEventItem copyWith({
    int? id,
    Object? academicTermId = _sentinel,
    String? title,
    AcademicEventType? eventType,
    DateTime? startDate,
    DateTime? endDate,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AcademicEventItem(
      id: id ?? this.id,
      academicTermId: identical(academicTermId, _sentinel)
          ? this.academicTermId
          : academicTermId as int?,
      title: title ?? this.title,
      eventType: eventType ?? this.eventType,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
