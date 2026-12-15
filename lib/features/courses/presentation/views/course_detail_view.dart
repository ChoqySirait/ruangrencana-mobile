import 'dart:math';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:ruangrencana/app/router/app_router.dart';
import 'package:ruangrencana/app/theme/app_colors.dart';
import 'package:ruangrencana/app/theme/app_spacing.dart';
import 'package:ruangrencana/app/theme/app_text_styles.dart';
import 'package:ruangrencana/core/widgets/info_badge.dart';
import 'package:ruangrencana/core/widgets/section_header.dart';
import 'package:ruangrencana/features/academic/grades/data/repositories/academic_repository.dart';
import 'package:ruangrencana/features/academic/grades/presentation/view_models/academic_view_model.dart';
import 'package:ruangrencana/features/courses/data/repositories/course_repository.dart';
import 'package:ruangrencana/features/courses/presentation/view_models/course_detail_view_model.dart';
import 'package:ruangrencana/features/courses/presentation/view_models/courses_view_model.dart';
import 'package:ruangrencana/features/courses/presentation/widgets/course_detail_dialogs.dart';
import 'package:ruangrencana/features/courses/presentation/widgets/course_detail_tiles.dart';
import 'package:ruangrencana/features/dashboard/presentation/view_models/dashboard_view_model.dart';
import 'package:ruangrencana/features/schedule/data/repositories/schedule_repository.dart';
import 'package:ruangrencana/features/schedule/presentation/view_models/schedule_view_model.dart';
import 'package:ruangrencana/features/tasks/data/repositories/task_repository.dart';
import 'package:ruangrencana/features/tasks/presentation/view_models/tasks_view_model.dart';
import 'package:ruangrencana/features/tasks/presentation/widgets/assignment_card.dart';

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
        onCourseUpdated: () async {
          if (context.mounted) {
            context.read<DashboardViewModel>().refresh();
            context.read<AcademicViewModel>().refresh();
            await context.read<ScheduleViewModel>().refresh();
            if (context.mounted) {
              await context.read<CoursesViewModel>().loadCourses();
            }
          }
        },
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

    if (course == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Mata Kuliah')),
        body: const Center(
          child: Text(
            'Mata kuliah tidak ditemukan.',
            style: AppTextStyles.bodyMedium,
          ),
        ),
      );
    }

    final calc = course.gradeCalculation;
    final courseTasks = tasksVm.allAssignments
        .where((item) => item.courseId == course.id)
        .toList(growable: false);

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
            onSelected: (val) async {
              switch (val) {
                case 'archive':
                  final success = await vm.archiveCourse();
                  if (context.mounted && success) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Mata kuliah berhasil diarsipkan.'),
                      ),
                    );
                  }
                  break;
                case 'unarchive':
                  final success = await vm.unarchiveCourse();
                  if (context.mounted && success) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Arsip mata kuliah dibuka kembali.'),
                      ),
                    );
                  }
                  break;
                case 'delete':
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Hapus Mata Kuliah?'),
                      content: Text(
                        'Apakah Anda yakin ingin menghapus "${course.name}"? '
                        'Jadwal dan komponen penilaian terkait akan dihapus, sedangkan tugas terkait tetap disimpan sebagai tugas pribadi.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Batal'),
                        ),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.error,
                          ),
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Hapus'),
                        ),
                      ],
                    ),
                  );

                  if (confirm == true && context.mounted) {
                    final success = await vm.deleteCourse(force: true);
                    if (context.mounted) {
                      if (success) {
                        context.pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Mata kuliah berhasil dihapus.'),
                          ),
                        );
                      } else if (vm.errorMessage != null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(vm.errorMessage!),
                            backgroundColor: AppColors.error,
                          ),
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
              const PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(
                      Icons.delete_outline,
                      size: 18,
                      color: AppColors.error,
                    ),
                    SizedBox(width: 8),
                    Text('Hapus', style: TextStyle(color: AppColors.error)),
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
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      InfoBadge(label: course.code, tone: BadgeTone.primary),
                      InfoBadge(
                        label: '${course.sks} SKS',
                        tone: BadgeTone.secondary,
                      ),
                      if (course.isArchived)
                        const InfoBadge(
                          label: 'Diarsipkan',
                          tone: BadgeTone.warning,
                        )
                      else if (calc.isFinalReady)
                        const InfoBadge(
                          label: 'Nilai Final Siap',
                          tone: BadgeTone.secondary,
                        )
                      else if (calc.provisionalAverage != null)
                        InfoBadge(
                          label:
                              'Nilai Sementara (${calc.gradedWeightPercent.toStringAsFixed(0)}% terisi)',
                          tone: BadgeTone.warning,
                        )
                      else
                        const InfoBadge(
                          label: 'Belum Ada Nilai',
                          tone: BadgeTone.neutral,
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(course.name, style: AppTextStyles.headlineMedium),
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

          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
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
                          style: AppTextStyles.labelMedium,
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          calc.provisionalAverage != null
                              ? calc.provisionalAverage!.toStringAsFixed(1)
                              : '-',
                          style: AppTextStyles.headlineLarge.copyWith(
                            color: AppColors.primaryNavy,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          calc.isFinalReady
                              ? 'Seluruh komponen wajib dinilai (100%)'
                              : 'Bobot dinilai: ${calc.gradedWeightPercent.toStringAsFixed(0)}% dari ${calc.totalConfiguredWeightPercent.toStringAsFixed(0)}%',
                          style: AppTextStyles.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    ),
                    child: Column(
                      children: [
                        Text(
                          vm.resolvedGradeRule?.letter ?? '-',
                          style: AppTextStyles.headlineMedium.copyWith(
                            color: AppColors.primaryNavy,
                          ),
                        ),
                        Text(
                          vm.resolvedGradeRule != null
                              ? 'Mutu ${vm.resolvedGradeRule!.gradePoint.toStringAsFixed(2)}'
                              : 'Belum ada',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.primaryNavy,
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
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  children: [
                    const Text(
                      'Belum ada sesi jadwal tercatat untuk mata kuliah ini.',
                      style: AppTextStyles.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('Tambah Jadwal Kuliah'),
                      onPressed: () => showCourseScheduleDialog(context, vm),
                    ),
                  ],
                ),
              ),
            )
          else
            Card(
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

          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Total Bobot Konfigurasi',
                        style: AppTextStyles.labelMedium,
                      ),
                    ),
                    Text(
                      '${calc.totalConfiguredWeightPercent.toStringAsFixed(0)}% / 100%',
                      style: AppTextStyles.titleSmall.copyWith(
                        color:
                            (calc.totalConfiguredWeightPercent - 100.0).abs() <=
                                0.001
                            ? AppColors.secondaryTeal
                            : AppColors.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxs),
                LinearProgressIndicator(
                  value: min(calc.totalConfiguredWeightPercent / 100.0, 1.0),
                  backgroundColor: AppColors.border,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    (calc.totalConfiguredWeightPercent - 100.0).abs() <= 0.001
                        ? AppColors.secondaryTeal
                        : AppColors.primaryNavy,
                  ),
                ),
                if ((calc.totalConfiguredWeightPercent - 100.0).abs() >
                    0.001) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    calc.totalConfiguredWeightPercent < 100.0
                        ? 'Lengkapi komponen hingga 100% untuk mengaktifkan perhitungan nilai akhir.'
                        : 'Peringatan: Total bobot melebihi 100%.',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),

          if (course.assessmentComponents.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  children: [
                    const Text(
                      'Belum ada komponen penilaian untuk mata kuliah ini.',
                      style: AppTextStyles.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('Tambah Komponen Penilaian'),
                      onPressed: () =>
                          showAssessmentComponentDialog(context, vm),
                    ),
                  ],
                ),
              ),
            )
          else
            Card(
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
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Nilai berhasil dihapus.'),
                            ),
                          );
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
            onActionTap: () => context.pushNamed(AppRoutes.addTask),
          ),
          const SizedBox(height: AppSpacing.xs),
          if (courseTasks.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.md),
                child: Text(
                  'Belum ada tugas tercatat untuk mata kuliah ini.',
                  style: AppTextStyles.bodySmall,
                ),
              ),
            )
          else
            ...courseTasks.map(
              (task) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: AssignmentCard(
                  item: task,
                  onToggleComplete: () => tasksVm.toggleCompleted(task.id),
                  onTap: () => context.pushNamed(
                    AppRoutes.editTask,
                    pathParameters: {'taskId': task.id},
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
