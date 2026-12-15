import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_course_colors.dart';
import '../../../../app/theme/app_motion.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../data/models/academic_event_item.dart';
import '../view_models/calendar_view_model.dart';

/// Grid satu bulan kalender akademik dengan dukungan:
/// - Awal minggu sesuai pengaturan (`Senin` / `Minggu`),
/// - Latar lembut untuk Hari Libur,
/// - Pita horizontal untuk rentang Minggu UTS / UAS,
/// - Titik warna mata kuliah untuk tugas (maks 3 + `"+n"`),
/// - Penanda agenda akademik lain.
class CalendarMonthGrid extends StatelessWidget {
  const CalendarMonthGrid({required this.month, required this.vm, super.key});

  final DateTime month;
  final CalendarViewModel vm;

  @override
  Widget build(BuildContext context) {
    final firstDay = DateTime(month.year, month.month, 1);
    final totalDays = DateTime(month.year, month.month + 1, 0).day;
    final prevMonthLastDay = DateTime(month.year, month.month, 0).day;

    final leadDays = vm.weekStartsOn == 7
        ? firstDay.weekday % 7
        : firstDay.weekday - 1;
    final totalCells = ((leadDays + totalDays + 6) ~/ 7) * 7;

    final now = vm.clock.now().toLocal();
    final today = DateTime(now.year, now.month, now.day);
    final selected = DateTime(
      vm.selectedDate.year,
      vm.selectedDate.month,
      vm.selectedDate.day,
    );

    final rows = <Widget>[];
    for (var week = 0; week < totalCells ~/ 7; week++) {
      final cells = <Widget>[];
      for (var col = 0; col < 7; col++) {
        final index = week * 7 + col;
        DateTime cellDate;
        var isCurrentMonth = true;
        if (index < leadDays) {
          cellDate = DateTime(
            firstDay.year,
            firstDay.month - 1,
            prevMonthLastDay - leadDays + index + 1,
          );
          isCurrentMonth = false;
        } else if (index >= leadDays + totalDays) {
          cellDate = DateTime(
            firstDay.year,
            firstDay.month + 1,
            index - (leadDays + totalDays) + 1,
          );
          isCurrentMonth = false;
        } else {
          cellDate = DateTime(
            firstDay.year,
            firstDay.month,
            index - leadDays + 1,
          );
        }

        cells.add(
          Expanded(
            child: _MonthDayCell(
              date: cellDate,
              isCurrentMonth: isCurrentMonth,
              isToday: cellDate == today,
              isSelected: cellDate == selected,
              vm: vm,
            ),
          ),
        );
      }
      rows.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 1.5),
          child: Row(children: cells),
        ),
      );
    }

    return Column(mainAxisSize: MainAxisSize.min, children: rows);
  }
}

class _MonthDayCell extends StatelessWidget {
  const _MonthDayCell({
    required this.date,
    required this.isCurrentMonth,
    required this.isToday,
    required this.isSelected,
    required this.vm,
  });

  final DateTime date;
  final bool isCurrentMonth;
  final bool isToday;
  final bool isSelected;
  final CalendarViewModel vm;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final motion = context.motion;

    final isHoliday = vm.isHolidayOn(date);
    final examEvent = vm.getExamEventOn(date);
    final allDayEvents = vm.getEventsForDate(date);
    final hasOtherEvent = allDayEvents.any(
      (e) =>
          e.eventType != AcademicEventType.holiday &&
          e.eventType != AcademicEventType.examMid &&
          e.eventType != AcademicEventType.examFinal,
    );
    final assignments = vm.getAssignmentsForDate(date);
    final visibleTasks = assignments.take(3).toList(growable: false);
    final overflowTasks = assignments.length - visibleTasks.length;

    // Pita UTS/UAS menyambung rata bila hari sebelumnya/sesudahnya juga ujian yang sama
    final bool hasExamRibbon = examEvent != null;
    final bool examStartsHere =
        hasExamRibbon &&
        !examEvent.coversDate(DateTime(date.year, date.month, date.day - 1));
    final bool examEndsHere =
        hasExamRibbon &&
        !examEvent.coversDate(DateTime(date.year, date.month, date.day + 1));

