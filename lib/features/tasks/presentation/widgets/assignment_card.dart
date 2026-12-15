import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/course_color_widgets.dart';
import '../../../../core/widgets/motion/animated_check_circle.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../data/models/assignment_item.dart';

/// Kartu tugas kuliah yang menampilkan judul, mata kuliah, tenggat,
/// prioritas, status, serta aksi centang selesai beranimasi dengan target
/// sentuh minimal 48×48 dp.
class AssignmentCard extends StatelessWidget {
  const AssignmentCard({
    required this.item,
    required this.onToggleComplete,
    this.onTap,
    this.referenceTime,
    this.heroTag,
    super.key,
  });

  final AssignmentItem item;
  final VoidCallback onToggleComplete;
  final VoidCallback? onTap;
  final DateTime? referenceTime;

  /// Tag Hero opsional untuk judul tugas (hanya dipasang dari daftar tunggal
  /// agar tidak terjadi duplikasi tag antar-tab).
  final String? heroTag;

  @override
  Widget build(BuildContext context) {
    final now = referenceTime ?? const SystemClock().now();
    final status = item.statusAt(now);
    final isUrgent = item.isUrgentAt(now);
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final isReducedMotion = context.motion.isReduced;

    final statusTone = switch (status) {
      AssignmentStatus.upcoming => StatusTone.primary,
      AssignmentStatus.overdue => StatusTone.danger,
      AssignmentStatus.completed => StatusTone.success,
    };

    final priorityTone = switch (item.priority) {
      AssignmentPriority.high => StatusTone.danger,
      AssignmentPriority.medium => StatusTone.warning,
      AssignmentPriority.low => StatusTone.neutral,
    };

    final isOverdue = status == AssignmentStatus.overdue;
    final dueColor = isOverdue ? semantic.danger : colorScheme.onSurfaceVariant;

    Widget titleWidget = AnimatedTaskTitle(
      text: item.title,
      completed: item.isCompleted,
      style: textTheme.titleSmall,
    );

    if (heroTag != null && !isReducedMotion) {
      titleWidget = Hero(
        tag: heroTag!,
        child: Material(type: MaterialType.transparency, child: titleWidget),
      );
    }

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xs,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedCheckCircle(
            checked: item.isCompleted,
            onToggle: onToggleComplete,
            semanticsLabel: item.isCompleted
                ? 'Tandai ${item.title} belum selesai'
                : 'Tandai ${item.title} selesai',
          ),
          const SizedBox(width: AppSpacing.xxs),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  titleWidget,
                  const SizedBox(height: AppSpacing.xxs),
                  Row(
                    children: [
                      if (item.courseCode.isNotEmpty) ...[
                        CourseColorDot(courseCode: item.courseCode, size: 8),
                        const SizedBox(width: 6),
                      ],
                      Expanded(
                        child: Text(
                          item.displayContext,
                          style: textTheme.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      Icon(Icons.event_outlined, size: 14, color: dueColor),
                      const SizedBox(width: AppSpacing.xxs),
                      Expanded(
                        child: Text(
                          item.dueDate != null
                              ? '${DateFormatter.shortDateWithTime(item.dueDate!)} • ${DateFormatter.relativeDeadlineLabel(item.dueDate!, now)}'
                              : 'Tanpa tenggat',
                          style: AppTypography.tabular(
                            textTheme.bodySmall?.copyWith(color: dueColor),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xxs,
                    children: [
                      StatusBadge(label: status.label, tone: statusTone),
                      StatusBadge(
                        label: 'Prioritas ${item.priority.label}',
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
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
