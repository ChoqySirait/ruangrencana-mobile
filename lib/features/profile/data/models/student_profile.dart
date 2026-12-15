const Object _sentinel = Object();

/// Model profil mahasiswa dan preferensi lokal RuangRencana (skema v2).
class StudentProfile {
  const StudentProfile({
    this.id,
    required this.fullName,
    this.nickname = '',
    required this.studentId,
    required this.email,
    this.avatarColor,
    required this.university,
    required this.studyProgram,
    required this.academicYear,
    required this.activeSemesterLabel,
    required this.notifyClassReminder,
    required this.notifyDeadlineReminder,
    required this.notifyWeeklySummary,
  });

  final int? id;
  final String fullName;

  /// Nama panggilan untuk sapaan Beranda; jika kosong memakai kata pertama [fullName].
  final String nickname;

  /// Nomor induk (NIM) mahasiswa di perangkat lokal.
  final String studentId;
  final String email;

  /// Warna latar avatar inisial pilihan pengguna (nullable = pakai aksen tema).
  final int? avatarColor;
  final String university;
  final String studyProgram;

  /// Tahun akademik & label semester aktif (dibaca read-only dari Manajemen Semester).
  final String academicYear;
  final String activeSemesterLabel;

  // Preferensi notifikasi lokal (tetap tersedia untuk kompatibilitas sebelum migrasi penuh ke SettingsRepository)
  final bool notifyClassReminder;
  final bool notifyDeadlineReminder;
  final bool notifyWeeklySummary;

  String get firstName {
    final trimmed = fullName.trim();
    if (trimmed.isEmpty) return 'Mahasiswa';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  /// Nama panggilan efektif untuk sapaan personal.
  String get displayNickname {
    final trimmed = nickname.trim();
    if (trimmed.isNotEmpty) return trimmed;
    return firstName;
  }

  StudentProfile copyWith({
    Object? id = _sentinel,
    String? fullName,
    String? nickname,
    String? studentId,
    String? email,
    Object? avatarColor = _sentinel,
    String? university,
    String? studyProgram,
    String? academicYear,
    String? activeSemesterLabel,
    bool? notifyClassReminder,
    bool? notifyDeadlineReminder,
    bool? notifyWeeklySummary,
  }) {
    return StudentProfile(
      id: identical(id, _sentinel) ? this.id : id as int?,
      fullName: fullName ?? this.fullName,
      nickname: nickname ?? this.nickname,
      studentId: studentId ?? this.studentId,
      email: email ?? this.email,
      avatarColor: identical(avatarColor, _sentinel)
          ? this.avatarColor
          : avatarColor as int?,
      university: university ?? this.university,
      studyProgram: studyProgram ?? this.studyProgram,
      academicYear: academicYear ?? this.academicYear,
      activeSemesterLabel: activeSemesterLabel ?? this.activeSemesterLabel,
      notifyClassReminder: notifyClassReminder ?? this.notifyClassReminder,
      notifyDeadlineReminder:
          notifyDeadlineReminder ?? this.notifyDeadlineReminder,
      notifyWeeklySummary: notifyWeeklySummary ?? this.notifyWeeklySummary,
    );
  }
}
