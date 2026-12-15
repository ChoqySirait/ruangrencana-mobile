import 'package:intl/date_symbol_data_local.dart';

import '../../features/academic/grades/data/repositories/academic_repository.dart';
import '../../features/academic/grades/data/services/academic_overview_service.dart';
import '../../features/academic/scales/data/repositories/grading_scale_repository.dart';
import '../../features/academic/terms/data/repositories/term_repository.dart';
import '../../features/calendar/data/repositories/academic_event_repository.dart';
import '../../features/courses/data/repositories/assessment_component_repository.dart';
import '../../features/courses/data/repositories/course_repository.dart';
import '../../features/dashboard/data/repositories/dashboard_repository.dart';
import '../../features/onboarding/data/repositories/onboarding_repository.dart';
import '../../features/profile/data/repositories/profile_repository.dart';
import '../../features/schedule/data/repositories/schedule_repository.dart';
import '../../features/tasks/data/repositories/task_category_repository.dart';
import '../../features/tasks/data/repositories/task_repository.dart';
import '../database/app_database.dart';
import '../database/base_data_seeder.dart';
import '../errors/error_mapper.dart';
import '../events/app_event_bus.dart';
import '../lifecycle/day_ticker.dart';
import '../platform/dynamic_color_service.dart';
import '../settings/settings_repository.dart';
import '../utils/clock.dart';
import '../utils/date_formatter.dart';

/// Kumpulan dependensi siap pakai hasil inisialisasi tunggal [AppBootstrap].
class AppBootstrapResult {
  const AppBootstrapResult({
    required this.appDatabase,
    required this.clock,
    required this.eventBus,
    required this.dayTicker,
    required this.dynamicColorService,
    required this.settingsRepository,
    required this.assessmentComponentRepository,
    required this.courseRepository,
    required this.scheduleRepository,
    required this.taskCategoryRepository,
    required this.taskRepository,
    required this.academicEventRepository,
    required this.profileRepository,
    required this.termRepository,
    required this.gradingScaleRepository,
    required this.academicOverviewService,
    required this.academicRepository,
    required this.dashboardRepository,
    required this.onboardingRepository,
  });

  final AppDatabase appDatabase;
  final Clock clock;
  final AppEventBus eventBus;
  final DayTicker dayTicker;
  final DynamicColorService dynamicColorService;
  final SettingsRepository settingsRepository;
  final AssessmentComponentRepository assessmentComponentRepository;
  final CourseRepository courseRepository;
  final ScheduleRepository scheduleRepository;
  final TaskCategoryRepository taskCategoryRepository;
  final TaskRepository taskRepository;
  final AcademicEventRepository academicEventRepository;
  final ProfileRepository profileRepository;
  final TermRepository termRepository;
  final GradingScaleRepository gradingScaleRepository;
  final AcademicOverviewService academicOverviewService;
  final AcademicRepository academicRepository;
  final DashboardRepository dashboardRepository;
  final OnboardingRepository onboardingRepository;
}

