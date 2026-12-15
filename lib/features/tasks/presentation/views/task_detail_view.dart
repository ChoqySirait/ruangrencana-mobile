import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../../../core/widgets/motion/fade_slide_in.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../data/models/assignment_item.dart';
import '../../data/models/task_reminder_preset.dart';
import '../view_models/tasks_view_model.dart';
import '../widgets/task_category_visuals.dart';
import '../widgets/task_detail_sections.dart';
import '../widgets/tasks_view_sections.dart';

/// Halaman Detail Tugas 2.0: header berwarna lembut sesuai mata kuliah/kategori
/// (dengan Hero dari kartu), status & tenggat besar, progres subtugas yang bisa
/// dicentang langsung, daftar pengingat & pengulangan, catatan, serta aksi
/// Selesai, Ubah, Duplikat, dan Hapus.
class TaskDetailView extends StatelessWidget {
  const TaskDetailView({required this.taskId, super.key});

  final String taskId;

  Future<void> _handleCompleteAction(
    BuildContext context,
    TasksViewModel vm,
    AssignmentItem task,
  ) async {
    AppHaptics.light();
    final result = await vm.toggleCompleted(task.id);
    if (!context.mounted) return;

    if (!result.succeeded) {
      AppSnackbar.show(
        context,
        result.errorMessage ?? 'Gagal memperbarui status tugas.',
        isError: true,
      );
      return;
    }

    final nextTask = result.generatedNextTask;
    final message = result.isNowCompleted
        ? (nextTask != null && nextTask.dueDate != null
              ? 'Tugas selesai. Jadwal berikutnya dibuat untuk ${DateFormatter.shortDate(nextTask.dueDate!)}.'
              : 'Tugas "${task.title}" ditandai selesai.')
        : 'Tugas "${task.title}" dibuka kembali.';

    AppSnackbar.show(
      context,
      message,
      onUndo: () {
        if (result.isNowCompleted) {
          vm.undoCompletion(task.id, generatedNextTaskId: nextTask?.id);
        } else {
          vm.markCompleted(task.id);
        }
      },
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    TasksViewModel vm,
    AssignmentItem task,
  ) async {
    final confirmed = await showConfirmSheet(
      context: context,
      title: 'Hapus Tugas',
      message: 'Apakah Anda yakin ingin menghapus tugas "${task.title}"?',
      confirmLabel: 'Hapus Tugas',
    );

    if (confirmed && context.mounted) {
      final deleted = await vm.deleteAssignment(task.id);
      if (context.mounted && deleted != null) {
        AppSnackbar.show(context, 'Tugas "${task.title}" berhasil dihapus.');
        context.pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<TasksViewModel>();
    final task = vm.findById(taskId);
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    if (task == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Tugas')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: EmptyState(
              icon: Icons.search_off_rounded,
              title: 'Tugas Tidak Ditemukan',
              description:
                  'Data tugas mungkin telah dihapus atau tidak tersedia.',
              actionLabel: 'Kembali ke Daftar Tugas',
              onAction: () => context.pop(),
            ),
          ),
        ),
      );
    }

