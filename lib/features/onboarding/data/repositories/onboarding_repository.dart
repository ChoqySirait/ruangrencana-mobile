import 'package:sqflite/sqflite.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/base_data_seeder.dart';
import '../../../../core/database/database_schema.dart';
import '../../../../core/database/demo_data_seeder.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/events/app_event_bus.dart';
import '../../../../core/settings/app_settings.dart';
import '../../../../core/settings/settings_repository.dart';
import '../../../../core/utils/clock.dart';
import '../../../academic/grades/data/repositories/academic_repository.dart';
import '../../../academic/scales/data/repositories/grading_scale_repository.dart';
import '../../../academic/terms/data/repositories/term_repository.dart';
import '../../../calendar/data/repositories/academic_event_repository.dart';
import '../../../courses/data/repositories/course_repository.dart';
import '../../../profile/data/models/student_profile.dart';
import '../../../profile/data/repositories/profile_repository.dart';
import '../../../schedule/data/repositories/schedule_repository.dart';
import '../../../tasks/data/repositories/task_category_repository.dart';
import '../../../tasks/data/repositories/task_repository.dart';
import '../models/onboarding_draft.dart';

/// Kontrak operasi pengalaman pertama kali (*onboarding*), pemuatan data contoh,
/// dan pembersihan data contoh untuk memulai ulang dengan data sendiri.
abstract class OnboardingRepository {
  /// Menulis profil, semester aktif, skala nilai, hari aktif, tampilan, dan
  /// penanda `onboardingCompleted = true` secara atomik dalam satu transaksi.
  Future<void> completeOnboarding(OnboardingSubmission submission);

  /// Mengisi database dengan data contoh fiktif v2 lalu menyegarkan seluruh
  /// cache repositori dan menandai `demoDataLoaded = true`.
  Future<void> loadDemoData();

  /// Mengosongkan seluruh data pengguna/contoh dalam satu transaksi, men-seed
  /// ulang data wajib (skala & kategori default), mereset `demoDataLoaded` &
  /// `onboardingCompleted` ke `false`, lalu menyegarkan seluruh repositori.
  Future<void> clearDemoDataAndResetToOnboarding();
}

/// Implementasi SQLite untuk [OnboardingRepository] yang menjaga atomisitas
/// transaksi penuh dan sinkronisasi seluruh cache repositori lintas-fitur.
class SqliteOnboardingRepository implements OnboardingRepository {
  SqliteOnboardingRepository({
    required this.appDatabase,
    required this.settingsRepository,
    required this.profileRepository,
    required this.termRepository,
    required this.gradingScaleRepository,
    required this.courseRepository,
    required this.scheduleRepository,
    required this.taskCategoryRepository,
    required this.taskRepository,
    required this.academicEventRepository,
    required this.academicRepository,
    this.eventBus,
    this.clock = const SystemClock(),
  });

  final AppDatabase appDatabase;
  final SettingsRepository settingsRepository;
  final ProfileRepository profileRepository;
  final TermRepository termRepository;
  final GradingScaleRepository gradingScaleRepository;
  final CourseRepository courseRepository;
  final ScheduleRepository scheduleRepository;
  final TaskCategoryRepository taskCategoryRepository;
  final TaskRepository taskRepository;
  final AcademicEventRepository academicEventRepository;
  final AcademicRepository academicRepository;
  final AppEventBus? eventBus;
  final Clock clock;

