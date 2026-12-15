import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_course_colors.dart';
import '../../../../app/theme/app_motion.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../data/models/academic_event_item.dart';
import '../view_models/calendar_view_model.dart';

/// Strip 7 hari untuk mode Minggu pada Kalender Akademik, dengan pita UTS/UAS,
/// latar lembut hari libur, titik warna mata kuliah tugas (maks 3 + "+n"),
/// dan penanda agenda akademik.
class CalendarWeekStrip extends StatelessWidget {
  const CalendarWeekStrip({
    required this.weekStart,
    required this.vm,
    super.key,
  });

  final DateTime weekStart;
  final CalendarViewModel vm;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final motion = context.motion;

    final now = vm.clock.now().toLocal();
    final today = DateTime(now.year, now.month, now.day);
    final selected = DateTime(
      vm.selectedDate.year,
      vm.selectedDate.month,
      vm.selectedDate.day,
    );

    final days = List<DateTime>.generate(
      7,
      (i) => DateTime(weekStart.year, weekStart.month, weekStart.day + i),
      growable: false,
    );

    return Row(
      children: days.map((date) {
        final isSelected = date == selected;
        final isToday = date == today;
        final isHoliday = vm.isHolidayOn(date);
        final examEvent = vm.getExamEventOn(date);
        final hasOtherEvent = vm
            .getEventsForDate(date)
            .any(
              (e) =>
                  e.eventType != AcademicEventType.holiday &&
                  e.eventType != AcademicEventType.examMid &&
                  e.eventType != AcademicEventType.examFinal,
            );
        final assignments = vm.getAssignmentsForDate(date);
        final visibleTasks = assignments.take(3).toList(growable: false);
        final overflowTasks = assignments.length - visibleTasks.length;

        Color? bg;
        if (isSelected) {
          bg = colorScheme.primary;
        } else if (isHoliday) {
          bg = semantic.infoContainer.withValues(alpha: 0.72);
        } else if (isToday) {
          bg = colorScheme.primaryContainer.withValues(alpha: 0.6);
        }

        final examColor = examEvent?.eventType == AcademicEventType.examFinal
            ? semantic.danger
            : semantic.warning;

        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Semantics(
              button: true,
              selected: isSelected,
              label:
                  '${DateFormatter.fullDate(date)}${isHoliday ? ', hari libur' : ''}',
              child: InkWell(
                onTap: () {
                  AppHaptics.selection();
                  vm.selectDate(date);
                },
                borderRadius: AppRadius.circularMd,
                child: AnimatedContainer(
                  duration: motion.duration(AppMotion.short),
                  curve: motion.curve(AppMotion.emphasized),
                  constraints: const BoxConstraints(minHeight: 74),
                  padding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.xs,
                    horizontal: 2,
                  ),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: AppRadius.circularMd,
                    border: isToday && !isSelected
                        ? Border.all(color: colorScheme.primary, width: 1.4)
                        : null,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (examEvent != null)
                        Container(
                          height: 4,
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? colorScheme.onPrimary.withValues(alpha: 0.85)
                                : examColor,
                            borderRadius: AppRadius.circularPill,
                          ),
                        )
                      else
                        const SizedBox(height: 4),
                      Text(
                        DateFormatter.shortDayName(date.weekday),
                        style: textTheme.labelSmall?.copyWith(
                          color: isSelected
                              ? colorScheme.onPrimary.withValues(alpha: 0.85)
                              : colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '${date.day}',
                        style: AppTypography.tabular(
                          textTheme.titleMedium?.copyWith(
                            color: isSelected
                                ? colorScheme.onPrimary
                                : (isHoliday
                                      ? semantic.onInfoContainer
                                      : colorScheme.onSurface),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      SizedBox(
                        height: 12,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (hasOtherEvent)
                              Icon(
                                Icons.star_rounded,
                                size: 9,
                                color: isSelected
                                    ? colorScheme.onPrimary
                                    : semantic.info,
                              ),
                            ...visibleTasks.map((task) {
                              final dotColor = isSelected
                                  ? colorScheme.onPrimary
                                  : (!task.isPersonal
                                        ? CourseColor.resolve(
                                            context,
                                            colorValue: task.courseColorValue,
                                            code: task.courseCode.isNotEmpty
                                                ? task.courseCode
                                                : task.courseName,
                                          ).accent
                                        : colorScheme.tertiary);
                              return Container(
                                width: 5,
                                height: 5,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: dotColor,
                                  shape: BoxShape.circle,
                                ),
                              );
                            }),
                            if (overflowTasks > 0)
                              Text(
                                '+$overflowTasks',
                                style: textTheme.labelSmall?.copyWith(
                                  fontSize: 8.5,
                                  height: 1,
                                  fontWeight: FontWeight.w700,
                                  color: isSelected
                                      ? colorScheme.onPrimary
                                      : colorScheme.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
