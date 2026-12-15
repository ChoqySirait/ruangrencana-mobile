import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_course_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/course_color_widgets.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../data/models/schedule_item.dart';

/// Kartu sesi kelas yang dapat digunakan ulang di halaman Beranda maupun Jadwal.
class ScheduleCard extends StatelessWidget {
  const ScheduleCard({required this.item, this.onTap, super.key});

  final ScheduleItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;
    final courseColor = CourseColor.resolve(context, code: item.courseCode);

    return AppCard(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 4,
            height: 68,
            decoration: BoxDecoration(
              color: courseColor.accent,
              borderRadius: AppRadius.circularPill,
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
                  children: [
                    CourseChip(
                      label: item.courseCode,
                      courseCode: item.courseCode,
                    ),
                    StatusBadge(
                      label: '${item.sks} SKS',
                      tone: StatusTone.neutral,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  item.courseName,
                  style: textTheme.titleMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.xxs,
                  children: [
                    _MetaItem(
                      icon: Icons.schedule_rounded,
                      text: item.timeRange,
                      tabular: true,
                    ),
                    _MetaItem(
                      icon: Icons.location_on_outlined,
                      text: item.room,
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: AppSpacing.xs),
            Icon(
              Icons.chevron_right_rounded,
              color: colorScheme.onSurfaceVariant,
            ),
          ],
        ],
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({
    required this.icon,
    required this.text,
    this.tabular = false,
  });

  final IconData icon;
  final String text;
  final bool tabular;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final baseStyle = context.textTheme.bodySmall;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: colorScheme.onSurfaceVariant),
        const SizedBox(width: AppSpacing.xxs),
        Flexible(
          child: Text(
            text,
            style: tabular ? AppTypography.tabular(baseStyle) : baseStyle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
