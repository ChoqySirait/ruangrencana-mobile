import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'core/database/app_database.dart';
import 'core/database/database_seeder.dart';
import 'features/academic/grades/data/repositories/academic_repository.dart';
import 'features/academic/scales/data/repositories/grading_scale_repository.dart';
import 'features/academic/terms/data/repositories/term_repository.dart';
import 'features/calendar/data/repositories/academic_event_repository.dart';
import 'features/courses/data/repositories/assessment_component_repository.dart';
import 'features/courses/data/repositories/course_repository.dart';
import 'features/dashboard/data/repositories/dashboard_repository.dart';
import 'features/profile/data/repositories/profile_repository.dart';
import 'features/schedule/data/repositories/schedule_repository.dart';
import 'features/tasks/data/repositories/task_category_repository.dart';
import 'features/tasks/data/repositories/task_repository.dart';

/// Titik masuk utama (entry point) aplikasi RuangRencana.
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Buka database SQLite lokal (skema v2) dan jalankan seeding idempotent sementara
  final appDb = AppDatabase.instance;
  final db = await appDb.open();
  await DatabaseSeeder.seedIfNeeded(db);

  // 2. Inisialisasi repositori berbasis SQLite
  final assessmentComponentRepo = SqliteAssessmentComponentRepository(
    appDatabase: appDb,
  );
  final courseRepo = SqliteCourseRepository(
    appDatabase: appDb,
    assessmentComponentRepository: assessmentComponentRepo,
  );
  final schedRepo = SqliteScheduleRepository(appDatabase: appDb);
  final taskCategoryRepo = SqliteTaskCategoryRepository(appDatabase: appDb);
  final taskRepo = SqliteTaskRepository(appDatabase: appDb);
  final academicEventRepo = SqliteAcademicEventRepository(appDatabase: appDb);
  final profileRepo = SqliteProfileRepository(appDatabase: appDb);
  final termRepo = SqliteTermRepository(appDatabase: appDb);
  final gradingScaleRepo = SqliteGradingScaleRepository(appDatabase: appDb);
  final academicRepo = SqliteAcademicRepository(
    appDatabase: appDb,
    courseRepository: courseRepo,
    termRepository: termRepo,
    gradingScaleRepository: gradingScaleRepo,
  );

  // 3. Muat data awal ke memori repositori secara berurutan
  await courseRepo.load();
  await schedRepo.load();
  await taskCategoryRepo.load();
  await taskRepo.load();
  await academicEventRepo.load();
  await profileRepo.load();
  await academicRepo.load();

  final dashboardRepo = DefaultDashboardRepository(
    profileRepository: profileRepo,
    scheduleRepository: schedRepo,
    taskRepository: taskRepo,
    academicRepository: academicRepo,
  );

  runApp(
    RuangRencanaApp(
      appDatabase: appDb,
      courseRepository: courseRepo,
      assessmentComponentRepository: assessmentComponentRepo,
      scheduleRepository: schedRepo,
      taskCategoryRepository: taskCategoryRepo,
      taskRepository: taskRepo,
      academicEventRepository: academicEventRepo,
      profileRepository: profileRepo,
      termRepository: termRepo,
      gradingScaleRepository: gradingScaleRepo,
      academicRepository: academicRepo,
      dashboardRepository: dashboardRepo,
    ),
  );
}
