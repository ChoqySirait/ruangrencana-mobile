import 'dart:async';

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/bootstrap/app_bootstrap.dart';
import '../core/constants/app_constants.dart';
import '../core/database/app_database.dart';
import '../core/events/app_event_bus.dart';
import '../core/lifecycle/day_ticker.dart';
import '../core/platform/dynamic_color_service.dart';
import '../core/settings/settings_repository.dart';
import '../core/utils/clock.dart';
import '../features/academic/grades/data/repositories/academic_repository.dart';
import '../features/academic/grades/presentation/view_models/academic_view_model.dart';
import '../features/academic/scales/data/repositories/grading_scale_repository.dart';
import '../features/academic/terms/data/repositories/term_repository.dart';
import '../features/academic/terms/presentation/view_models/semester_view_model.dart';
import '../features/calendar/data/repositories/academic_event_repository.dart';
import '../features/courses/data/repositories/assessment_component_repository.dart';
import '../features/courses/data/repositories/course_repository.dart';
import '../features/courses/presentation/view_models/courses_view_model.dart';
import '../features/dashboard/data/repositories/dashboard_repository.dart';
import '../features/dashboard/presentation/view_models/dashboard_view_model.dart';
import '../features/onboarding/data/repositories/onboarding_repository.dart';
import '../features/profile/data/repositories/profile_repository.dart';
import '../features/profile/presentation/view_models/profile_view_model.dart';
import '../features/schedule/data/repositories/schedule_repository.dart';
import '../features/schedule/presentation/view_models/schedule_view_model.dart';
import '../features/settings/presentation/view_models/settings_view_model.dart';
import '../features/tasks/data/repositories/task_category_repository.dart';
import '../features/tasks/data/repositories/task_repository.dart';
import '../features/tasks/presentation/view_models/tasks_view_model.dart';
import 'router/app_router.dart';
import 'theme/app_accent.dart';
import 'theme/app_motion.dart';
import 'theme/app_theme.dart';

/// Root widget aplikasi RuangRencana yang menyusun dependency injection
/// (Repository, Settings, EventBus, Clock, DynamicColor, ViewModel),
/// siklus hidup aplikasi, lokalisasi `id_ID`, tema dinamis Material 3,
/// edge-to-edge system bar, skala teks, dan GoRouter.
class RuangRencanaApp extends StatefulWidget {
  const RuangRencanaApp({
    this.initialLocation,
    this.bootstrap,
    this.appDatabase,
    this.clock,
    this.eventBus,
    this.dynamicColorService,
    this.settingsRepository,
    this.courseRepository,
    this.assessmentComponentRepository,
    this.scheduleRepository,
    this.taskCategoryRepository,
    this.taskRepository,
    this.academicEventRepository,
    this.profileRepository,
    this.termRepository,
    this.gradingScaleRepository,
    this.academicRepository,
    this.dashboardRepository,
    this.onboardingRepository,
    super.key,
  });

  final String? initialLocation;
  final AppBootstrapResult? bootstrap;
  final AppDatabase? appDatabase;
  final Clock? clock;
  final AppEventBus? eventBus;
  final DynamicColorService? dynamicColorService;
  final SettingsRepository? settingsRepository;
  final CourseRepository? courseRepository;
  final AssessmentComponentRepository? assessmentComponentRepository;
  final ScheduleRepository? scheduleRepository;
  final TaskCategoryRepository? taskCategoryRepository;
  final TaskRepository? taskRepository;
  final AcademicEventRepository? academicEventRepository;
  final ProfileRepository? profileRepository;
  final TermRepository? termRepository;
  final GradingScaleRepository? gradingScaleRepository;
  final AcademicRepository? academicRepository;
  final DashboardRepository? dashboardRepository;
  final OnboardingRepository? onboardingRepository;

  @override
  State<RuangRencanaApp> createState() => _RuangRencanaAppState();
}

class _RuangRencanaAppState extends State<RuangRencanaApp> {
  late final GoRouter _router;
  late final AppDatabase _appDatabase;
  late final Clock _clock;
  late final AppEventBus _eventBus;
  late final DayTicker _dayTicker;
  late final DynamicColorService _dynamicColorService;
  late final bool _ownsEventBus;
  late final bool _ownsSettingsRepo;
  late final AppLifecycleListener _lifecycleListener;

