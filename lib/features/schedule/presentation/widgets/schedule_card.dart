import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_course_colors.dart';
import '../../../../app/theme/app_motion.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/course_color_widgets.dart';
import '../../../../core/widgets/course_visuals.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../data/models/schedule_item.dart';
import '../../data/services/class_timeline_service.dart';

/// Kartu sesi kelas berwarna identitas mata kuliah dengan dukungan format jam
/// 12/24, jenis sesi, dosen, sorotan kelas sedang berlangsung, serta penanda bentrok.
class ScheduleCard extends StatelessWidget {
  const ScheduleCard({
    required this.item,
    this.onTap,
    this.use24HourFormat = true,
    this.ongoingInfo,
    this.isConflicting = false,
    this.conflictingWith = const [],
    super.key,
  });

  final ScheduleItem item;
  final VoidCallback? onTap;
  final bool use24HourFormat;
  final OngoingClassInfo? ongoingInfo;
  final bool isConflicting;
  final List<ScheduleItem> conflictingWith;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final motion = context.motion;
    final courseColor = CourseColor.resolve(
      context,
      colorValue: item.courseColorValue,
      code: item.courseCode,
    );
    final isOngoing = ongoingInfo != null;
    final roomLabel = item.room.trim().isEmpty ? 'Ruang Kelas' : item.room;
    final formattedTime = item.formattedTimeRange(use24Hour: use24HourFormat);

    final Color? borderColor = isConflicting
        ? semantic.warning
        : (isOngoing ? courseColor.accent : null);

    return AppCard(
      onTap: onTap,
      variant: isOngoing ? AppCardVariant.tonal : AppCardVariant.filled,
      backgroundColor: isOngoing
          ? Color.alphaBlend(
              courseColor.container.withValues(alpha: 0.45),
              colorScheme.surfaceContainerLowest,
            )
          : null,
      borderColor: borderColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 4,
                height: isOngoing ? 78 : 66,
                decoration: BoxDecoration(
                  color: isConflicting ? semantic.warning : courseColor.accent,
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
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        CourseChip(
                          label: item.courseCode,
                          courseCode: item.courseCode,
                          colorValue: item.courseColorValue,
                          icon: CourseVisuals.optionalIconFor(
                            item.courseIconKey,
                          ),
                        ),
                        StatusBadge(
                          label: item.sessionType.label,
                          tone: StatusTone.neutral,
                        ),
                        if (isOngoing)
                          const StatusBadge(
                            label: 'Berlangsung',
                            tone: StatusTone.primary,
                            icon: Icons.play_circle_outline_rounded,
                          ),
                        if (isConflicting)
                          const StatusBadge(
                            label: 'Bentrok',
                            tone: StatusTone.warning,
                            icon: Icons.warning_amber_rounded,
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
                          text: formattedTime,
                          tabular: true,
                        ),
                        _MetaItem(
                          icon: Icons.location_on_outlined,
                          text: roomLabel,
                        ),
                        if (item.lecturer.trim().isNotEmpty)
                          _MetaItem(
                            icon: Icons.person_outline_rounded,
                            text: item.lecturer.trim(),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (onTap != null) ...[
                const SizedBox(width: AppSpacing.xxs),
                Icon(
                  Icons.chevron_right_rounded,
                  color: colorScheme.onSurfaceVariant,
                ),
              ],
            ],
          ),
          if (isOngoing) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: AppRadius.circularPill,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(
                        begin: 0,
                        end: ongoingInfo!.progress,
                      ),
                      duration: motion.duration(AppMotion.medium),
                      curve: motion.curve(AppMotion.emphasized),
                      builder: (context, value, _) {
                        return LinearProgressIndicator(
                          value: value,
                          minHeight: 6,
                          backgroundColor: courseColor.container,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            courseColor.accent,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  'Sisa ${ClassTimelineService.formatDuration(ongoingInfo!.remainingMinutes)}',
                  style: AppTypography.tabular(
                    textTheme.labelSmall?.copyWith(
                      color: courseColor.onContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (isConflicting && conflictingWith.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xxs + 2,
              ),
              decoration: BoxDecoration(
                color: semantic.warningContainer,
                borderRadius: AppRadius.circularSm,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 15,
                    color: semantic.onWarningContainer,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      'Bentrok dengan ${conflictingWith.map((c) => '${c.courseCode} (${c.formattedTimeRange(use24Hour: use24HourFormat)})').join(', ')}',
                      style: textTheme.labelSmall?.copyWith(
                        color: semantic.onWarningContainer,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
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
    final baseStyle = context.textTheme.bodySmall?.copyWith(
      color: colorScheme.onSurfaceVariant,
    );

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