/// Satu-satunya jalur inisialisasi aplikasi RuangRencana (menghilangkan duplikasi
/// inisialisasi antara `main.dart` dan `RuangRencanaApp._loadInitialData` — K2).
///
/// Urutan inisialisasi:
/// 1. Lokalisasi tanggal `id_ID` (`intl`).
/// 2. Buka database SQLite + jalankan migrasi otomatis + pastikan data wajib non-pribadi.
/// 3. Muat `SettingsRepository` (termasuk migrasi kunci preferensi v1).
/// 4. Muat seluruh repositori domain ke cache memori.
abstract final class AppBootstrap {
  static Future<AppBootstrapResult> initialize({
    AppDatabase? appDatabase,
    Clock clock = const SystemClock(),
    DynamicColorService? dynamicColorService,
  }) async {
    AppLogger.info('AppBootstrap', 'Memulai inisialisasi RuangRencana...');

    await initializeDateFormatting(DateFormatter.locale);

    final dynamicColor = dynamicColorService ?? PlatformDynamicColorService();
    await dynamicColor.load();

    final dbManager = appDatabase ?? AppDatabase.instance;
    final db = await dbManager.open();
    await BaseDataSeeder.ensureBaseData(db, now: clock.now());

    final eventBus = AppEventBus();
    final dayTicker = DayTicker(eventBus: eventBus, clock: clock);

    final settingsRepo = SqliteSettingsRepository(
      appDatabase: dbManager,
      eventBus: eventBus,
      clock: clock,
    );
    await settingsRepo.load();

    // `eventBus` tidak dipasang di sini karena seluruh mutasi komponen lewat
    // `courseRepo`, yang menyegarkan cache lalu memancarkan `CoursesChanged`
    // tepat satu kali agar tidak terjadi balapan cache basi.
    final assessmentComponentRepo = SqliteAssessmentComponentRepository(
      appDatabase: dbManager,
      clock: clock,
    );
    final courseRepo = SqliteCourseRepository(
      appDatabase: dbManager,
      assessmentComponentRepository: assessmentComponentRepo,
      eventBus: eventBus,
      clock: clock,
    );
    final scheduleRepo = SqliteScheduleRepository(
      appDatabase: dbManager,
      eventBus: eventBus,
      clock: clock,
    );
    final taskCategoryRepo = SqliteTaskCategoryRepository(
      appDatabase: dbManager,
      eventBus: eventBus,
      clock: clock,
    );
    final taskRepo = SqliteTaskRepository(
      appDatabase: dbManager,
      eventBus: eventBus,
      clock: clock,
    );
    final academicEventRepo = SqliteAcademicEventRepository(
      appDatabase: dbManager,
      eventBus: eventBus,
      clock: clock,
    );
    final profileRepo = SqliteProfileRepository(
      appDatabase: dbManager,
      settingsRepository: settingsRepo,
      eventBus: eventBus,
      clock: clock,
    );
    final termRepo = SqliteTermRepository(
      appDatabase: dbManager,
      eventBus: eventBus,
      clock: clock,
    );
    final gradingScaleRepo = SqliteGradingScaleRepository(
      appDatabase: dbManager,
      eventBus: eventBus,
      clock: clock,
    );
    final overviewService = AcademicOverviewService(
      appDatabase: dbManager,
      termRepository: termRepo,
      gradingScaleRepository: gradingScaleRepo,
      courseRepository: courseRepo,
      settingsRepository: settingsRepo,
    );
    final academicRepo = SqliteAcademicRepository(
      appDatabase: dbManager,
      courseRepository: courseRepo,
      termRepository: termRepo,
      gradingScaleRepository: gradingScaleRepo,
      overviewService: overviewService,
      eventBus: eventBus,
      clock: clock,
    );

    await courseRepo.load();
    await scheduleRepo.load();
    await taskCategoryRepo.load();
    await taskRepo.load();
    await academicEventRepo.load();
    await profileRepo.load();
    await academicRepo.load();

    final dashboardRepo = DefaultDashboardRepository(
      profileRepository: profileRepo,
      scheduleRepository: scheduleRepo,
      taskRepository: taskRepo,
      academicRepository: academicRepo,
      settingsRepository: settingsRepo,
      clock: clock,
    );
    final onboardingRepo = SqliteOnboardingRepository(
      appDatabase: dbManager,
      settingsRepository: settingsRepo,
      profileRepository: profileRepo,
      termRepository: termRepo,
      gradingScaleRepository: gradingScaleRepo,
      courseRepository: courseRepo,
      scheduleRepository: scheduleRepo,
      taskCategoryRepository: taskCategoryRepo,
      taskRepository: taskRepo,
      academicEventRepository: academicEventRepo,
      academicRepository: academicRepo,
      eventBus: eventBus,
      clock: clock,
    );

    AppLogger.info('AppBootstrap', 'Inisialisasi RuangRencana selesai.');

    return AppBootstrapResult(
      appDatabase: dbManager,
      clock: clock,
      eventBus: eventBus,
      dayTicker: dayTicker,
      dynamicColorService: dynamicColor,
      settingsRepository: settingsRepo,
      assessmentComponentRepository: assessmentComponentRepo,
      courseRepository: courseRepo,
      scheduleRepository: scheduleRepo,
      taskCategoryRepository: taskCategoryRepo,
      taskRepository: taskRepo,
      academicEventRepository: academicEventRepo,
      profileRepository: profileRepo,
      termRepository: termRepo,
      gradingScaleRepository: gradingScaleRepo,
      academicOverviewService: overviewService,
      academicRepository: academicRepo,
      dashboardRepository: dashboardRepo,
      onboardingRepository: onboardingRepo,
    );
  }
}