  @override
  Future<void> completeOnboarding(OnboardingSubmission submission) async {
    _validateSubmission(submission);

    final db = await appDatabase.database;
    final nowDate = clock.now();
    final nowIso = nowDate.toUtc().toIso8601String();
    final sortedWeekdays = submission.activeWeekdays.toSet().toList()..sort();

    final nextSettings = settingsRepository.current.copyWith(
      activeWeekdays: List.unmodifiable(sortedWeekdays),
      themeMode: submission.themeMode,
      accentKey: submission.accentKey,
      useDynamicColor: submission.useDynamicColor,
      onboardingCompleted: true,
      demoDataLoaded: false,
    );

    await db.transaction((txn) async {
      await BaseDataSeeder.ensureBaseData(txn, now: nowDate);

      // 1. Terapkan preset skala penilaian pilihan pengguna sebagai default
      final scaleId = await _applyGradingScalePresetInTransaction(
        txn,
        submission: submission,
        nowIso: nowIso,
      );

      // 2. Simpan profil mahasiswa
      final existingProfile = await txn.query(
        DatabaseSchema.tableStudentProfiles,
        columns: ['id'],
        orderBy: 'id ASC',
        limit: 1,
      );
      final profileValues = <String, Object?>{
        'full_name': submission.effectiveFullName,
        'nickname': submission.nickname.trim(),
        'student_number': '',
        'email': '',
        'avatar_color': null,
        'study_program': submission.studyProgram.trim(),
        'institution_name': submission.university.trim(),
        'updated_at': nowIso,
      };
      if (existingProfile.isNotEmpty) {
        await txn.update(
          DatabaseSchema.tableStudentProfiles,
          profileValues,
          where: 'id = ?',
          whereArgs: [existingProfile.first['id']],
        );
      } else {
        await txn.insert(DatabaseSchema.tableStudentProfiles, {
          ...profileValues,
          'created_at': nowIso,
        });
      }

      // 3. Buat semester aktif melalui TermRepository (sumber kebenaran tunggal D3)
      final termRepo = termRepository;
      if (termRepo is SqliteTermRepository) {
        await termRepo.insertTermInTransaction(
          txn,
          academicYear: submission.academicYear,
          semesterName: submission.formattedSemesterName,
          semesterNumber: submission.semesterNumber,
          startDate: submission.startDate,
          endDate: submission.endDate,
          gradingScaleId: scaleId,
          makeActive: true,
        );
      } else {
        await txn.update(DatabaseSchema.tableAcademicTerms, {
          'is_active': 0,
          'updated_at': nowIso,
        });
        await txn.insert(DatabaseSchema.tableAcademicTerms, {
          'academic_year': submission.academicYear.trim(),
          'semester_name': submission.formattedSemesterName,
          'semester_number': submission.semesterNumber,
          'start_date': submission.startDate?.toIso8601String().substring(
            0,
            10,
          ),
          'end_date': submission.endDate?.toIso8601String().substring(0, 10),
          'grading_scale_id': scaleId,
          'is_active': 1,
          'created_at': nowIso,
          'updated_at': nowIso,
        });
      }

      // 4. Tulis preferensi (hari kuliah, tema, aksen, onboardingCompleted = true)
      final settingsRepo = settingsRepository;
      if (settingsRepo is SqliteSettingsRepository) {
        await settingsRepo.writeEntriesInTransaction(
          txn,
          nextSettings,
          removeLegacyKeys: true,
        );
      } else {
        await _writeMinimalOnboardingFlags(
          txn,
          onboardingCompleted: true,
          demoDataLoaded: false,
          nowIso: nowIso,
        );
      }
    });

    await _reloadAllRepositories();
    eventBus?.emit(const DataReloaded());
  }

  @override
  Future<void> loadDemoData() async {
    final db = await appDatabase.database;
    await DemoDataSeeder.seed(db, clock: clock);
    await _reloadAllRepositories();
    eventBus?.emit(const DataReloaded());
  }

  @override
  Future<void> clearDemoDataAndResetToOnboarding() async {
    final db = await appDatabase.database;
    final nowDate = clock.now();
    final nowIso = nowDate.toUtc().toIso8601String();
    final current = settingsRepository.current;

    // Pertahankan preferensi tampilan pengguna; reset status data & onboarding
    final resetSettings = AppSettings.defaults.copyWith(
      themeMode: current.themeMode,
      accentKey: current.accentKey,
      useDynamicColor: current.useDynamicColor,
      textScale: current.textScale,
      reduceMotion: current.reduceMotion,
      onboardingCompleted: false,
      demoDataLoaded: false,
    );

    await db.transaction((txn) async {
      // Hapus seluruh tabel data pengguna dalam urutan anak -> induk (aman FK)
      await txn.delete(DatabaseSchema.tableAssignmentReminders);
      await txn.delete(DatabaseSchema.tableAssignmentSubtasks);
      await txn.delete(DatabaseSchema.tableAssignments);
      await txn.delete(DatabaseSchema.tableAcademicEvents);
      await txn.delete(DatabaseSchema.tableAssessmentScores);
      await txn.delete(DatabaseSchema.tableAssessmentComponents);
      await txn.delete(DatabaseSchema.tableClassSchedules);
      await txn.delete(DatabaseSchema.tableCourses);
      await txn.delete(DatabaseSchema.tableAcademicTerms);
      await txn.delete(DatabaseSchema.tableStudentProfiles);
      await txn.delete(DatabaseSchema.tableTaskCategories);
      await txn.delete(DatabaseSchema.tableGradingScaleRanges);
      await txn.delete(DatabaseSchema.tableGradingScales);

      // Seed ulang data referensi wajib (skala default + 7 kategori tugas sistem)
      await BaseDataSeeder.ensureBaseData(txn, now: nowDate);

      final settingsRepo = settingsRepository;
      if (settingsRepo is SqliteSettingsRepository) {
        await settingsRepo.writeEntriesInTransaction(
          txn,
          resetSettings,
          removeLegacyKeys: true,
        );
      } else {
        await _writeMinimalOnboardingFlags(
          txn,
          onboardingCompleted: false,
          demoDataLoaded: false,
          nowIso: nowIso,
        );
      }
    });

    await _reloadAllRepositories();
    eventBus?.emit(const DataReloaded());
  }