    Color? cellBg;
    if (isSelected) {
      cellBg = colorScheme.primary;
    } else if (isHoliday) {
      cellBg = semantic.infoContainer.withValues(
        alpha: isCurrentMonth ? 0.72 : 0.35,
      );
    } else if (isToday) {
      cellBg = colorScheme.primaryContainer.withValues(alpha: 0.6);
    }

    Color dayTextColor;
    if (isSelected) {
      dayTextColor = colorScheme.onPrimary;
    } else if (!isCurrentMonth) {
      dayTextColor = colorScheme.onSurfaceVariant.withValues(alpha: 0.45);
    } else if (isHoliday) {
      dayTextColor = semantic.onInfoContainer;
    } else if (isToday) {
      dayTextColor = colorScheme.onPrimaryContainer;
    } else {
      dayTextColor = colorScheme.onSurface;
    }

    final examRibbonColor = examEvent?.eventType == AcademicEventType.examFinal
        ? semantic.danger
        : semantic.warning;

    return Semantics(
      button: true,
      selected: isSelected,
      label:
          '${DateFormatter.fullDate(date)}${isHoliday ? ', hari libur' : ''}${hasExamRibbon ? ', ${examEvent.eventType.label}' : ''}${assignments.isNotEmpty ? ', ${assignments.length} tugas' : ''}',
      child: InkWell(
        onTap: () {
          AppHaptics.selection();
          vm.selectDate(date);
        },
        borderRadius: AppRadius.circularSm,
        child: AnimatedContainer(
          duration: motion.duration(AppMotion.short),
          curve: motion.curve(AppMotion.emphasized),
          constraints: const BoxConstraints(minHeight: 50),
          padding: const EdgeInsets.symmetric(vertical: 3),
          decoration: BoxDecoration(
            color: cellBg,
            borderRadius: AppRadius.circularSm,
            border: isToday && !isSelected
                ? Border.all(color: colorScheme.primary, width: 1.4)
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Pita Minggu UTS / UAS di bagian atas sel
              SizedBox(
                height: 4,
                child: hasExamRibbon
                    ? Container(
                        margin: EdgeInsets.only(
                          left: examStartsHere ? 4 : 0,
                          right: examEndsHere ? 4 : 0,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? colorScheme.onPrimary.withValues(alpha: 0.85)
                              : examRibbonColor,
                          borderRadius: BorderRadius.horizontal(
                            left: examStartsHere
                                ? const Radius.circular(4)
                                : Radius.zero,
                            right: examEndsHere
                                ? const Radius.circular(4)
                                : Radius.zero,
                          ),
                        ),
                      )
                    : null,
              ),

              // Angka tanggal
              Text(
                '${date.day}',
                style: AppTypography.tabular(
                  textTheme.bodyMedium?.copyWith(
                    color: dayTextColor,
                    fontWeight: (isSelected || isToday)
                        ? FontWeight.w700
                        : FontWeight.w500,
                  ),
                ),
              ),

              // Titik tugas (maks 3 + "+n") & tanda agenda
              SizedBox(
                height: 12,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (hasOtherEvent)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 1),
                        child: Icon(
                          Icons.star_rounded,
                          size: 9,
                          color: isSelected
                              ? colorScheme.onPrimary
                              : semantic.info,
                        ),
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
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        decoration: BoxDecoration(
                          color: dotColor,
                          shape: BoxShape.circle,
                        ),
                      );
                    }),
                    if (overflowTasks > 0)
                      Padding(
                        padding: const EdgeInsets.only(left: 1),
                        child: Text(
                          '+$overflowTasks',
                          style: textTheme.labelSmall?.copyWith(
                            fontSize: 8.5,
                            height: 1.0,
                            fontWeight: FontWeight.w700,
                            color: isSelected
                                ? colorScheme.onPrimary
                                : colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
