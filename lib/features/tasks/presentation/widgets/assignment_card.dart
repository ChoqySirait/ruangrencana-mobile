import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/motion/animated_check_circle.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../data/models/assignment_item.dart';
import 'task_category_visuals.dart';

/// Kartu tugas 2.0: strip warna mata kuliah/kategori, lingkaran centang 48×48 dp,
/// judul beranimasi, konteks ringkas, tenggat relatif, progres subtugas (`2/5`),
/// indikator pengingat & pengulangan, serta badge prioritas ringkas tanpa
/// menumpuk tiga badge sekaligus.
class AssignmentCard extends StatelessWidget {
  const AssignmentCard({
    required this.item,
    required this.onToggleComplete,
    this.onTap,
    this.onLongPress,
    this.referenceTime,
    this.urgentThresholdHours = 48,
    this.use24HourFormat = true,
    this.heroTag,
    this.visualCompletedOverride,
    super.key,
  });

  final AssignmentItem item;
  final VoidCallback onToggleComplete;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final DateTime? referenceTime;
  final int urgentThresholdHours;
  final bool use24HourFormat;

  /// Tag Hero opsional untuk judul tugas (hanya dipasang dari daftar tunggal
  /// agar tidak terjadi duplikasi tag antar-tab).
  final String? heroTag;

  /// Override sementara untuk animasi centang singkat sebelum item berpindah grup.
  final bool? visualCompletedOverride;

