import 'dart:math';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:ruangrencana/app/router/app_router.dart';
import 'package:ruangrencana/app/theme/app_radius.dart';
import 'package:ruangrencana/app/theme/app_spacing.dart';
import 'package:ruangrencana/app/theme/app_text_styles.dart';
import 'package:ruangrencana/app/theme/app_theme_extensions.dart';
import 'package:ruangrencana/core/events/app_event_bus.dart';
import 'package:ruangrencana/core/utils/date_formatter.dart';
import 'package:ruangrencana/core/widgets/app_bottom_sheet.dart';
import 'package:ruangrencana/core/widgets/app_card.dart';
import 'package:ruangrencana/core/widgets/app_snackbar.dart';
import 'package:ruangrencana/core/widgets/course_color_widgets.dart';
import 'package:ruangrencana/core/widgets/empty_state.dart';
import 'package:ruangrencana/core/widgets/motion/animated_count.dart';
import 'package:ruangrencana/core/widgets/motion/fade_slide_in.dart';
import 'package:ruangrencana/core/widgets/section_header.dart';
import 'package:ruangrencana/core/widgets/status_badge.dart';
import 'package:ruangrencana/features/academic/grades/data/repositories/academic_repository.dart';
import 'package:ruangrencana/features/courses/data/repositories/course_repository.dart';
import 'package:ruangrencana/features/courses/presentation/view_models/course_detail_view_model.dart';
import 'package:ruangrencana/features/courses/presentation/widgets/course_detail_dialogs.dart';
import 'package:ruangrencana/features/courses/presentation/widgets/course_detail_tiles.dart';
import 'package:ruangrencana/features/schedule/data/repositories/schedule_repository.dart';
import 'package:ruangrencana/features/tasks/data/repositories/task_repository.dart';
import 'package:ruangrencana/features/tasks/presentation/view_models/tasks_view_model.dart';
import 'package:ruangrencana/features/tasks/presentation/widgets/assignment_card.dart';
import 'package:ruangrencana/features/tasks/presentation/widgets/quick_add_task_sheet.dart';

/// Layar sekunder Detail Mata Kuliah: informasi kelas, jadwal sesi mingguan,
/// komponen bobot penilaian, pencatatan nilai, status nilai sementara/akhir,
/// serta daftar tugas terkait mata kuliah.
class CourseDetailView extends StatelessWidget {
  const CourseDetailView({required this.courseId, super.key});

  final String courseId;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => CourseDetailViewModel(
        courseId: courseId,
        courseRepository: context.read<CourseRepository>(),
        taskRepository: context.read<TaskRepository>(),
        academicRepository: context.read<AcademicRepository>(),
        scheduleRepository: context.read<ScheduleRepository>(),
        eventBus: context.read<AppEventBus>(),
      ),
      child: const _CourseDetailBody(),
    );
  }
}

class _CourseDetailBody extends StatelessWidget {
  const _CourseDetailBody();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CourseDetailViewModel>();
    final tasksVm = context.watch<TasksViewModel>();
    final course = vm.course;
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final isReducedMotion = context.motion.isReduced;

