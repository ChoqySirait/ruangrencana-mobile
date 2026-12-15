import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_schema.dart';
import '../../../../core/events/app_event_bus.dart';
import '../../../../core/settings/settings_repository.dart';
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
    this.settingsRepository,
    this.eventBus,
    this.clock = const SystemClock(),
  });

  final AppDatabase appDatabase;
  final SettingsRepository? settingsRepository;
  final AppEventBus? eventBus;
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

    final settings = settingsRepository?.current;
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
        notifyClassReminder: settings?.notifyClass ?? true,
        notifyDeadlineReminder: settings?.notifyDeadline ?? true,
        notifyWeeklySummary: settings?.notifyWeeklySummary ?? false,
      );
      return;
    }

    final pRow = profileRows.first;
    _cachedProfile = StudentProfile(
      id: pRow['id'] as int?,
      fullName: pRow['full_name'] as String,
      nickname: (pRow['nickname'] as String?) ?? '',
      studentId: (pRow['student_number'] as String?) ?? '',
      email: (pRow['email'] as String?) ?? '',
      avatarColor: pRow['avatar_color'] as int?,
      university: pRow['institution_name'] as String,
      studyProgram: pRow['study_program'] as String,
      academicYear: termYear,
      activeSemesterLabel: termName,
      notifyClassReminder: settings?.notifyClass ?? true,
      notifyDeadlineReminder: settings?.notifyDeadline ?? true,
      notifyWeeklySummary: settings?.notifyWeeklySummary ?? false,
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

    // Selaraskan 3 flag notifikasi lewat SettingsRepository bertipe
    if (settingsRepository != null) {
      await settingsRepository!.update(
        (s) => s.copyWith(
          notifyClass: profile.notifyClassReminder,
          notifyDeadline: profile.notifyDeadlineReminder,
          notifyWeeklySummary: profile.notifyWeeklySummary,
        ),
      );
    }

    eventBus?.emit(const ProfileChanged());
  }
}

/// Implementasi in-memory sebagai fallback atau pengujian ringan.
class InMemoryProfileRepository implements ProfileRepository {
  InMemoryProfileRepository({this.eventBus});

  final AppEventBus? eventBus;
  StudentProfile _profile = SqliteProfileRepository.defaultFallbackProfile;

  @override
  StudentProfile getProfile() => _profile;

  @override
  Future<void> saveProfile(StudentProfile profile) async {
    _profile = profile.copyWith(
      academicYear: _profile.academicYear,
      activeSemesterLabel: _profile.activeSemesterLabel,
    );
    eventBus?.emit(const ProfileChanged());
  }

  @override
  Future<void> load() async {}
}
