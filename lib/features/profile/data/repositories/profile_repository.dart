import 'package:sqflite/sqflite.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_schema.dart';
import '../../../../core/utils/clock.dart';
import '../models/student_profile.dart';

/// Kontrak akses data profil mahasiswa.
abstract class ProfileRepository {
  StudentProfile getProfile();
  Future<void> saveProfile(StudentProfile profile);
  Future<void> load();
}

/// Implementasi repositori profil berbasis SQLite (`sqflite`) untuk skema v2.
///
/// Catatan D3: profil TIDAK lagi menulis ke tabel `academic_terms`. Informasi
/// semester aktif & tahun akademik bersifat *read-only* dan selalu dibaca dari
/// Manajemen Semester sebagai sumber kebenaran tunggal.
class SqliteProfileRepository implements ProfileRepository {
  SqliteProfileRepository({
    required this.appDatabase,
    this.clock = const SystemClock(),
  });

  final AppDatabase appDatabase;
  final Clock clock;
  StudentProfile? _cachedProfile;

  static const String defaultDemoEmail = 'mahasiswa.demo@contoh-kampus.ac.id';

  static const StudentProfile defaultFallbackProfile = StudentProfile(
    fullName: 'Mahasiswa',
    nickname: 'Mahasiswa',
    studentId: '',
    email: '',
    university: '',
    studyProgram: '',
    academicYear: '-',
    activeSemesterLabel: 'Belum ada semester',
    notifyClassReminder: true,
    notifyDeadlineReminder: true,
    notifyWeeklySummary: false,
  );

  @override
  StudentProfile getProfile() {
    return _cachedProfile ?? defaultFallbackProfile;
  }

  @override
  Future<void> load() async {
    final db = await appDatabase.database;

    final profileRows = await db.query(
      DatabaseSchema.tableStudentProfiles,
      orderBy: 'id ASC',
      limit: 1,
    );

    final activeTermRows = await db.query(
      DatabaseSchema.tableAcademicTerms,
      where: 'is_active = 1',
      limit: 1,
    );

    final prefRows = await db.query(DatabaseSchema.tableAppPreferences);
    final prefMap = {
      for (final r in prefRows)
        r['preference_key'] as String: r['preference_value'] as String,
    };

    final termName = activeTermRows.isNotEmpty
        ? activeTermRows.first['semester_name'] as String
        : 'Belum ada semester';
    final termYear = activeTermRows.isNotEmpty
        ? activeTermRows.first['academic_year'] as String
        : '-';

    if (profileRows.isEmpty) {
      _cachedProfile = defaultFallbackProfile.copyWith(
        academicYear: termYear,
        activeSemesterLabel: termName,
      );
      return;
    }

    final pRow = profileRows.first;
    final storedEmail = (pRow['email'] as String?) ?? '';

    _cachedProfile = StudentProfile(
      id: pRow['id'] as int?,
      fullName: pRow['full_name'] as String,
      nickname: (pRow['nickname'] as String?) ?? '',
      studentId: (pRow['student_number'] as String?) ?? '',
      email: storedEmail,
      avatarColor: pRow['avatar_color'] as int?,
      university: pRow['institution_name'] as String,
      studyProgram: pRow['study_program'] as String,
      academicYear: termYear,
      activeSemesterLabel: termName,
      notifyClassReminder: prefMap['notify_class_reminder'] != 'false',
      notifyDeadlineReminder: prefMap['notify_deadline_reminder'] != 'false',
      notifyWeeklySummary: prefMap['notify_weekly_summary'] == 'true',
    );
  }

  @override
  Future<void> saveProfile(StudentProfile profile) async {
    final db = await appDatabase.database;
    final now = clock.now().toUtc().toIso8601String();

    await db.transaction((txn) async {
      final existing = await txn.query(
        DatabaseSchema.tableStudentProfiles,
        limit: 1,
      );

      final int profileId;
      if (existing.isNotEmpty) {
        profileId = existing.first['id'] as int;
        await txn.update(
          DatabaseSchema.tableStudentProfiles,
          {
            'full_name': profile.fullName.trim(),
            'nickname': profile.nickname.trim(),
            'student_number': profile.studentId.trim(),
            'email': profile.email.trim(),
            'avatar_color': profile.avatarColor,
            'study_program': profile.studyProgram.trim(),
            'institution_name': profile.university.trim(),
            'updated_at': now,
          },
          where: 'id = ?',
          whereArgs: [profileId],
        );
      } else {
        profileId = await txn.insert(DatabaseSchema.tableStudentProfiles, {
          'full_name': profile.fullName.trim(),
          'nickname': profile.nickname.trim(),
          'student_number': profile.studentId.trim(),
          'email': profile.email.trim(),
          'avatar_color': profile.avatarColor,
          'study_program': profile.studyProgram.trim(),
          'institution_name': profile.university.trim(),
          'created_at': now,
          'updated_at': now,
        });
      }

      // Simpan preferensi notifikasi sementara (akan dikelola terpusat oleh SettingsRepository di Gelombang B)
      final prefsToSave = {
        'notify_class_reminder': profile.notifyClassReminder.toString(),
        'notify_deadline_reminder': profile.notifyDeadlineReminder.toString(),
        'notify_weekly_summary': profile.notifyWeeklySummary.toString(),
      };
      for (final entry in prefsToSave.entries) {
        await txn.insert(DatabaseSchema.tableAppPreferences, {
          'preference_key': entry.key,
          'preference_value': entry.value,
          'updated_at': now,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }

      // Baca ulang semester aktif (read-only) agar tidak pernah tertimpa input profil (D3)
      final activeTermRows = await txn.query(
        DatabaseSchema.tableAcademicTerms,
        where: 'is_active = 1',
        limit: 1,
      );
      final termName = activeTermRows.isNotEmpty
          ? activeTermRows.first['semester_name'] as String
          : 'Belum ada semester';
      final termYear = activeTermRows.isNotEmpty
          ? activeTermRows.first['academic_year'] as String
          : '-';

      _cachedProfile = profile.copyWith(
        id: profileId,
        academicYear: termYear,
        activeSemesterLabel: termName,
      );
    });
  }
}

/// Implementasi in-memory sebagai fallback atau pengujian ringan.
class InMemoryProfileRepository implements ProfileRepository {
  StudentProfile _profile = SqliteProfileRepository.defaultFallbackProfile;

  @override
  StudentProfile getProfile() => _profile;

  @override
  Future<void> saveProfile(StudentProfile profile) async {
    _profile = profile.copyWith(
      academicYear: _profile.academicYear,
      activeSemesterLabel: _profile.activeSemesterLabel,
    );
  }

  @override
  Future<void> load() async {}
}