    if (course == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Mata Kuliah')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: EmptyState(
              icon: Icons.school_outlined,
              title: 'Mata Kuliah Tidak Ditemukan',
              description:
                  'Data mata kuliah mungkin telah dihapus atau tidak tersedia.',
              actionLabel: 'Kembali',
              onAction: () => context.pop(),
            ),
          ),
        ),
      );
    }

    final calc = course.gradeCalculation;
    final isWeightComplete =
        (calc.totalConfiguredWeightPercent - 100.0).abs() <= 0.001;
    final courseTasks = tasksVm.allAssignments
        .where((item) => item.courseId == course.id)
        .toList(growable: false);

    Widget codeChip = CourseChip(
      label: course.code,
      courseCode: course.code,
      colorValue: course.colorValue,
    );
    if (!isReducedMotion) {
      codeChip = Hero(
        tag: 'course-chip-${course.id}',
        child: Material(type: MaterialType.transparency, child: codeChip),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(course.code),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit Mata Kuliah',
            onPressed: () async {
              await context.pushNamed(
                AppRoutes.editCourse,
                pathParameters: {'courseId': course.id},
              );
              vm.load();
            },
          ),
          PopupMenuButton<String>(
            tooltip: 'Opsi lainnya',
            onSelected: (val) async {
              switch (val) {
                case 'archive':
                  final success = await vm.archiveCourse();
                  if (context.mounted && success) {
                    AppSnackbar.show(
                      context,
                      'Mata kuliah berhasil diarsipkan.',
                    );
                  }
                  break;
                case 'unarchive':
                  final success = await vm.unarchiveCourse();
                  if (context.mounted && success) {
                    AppSnackbar.show(
                      context,
                      'Arsip mata kuliah dibuka kembali.',
                    );
                  }
                  break;
                case 'delete':
                  final confirm = await showConfirmSheet(
                    context: context,
                    title: 'Hapus Mata Kuliah?',
                    message:
                        'Apakah Anda yakin ingin menghapus "${course.name}"? '
                        'Jadwal dan komponen penilaian terkait akan dihapus, sedangkan tugas terkait tetap disimpan sebagai tugas pribadi.',
                    confirmLabel: 'Hapus Mata Kuliah',
                  );

                  if (confirm && context.mounted) {
                    final success = await vm.deleteCourse(force: true);
                    if (context.mounted) {
                      if (success) {
                        context.pop();
                        AppSnackbar.show(
                          context,
                          'Mata kuliah "${course.name}" berhasil dihapus.',
                        );
                      } else if (vm.errorMessage != null) {
                        AppSnackbar.show(
                          context,
                          vm.errorMessage!,
                          isError: true,
                        );
                      }
                    }
                  }
                  break;
              }
            },
            itemBuilder: (ctx) => [
              if (!course.isArchived)
                const PopupMenuItem(
                  value: 'archive',
                  child: Row(
                    children: [
                      Icon(Icons.archive_outlined, size: 18),
                      SizedBox(width: 8),
                      Text('Arsipkan'),
                    ],
                  ),
                )
              else
                const PopupMenuItem(
                  value: 'unarchive',
                  child: Row(
                    children: [
                      Icon(Icons.unarchive_outlined, size: 18),
                      SizedBox(width: 8),
                      Text('Buka Arsip'),
                    ],
                  ),
                ),
              PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: semantic.danger,
                    ),
                    const SizedBox(width: 8),
                    Text('Hapus', style: TextStyle(color: semantic.danger)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.pageHorizontal),
        children: [
          FadeSlideIn(
            staggerIndex: 0,
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      codeChip,
                      StatusBadge(
                        label: '${course.sks} SKS',
                        tone: StatusTone.neutral,
                      ),
                      if (course.isArchived)
                        const StatusBadge(
                          label: 'Diarsipkan',
                          tone: StatusTone.warning,
                        )
                      else if (calc.isFinalReady)
                        const StatusBadge(
                          label: 'Nilai Final Siap',
                          tone: StatusTone.success,
                        )
                      else if (calc.provisionalAverage != null)
                        StatusBadge(
                          label:
                              'Nilai Sementara (${calc.gradedWeightPercent.toStringAsFixed(0)}% terisi)',
                          tone: StatusTone.warning,
                        )
                      else
                        const StatusBadge(
                          label: 'Belum Ada Nilai',
                          tone: StatusTone.neutral,
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(course.name, style: textTheme.headlineMedium),
                  const SizedBox(height: AppSpacing.sm),
                  CourseInfoRow(
                    icon: Icons.person_outline_rounded,
                    text: course.lecturer.isNotEmpty
                        ? course.lecturer
                        : 'Dosen belum ditentukan',
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  CourseInfoRow(
                    icon: Icons.schedule_rounded,
                    text: course.scheduleLabel,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  CourseInfoRow(
                    icon: Icons.location_on_outlined,
                    text: course.room,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: AppSpacing.md),

          FadeSlideIn(
            staggerIndex: 1,
            child: AppCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          calc.isFinalReady
                              ? 'Skor Akhir Mata Kuliah'
                              : 'Rata-rata Nilai Sementara',
                          style: textTheme.labelMedium,
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        if (calc.provisionalAverage != null)
                          AnimatedCount(
                            value: calc.provisionalAverage!,
                            decimalPlaces: 1,
                            style: textTheme.headlineLarge?.copyWith(
                              color: colorScheme.primary,
                            ),
                          )
                        else
                          Text(
                            '-',
                            style: textTheme.headlineLarge?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          calc.isFinalReady
                              ? 'Seluruh komponen wajib dinilai (100%)'
                              : 'Bobot dinilai: ${calc.gradedWeightPercent.toStringAsFixed(0)}% dari ${calc.totalConfiguredWeightPercent.toStringAsFixed(0)}%',
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: AppRadius.circularSm,
                    ),
                    child: Column(
                      children: [
                        Text(
                          vm.resolvedGradeRule?.letter ?? '-',
                          style: textTheme.headlineMedium?.copyWith(
                            color: colorScheme.onPrimaryContainer,
                          ),
                        ),
                        Text(
                          vm.resolvedGradeRule != null
                              ? 'Mutu ${vm.resolvedGradeRule!.gradePoint.toStringAsFixed(2)}'
                              : 'Belum ada',
                          style: AppTypography.tabular(
                            textTheme.labelSmall?.copyWith(
                              color: colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: AppSpacing.lg),

          SectionHeader(
            title: 'Jadwal Kuliah',
            actionLabel: 'Tambah jadwal',
            onActionTap: () => showCourseScheduleDialog(context, vm),
          ),
          const SizedBox(height: AppSpacing.xs),
          if (vm.schedules.isEmpty)
            EmptyState(
              compact: true,
              icon: Icons.schedule_outlined,
              title: 'Belum ada sesi jadwal',
              description: 'Catat hari, jam, dan ruang kuliah agar muncul di halaman Jadwal.',
              actionLabel: 'Tambah Jadwal Kuliah',
              actionIcon: Icons.add_rounded,
              onAction: () => showCourseScheduleDialog(context, vm),
            )
          else
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < vm.schedules.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    CourseScheduleTile(
                      schedule: vm.schedules[i],
                      onEdit: () => showCourseScheduleDialog(
                        context,
                        vm,
                        existingSchedule: vm.schedules[i],
                      ),
                      onDelete: () => showDeleteCourseScheduleDialog(
                        context,
                        vm,
                        vm.schedules[i],
                      ),
                    ),
                  ],
                ],
              ),
            ),

          const SizedBox(height: AppSpacing.lg),

          SectionHeader(
            title: 'Komponen Penilaian',
            actionLabel: 'Tambah komponen',
            onActionTap: () => showAssessmentComponentDialog(context, vm),
          ),
          const SizedBox(height: AppSpacing.xs),

          AppCard(
            variant: AppCardVariant.tonal,
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Total Bobot Konfigurasi',
                        style: textTheme.labelMedium,
                      ),
                    ),
                    Text(
                      '${calc.totalConfiguredWeightPercent.toStringAsFixed(0)}% / 100%',
                      style: AppTypography.tabular(
                        textTheme.titleSmall?.copyWith(
                          color: isWeightComplete
                              ? semantic.success
                              : colorScheme.onSurface,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                LinearProgressIndicator(
                  value: min(calc.totalConfiguredWeightPercent / 100.0, 1.0),
                  color: isWeightComplete
                      ? semantic.success
                      : colorScheme.primary,
                ),
                if (!isWeightComplete) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    calc.totalConfiguredWeightPercent < 100.0
                        ? 'Lengkapi komponen hingga 100% untuk mengaktifkan perhitungan nilai akhir.'
                        : 'Peringatan: Total bobot melebihi 100%.',
                    style: textTheme.bodySmall?.copyWith(
                      color: calc.totalConfiguredWeightPercent > 100.0
                          ? semantic.danger
                          : colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),

          if (course.assessmentComponents.isEmpty)
            EmptyState(
              compact: true,
              icon: Icons.pie_chart_outline_rounded,
              title: 'Belum ada komponen penilaian',
              description: 'Tambahkan bobot Tugas, UTS, UAS, atau Praktikum untuk menghitung nilai.',
              actionLabel: 'Tambah Komponen',
              actionIcon: Icons.add_rounded,
              onAction: () => showAssessmentComponentDialog(context, vm),
            )
          else
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (
                    var i = 0;
                    i < course.assessmentComponents.length;
                    i++
                  ) ...[
                    if (i > 0) const Divider(height: 1),
                    CourseAssessmentComponentTile(
                      component: course.assessmentComponents[i],
                      onSetScore: () => showAssessmentScoreDialog(
                        context,
                        vm,
                        course.assessmentComponents[i],
                      ),
                      onEditComponent: () => showAssessmentComponentDialog(
                        context,
                        vm,
                        existingComponent: course.assessmentComponents[i],
                      ),
                      onDeleteComponent: () =>
                          showDeleteAssessmentComponentDialog(
                            context,
                            vm,
                            course.assessmentComponents[i],
                          ),
                      onDeleteScore: () async {
                        final ok = await vm.deleteScore(
                          course.assessmentComponents[i].id,
                        );
                        if (ok && context.mounted) {
                          AppSnackbar.show(context, 'Nilai berhasil dihapus.');
                        }
                      },
                    ),
                  ],
                ],
              ),
            ),

          const SizedBox(height: AppSpacing.lg),

          SectionHeader(
            title: 'Tugas Mata Kuliah',
            actionLabel: 'Tambah tugas',
            onActionTap: () => showQuickAddTaskSheet(
              context: context,
              initialCourseId: course.id,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          if (courseTasks.isEmpty)
            EmptyState(
              compact: true,
              icon: Icons.assignment_outlined,
              title: 'Belum ada tugas tercatat',
              description: 'Catat tugas atau praktikum untuk mata kuliah ini agar tenggatnya terpantau.',
              actionLabel: 'Tambah Tugas',
              actionIcon: Icons.add_rounded,
              onAction: () => showQuickAddTaskSheet(
                context: context,
                initialCourseId: course.id,
              ),
            )
          else
            ...courseTasks.map(
              (task) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: AssignmentCard(
                  item: task,
                  referenceTime: tasksVm.clock.now(),
                  urgentThresholdHours: tasksVm.urgentThresholdHours,
                  use24HourFormat: tasksVm.use24HourFormat,
                  onToggleComplete: () async {
                    final res = await tasksVm.toggleCompleted(task.id);
                    if (!context.mounted) return;
                    if (!res.succeeded) {
                      AppSnackbar.show(
                        context,
                        res.errorMessage ?? 'Gagal memperbarui status tugas.',
                        isError: true,
                      );
                      return;
                    }
                    final nextTask = res.generatedNextTask;
                    final msg = res.isNowCompleted
                        ? (nextTask != null && nextTask.dueDate != null
                              ? 'Tugas selesai. Jadwal berikutnya dibuat untuk ${DateFormatter.shortDate(nextTask.dueDate!)}.'
                              : 'Tugas "${task.title}" ditandai selesai.')
                        : 'Tugas "${task.title}" dibuka kembali.';
                    AppSnackbar.show(
                      context,
                      msg,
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
                  },
                  onTap: () => context.pushNamed(
                    AppRoutes.taskDetail,
                    pathParameters: {'taskId': task.id},
                  ),
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }
}
