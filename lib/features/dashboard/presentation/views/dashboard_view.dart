import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/metric_tile.dart';
import '../../../../core/widgets/motion/fade_slide_in.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../schedule/presentation/widgets/schedule_card.dart';
import '../../../settings/presentation/view_models/settings_view_model.dart';
import '../../../tasks/presentation/view_models/tasks_view_model.dart';
import '../../../tasks/presentation/widgets/assignment_card.dart';
import '../view_models/dashboard_view_model.dart';
import '../widgets/dashboard_demo_banner.dart';
import '../widgets/dashboard_getting_started_card.dart';

/// Halaman utama Beranda: menyajikan ringkasan semester aktif, IPS/IPK,
/// SKS aktif, kelas hari ini, tugas terdekat, indikator mendesak, dan aksi cepat.
class DashboardView extends StatelessWidget {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    final dashboardVm = context.watch<DashboardViewModel>();
    final demoDataLoaded = context.select<SettingsViewModel, bool>(
      (vm) => vm.settings.demoDataLoaded,
    );
    final tasksVm = context.read<TasksViewModel>();
    final summary = dashboardVm.summary;
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final hasCourses = summary.activeCourseCount > 0;
    final hasSchedules = summary.totalScheduleCount > 0;
    final hasAssignments = summary.totalAssignmentCount > 0;
    final showGettingStarted =
        !demoDataLoaded && (!hasCourses || !hasSchedules || !hasAssignments);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.pageHorizontal,
            vertical: AppSpacing.pageVertical,
          ),
          children: [
            // Header sapaan & semester aktif
            FadeSlideIn(
              staggerIndex: 0,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${dashboardVm.greetingPrefix}, ${summary.greetingName}',
                          style: textTheme.headlineMedium,
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(AppConstants.tagline, style: textTheme.bodySmall),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  IconButton.filledTonal(
                    onPressed: () => context.goNamed(AppRoutes.profil),
                    style: IconButton.styleFrom(
                      backgroundColor: colorScheme.primaryContainer,
                      foregroundColor: colorScheme.onPrimaryContainer,
                    ),
                    icon: const Icon(Icons.person_outline_rounded),
                    tooltip: 'Buka Profil',
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            FadeSlideIn(
              staggerIndex: 1,
              child: Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  StatusBadge(
                    label: summary.activeSemesterLabel,
                    tone: StatusTone.primary,
                    icon: Icons.school_outlined,
                  ),
                  if (summary.urgentAssignmentCount > 0)
                    StatusBadge(
                      label: '${summary.urgentAssignmentCount} tugas mendesak',
                      tone: StatusTone.warning,
                      icon: Icons.warning_amber_rounded,
                    ),
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.md),

            // Banner mode data contoh (hanya tampil bila pengguna memilih data contoh)
            if (demoDataLoaded) ...[
              const FadeSlideIn(staggerIndex: 2, child: DashboardDemoBanner()),
              const SizedBox(height: AppSpacing.md),
            ],

            // Kartu panduan 1-2-3 untuk pengguna baru sampai 3 langkah dasar selesai
            if (showGettingStarted) ...[
              FadeSlideIn(
                staggerIndex: 2,
                child: DashboardGettingStartedCard(
                  hasCourses: hasCourses,
                  hasSchedules: hasSchedules,
                  hasAssignments: hasAssignments,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],

            // Ringkasan IPS, IPK, dan SKS aktif
            FadeSlideIn(
              staggerIndex: 2,
              child: _ResponsiveWrapGrid(
                spacing: AppSpacing.sm,
                children: [
                  MetricTile(
                    label: 'IPS Sementara',
                    numericValue: summary.hasProvisionalIpsData
                        ? summary.provisionalIps
                        : null,
                    formattedValue: summary.hasProvisionalIpsData ? null : '—',
                    decimalPlaces: 2,
                    subtitle: summary.hasProvisionalIpsData
                        ? 'Semester aktif'
                        : 'Belum ada nilai',
                    accentColor: colorScheme.primary,
                  ),
                  MetricTile(
                    label: 'IPK Kumulatif',
                    numericValue: summary.hasCumulativeIpkData
                        ? summary.cumulativeIpk
                        : null,
                    formattedValue: summary.hasCumulativeIpkData ? null : '—',
                    decimalPlaces: 2,
                    subtitle: summary.hasCumulativeIpkData
                        ? 'Semester selesai'
                        : 'Belum ada nilai final',
                    accentColor: semantic.success,
                  ),
                  MetricTile(
                    label: 'SKS Aktif',
                    numericValue: summary.activeSks,
                    subtitle: '${summary.activeCourseCount} mata kuliah',
                    accentColor: colorScheme.onSurface,
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.lg),

            // Aksi cepat
            const SectionHeader(title: 'Aksi Cepat'),
            const SizedBox(height: AppSpacing.xs),
            FadeSlideIn(
              staggerIndex: 3,
              child: _ResponsiveWrapGrid(
                spacing: AppSpacing.xs,
                children: [
                  _QuickActionButton(
                    icon: Icons.add_task_rounded,
                    label: 'Tambah Tugas',
                    onTap: () => context.pushNamed(AppRoutes.addTask),
                  ),
                  _QuickActionButton(
                    icon: Icons.calculate_outlined,
                    label: 'Simulasi Nilai',
                    onTap: () => context.pushNamed(AppRoutes.gradeSimulation),
                  ),
                  _QuickActionButton(
                    icon: Icons.calendar_month_outlined,
                    label: 'Lihat Jadwal',
                    onTap: () => context.goNamed(AppRoutes.jadwal),
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.lg),

            // Jadwal kelas hari ini / terdekat
            SectionHeader(
              title:
                  'Kelas ${DateFormatter.fullDayName(summary.todayDayOfWeek)}',
              actionLabel: 'Semua jadwal',
              onActionTap: () => context.goNamed(AppRoutes.jadwal),
            ),
            const SizedBox(height: AppSpacing.xs),
            if (summary.todaySchedules.isEmpty)
              EmptyState(
                compact: true,
                icon: Icons.event_available_outlined,
                title: !hasSchedules
                    ? 'Belum ada jadwal kelas'
                    : 'Tidak ada kelas hari ini',
                description: !hasCourses
                    ? 'Tambahkan mata kuliah pertamamu untuk mulai menyusun jadwal kuliah.'
                    : !hasSchedules
                    ? 'Tambahkan hari dan jam kelas pada mata kuliahmu agar jadwal tampil di sini.'
                    : 'Gunakan waktu luang untuk meninjau materi atau mencicil tugas.',
                actionLabel: !hasCourses
                    ? 'Tambah Mata Kuliah'
                    : !hasSchedules
                    ? 'Atur di Mata Kuliah'
                    : 'Buka Jadwal',
                actionIcon: !hasCourses ? Icons.add_rounded : null,
                onAction: !hasCourses
                    ? () => context.pushNamed(AppRoutes.addCourse)
                    : !hasSchedules
                    ? () => context.pushNamed(AppRoutes.courses)
                    : () => context.goNamed(AppRoutes.jadwal),
              )
            else
              ...summary.todaySchedules.indexed.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: FadeSlideIn(
                    staggerIndex: entry.$1 + 4,
                    child: ScheduleCard(
                      item: entry.$2,
                      onTap: () => context.pushNamed(
                        AppRoutes.courseDetail,
                        pathParameters: {'courseId': entry.$2.courseId},
                      ),
                    ),
                  ),
                ),
              ),

            const SizedBox(height: AppSpacing.md),

            // Tugas mendatang & tenggat mendesak
            SectionHeader(
              title: 'Tugas Mendatang',
              actionLabel: 'Lihat semua',
              onActionTap: () => context.goNamed(AppRoutes.tugas),
            ),
            const SizedBox(height: AppSpacing.xs),
            if (summary.upcomingAssignments.isEmpty)
              EmptyState(
                compact: true,
                icon: hasAssignments
                    ? Icons.task_alt_rounded
                    : Icons.assignment_outlined,
                title: hasAssignments
                    ? 'Semua tugas sudah selesai'
                    : 'Belum ada tugas tercatat',
                description: hasAssignments
                    ? 'Kerja bagus! Tambahkan tugas baru kapan saja saat ada tenggat berikutnya.'
                    : 'Catat tugas kuliah atau pengingat pribadimu agar tenggat tetap terpantau.',
                actionLabel: 'Tambah Tugas',
                actionIcon: Icons.add_rounded,
                onAction: () => context.pushNamed(AppRoutes.addTask),
              )
            else
              ...summary.upcomingAssignments.indexed.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: FadeSlideIn(
                    staggerIndex: entry.$1 + 5,
                    child: AssignmentCard(
                      item: entry.$2,
                      referenceTime: dashboardVm.clock.now(),
                      urgentThresholdHours: tasksVm.urgentThresholdHours,
                      use24HourFormat: tasksVm.use24HourFormat,
                      onToggleComplete: () async {
                        final task = entry.$2;
                        final res = await tasksVm.toggleCompleted(task.id);
                        if (!context.mounted) return;
                        if (!res.succeeded) {
                          AppSnackbar.show(
                            context,
                            res.errorMessage ??
                                'Gagal memperbarui status tugas.',
                            isError: true,
                          );
                        } else {
                          final nextTask = res.generatedNextTask;
                          final message = res.isNowCompleted
                              ? (nextTask != null && nextTask.dueDate != null
                                    ? 'Tugas selesai. Jadwal berikutnya dibuat untuk ${DateFormatter.shortDate(nextTask.dueDate!)}.'
                                    : 'Tugas "${task.title}" ditandai selesai.')
                              : 'Tugas "${task.title}" dibuka kembali.';
                          AppSnackbar.show(
                            context,
                            message,
                            onUndo: () {
                              if (res.isNowCompleted) {
                                tasksVm.undoCompletion(
                                  task.id,
                                  generatedNextTaskId: nextTask?.id,
                                );
                              } else {
                                tasksVm.markCompleted(task.id);
                              }
                            },
                          );
                        }
                      },
                      onTap: () => context.pushNamed(
                        AppRoutes.taskDetail,
                        pathParameters: {'taskId': entry.$2.id},
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ResponsiveWrapGrid extends StatelessWidget {
  const _ResponsiveWrapGrid({required this.spacing, required this.children});

  final double spacing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        final textScale = MediaQuery.textScalerOf(context).scale(1.0);

        // Pada lebar standar dan skala teks normal, pertahankan 3 kolom sejajar.
        if (maxWidth >= 340 && textScale <= 1.15) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) SizedBox(width: spacing),
                Expanded(child: children[i]),
              ],
            ],
          );
        }

        // Pada ruang sempit atau skala teks besar, turunkan ke baris baru.
        final twoColWidth = (maxWidth - spacing) / 2;
        final canFitTwoColumns =
            twoColWidth >= 145 * textScale.clamp(1.0, 1.6) && textScale < 1.8;
        final itemWidth = canFitTwoColumns ? twoColWidth : maxWidth;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: children
              .map((child) => SizedBox(width: itemWidth, child: child))
              .toList(growable: false),
        );
      },
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.sm,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.xs),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer,
              borderRadius: AppRadius.circularSm,
            ),
            child: Icon(icon, size: 20, color: colorScheme.onPrimaryContainer),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.labelSmall?.copyWith(color: colorScheme.onSurface),
          ),
        ],
      ),
    );
  }
}
