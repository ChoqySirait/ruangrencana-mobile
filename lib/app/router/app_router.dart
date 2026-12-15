import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/app_shell_scaffold.dart';
import '../../core/widgets/motion/page_transitions.dart';
import '../../features/academic/grades/presentation/views/academic_view.dart';
import '../../features/academic/scales/presentation/views/grading_scale_form_view.dart';
import '../../features/academic/scales/presentation/views/grading_scale_list_view.dart';
import '../../features/academic/simulator/presentation/views/grade_simulator_view.dart';
import '../../features/academic/terms/presentation/views/semester_form_view.dart';
import '../../features/academic/terms/presentation/views/semester_list_view.dart';
import '../../features/calendar/presentation/views/calendar_view.dart';
import '../../features/courses/presentation/views/course_detail_view.dart';
import '../../features/courses/presentation/views/course_form_view.dart';
import '../../features/courses/presentation/views/courses_view.dart';
import '../../features/dashboard/presentation/views/dashboard_view.dart';
import '../../features/onboarding/presentation/views/onboarding_view.dart';
import '../../features/profile/presentation/views/profile_view.dart';
import '../../features/schedule/presentation/views/schedule_view.dart';
import '../../features/settings/presentation/views/appearance_settings_view.dart';
import '../../features/settings/presentation/views/schedule_settings_view.dart';
import '../../features/settings/presentation/views/settings_view.dart';
import '../../features/settings/presentation/views/task_settings_view.dart';
import '../../features/tasks/data/models/task_filter_state.dart';
import '../../features/tasks/presentation/views/task_categories_view.dart';
import '../../features/tasks/presentation/views/task_detail_view.dart';
import '../../features/tasks/presentation/views/task_form_view.dart';
import '../../features/tasks/presentation/views/tasks_view.dart';

/// Daftar nama rute terpusat agar navigasi GoRouter tetap terprediksi
/// dan bebas dari salah ketik string.
abstract final class AppRoutes {
  // Pengalaman pertama kali (di luar shell)
  static const String onboarding = 'onboarding';

  // Destinasi utama (persistent bottom navigation)
  static const String beranda = 'beranda';
  static const String jadwal = 'jadwal';
  static const String tugas = 'tugas';
  static const String akademik = 'akademik';
  static const String profil = 'profil';

  // Pengaturan
  static const String settings = 'settings';
  static const String appearanceSettings = 'appearance-settings';
  static const String scheduleSettings = 'schedule-settings';
  static const String taskSettings = 'task-settings';
  static const String taskCategories = 'task-categories';

  // Rute sekunder Mata Kuliah & Semester
  static const String courses = 'courses';
  static const String addCourse = 'add-course';
  static const String editCourse = 'edit-course';
  static const String courseDetail = 'course-detail';
  static const String semesterList = 'semester-list';
  static const String addSemester = 'add-semester';
  static const String editSemester = 'edit-semester';

  // Rute sekunder Tugas, Detail & Kalender
  static const String addTask = 'add-task';
  static const String editTask = 'edit-task';
  static const String taskDetail = 'task-detail';
  static const String calendar = 'calendar';
  static const String gradeSimulation = 'grade-simulation';

  // Rute sekunder Skala Penilaian
  static const String gradingScaleList = 'grading-scale-list';
  static const String addGradingScale = 'add-grading-scale';
  static const String editGradingScale = 'edit-grading-scale';
}

/// Konfigurasi GoRouter untuk RuangRencana menggunakan [StatefulShellRoute]
/// dengan [FadeThroughBranchContainer] agar state setiap tab tetap terjaga
/// sekaligus menampilkan transisi *fade through* singkat antar-tab.
abstract final class AppRouter {
  static GoRouter createRouter({
    String initialLocation = '/beranda',
    Listenable? refreshListenable,
    bool Function()? isOnboardingCompleted,
    String Function()? startTabLocation,
  }) {
    final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

    return GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation: initialLocation,
      refreshListenable: refreshListenable,
      redirect: isOnboardingCompleted == null
          ? null
          : (context, state) {
              final completed = isOnboardingCompleted();
              final isOnOnboarding = state.matchedLocation == '/onboarding';
              if (!completed && !isOnOnboarding) {
                return '/onboarding';
              }
              if (completed && isOnOnboarding) {
                return startTabLocation?.call() ?? '/beranda';
              }
              return null;
            },
      routes: [
        // Pengalaman pertama kali (di luar StatefulShellRoute)
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: '/onboarding',
          name: AppRoutes.onboarding,
          pageBuilder: (context, state) =>
              buildSharedAxisPage(state: state, child: const OnboardingView()),
        ),

        StatefulShellRoute(
          builder: (context, state, navigationShell) {
            return AppShellScaffold(navigationShell: navigationShell);
          },
          navigatorContainerBuilder: (context, navigationShell, children) {
            return FadeThroughBranchContainer(
              currentIndex: navigationShell.currentIndex,
              children: children,
            );
          },
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/beranda',
                  name: AppRoutes.beranda,
                  builder: (context, state) => const DashboardView(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/jadwal',
                  name: AppRoutes.jadwal,
                  builder: (context, state) => const ScheduleView(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/tugas',
                  name: AppRoutes.tugas,
                  builder: (context, state) => const TasksView(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/akademik',
                  name: AppRoutes.akademik,
                  builder: (context, state) => const AcademicView(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/profil',
                  name: AppRoutes.profil,
                  builder: (context, state) => const ProfileView(),
                ),
              ],
            ),
          ],
        ),

        // Pengaturan
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: '/pengaturan',
          name: AppRoutes.settings,
          pageBuilder: (context, state) =>
              buildSharedAxisPage(state: state, child: const SettingsView()),
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: '/pengaturan/tampilan',
          name: AppRoutes.appearanceSettings,
          pageBuilder: (context, state) => buildSharedAxisPage(
            state: state,
            child: const AppearanceSettingsView(),
          ),
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: '/pengaturan/jadwal',
          name: AppRoutes.scheduleSettings,
          pageBuilder: (context, state) => buildSharedAxisPage(
            state: state,
            child: const ScheduleSettingsView(),
          ),
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: '/pengaturan/tugas',
          name: AppRoutes.taskSettings,
          pageBuilder: (context, state) => buildSharedAxisPage(
            state: state,
            child: const TaskSettingsView(),
          ),
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: '/pengaturan/tugas/kategori',
          name: AppRoutes.taskCategories,
          pageBuilder: (context, state) => buildSharedAxisPage(
            state: state,
            child: const TaskCategoriesView(),
          ),
        ),