  Future<int> _applyGradingScalePresetInTransaction(
    DatabaseExecutor txn, {
    required OnboardingSubmission submission,
    required String nowIso,
  }) async {
    final preset = submission.gradingScalePreset;
    final existingScales = await txn.query(
      DatabaseSchema.tableGradingScales,
      columns: ['id'],
      orderBy: 'is_default DESC, id ASC',
      limit: 1,
    );

    if (existingScales.isNotEmpty) {
      final existingId = existingScales.first['id'] as int;
      final usedCount =
          Sqflite.firstIntValue(
            await txn.rawQuery(
              'SELECT COUNT(*) FROM ${DatabaseSchema.tableAcademicTerms} WHERE grading_scale_id = ?',
              [existingId],
            ),
          ) ??
          0;

      // Pada instalasi bersih belum ada semester yang memakai skala bawaan,
      // sehingga kita cukup memperbarui skala default tersebut agar tidak menyisakan duplikat.
      if (usedCount == 0) {
        await txn.update(DatabaseSchema.tableGradingScales, {
          'is_default': 0,
          'updated_at': nowIso,
        });
        await txn.update(
          DatabaseSchema.tableGradingScales,
          {'scale_name': preset.name, 'is_default': 1, 'updated_at': nowIso},
          where: 'id = ?',
          whereArgs: [existingId],
        );
        await txn.delete(
          DatabaseSchema.tableGradingScaleRanges,
          where: 'grading_scale_id = ?',
          whereArgs: [existingId],
        );
        for (final rule in preset.rules) {
          await txn.insert(DatabaseSchema.tableGradingScaleRanges, {
            'grading_scale_id': existingId,
            'minimum_score': rule.minScore,
            'maximum_score': rule.maxScore,
            'letter_grade': rule.letter,
            'grade_point': rule.gradePoint,
          });
        }
        return existingId;
      }
    }

    await txn.update(DatabaseSchema.tableGradingScales, {
      'is_default': 0,
      'updated_at': nowIso,
    });
    final newScaleId = await txn.insert(DatabaseSchema.tableGradingScales, {
      'scale_name': preset.name,
      'is_default': 1,
      'created_at': nowIso,
      'updated_at': nowIso,
    });
    for (final rule in preset.rules) {
      await txn.insert(DatabaseSchema.tableGradingScaleRanges, {
        'grading_scale_id': newScaleId,
        'minimum_score': rule.minScore,
        'maximum_score': rule.maxScore,
        'letter_grade': rule.letter,
        'grade_point': rule.gradePoint,
      });
    }
    return newScaleId;
  }

