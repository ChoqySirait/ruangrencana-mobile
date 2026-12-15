import '../../../../core/settings/settings_repository.dart';
import '../../../../core/utils/clock.dart';
import '../../../academic/grades/data/repositories/academic_repository.dart';
import '../../../profile/data/repositories/profile_repository.dart';
import '../../../schedule/data/repositories/schedule_repository.dart';
import '../../../tasks/data/repositories/task_repository.dart';
import '../models/dashboard_summary.dart';

/// Kontrak agregasi data untuk halaman Beranda.
abstract class DashboardRepository {
  DashboardSummary loadDashboard({DateTime? referenceTime});

  /// Menyegarkan cache repositori sumber sebelum membangun ulang ringkasan Beranda.
  Future<void> reloadSources({
    bool profile = false,
    bool schedule = false,
    bool tasks = false,
    bool academic = false,
  });
}

/// Implementasi default yang menggabungkan ringkasan profil, jadwal,
/// tugas, dan nilai akademik secara terintegrasi.
class DefaultDashboardRepository implements DashboardRepository {
  DefaultDashboardRepository({
    required this.profileRepository,
    required this.scheduleRepository,
    required this.taskRepository,
    required this.academicRepository,
    this.settingsRepository,
    this.clock = const SystemClock(),
  });

  final ProfileRepository profileRepository;
  final ScheduleRepository scheduleRepository;
  final TaskRepository taskRepository;
  final AcademicRepository academicRepository;
  final SettingsRepository? settingsRepository;
  final Clock clock;

  @override
  Future<void> reloadSources({
    bool profile = false,
    bool schedule = false,
    bool tasks = false,
    bool academic = false,
  }) async {
    if (profile) await profileRepository.load();
    if (schedule) await scheduleRepository.load();
    if (tasks) await taskRepository.load();
    if (academic) await academicRepository.load();
  }

  @override
  DashboardSummary loadDashboard({DateTime? referenceTime}) {
    final now = referenceTime ?? clock.now();
    final profile = profileRepository.getProfile();
    final academic = academicRepository.getAcademicOverview();
    final urgentHours = settingsRepository?.current.urgentThresholdHours ?? 48;

    final allSchedules = scheduleRepository.getAllSchedules();
    final allAssignments = taskRepository.getAllAssignments();

    // Catatan: konsep "kelas berikutnya" penuh dirombak pada F07 (E1).
    final displayDay = now.weekday == DateTime.sunday
        ? DateTime.monday
        : now.weekday;
    var todaySchedules = scheduleRepository.getSchedulesForDay(displayDay);
    if (todaySchedules.isEmpty && allSchedules.isNotEmpty) {
      todaySchedules = scheduleRepository.getSchedulesForDay(DateTime.monday);
    }

    final activeTasks = allAssignments
        .where((task) => !task.isCompleted)
        .toList(growable: false);

    final urgentCount = activeTasks
        .where((task) => task.isUrgentAt(now, thresholdHours: urgentHours))
        .length;

    return DashboardSummary(
      greetingName: profile.displayNickname,
      activeSemesterLabel: academic.activeSemesterLabel,
      provisionalIps: academic.provisionalIps,
      cumulativeIpk: academic.cumulativeIpk,
      hasProvisionalIpsData: academic.hasProvisionalIpsData,
      hasCumulativeIpkData: academic.hasCumulativeIpkData,
      activeSks: academic.activeSks,
      activeCourseCount: academic.courseGrades.length,
      totalScheduleCount: allSchedules.length,
      totalAssignmentCount: allAssignments.length,
      todayDayOfWeek: todaySchedules.isNotEmpty
          ? todaySchedules.first.dayOfWeek
          : now.weekday,
      todaySchedules: todaySchedules,
      upcomingAssignments: activeTasks.take(3).toList(growable: false),
      urgentAssignmentCount: urgentCount,
    );
  }
}
