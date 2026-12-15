import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_course_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/events/app_event_bus.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/course_color_widgets.dart';
import '../../../../core/widgets/course_visuals.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../academic/grades/data/repositories/academic_repository.dart';
import '../../../schedule/data/repositories/schedule_repository.dart';
import '../../../tasks/data/repositories/task_repository.dart';
import '../../../tasks/presentation/view_models/tasks_view_model.dart';
import '../../data/repositories/course_repository.dart';
import '../view_models/course_detail_view_model.dart';
import '../widgets/course_detail_assessment_tab.dart';
import '../widgets/course_detail_schedule_tab.dart';
import '../widgets/course_detail_summary_tab.dart';
import '../widgets/course_detail_tasks_tab.dart';

/// Layar Detail Mata Kuliah 2.0 dengan header berwarna lembut, Hero identitas,
/// dan 4 tab: Ringkasan, Jadwal, Tugas, serta Penilaian.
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

  Future<void> _handleMenuAction(
    BuildContext context,
    CourseDetailViewModel vm,
    String action,
  ) async {
    final course = vm.course;
    if (course == null) return;

    switch (action) {
      case 'archive':
        final success = await vm.archiveCourse();
        if (context.mounted && success) {
          AppSnackbar.show(
            context,
            'Mata kuliah diarsipkan.',
            undoLabel: 'Urungkan',
            onUndo: vm.unarchiveCourse,
          );
        }
      case 'unarchive':
        final success = await vm.unarchiveCourse();
        if (context.mounted && success) {
          AppSnackbar.show(
            context,
            'Arsip mata kuliah dibuka kembali.',
            undoLabel: 'Urungkan',
            onUndo: vm.archiveCourse,
          );
        }
      case 'delete':
        final confirm = await showConfirmSheet(
          context: context,
          title: 'Hapus Mata Kuliah?',
          message:
              'Apakah Anda yakin ingin menghapus "${course.name}"? '
              'Jadwal dan komponen penilaian terkait akan dihapus, sedangkan tugas terkait tetap disimpan sebagai tugas pribadi.',
          confirmLabel: 'Hapus Mata Kuliah',
        );
        if (!confirm || !context.mounted) return;
        final success = await vm.deleteCourse(force: true);
        if (!context.mounted) return;
        if (success) {
          context.pop();
          AppSnackbar.show(
            context,
            'Mata kuliah "${course.name}" berhasil dihapus.',
          );
        } else if (vm.errorMessage != null) {
          AppSnackbar.show(context, vm.errorMessage!, isError: true);
        }
    }
  }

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

    final courseColor = CourseColor.resolve(
      context,
      colorValue: course.colorValue,
      code: course.code,
    );
    final courseTasks = tasksVm.allAssignments
        .where((item) => item.courseId == course.id)
        .toList(growable: false);

    Widget codeChip = CourseChip(
      label: course.code,
      courseCode: course.code,
      colorValue: course.colorValue,
      icon: CourseVisuals.optionalIconFor(course.iconKey),
    );
    if (!isReducedMotion) {
      codeChip = Hero(
        tag: 'course-chip-${course.id}',
        child: Material(type: MaterialType.transparency, child: codeChip),
      );
    }

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text(course.code),
          backgroundColor: courseColor.container,
          foregroundColor: courseColor.onContainer,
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
              onSelected: (val) => _handleMenuAction(context, vm, val),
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
        body: Column(
          children: [
            // Header berwarna lembut identitas mata kuliah
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageHorizontal,
                AppSpacing.xs,
                AppSpacing.pageHorizontal,
                AppSpacing.md,
              ),
              decoration: BoxDecoration(
                color: courseColor.container,
                border: Border(
                  bottom: BorderSide(
                    color: courseColor.accent.withValues(alpha: 0.25),
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: courseColor.accent,
                          borderRadius: AppRadius.circularMd,
                        ),
                        child: Icon(
                          CourseVisuals.iconFor(course.iconKey),
                          color: context.isDarkMode
                              ? colorScheme.surface
                              : colorScheme.surfaceContainerLowest,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: AppSpacing.xs,
                              runSpacing: AppSpacing.xxs,
                              crossAxisAlignment: WrapCrossAlignment.center,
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
                                  ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xxs),
                            Text(
                              course.name,
                              style: textTheme.titleLarge?.copyWith(
                                color: courseColor.onContainer,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (course.lecturer.trim().isNotEmpty ||
                      vm.semesterLabel != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.md,
                      runSpacing: AppSpacing.xxs,
                      children: [
                        if (course.lecturer.trim().isNotEmpty)
                          _HeaderMeta(
                            icon: Icons.person_outline_rounded,
                            text: course.lecturer.trim(),
                            color: courseColor.onContainer,
                          ),
                        if (vm.semesterLabel != null)
                          _HeaderMeta(
                            icon: Icons.calendar_today_outlined,
                            text: vm.semesterLabel!,
                            color: courseColor.onContainer,
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            // TabBar 4 segmen
            Material(
              color: colorScheme.surface,
              child: TabBar(
                isScrollable: false,
                indicatorColor: courseColor.accent,
                labelColor: colorScheme.onSurface,
                unselectedLabelColor: colorScheme.onSurfaceVariant,
                labelStyle: textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                tabs: const [
                  Tab(text: 'Ringkasan'),
                  Tab(text: 'Jadwal'),
                  Tab(text: 'Tugas'),
                  Tab(text: 'Penilaian'),
                ],
              ),
            ),

            Expanded(
              child: TabBarView(
                children: [
                  CourseDetailSummaryTab(courseTasks: courseTasks),
                  const CourseDetailScheduleTab(),
                  CourseDetailTasksTab(
                    courseId: course.id,
                    courseTasks: courseTasks,
                  ),
                  const CourseDetailAssessmentTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderMeta extends StatelessWidget {
  const _HeaderMeta({
    required this.icon,
    required this.text,
    required this.color,
  });

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: color.withValues(alpha: 0.85)),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            style: context.textTheme.bodySmall?.copyWith(
              color: color.withValues(alpha: 0.88),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