  Future<void> _writeMinimalOnboardingFlags(
    DatabaseExecutor txn, {
    required bool onboardingCompleted,
    required bool demoDataLoaded,
    required String nowIso,
  }) async {
    for (final entry in {
      SettingsKeys.onboardingCompleted: onboardingCompleted.toString(),
      SettingsKeys.demoDataLoaded: demoDataLoaded.toString(),
    }.entries) {
      await txn.insert(DatabaseSchema.tableAppPreferences, {
        'preference_key': entry.key,
        'preference_value': entry.value,
        'updated_at': nowIso,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  Future<void> _reloadAllRepositories() async {
    await settingsRepository.load();
    await gradingScaleRepository.load();
    await termRepository.load();
    await courseRepository.load();
    await scheduleRepository.load();
    await taskCategoryRepository.load();
    await taskRepository.load();
    await academicEventRepository.load();
    await profileRepository.load();
    await academicRepository.load();
  }

  static void _validateSubmission(OnboardingSubmission submission) {
    if (submission.nickname.trim().isEmpty) {
      throw const AppFailure(
        'Nama panggilan wajib diisi.',
        code: 'ONBOARDING_INVALID_NICKNAME',
      );
    }
    if (submission.academicYear.trim().isEmpty) {
      throw const AppFailure(
        'Tahun akademik wajib dipilih.',
        code: 'ONBOARDING_INVALID_YEAR',
      );
    }
    if (submission.semesterNumber < 1 || submission.semesterNumber > 14) {
      throw const AppFailure(
        'Nomor semester harus antara 1 sampai 14.',
        code: 'ONBOARDING_INVALID_SEMESTER',
      );
    }
    if (submission.startDate != null &&
        submission.endDate != null &&
        submission.startDate!.isAfter(submission.endDate!)) {
      throw const AppFailure(
        'Tanggal mulai semester harus sebelum tanggal selesai.',
        code: 'ONBOARDING_INVALID_DATE_RANGE',
      );
    }
    if (submission.activeWeekdays.isEmpty) {
      throw const AppFailure(
        'Pilih minimal satu hari kuliah.',
        code: 'ONBOARDING_EMPTY_WEEKDAYS',
      );
    }
  }
}

/// Implementasi in-memory [OnboardingRepository] untuk pengujian terisolasi.
class InMemoryOnboardingRepository implements OnboardingRepository {
  InMemoryOnboardingRepository({
    required this.settingsRepository,
    required this.profileRepository,
    required this.termRepository,
    required this.gradingScaleRepository,
    this.eventBus,
  });

  final SettingsRepository settingsRepository;
  final ProfileRepository profileRepository;
  final TermRepository termRepository;
  final GradingScaleRepository gradingScaleRepository;
  final AppEventBus? eventBus;

  @override
  Future<void> completeOnboarding(OnboardingSubmission submission) async {
    SqliteOnboardingRepository._validateSubmission(submission);

    final preset = submission.gradingScalePreset;
    final scaleId = await gradingScaleRepository.createGradingScale(
      name: preset.name,
      isDefault: true,
      initialRanges: preset.rules,
    );

    await termRepository.createSemester(
      academicYear: submission.academicYear,
      semesterName: submission.formattedSemesterName,
      semesterNumber: submission.semesterNumber,
      startDate: submission.startDate,
      endDate: submission.endDate,
      gradingScaleId: scaleId,
      makeActive: true,
    );

    await profileRepository.saveProfile(
      StudentProfile(
        fullName: submission.effectiveFullName,
        nickname: submission.nickname.trim(),
        studentId: '',
        email: '',
        university: submission.university.trim(),
        studyProgram: submission.studyProgram.trim(),
        academicYear: submission.academicYear,
        activeSemesterLabel: submission.formattedSemesterName,
        notifyClassReminder: settingsRepository.current.notifyClass,
        notifyDeadlineReminder: settingsRepository.current.notifyDeadline,
        notifyWeeklySummary: settingsRepository.current.notifyWeeklySummary,
      ),
    );

    final sortedWeekdays = submission.activeWeekdays.toSet().toList()..sort();
    await settingsRepository.update(
      (s) => s.copyWith(
        activeWeekdays: List.unmodifiable(sortedWeekdays),
        themeMode: submission.themeMode,
        accentKey: submission.accentKey,
        useDynamicColor: submission.useDynamicColor,
        onboardingCompleted: true,
        demoDataLoaded: false,
      ),
    );

    eventBus?.emit(const DataReloaded());
  }

  @override
  Future<void> loadDemoData() async {
    await settingsRepository.update(
      (s) => s.copyWith(onboardingCompleted: true, demoDataLoaded: true),
    );
    eventBus?.emit(const DataReloaded());
  }

  @override
  Future<void> clearDemoDataAndResetToOnboarding() async {
    await settingsRepository.update(
      (s) => s.copyWith(onboardingCompleted: false, demoDataLoaded: false),
    );
    eventBus?.emit(const DataReloaded());
  }
}
