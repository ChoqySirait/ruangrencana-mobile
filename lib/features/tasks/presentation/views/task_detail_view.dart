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
import '../../../../core/widgets/course_color_widgets.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../../../core/widgets/motion/fade_slide_in.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../data/models/assignment_item.dart';
import '../view_models/tasks_view_model.dart';

/// Halaman detail tugas yang menampilkan informasi lengkap tugas,
/// tenggat waktu, prioritas, status, catatan deskripsi, serta aksi
/// penyelesaian, pengubahan, dan penghapusan tugas.
class TaskDetailView extends StatelessWidget {
  const TaskDetailView({required this.taskId, super.key});

  final String taskId;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<TasksViewModel>();
    final task = vm.findById(taskId);
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final isReducedMotion = context.motion.isReduced;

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
    final status = task.statusAt(now);
    final isUrgent = task.isUrgentAt(now);
    final isOverdue = status == AssignmentStatus.overdue;

    final statusTone = switch (status) {
      AssignmentStatus.upcoming => StatusTone.primary,
      AssignmentStatus.overdue => StatusTone.danger,
      AssignmentStatus.completed => StatusTone.success,
    };

    final priorityTone = switch (task.priority) {
      AssignmentPriority.high => StatusTone.danger,
      AssignmentPriority.medium => StatusTone.warning,
      AssignmentPriority.low => StatusTone.neutral,
    };

    Widget titleWidget = Text(
      task.title,
      style: textTheme.titleLarge?.copyWith(
        decoration: task.isCompleted
            ? TextDecoration.lineThrough
            : TextDecoration.none,
        color: task.isCompleted
            ? colorScheme.onSurfaceVariant
            : colorScheme.onSurface,
      ),
    );

    if (!isReducedMotion) {
      titleWidget = Hero(
        tag: 'task-title-${task.id}',
        child: Material(type: MaterialType.transparency, child: titleWidget),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Tugas'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Ubah Tugas',
            onPressed: () => context.pushNamed(
              AppRoutes.editTask,
              pathParameters: {'taskId': task.id},
            ),
          ),
          IconButton(
            icon: Icon(Icons.delete_outline_rounded, color: semantic.danger),
            tooltip: 'Hapus Tugas',
            onPressed: () => _confirmDelete(context, vm, task),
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
                        onPressed: () {
                          AppHaptics.light();
                          vm.reopenAssignment(task.id);
                        },
                        icon: const Icon(Icons.replay_rounded),
                        label: const Text('Buka Kembali Tugas'),
                      )
                    : FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: semantic.success,
                          foregroundColor: semantic.onSuccess,
                        ),
                        onPressed: () {
                          AppHaptics.light();
                          vm.markCompleted(task.id);
                        },
                        icon: const Icon(Icons.check_circle_outline_rounded),
                        label: const Text('Tandai Selesai'),
                      ),
              ),
            ],
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.pageHorizontal),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Kartu status & judul
            FadeSlideIn(
              staggerIndex: 0,
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xxs,
                      children: [
                        StatusBadge(label: status.label, tone: statusTone),
                        StatusBadge(
                          label: 'Prioritas ${task.priority.label}',
                          tone: priorityTone,
                        ),
                        if (isUrgent && !isOverdue)
                          const StatusBadge(
                            label: 'Mendesak',
                            tone: StatusTone.warning,
                            icon: Icons.priority_high_rounded,
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    titleWidget,
                    const SizedBox(height: AppSpacing.xs),
                    if (task.courseCode.isNotEmpty)
                      CourseChip(
                        label: task.displayContext,
                        courseCode: task.courseCode,
                        icon: Icons.school_outlined,
                      )
                    else
                      Row(
                        children: [
                          Icon(
                            Icons.person_outline_rounded,
                            size: 16,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: AppSpacing.xxs),
                          Expanded(
                            child: Text(
                              task.displayContext,
                              style: textTheme.labelLarge?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Kartu Informasi Tenggat Waktu
            FadeSlideIn(
              staggerIndex: 1,
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tenggat Waktu', style: textTheme.titleSmall),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        Icon(
                          Icons.access_time_rounded,
                          size: 20,
                          color: isOverdue
                              ? semantic.danger
                              : colorScheme.primary,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                task.dueDate != null
                                    ? DateFormatter.fullDateWithTime(
                                        task.dueDate!,
                                      )
                                    : 'Tanpa tenggat waktu',
                                style: AppTypography.tabular(
                                  textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: isOverdue
                                        ? semantic.danger
                                        : colorScheme.onSurface,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                task.dueDate != null
                                    ? '${task.remainingTimeText(now)} • Berdasarkan waktu lokal'
                                    : 'Tidak memiliki batas waktu pengumpulan',
                                style: textTheme.bodySmall?.copyWith(
                                  color: isOverdue
                                      ? semantic.danger
                                      : colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Deskripsi / Catatan Tugas
            FadeSlideIn(
              staggerIndex: 2,
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Catatan / Deskripsi', style: textTheme.titleSmall),
                    const SizedBox(height: AppSpacing.xs),
                    if (task.notes.trim().isEmpty)
                      Text(
                        'Tidak ada deskripsi tambahan untuk tugas ini.',
                        style: textTheme.bodySmall,
                      )
                    else
                      Text(task.notes, style: textTheme.bodyMedium),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Kartu Riwayat Waktu
            FadeSlideIn(
              staggerIndex: 3,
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
                          'Dibuat: ${DateFormatter.fullDateWithTime(task.createdAt!)}',
                          style: AppTypography.tabular(textTheme.bodySmall),
                        ),
                      ),
                    if (task.updatedAt != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          'Terakhir diubah: ${DateFormatter.fullDateWithTime(task.updatedAt!)}',
                          style: AppTypography.tabular(textTheme.bodySmall),
                        ),
                      ),
                    if (task.isCompleted && task.completedAt != null)
                      Text(
                        'Diselesaikan: ${DateFormatter.fullDateWithTime(task.completedAt!)}',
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
      await vm.deleteAssignment(task.id);
      if (context.mounted) {
        AppSnackbar.show(context, 'Tugas "${task.title}" berhasil dihapus.');
        context.pop();
      }
    }
  }
}
