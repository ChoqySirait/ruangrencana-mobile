import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_course_colors.dart';
import '../../../../app/theme/app_motion.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/events/app_event_bus.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../../../core/widgets/motion/fade_through_switcher.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../schedule/data/repositories/schedule_repository.dart';
import '../../../settings/presentation/view_models/settings_view_model.dart';
import '../../../tasks/data/models/assignment_item.dart';
import '../../../tasks/data/repositories/task_repository.dart';
import '../../../tasks/presentation/widgets/task_category_visuals.dart';
import '../view_models/calendar_view_model.dart';

/// Halaman Kalender Akademik yang mengintegrasikan jadwal perkuliahan
/// dan tenggat tugas kuliah dalam satu tampilan bulanan interaktif.
class CalendarView extends StatelessWidget {
  const CalendarView({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (ctx) => CalendarViewModel(
        taskRepository: ctx.read<TaskRepository>(),
        scheduleRepository: ctx.read<ScheduleRepository>(),
        eventBus: ctx.read<AppEventBus>(),
        clock: ctx.read<Clock>(),
      ),
      child: const _CalendarViewContent(),
    );
  }
}

class _CalendarViewContent extends StatelessWidget {
  const _CalendarViewContent();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CalendarViewModel>();
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kalender Akademik'),
        actions: [
          TextButton.icon(
            onPressed: () {
              AppHaptics.selection();
              vm.goToToday();
            },
            icon: const Icon(Icons.today_rounded, size: 18),
            label: const Text('Hari Ini'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.pageHorizontal,
          vertical: AppSpacing.xs,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Kontrol Bulan & Tahun
            AppCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.chevron_left_rounded),
                        tooltip: 'Bulan Sebelumnya',
                        onPressed: () {
                          AppHaptics.selection();
                          vm.previousMonth();
                        },
                      ),
                      Expanded(
                        child: Text(
                          vm.focusedMonthName,
                          style: textTheme.titleMedium,
                          textAlign: TextAlign.center,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.chevron_right_rounded),
                        tooltip: 'Bulan Berikutnya',
                        onPressed: () {
                          AppHaptics.selection();
                          vm.nextMonth();
                        },
                      ),
                    ],
                  ),
                  const Divider(height: 1),
                  const SizedBox(height: AppSpacing.xs),

                  // Baris Nama Hari (Senin - Minggu)
                  _buildWeekdayHeader(context),
                  const SizedBox(height: AppSpacing.xs),

                  // Grid Hari dalam Bulan dengan transisi fade-through antar bulan
                  FadeThroughSwitcher(
                    child: KeyedSubtree(
                      key: ValueKey(
                        '${vm.focusedMonth.year}-${vm.focusedMonth.month}',
                      ),
                      child: _buildCalendarGrid(context, vm),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.xs),
                  const Divider(height: 1),
                  const SizedBox(height: AppSpacing.xs),

                  // Legenda Indikator
                  _buildLegend(context),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Header Aktivitas Hari Terpilih
            Row(
              children: [
                Icon(
                  Icons.event_note_rounded,
                  size: 20,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    'Aktivitas: ${DateFormatter.fullDate(vm.selectedDate)}',
                    style: textTheme.titleSmall,
                  ),
                ),
                if (vm.totalEventsOnSelectedDate > 0) ...[
                  const SizedBox(width: AppSpacing.xs),
                  StatusBadge(
                    label: '${vm.totalEventsOnSelectedDate} Kegiatan',
                    tone: StatusTone.success,
                  ),
                ],
              ],
            ),
            const SizedBox(height: AppSpacing.sm),

            // Daftar Kegiatan pada Hari Terpilih
            FadeThroughSwitcher(
              child: KeyedSubtree(
                key: ValueKey(
                  '${vm.selectedDate.year}-${vm.selectedDate.month}-${vm.selectedDate.day}',
                ),
                child: _buildSelectedDateActivities(context, vm),
              ),
            ),

            const SizedBox(height: AppSpacing.xxl),
          ],
        ),
      ),
    );
  }

  Widget _buildWeekdayHeader(BuildContext context) {
    const days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    final textTheme = context.textTheme;
    return Row(
      children: days.map((day) {
        return Expanded(
          child: Center(child: Text(day, style: textTheme.labelSmall)),
        );
      }).toList(),
    );
  }

  Widget _buildCalendarGrid(BuildContext context, CalendarViewModel vm) {
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final motion = context.motion;

    final firstDayOfMonth = vm.focusedMonth;
    final totalDaysInMonth = DateTime(
      firstDayOfMonth.year,
      firstDayOfMonth.month + 1,
      0,
    ).day;
    final startWeekday = firstDayOfMonth.weekday;

    final prevMonthLastDay = DateTime(
      firstDayOfMonth.year,
      firstDayOfMonth.month,
      0,
    ).day;
    final leadDays = startWeekday - 1;
    final totalCells = ((leadDays + totalDaysInMonth + 6) ~/ 7) * 7;

    final now = vm.clock.now();
    final today = DateTime(now.year, now.month, now.day);
    final selected = DateTime(
      vm.selectedDate.year,
      vm.selectedDate.month,
      vm.selectedDate.day,
    );

    final rows = <Widget>[];

    for (var week = 0; week < totalCells / 7; week++) {
      final weekCells = <Widget>[];

      for (var day = 0; day < 7; day++) {
        final index = week * 7 + day;
        DateTime cellDate;
        var isCurrentMonth = true;

        if (index < leadDays) {
          final dayNum = prevMonthLastDay - leadDays + index + 1;
          cellDate = DateTime(
            firstDayOfMonth.year,
            firstDayOfMonth.month - 1,
            dayNum,
          );
          isCurrentMonth = false;
        } else if (index >= leadDays + totalDaysInMonth) {
          final dayNum = index - (leadDays + totalDaysInMonth) + 1;
          cellDate = DateTime(
            firstDayOfMonth.year,
            firstDayOfMonth.month + 1,
            dayNum,
          );
          isCurrentMonth = false;
        } else {
          final dayNum = index - leadDays + 1;
          cellDate = DateTime(
            firstDayOfMonth.year,
            firstDayOfMonth.month,
            dayNum,
          );
        }

        final isSelected =
            cellDate.year == selected.year &&
            cellDate.month == selected.month &&
            cellDate.day == selected.day;
        final isToday =
            cellDate.year == today.year &&
            cellDate.month == today.month &&
            cellDate.day == today.day;

        final hasClasses = vm.hasClassesOnDate(cellDate);
        final hasAssignments = vm.hasAssignmentsOnDate(cellDate);

        weekCells.add(
          Expanded(
            child: InkWell(
              onTap: () {
                AppHaptics.selection();
                vm.selectDate(cellDate);
              },
              borderRadius: AppRadius.circularXs,
              child: AnimatedContainer(
                duration: motion.duration(AppMotion.short),
                curve: motion.curve(AppMotion.emphasized),
                margin: const EdgeInsets.symmetric(vertical: 2, horizontal: 1),
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  color: isSelected
                      ? colorScheme.primary
                      : isToday
                      ? semantic.successContainer.withValues(alpha: 0.7)
                      : null,
                  borderRadius: AppRadius.circularXs,
                  border: isToday && !isSelected
                      ? Border.all(color: semantic.success, width: 1.5)
                      : null,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${cellDate.day}',
                      style: AppTypography.tabular(
                        textTheme.bodySmall?.copyWith(
                          fontWeight: isSelected || isToday
                              ? FontWeight.w700
                              : FontWeight.w400,
                          color: isSelected
                              ? colorScheme.onPrimary
                              : isCurrentMonth
                              ? colorScheme.onSurface
                              : colorScheme.onSurfaceVariant.withValues(
                                  alpha: 0.45,
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 3),
                    SizedBox(
                      height: 6,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (hasClasses)
                            Container(
                              width: 5,
                              height: 5,
                              margin: const EdgeInsets.symmetric(horizontal: 1),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isSelected
                                    ? colorScheme.onPrimary
                                    : semantic.success,
                              ),
                            ),
                          if (hasAssignments)
                            Container(
                              width: 5,
                              height: 5,
                              margin: const EdgeInsets.symmetric(horizontal: 1),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isSelected
                                    ? colorScheme.onPrimary.withValues(
                                        alpha: 0.8,
                                      )
                                    : semantic.warning,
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
        );
      }

      rows.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 1),
          child: Row(children: weekCells),
        ),
      );
    }

    return Column(children: rows);
  }

  Widget _buildLegend(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.xs,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: semantic.success,
              ),
            ),
            const SizedBox(width: 4),
            Text('Jadwal Kuliah', style: textTheme.bodySmall),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: semantic.warning,
              ),
            ),
            const SizedBox(width: 4),
            Text('Tenggat Tugas', style: textTheme.bodySmall),
          ],
        ),
      ],
    );
  }

  Widget _buildSelectedDateActivities(
    BuildContext context,
    CalendarViewModel vm,
  ) {
    final schedules = vm.selectedDateSchedules;
    final assignments = vm.selectedDateAssignments;
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    if (schedules.isEmpty && assignments.isEmpty) {
      return const EmptyState(
        icon: Icons.event_available_rounded,
        title: 'Tidak Ada Agenda Kuliah',
        description: 'Tidak ada jadwal kelas mingguan maupun tenggat tugas pada tanggal ini.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Daftar Jadwal Kuliah
        if (schedules.isNotEmpty) ...[
          Text(
            'Jadwal Kuliah (${schedules.length})',
            style: textTheme.labelLarge?.copyWith(color: semantic.success),
          ),
          const SizedBox(height: AppSpacing.xs),
          ...schedules.map((schedule) {
            final courseColor = CourseColor.resolve(
              context,
              code: schedule.courseCode,
            );
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: AppCard(
                padding: EdgeInsets.zero,
                onTap: () => context.pushNamed(
                  AppRoutes.courseDetail,
                  pathParameters: {'courseId': schedule.courseId},
                ),
                child: ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: courseColor.container,
                      borderRadius: AppRadius.circularXs,
                    ),
                    child: Icon(
                      Icons.school_outlined,
                      color: courseColor.onContainer,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    '${schedule.courseCode} — ${schedule.courseName}',
                    style: textTheme.labelLarge,
                  ),
                  subtitle: Text(
                    '${schedule.timeRange} • ${schedule.room} • ${schedule.sks} SKS',
                    style: AppTypography.tabular(textTheme.bodySmall),
                  ),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: AppSpacing.sm),
        ],

        // Daftar Tenggat Tugas
        if (assignments.isNotEmpty) ...[
          Text(
            'Tenggat Tugas (${assignments.length})',
            style: textTheme.labelLarge?.copyWith(color: colorScheme.primary),
          ),
          const SizedBox(height: AppSpacing.xs),
          ...assignments.map((assignment) {
            final now = vm.clock.now();
            final use24Hour = context.select<SettingsViewModel, bool>(
              (s) => s.settings.use24HourFormat,
            );
            final status = assignment.statusAt(now);
            final accent = TaskCategoryVisuals.resolveAssignmentAccent(
              context,
              assignment,
            );
            final statusTone = switch (status) {
              AssignmentStatus.upcoming => StatusTone.primary,
              AssignmentStatus.overdue => StatusTone.danger,
              AssignmentStatus.completed => StatusTone.success,
            };

            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: AppCard(
                padding: EdgeInsets.zero,
                onTap: () => context.pushNamed(
                  AppRoutes.taskDetail,
                  pathParameters: {'taskId': assignment.id},
                ),
                child: ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: assignment.isCompleted
                          ? semantic.successContainer
                          : accent.container,
                      borderRadius: AppRadius.circularXs,
                    ),
                    child: Icon(
                      assignment.isCompleted
                          ? Icons.check_circle_outline_rounded
                          : assignment.isPersonal
                          ? TaskCategoryVisuals.iconFor(
                              assignment.categoryIconKey,
                            )
                          : Icons.assignment_outlined,
                      color: assignment.isCompleted
                          ? semantic.onSuccessContainer
                          : accent.onContainer,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    assignment.title,
                    style: textTheme.labelLarge?.copyWith(
                      decoration: assignment.isCompleted
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  subtitle: Text(
                    assignment.dueDate != null
                        ? '${assignment.displayContext} • ${DateFormatter.timeOnly(assignment.dueDate!, use24Hour: use24Hour)}'
                        : assignment.displayContext,
                    style: AppTypography.tabular(textTheme.bodySmall),
                  ),
                  trailing: StatusBadge(label: status.label, tone: statusTone),
                ),
              ),
            );
          }),
        ],
      ],
    );
  }
}
