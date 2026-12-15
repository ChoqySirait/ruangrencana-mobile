import 'package:material_ui/material_ui.dart';

import '../../../academic/scales/data/models/grading_scale_presets.dart';

/// Periode semester akademik Indonesia yang dipilih saat onboarding.
enum OnboardingSemesterPeriod {
  ganjil('Ganjil'),
  genap('Genap'),
  pendek('Pendek');

  const OnboardingSemesterPeriod(this.label);

  final String label;

  /// Menentukan periode default berdasarkan bulan saat ini di Indonesia.
  /// Agustus–Januari = Ganjil, Februari–Juni = Genap, Juli = Pendek.
  static OnboardingSemesterPeriod suggestForDate(DateTime date) {
    if (date.month >= 8 || date.month == 1) {
      return OnboardingSemesterPeriod.ganjil;
    }
    if (date.month == 7) {
      return OnboardingSemesterPeriod.pendek;
    }
    return OnboardingSemesterPeriod.genap;
  }

  /// Menghitung saran tanggal mulai & selesai sesuai tahun akademik `YYYY/YYYY`.
  ({DateTime start, DateTime end}) suggestDates(int startYear) {
    return switch (this) {
      OnboardingSemesterPeriod.ganjil => (
        start: DateTime(startYear, 9, 1),
        end: DateTime(startYear + 1, 1, 31),
      ),
      OnboardingSemesterPeriod.genap => (
        start: DateTime(startYear + 1, 2, 1),
        end: DateTime(startYear + 1, 6, 30),
      ),
      OnboardingSemesterPeriod.pendek => (
        start: DateTime(startYear + 1, 7, 1),
        end: DateTime(startYear + 1, 8, 31),
      ),
    };
  }
}

/// Paket data final yang dikumpulkan selama 7 langkah onboarding untuk
/// ditulis ke basis data secara atomik dalam satu transaksi tunggal.
class OnboardingSubmission {
  const OnboardingSubmission({
    required this.nickname,
    this.fullName = '',
    this.university = '',
    this.studyProgram = '',
    required this.academicYear,
    required this.period,
    required this.semesterNumber,
    this.startDate,
    this.endDate,
    required this.gradingScalePresetKey,
    required this.activeWeekdays,
    required this.themeMode,
    required this.accentKey,
    required this.useDynamicColor,
  });

  final String nickname;
  final String fullName;
  final String university;
  final String studyProgram;
  final String academicYear;
  final OnboardingSemesterPeriod period;
  final int semesterNumber;
  final DateTime? startDate;
  final DateTime? endDate;
  final String gradingScalePresetKey;
  final List<int> activeWeekdays;
  final ThemeMode themeMode;
  final String accentKey;
  final bool useDynamicColor;

  /// Nama tampilan profil penuh; jatuh ke [nickname] bila nama lengkap tidak diisi.
  String get effectiveFullName {
    final trimmedFull = fullName.trim();
    if (trimmedFull.isNotEmpty) return trimmedFull;
    return nickname.trim();
  }

  /// Label nama semester yang konsisten dengan format `academic_terms`.
  String get formattedSemesterName =>
      'Semester $semesterNumber (${period.label})';

  /// Preset skala nilai yang dipilih pengguna.
  GradingScalePreset get gradingScalePreset =>
      GradingScalePresets.byKey(gradingScalePresetKey);
}
