import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/motion/fade_slide_in.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../settings/presentation/view_models/settings_view_model.dart';
import '../../../tasks/data/models/assignment_item.dart';
import '../../../tasks/presentation/view_models/tasks_view_model.dart';
import '../../../tasks/presentation/widgets/quick_add_task_sheet.dart';
import '../../../tasks/presentation/widgets/swipeable_task_tile.dart';

/// Tab Tugas pada Detail Mata Kuliah:
/// menampilkan daftar tugas terkait dengan pola optimistic F04 (centang/hapus +
/// Urungkan) serta tombol Tambah Cepat yang otomatis mengisi mata kuliah ini.
class CourseDetailTasksTab extends StatelessWidget {
  const CourseDetailTasksTab({
    required this.courseId,
    required this.courseTasks,
    super.key,
  });

  final String courseId;
  final List<AssignmentItem> courseTasks;

  Future<void> _toggleComplete(
    BuildContext context,
    TasksViewModel tasksVm,
    AssignmentItem item,
  ) async {
    final wasCompleted = item.isCompleted;
    final outcome = await tasksVm.toggleCompleted(item.id);
    if (!context.mounted) return;
    if (!outcome.succeeded) {
      AppSnackbar.show(
        context,
        outcome.errorMessage ??
            tasksVm.errorMessage ??
            'Gagal memperbarui status tugas.',
        isError: true,
      );
      return;
    }
    AppSnackbar.show(
      context,
      wasCompleted
          ? 'Tugas "${item.title}" dibuka kembali.'
          : 'Tugas "${item.title}" selesai.',
      undoLabel: 'Urungkan',
      onUndo: () => tasksVm.toggleCompleted(item.id),
    );
  }

  Future<void> _deleteTask(
    BuildContext context,
    TasksViewModel tasksVm,
    AssignmentItem item,
  ) async {
    final deleted = await tasksVm.deleteAssignment(item.id);
    if (!context.mounted) return;
    if (deleted != null) {
      AppSnackbar.show(
        context,
        'Tugas "${item.title}" dihapus.',
        undoLabel: 'Urungkan',
        onUndo: () => tasksVm.restoreAssignment(deleted),
      );
    } else if (tasksVm.errorMessage != null) {
      AppSnackbar.show(context, tasksVm.errorMessage!, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tasksVm = context.watch<TasksViewModel>();
    final settings = context
        .select<SettingsViewModel, ({int urgent, bool h24})>(
          (s) => (
            urgent: s.settings.urgentThresholdHours,
            h24: s.settings.use24HourFormat,
          ),
        );
    final now = context.read<Clock>().now();

    final sorted = List<AssignmentItem>.from(courseTasks)
      ..sort((a, b) {
        if (a.isCompleted != b.isCompleted) {
          return a.isCompleted ? 1 : -1;
        }
        final aDue = a.dueDate;
        final bDue = b.dueDate;
        if (aDue == null && bDue == null) return 0;
        if (aDue == null) return 1;
        if (bDue == null) return -1;
        return aDue.compareTo(bDue);
      });

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageHorizontal,
        AppSpacing.md,
        AppSpacing.pageHorizontal,
        AppSpacing.xxl,
      ),
      children: [
        SectionHeader(
          title: 'Tugas Terkait (${sorted.length})',
          actionLabel: 'Tambah Cepat',
          onActionTap: () => showQuickAddTaskSheet(
            context: context,
            initialCourseId: courseId,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        if (sorted.isEmpty)
          EmptyState(
            icon: Icons.task_alt_rounded,
            title: 'Belum ada tugas untuk mata kuliah ini',
            description:
                'Tambahkan tugas cepat — mata kuliah ini akan otomatis terisi.',
            actionLabel: 'Tambah Cepat Tugas',
            actionIcon: Icons.add_rounded,
            onAction: () => showQuickAddTaskSheet(
              context: context,
              initialCourseId: courseId,
            ),
          )
        else
          ...sorted.indexed.map((entry) {
            final idx = entry.$1;
            final task = entry.$2;
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: FadeSlideIn(
                staggerIndex: idx,
                child: SwipeableTaskTile(
                  item: task,
                  referenceTime: now,
                  urgentThresholdHours: settings.urgent,
                  use24HourFormat: settings.h24,
                  onToggleComplete: () =>
                      _toggleComplete(context, tasksVm, task),
                  onDelete: () => _deleteTask(context, tasksVm, task),
                  onTap: () => context.pushNamed(
                    AppRoutes.taskDetail,
                    pathParameters: {'taskId': task.id},
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }
}