        // Rute sekunder ditampilkan di atas shell (tanpa bottom navigation bar)
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: '/mata-kuliah',
          name: AppRoutes.courses,
          pageBuilder: (context, state) =>
              buildSharedAxisPage(state: state, child: const CoursesView()),
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: '/mata-kuliah/tambah',
          name: AppRoutes.addCourse,
          pageBuilder: (context, state) => buildVerticalSlidePage(
            state: state,
            child: const CourseFormView(),
          ),
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: '/mata-kuliah/:courseId/edit',
          name: AppRoutes.editCourse,
          pageBuilder: (context, state) {
            final courseId = state.pathParameters['courseId'] ?? '';
            return buildVerticalSlidePage(
              state: state,
              child: CourseFormView(courseId: courseId),
            );
          },
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: '/mata-kuliah/:courseId',
          name: AppRoutes.courseDetail,
          pageBuilder: (context, state) {
            final courseId = state.pathParameters['courseId'] ?? '';
            return buildSharedAxisPage(
              state: state,
              child: CourseDetailView(courseId: courseId),
            );
          },
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: '/akademik/semester',
          name: AppRoutes.semesterList,
          pageBuilder: (context, state) => buildSharedAxisPage(
            state: state,
            child: const SemesterListView(),
          ),
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: '/akademik/semester/tambah',
          name: AppRoutes.addSemester,
          pageBuilder: (context, state) => buildVerticalSlidePage(
            state: state,
            child: const SemesterFormView(),
          ),
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: '/akademik/semester/:termId/edit',
          name: AppRoutes.editSemester,
          pageBuilder: (context, state) {
            final termId = state.pathParameters['termId'] ?? '';
            return buildVerticalSlidePage(
              state: state,
              child: SemesterFormView(termId: termId),
            );
          },
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: '/tugas/tambah',
          name: AppRoutes.addTask,
          pageBuilder: (context, state) {
            final draft = state.extra is TaskFormDraft
                ? state.extra as TaskFormDraft
                : null;
            return buildVerticalSlidePage(
              state: state,
              child: TaskFormView(initialDraft: draft),
            );
          },
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: '/tugas/:taskId/edit',
          name: AppRoutes.editTask,
          pageBuilder: (context, state) {
            final taskId = state.pathParameters['taskId'] ?? '';
            return buildVerticalSlidePage(
              state: state,
              child: TaskFormView(taskId: taskId),
            );
          },
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: '/tugas/:taskId',
          name: AppRoutes.taskDetail,
          pageBuilder: (context, state) {
            final taskId = state.pathParameters['taskId'] ?? '';
            return buildSharedAxisPage(
              state: state,
              child: TaskDetailView(taskId: taskId),
            );
          },
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: '/kalender',
          name: AppRoutes.calendar,
          pageBuilder: (context, state) =>
              buildSharedAxisPage(state: state, child: const CalendarView()),
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: '/akademik/simulasi-nilai',
          name: AppRoutes.gradeSimulation,
          pageBuilder: (context, state) => buildSharedAxisPage(
            state: state,
            child: const GradeSimulatorView(),
          ),
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: '/akademik/skala-nilai',
          name: AppRoutes.gradingScaleList,
          pageBuilder: (context, state) => buildSharedAxisPage(
            state: state,
            child: const GradingScaleListView(),
          ),
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: '/akademik/skala-nilai/tambah',
          name: AppRoutes.addGradingScale,
          pageBuilder: (context, state) => buildVerticalSlidePage(
            state: state,
            child: const GradingScaleFormView(),
          ),
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: '/akademik/skala-nilai/:scaleId/edit',
          name: AppRoutes.editGradingScale,
          pageBuilder: (context, state) {
            final scaleId = state.pathParameters['scaleId'] ?? '';
            return buildVerticalSlidePage(
              state: state,
              child: GradingScaleFormView(scaleId: scaleId),
            );
          },
        ),
      ],
    );
  }
}
