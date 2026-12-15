import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/motion/animated_check_circle.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../data/models/assignment_item.dart';
import '../../data/models/assignment_subtask_item.dart';
import '../../data/services/task_recurrence_calculator.dart';
import 'task_category_visuals.dart';

/// Header berwarna lembut pada halaman Detail Tugas dengan transisi `Hero` judul.
class TaskDetailHeader extends StatelessWidget {
  const TaskDetailHeader({
    required this.task,
    required this.accent,
    required this.status,
    required this.isUrgent,
    super.key,
  });

  final AssignmentItem task;
  final TaskAccentPalette accent;
  final AssignmentStatus status;
  final bool isUrgent;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final isReducedMotion = context.motion.isReduced;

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
      style: textTheme.headlineSmall?.copyWith(
        decoration: task.isCompleted
            ? TextDecoration.lineThrough
            : TextDecoration.none,
        color: accent.onContainer,
      ),
    );

    if (!isReducedMotion) {
      titleWidget = Hero(
        tag: 'task-title-${task.id}',
        child: Material(type: MaterialType.transparency, child: titleWidget),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageHorizontal,
        AppSpacing.xs,
        AppSpacing.pageHorizontal,
        AppSpacing.lg,
      ),
      decoration: BoxDecoration(
        color: accent.container,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(AppRadius.xl),
          bottomRight: Radius.circular(AppRadius.xl),
        ),
      ),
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
              if (isUrgent)
                const StatusBadge(
                  label: 'Mendesak',
                  tone: StatusTone.warning,
                  icon: Icons.schedule_rounded,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          titleWidget,
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xxs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    task.isPersonal
                        ? Icons.person_outline_rounded
                        : Icons.school_outlined,
                    size: 16,
                    color: accent.onContainer.withValues(alpha: 0.85),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    task.isPersonal
                        ? 'Tugas Pribadi'
                        : (task.courseCode.isNotEmpty
                              ? '${task.courseCode} — ${task.courseName}'
                              : task.courseName),
                    style: textTheme.labelLarge?.copyWith(
                      color: accent.onContainer.withValues(alpha: 0.9),
                    ),
                  ),
                ],
              ),
              if (task.categoryName != null &&
                  task.categoryName!.trim().isNotEmpty)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      TaskCategoryVisuals.iconFor(task.categoryIconKey),
                      size: 15,
                      color: accent.onContainer.withValues(alpha: 0.85),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      task.categoryName!,
                      style: textTheme.labelMedium?.copyWith(
                        color: accent.onContainer.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Kartu tenggat waktu & informasi pengulangan pada halaman Detail Tugas.
class TaskDetailDueCard extends StatelessWidget {
  const TaskDetailDueCard({
    required this.task,
    required this.now,
    required this.isOverdue,
    required this.isUrgent,
    required this.use24Hour,
    super.key,
  });

  final AssignmentItem task;
  final DateTime now;
  final bool isOverdue;
  final bool isUrgent;
  final bool use24Hour;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Tenggat Waktu', style: textTheme.titleSmall),
          const SizedBox(height: AppSpacing.xs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.access_time_rounded,
                size: 22,
                color: isOverdue
                    ? semantic.danger
                    : isUrgent
                    ? semantic.warning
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
                              use24Hour: use24Hour,
                            )
                          : 'Tanpa tenggat waktu',
                      style: AppTypography.tabular(
                        textTheme.titleSmall?.copyWith(
                          color: isOverdue
                              ? semantic.danger
                              : colorScheme.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      task.dueDate != null
                          ? task.remainingTimeText(now)
                          : 'Tidak memiliki batas waktu pengumpulan',
                      style: textTheme.bodySmall?.copyWith(
                        color: isOverdue
                            ? semantic.danger
                            : isUrgent
                            ? semantic.warning
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (task.recurrenceRule != null) ...[
            const Divider(height: AppSpacing.lg),
            Row(
              children: [
                Icon(
                  Icons.repeat_rounded,
                  size: 18,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    TaskRecurrenceCalculator.describeRule(task.recurrenceRule!),
                    style: textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Kartu progres subtugas interaktif yang bisa dicentang langsung dari halaman Detail.
class TaskDetailSubtasksCard extends StatelessWidget {
  const TaskDetailSubtasksCard({
    required this.task,
    required this.onToggleSubtask,
    super.key,
  });

  final AssignmentItem task;
  final ValueChanged<int> onToggleSubtask;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final total = task.subtasks.length;
    final done = task.subtasks.where((s) => s.isDone).length;
    final ratio = total == 0 ? 0.0 : done / total;

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.xs,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('Subtugas', style: textTheme.titleSmall),
                    ),
                    Text(
                      '$done/$total selesai',
                      style: AppTypography.tabular(
                        textTheme.labelMedium?.copyWith(
                          color: done == total
                              ? semantic.success
                              : colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                ClipRRect(
                  borderRadius: AppRadius.circularPill,
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 6,
                    backgroundColor: colorScheme.surfaceContainerHighest,
                    color: done == total
                        ? semantic.success
                        : colorScheme.primary,
                  ),
                ),
              ],
            ),
          ),
          for (var i = 0; i < task.subtasks.length; i++) ...[
            if (i > 0)
              const Divider(
                height: 1,
                indent: AppSpacing.md,
                endIndent: AppSpacing.md,
              ),
            _SubtaskRow(
              subtask: task.subtasks[i],
              onToggle: () => onToggleSubtask(task.subtasks[i].id),
            ),
          ],
          const SizedBox(height: AppSpacing.xxs),
        ],
      ),
    );
  }
}

class _SubtaskRow extends StatelessWidget {
  const _SubtaskRow({required this.subtask, required this.onToggle});

  final AssignmentSubtaskItem subtask;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onToggle,
      child: Padding(
        padding: const EdgeInsets.only(
          left: AppSpacing.xxs,
          right: AppSpacing.md,
          top: 2,
          bottom: 2,
        ),
        child: Row(
          children: [
            AnimatedCheckCircle(
              checked: subtask.isDone,
              size: 20,
              onToggle: onToggle,
              semanticsLabel: subtask.isDone
                  ? 'Tandai subtugas ${subtask.title} belum selesai'
                  : 'Tandai subtugas ${subtask.title} selesai',
            ),
            const SizedBox(width: AppSpacing.xxs),
            Expanded(
              child: AnimatedTaskTitle(
                text: subtask.title,
                completed: subtask.isDone,
                style: context.textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