    final now = vm.clock.now();
    final use24Hour = vm.use24HourFormat;
    final status = task.statusAt(now);
    final isOverdue = status == AssignmentStatus.overdue;
    final isUrgent =
        !task.isCompleted &&
        !isOverdue &&
        task.isUrgentAt(now, thresholdHours: vm.urgentThresholdHours);
    final accent = TaskCategoryVisuals.resolveAssignmentAccent(context, task);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Tugas'),
        backgroundColor: accent.container,
        foregroundColor: accent.onContainer,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Ubah Tugas',
            onPressed: () => context.pushNamed(
              AppRoutes.editTask,
              pathParameters: {'taskId': task.id},
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Opsi lainnya',
            onSelected: (value) {
              switch (value) {
                case 'duplicate':
                  AppHaptics.selection();
                  context.pushNamed(
                    AppRoutes.addTask,
                    extra: buildDuplicateTaskDraft(task),
                  );
                case 'delete':
                  _confirmDelete(context, vm, task);
              }
            },
            itemBuilder: (ctx) => [
              const PopupMenuItem(
                value: 'duplicate',
                child: Row(
                  children: [
                    Icon(Icons.copy_outlined, size: 18),
                    SizedBox(width: AppSpacing.xs),
                    Text('Duplikat Tugas'),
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
                    const SizedBox(width: AppSpacing.xs),
                    Text('Hapus', style: TextStyle(color: semantic.danger)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerLow,
            border: Border(
              top: BorderSide(
                color: colorScheme.outlineVariant.withValues(alpha: 0.7),
              ),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: task.isCompleted
                    ? OutlinedButton.icon(
                        onPressed: () =>
                            _handleCompleteAction(context, vm, task),
                        icon: const Icon(Icons.replay_rounded),
                        label: const Text('Buka Kembali Tugas'),
                      )
                    : FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: semantic.success,
                          foregroundColor: semantic.onSuccess,
                        ),
                        onPressed: () =>
                            _handleCompleteAction(context, vm, task),
                        icon: const Icon(Icons.check_circle_outline_rounded),
                        label: const Text('Tandai Selesai'),
                      ),
              ),
            ],
          ),
        ),
      ),
      body: ListView(
        children: [
          TaskDetailHeader(
            task: task,
            accent: accent,
            status: status,
            isUrgent: isUrgent,
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.pageHorizontal),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FadeSlideIn(
                  staggerIndex: 0,
                  child: TaskDetailDueCard(
                    task: task,
                    now: now,
                    isOverdue: isOverdue,
                    isUrgent: isUrgent,
                    use24Hour: use24Hour,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                if (task.subtasks.isNotEmpty) ...[
                  FadeSlideIn(
                    staggerIndex: 1,
                    child: TaskDetailSubtasksCard(
                      task: task,
                      onToggleSubtask: (subId) async {
                        final ok = await vm.toggleSubtask(task.id, subId);
                        if (!ok && context.mounted) {
                          AppSnackbar.show(
                            context,
                            vm.errorMessage ?? 'Gagal memperbarui subtugas.',
                            isError: true,
                          );
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                if (task.reminderOffsets.isNotEmpty) ...[
                  FadeSlideIn(
                    staggerIndex: 2,
                    child: AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.notifications_active_outlined,
                                size: 18,
                                color: colorScheme.primary,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Text('Pengingat', style: textTheme.titleSmall),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Wrap(
                            spacing: AppSpacing.xs,
                            runSpacing: AppSpacing.xs,
                            children: task.reminderOffsets
                                .map(
                                  (offset) => StatusBadge(
                                    label: TaskReminderPresets.labelFor(offset),
                                    tone: StatusTone.neutral,
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                FadeSlideIn(
                  staggerIndex: 3,
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Catatan / Deskripsi',
                          style: textTheme.titleSmall,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        if (task.notes.trim().isEmpty)
                          Text(
                            'Tidak ada catatan tambahan untuk tugas ini.',
                            style: textTheme.bodySmall,
                          )
                        else
                          Text(task.notes, style: textTheme.bodyMedium),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                FadeSlideIn(
                  staggerIndex: 4,
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Informasi Catatan', style: textTheme.titleSmall),
                        const SizedBox(height: AppSpacing.xs),
                        if (task.createdAt != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              'Dibuat: ${DateFormatter.fullDateWithTime(task.createdAt!, use24Hour: use24Hour)}',
                              style: AppTypography.tabular(textTheme.bodySmall),
                            ),
                          ),
                        if (task.updatedAt != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              'Terakhir diubah: ${DateFormatter.fullDateWithTime(task.updatedAt!, use24Hour: use24Hour)}',
                              style: AppTypography.tabular(textTheme.bodySmall),
                            ),
                          ),
                        if (task.isCompleted && task.completedAt != null)
                          Text(
                            'Diselesaikan: ${DateFormatter.fullDateWithTime(task.completedAt!, use24Hour: use24Hour)}',
                            style: AppTypography.tabular(
                              textTheme.bodySmall?.copyWith(
                                color: semantic.success,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
