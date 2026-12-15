import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_course_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../data/services/class_timeline_service.dart';

/// Ringkasan satu-lirik di bagian atas Jadwal: menjawab
/// "Sekarang kelas apa, berikutnya apa, di mana, jam berapa?".
class ScheduleStatusBanner extends StatelessWidget {
  const ScheduleStatusBanner({
    required this.snapshot,
    required this.use24HourFormat,
    required this.onOpenCourse,
    super.key,
  });

  final ClassTimelineSnapshot snapshot;
  final bool use24HourFormat;
  final ValueChanged<String> onOpenCourse;

  @override
  Widget build(BuildContext context) {
    final current = snapshot.currentClass;
    final next = snapshot.nextClass;

    if (current != null) {
      return _OngoingBannerCard(
        ongoing: current,
        next: next,
        hasConflict: snapshot.hasOngoingConflict,
        use24HourFormat: use24HourFormat,
        onOpenCourse: onOpenCourse,
      );
    }

    if (next != null) {
      return _NextClassBannerCard(
        next: next,
        isTodayHoliday: snapshot.isTodayHoliday,
        holidayTitle: snapshot.todayHolidayEvent?.title,
        use24HourFormat: use24HourFormat,
        onOpenCourse: onOpenCourse,
      );
    }

    return const SizedBox.shrink();
  }
}

class _OngoingBannerCard extends StatelessWidget {
  const _OngoingBannerCard({
    required this.ongoing,
    required this.next,
    required this.hasConflict,
    required this.use24HourFormat,
    required this.onOpenCourse,
  });

  final OngoingClassInfo ongoing;
  final UpcomingClassInfo? next;
  final bool hasConflict;
  final bool use24HourFormat;
  final ValueChanged<String> onOpenCourse;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final schedule = ongoing.schedule;
    final courseColor = CourseColor.resolve(
      context,
      colorValue: schedule.courseColorValue,
      code: schedule.courseCode,
    );
    final room = schedule.room.trim().isEmpty ? 'Ruang Kelas' : schedule.room;

    return AppCard(
      onTap: () => onOpenCourse(schedule.courseId),
      variant: AppCardVariant.tonal,
      backgroundColor: courseColor.container,
      borderColor: hasConflict ? semantic.warning : courseColor.accent,
      padding: const EdgeInsets.all(AppSpacing.sm + 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.play_circle_filled_rounded,
                size: 16,
                color: courseColor.onContainer,
              ),
              const SizedBox(width: AppSpacing.xxs),
              Expanded(
                child: Text(
                  'Sedang berlangsung • Sisa ${ClassTimelineService.formatDuration(ongoing.remainingMinutes)}',
                  style: AppTypography.tabular(
                    textTheme.labelMedium?.copyWith(
                      color: courseColor.onContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (hasConflict)
                const StatusBadge(
                  label: 'Bentrok',
                  tone: StatusTone.warning,
                  icon: Icons.warning_amber_rounded,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            '${schedule.courseCode} — ${schedule.courseName}',
            style: textTheme.titleSmall?.copyWith(
              color: courseColor.onContainer,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            '${schedule.formattedTimeRange(use24Hour: use24HourFormat)} • $room',
            style: AppTypography.tabular(
              textTheme.bodySmall?.copyWith(
                color: courseColor.onContainer.withValues(alpha: 0.85),
              ),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (next != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs,
                vertical: 3,
              ),
              decoration: BoxDecoration(
                color: courseColor.onContainer.withValues(alpha: 0.1),
                borderRadius: AppRadius.circularSm,
              ),
              child: Text(
                'Berikutnya: ${next!.schedule.courseCode} (${_upcomingWhenLabel(next!, use24HourFormat)})',
                style: AppTypography.tabular(
                  textTheme.labelSmall?.copyWith(
                    color: courseColor.onContainer,
                  ),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _NextClassBannerCard extends StatelessWidget {
  const _NextClassBannerCard({
    required this.next,
    required this.isTodayHoliday,
    required this.holidayTitle,
    required this.use24HourFormat,
    required this.onOpenCourse,
  });

  final UpcomingClassInfo next;
  final bool isTodayHoliday;
  final String? holidayTitle;
  final bool use24HourFormat;
  final ValueChanged<String> onOpenCourse;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;
    final schedule = next.schedule;
    final courseColor = CourseColor.resolve(
      context,
      colorValue: schedule.courseColorValue,
      code: schedule.courseCode,
    );
    final room = schedule.room.trim().isEmpty ? 'Ruang Kelas' : schedule.room;

    return AppCard(
      onTap: () => onOpenCourse(schedule.courseId),
      variant: AppCardVariant.tonal,
      padding: const EdgeInsets.all(AppSpacing.sm + 2),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 44,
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
                Text(
                  isTodayHoliday
                      ? 'Hari ini libur • Kelas berikutnya ${_upcomingWhenLabel(next, use24HourFormat)}'
                      : 'Kelas berikutnya • ${_upcomingWhenLabel(next, use24HourFormat)}',
                  style: AppTypography.tabular(
                    textTheme.labelSmall?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${schedule.courseCode} — ${schedule.courseName}',
                  style: textTheme.titleSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${schedule.formattedTimeRange(use24Hour: use24HourFormat)} • $room',
                  style: AppTypography.tabular(
                    textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Icon(
            Icons.chevron_right_rounded,
            color: colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}

String _upcomingWhenLabel(UpcomingClassInfo info, bool use24Hour) {
  final startText = DateFormatter.formatTimeString(
    info.schedule.startTime,
    use24Hour: use24Hour,
  );
  if (info.isToday) {
    return '${ClassTimelineService.formatDuration(info.startsInMinutes)} lagi ($startText)';
  }
  if (info.isTomorrow) {
    return 'Besok $startText';
  }
  return '${DateFormatter.shortDayName(info.occurrenceDate.weekday)} $startText';
}