  late final SettingsRepository _settingsRepository;
  late final AssessmentComponentRepository _assessmentComponentRepository;
  late final CourseRepository _courseRepository;
  late final ScheduleRepository _scheduleRepository;
  late final TaskCategoryRepository _taskCategoryRepository;
  late final TaskRepository _taskRepository;
  late final AcademicEventRepository _academicEventRepository;
  late final ProfileRepository _profileRepository;
  late final TermRepository _termRepository;
  late final GradingScaleRepository _gradingScaleRepository;
  late final AcademicRepository _academicRepository;
  late final DashboardRepository _dashboardRepository;
  late final OnboardingRepository _onboardingRepository;

  late final SettingsViewModel _settingsViewModel;
  late final DashboardViewModel _dashboardViewModel;
  late final ScheduleViewModel _scheduleViewModel;
  late final TasksViewModel _tasksViewModel;
  late final AcademicViewModel _academicViewModel;
  late final ProfileViewModel _profileViewModel;
  late final SemesterViewModel _semesterViewModel;
  late final CoursesViewModel _coursesViewModel;

  @override
  void initState() {
    super.initState();
    final b = widget.bootstrap;

    _appDatabase = widget.appDatabase ?? b?.appDatabase ?? AppDatabase.instance;
    _clock = widget.clock ?? b?.clock ?? const SystemClock();

    final providedBus = widget.eventBus ?? b?.eventBus;
    _ownsEventBus = providedBus == null;
    _eventBus = providedBus ?? AppEventBus();

    _dayTicker = b?.dayTicker ?? DayTicker(eventBus: _eventBus, clock: _clock);
    _dynamicColorService =
        widget.dynamicColorService ??
        b?.dynamicColorService ??
        const StaticDynamicColorService();

    final providedSettings = widget.settingsRepository ?? b?.settingsRepository;
    _ownsSettingsRepo = providedSettings == null;
    _settingsRepository =
        providedSettings ??
        SqliteSettingsRepository(
          appDatabase: _appDatabase,
          eventBus: _eventBus,
          clock: _clock,
        );

    _assessmentComponentRepository =
        widget.assessmentComponentRepository ??
        b?.assessmentComponentRepository ??
        SqliteAssessmentComponentRepository(
          appDatabase: _appDatabase,
          eventBus: _eventBus,
          clock: _clock,
        );
    _courseRepository =
        widget.courseRepository ??
        b?.courseRepository ??
        SqliteCourseRepository(
          appDatabase: _appDatabase,
          assessmentComponentRepository: _assessmentComponentRepository,
          eventBus: _eventBus,
          clock: _clock,
        );
    _scheduleRepository =
        widget.scheduleRepository ??
        b?.scheduleRepository ??
        SqliteScheduleRepository(
          appDatabase: _appDatabase,
          eventBus: _eventBus,
          clock: _clock,
        );
    _taskCategoryRepository =
        widget.taskCategoryRepository ??
        b?.taskCategoryRepository ??
        SqliteTaskCategoryRepository(
          appDatabase: _appDatabase,
          eventBus: _eventBus,
          clock: _clock,
        );
    _taskRepository =
        widget.taskRepository ??
        b?.taskRepository ??
        SqliteTaskRepository(
          appDatabase: _appDatabase,
          eventBus: _eventBus,
          clock: _clock,
        );
    _academicEventRepository =
        widget.academicEventRepository ??
        b?.academicEventRepository ??
        SqliteAcademicEventRepository(
          appDatabase: _appDatabase,
          eventBus: _eventBus,
          clock: _clock,
        );
    _profileRepository =
        widget.profileRepository ??
        b?.profileRepository ??
        SqliteProfileRepository(
          appDatabase: _appDatabase,
          settingsRepository: _settingsRepository,
          eventBus: _eventBus,
          clock: _clock,
        );
    _termRepository =
        widget.termRepository ??
        b?.termRepository ??
        SqliteTermRepository(
          appDatabase: _appDatabase,
          eventBus: _eventBus,
          clock: _clock,
        );
    _gradingScaleRepository =
        widget.gradingScaleRepository ??
        b?.gradingScaleRepository ??
        SqliteGradingScaleRepository(
          appDatabase: _appDatabase,
          eventBus: _eventBus,
          clock: _clock,
        );
    _academicRepository =
        widget.academicRepository ??
        b?.academicRepository ??
        SqliteAcademicRepository(
          appDatabase: _appDatabase,
          courseRepository: _courseRepository,
          termRepository: _termRepository,
          gradingScaleRepository: _gradingScaleRepository,
          settingsRepository: _settingsRepository,
          eventBus: _eventBus,
          clock: _clock,
        );
    _dashboardRepository =
        widget.dashboardRepository ??
        b?.dashboardRepository ??
        DefaultDashboardRepository(
          profileRepository: _profileRepository,
          scheduleRepository: _scheduleRepository,
          taskRepository: _taskRepository,
          academicRepository: _academicRepository,
          settingsRepository: _settingsRepository,
          clock: _clock,
        );
    _onboardingRepository =
        widget.onboardingRepository ??
        b?.onboardingRepository ??
        SqliteOnboardingRepository(
          appDatabase: _appDatabase,
          settingsRepository: _settingsRepository,
          profileRepository: _profileRepository,
          termRepository: _termRepository,
          gradingScaleRepository: _gradingScaleRepository,
          courseRepository: _courseRepository,
          scheduleRepository: _scheduleRepository,
          taskCategoryRepository: _taskCategoryRepository,
          taskRepository: _taskRepository,
          academicEventRepository: _academicEventRepository,
          academicRepository: _academicRepository,
          eventBus: _eventBus,
          clock: _clock,
        );

    _settingsViewModel = SettingsViewModel(
      repository: _settingsRepository,
      dynamicColorService: _dynamicColorService,
    );
    _dashboardViewModel = DashboardViewModel(
      repository: _dashboardRepository,
      eventBus: _eventBus,
      clock: _clock,
    );
    _scheduleViewModel = ScheduleViewModel(
      repository: _scheduleRepository,
      settingsRepository: _settingsRepository,
      academicEventRepository: _academicEventRepository,
      termRepository: _termRepository,
      eventBus: _eventBus,
      clock: _clock,
    );
    _tasksViewModel = TasksViewModel(
      repository: _taskRepository,
      categoryRepository: _taskCategoryRepository,
      settingsRepository: _settingsRepository,
      eventBus: _eventBus,
      clock: _clock,
    );
    _academicViewModel = AcademicViewModel(
      repository: _academicRepository,
      eventBus: _eventBus,
    );
    _profileViewModel = ProfileViewModel(
      repository: _profileRepository,
      eventBus: _eventBus,
    );
    _semesterViewModel = SemesterViewModel(
      repository: _academicRepository,
      eventBus: _eventBus,
    );
    _coursesViewModel = CoursesViewModel(
      courseRepository: _courseRepository,
      academicRepository: _academicRepository,
      taskRepository: _taskRepository,
      eventBus: _eventBus,
    );

    final initialSettings = _settingsRepository.current;
    final resolvedInitialLocation =
        widget.initialLocation ??
        (initialSettings.onboardingCompleted
            ? initialSettings.startTab.routePath
            : '/onboarding');
    _router = AppRouter.createRouter(
      initialLocation: resolvedInitialLocation,
      refreshListenable: _settingsViewModel,
      isOnboardingCompleted: () =>
          _settingsViewModel.settings.onboardingCompleted,
      startTabLocation: () => _settingsViewModel.settings.startTab.routePath,
    );

    _dayTicker.start();
    _lifecycleListener = AppLifecycleListener(
      onResume: () => _eventBus.emit(const AppResumed()),
    );
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    _dayTicker.dispose();
    _router.dispose();
    _settingsViewModel.dispose();
    _dashboardViewModel.dispose();
    _scheduleViewModel.dispose();
    _tasksViewModel.dispose();
    _academicViewModel.dispose();
    _profileViewModel.dispose();
    _semesterViewModel.dispose();
    _coursesViewModel.dispose();
    if (_ownsSettingsRepo) {
      unawaited(_settingsRepository.dispose());
    }
    if (_ownsEventBus) {
      unawaited(_eventBus.dispose());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AppDatabase>.value(value: _appDatabase),
        Provider<Clock>.value(value: _clock),
        Provider<AppEventBus>.value(value: _eventBus),
        Provider<DynamicColorService>.value(value: _dynamicColorService),
        Provider<SettingsRepository>.value(value: _settingsRepository),
        Provider<AssessmentComponentRepository>.value(
          value: _assessmentComponentRepository,
        ),
        Provider<CourseRepository>.value(value: _courseRepository),
        Provider<ScheduleRepository>.value(value: _scheduleRepository),
        Provider<TaskCategoryRepository>.value(value: _taskCategoryRepository),
        Provider<TaskRepository>.value(value: _taskRepository),
        Provider<AcademicEventRepository>.value(
          value: _academicEventRepository,
        ),
        Provider<ProfileRepository>.value(value: _profileRepository),
        Provider<TermRepository>.value(value: _termRepository),
        Provider<GradingScaleRepository>.value(value: _gradingScaleRepository),
        Provider<AcademicRepository>.value(value: _academicRepository),
        Provider<OnboardingRepository>.value(value: _onboardingRepository),
        ChangeNotifierProvider<SettingsViewModel>.value(
          value: _settingsViewModel,
        ),
        ChangeNotifierProvider<DashboardViewModel>.value(
          value: _dashboardViewModel,
        ),
        ChangeNotifierProvider<ScheduleViewModel>.value(
          value: _scheduleViewModel,
        ),
        ChangeNotifierProvider<TasksViewModel>.value(value: _tasksViewModel),
        ChangeNotifierProvider<AcademicViewModel>.value(
          value: _academicViewModel,
        ),
        ChangeNotifierProvider<ProfileViewModel>.value(
          value: _profileViewModel,
        ),
        ChangeNotifierProvider<SemesterViewModel>.value(
          value: _semesterViewModel,
        ),
        ChangeNotifierProvider<CoursesViewModel>.value(
          value: _coursesViewModel,
        ),
      ],
      child: AnimatedBuilder(
        animation: _settingsViewModel,
        builder: (context, _) {
          final settings = _settingsViewModel.settings;
          final accent = AppAccent.fromKey(settings.accentKey);
          final useDynamic =
              settings.useDynamicColor && _dynamicColorService.isSupported;
          final dynamicPalette = _dynamicColorService.palette;

          final lightTheme = AppTheme.forAccent(
            brightness: Brightness.light,
            accent: accent,
            dynamicPalette: dynamicPalette,
            useDynamicColor: useDynamic,
            reduceMotion: settings.reduceMotion,
          );
          final darkTheme = AppTheme.forAccent(
            brightness: Brightness.dark,
            accent: accent,
            dynamicPalette: dynamicPalette,
            useDynamicColor: useDynamic,
            reduceMotion: settings.reduceMotion,
          );

          return MaterialApp.router(
            title: AppConstants.appName,
            debugShowCheckedModeBanner: false,
            theme: lightTheme,
            darkTheme: darkTheme,
            themeMode: settings.themeMode,
            themeAnimationDuration: settings.reduceMotion
                ? AppMotion.instant
                : AppMotion.themeChange,
            themeAnimationCurve: AppMotion.emphasized,
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: const [Locale('id', 'ID')],
            locale: const Locale('id', 'ID'),
            routerConfig: _router,
            builder: (context, child) {
              final media = MediaQuery.of(context);
              final systemScale = media.textScaler.scale(1.0);
              final effectiveScale = (systemScale * settings.textScale).clamp(
                0.8,
                2.0,
              );
              final brightness = Theme.of(context).brightness;
              final overlayStyle = AppTheme.systemOverlayStyle(brightness);

              return AnnotatedRegion<SystemUiOverlayStyle>(
                value: overlayStyle,
                child: AppMotionScope(
                  reduceMotion: settings.reduceMotion,
                  child: MediaQuery(
                    data: media.copyWith(
                      alwaysUse24HourFormat: settings.use24HourFormat,
                      textScaler: TextScaler.linear(effectiveScale),
                    ),
                    child: child ?? const SizedBox.shrink(),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