  @override
  Widget build(BuildContext context) {
    final now = referenceTime ?? const SystemClock().now();
    final isCompleted = visualCompletedOverride ?? item.isCompleted;
    final status = isCompleted
        ? AssignmentStatus.completed
        : item.statusAt(now);
    final isOverdue = status == AssignmentStatus.overdue;
    final isUrgent =
        !isCompleted &&
        !isOverdue &&
        item.isUrgentAt(now, thresholdHours: urgentThresholdHours);

    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final isReducedMotion = context.motion.isReduced;
    final accentPalette = TaskCategoryVisuals.resolveAssignmentAccent(
      context,
      item,
    );

    final stripColor = isCompleted
        ? colorScheme.outlineVariant
        : accentPalette.accent;

    final dueColor = isCompleted
        ? colorScheme.onSurfaceVariant
        : isOverdue
        ? semantic.danger
        : isUrgent
        ? semantic.warning
        : colorScheme.onSurfaceVariant;

    final subtasksTotal = item.subtasks.length;
    final subtasksDone = item.subtasks.where((s) => s.isDone).length;
    final hasReminders = item.reminderOffsets.isNotEmpty;
    final hasRecurrence = item.recurrenceRule != null;

    Widget titleWidget = AnimatedTaskTitle(
      text: item.title,
      completed: isCompleted,
      style: textTheme.titleSmall,
    );

    if (heroTag != null && !isReducedMotion) {
      titleWidget = Hero(
        tag: heroTag!,
        child: Material(type: MaterialType.transparency, child: titleWidget),
      );
    }

    final contextLine = _buildContextLabel();

    return AppCard(
      onTap: onTap,
      onLongPress: onLongPress,
      padding: EdgeInsets.zero,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Strip warna identitas mata kuliah atau kategori
            Container(
              width: 4,
              decoration: BoxDecoration(
                color: stripColor,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(AppRadius.md),
                  bottomLeft: Radius.circular(AppRadius.md),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xxs,
                  AppSpacing.sm,
                  AppSpacing.md,
                  AppSpacing.sm + 2,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedCheckCircle(
                      checked: isCompleted,
                      onToggle: onToggleComplete,
                      semanticsLabel: isCompleted
                          ? 'Tandai ${item.title} belum selesai'
                          : 'Tandai ${item.title} selesai',
                    ),
                    const SizedBox(width: AppSpacing.xxs),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.xs - 2),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Baris judul + badge prioritas ringkas (maksimal 1 badge)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: titleWidget),
                                if (!isCompleted &&
                                    item.priority !=
                                        AssignmentPriority.low) ...[
                                  const SizedBox(width: AppSpacing.xs),
                                  _CompactPriorityBadge(
                                    priority: item.priority,
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xxs),

                            // Baris konteks (mata kuliah / kategori / pribadi)
                            Row(
                              children: [
                                if (!item.isPersonal) ...[
                                  Container(
                                    width: 7,
                                    height: 7,
                                    decoration: BoxDecoration(
                                      color: stripColor,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                ] else ...[
                                  Icon(
                                    item.categoryIconKey != null
                                        ? TaskCategoryVisuals.iconFor(
                                            item.categoryIconKey,
                                          )
                                        : Icons.person_outline_rounded,
                                    size: 13,
                                    color: stripColor,
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                Expanded(
                                  child: Text(
                                    contextLine,
                                    style: textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xs),

                            // Baris metadata ringkas: tenggat, subtugas, pengingat, berulang
                            Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.xxs,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                _DueMetaText(
                                  item: item,
                                  now: now,
                                  isCompleted: isCompleted,
                                  isOverdue: isOverdue,
                                  isUrgent: isUrgent,
                                  use24HourFormat: use24HourFormat,
                                  color: dueColor,
                                ),
                                if (subtasksTotal > 0)
                                  _SubtaskProgressChip(
                                    done: subtasksDone,
                                    total: subtasksTotal,
                                  ),
                                if (hasReminders)
                                  Tooltip(
                                    message:
                                        '${item.reminderOffsets.length} pengingat aktif',
                                    child: Icon(
                                      Icons.notifications_active_outlined,
                                      size: 14,
                                      color: colorScheme.onSurfaceVariant,
                                      semanticLabel: 'Ada pengingat',
                                    ),
                                  ),
                                if (hasRecurrence)
                                  Tooltip(
                                    message:
                                        item.recurrenceRule!.frequency.label,
                                    child: Icon(
                                      Icons.repeat_rounded,
                                      size: 14,
                                      color: colorScheme.primary,
                                      semanticLabel: 'Tugas berulang',
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _buildContextLabel() {
    final hasCategory =
        item.categoryName != null && item.categoryName!.trim().isNotEmpty;
    if (!item.isPersonal) {
      final courseLabel = item.courseCode.isNotEmpty
          ? (item.courseName.isNotEmpty
                ? '${item.courseCode} — ${item.courseName}'
                : item.courseCode)
          : item.courseName;
      if (hasCategory) {
        return '$courseLabel • ${item.categoryName!.trim()}';
      }
      return courseLabel;
    }
    if (hasCategory) {
      return '${item.categoryName!.trim()} • Pribadi';
    }
    return 'Pribadi';
  }
}

class _CompactPriorityBadge extends StatelessWidget {
  const _CompactPriorityBadge({required this.priority});

  final AssignmentPriority priority;

  @override
  Widget build(BuildContext context) {
    final tone = switch (priority) {
      AssignmentPriority.high => StatusTone.danger,
      AssignmentPriority.medium => StatusTone.warning,
      AssignmentPriority.low => StatusTone.neutral,
    };
    return StatusBadge(label: priority.label, tone: tone);
  }
}

class _DueMetaText extends StatelessWidget {
  const _DueMetaText({
    required this.item,
    required this.now,
    required this.isCompleted,
    required this.isOverdue,
    required this.isUrgent,
    required this.use24HourFormat,
    required this.color,
  });

  final AssignmentItem item;
  final DateTime now;
  final bool isCompleted;
  final bool isOverdue;
  final bool isUrgent;
  final bool use24HourFormat;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final due = item.dueDate;

    final String label;
    final IconData icon;
    if (due == null) {
      label = 'Tanpa tenggat';
      icon = Icons.event_busy_outlined;
    } else if (isCompleted) {
      label = DateFormatter.shortDateWithTime(due, use24Hour: use24HourFormat);
      icon = Icons.event_available_outlined;
    } else {
      final dateText = DateFormatter.shortDateWithTime(
        due,
        use24Hour: use24HourFormat,
      );
      final rel = item.remainingTimeText(now);
      label = '$dateText • $rel';
      icon = isOverdue
          ? Icons.error_outline_rounded
          : isUrgent
          ? Icons.schedule_rounded
          : Icons.event_outlined;
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            style: AppTypography.tabular(
              textTheme.bodySmall?.copyWith(
                color: color,
                fontWeight: (isOverdue || isUrgent) && !isCompleted
                    ? FontWeight.w600
                    : null,
              ),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _SubtaskProgressChip extends StatelessWidget {
  const _SubtaskProgressChip({required this.done, required this.total});

  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final allDone = done == total;
    final fg = allDone ? semantic.success : colorScheme.onSurfaceVariant;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.checklist_rounded, size: 14, color: fg),
        const SizedBox(width: 3),
        Text(
          '$done/$total',
          style: AppTypography.tabular(
            textTheme.labelSmall?.copyWith(color: fg),
          ),
        ),
      ],
    );
  }
}
