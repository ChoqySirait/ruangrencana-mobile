import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_course_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/course_visuals.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../schedule/data/models/schedule_item.dart';
import '../../../tasks/data/models/assignment_item.dart';
import '../../../tasks/presentation/widgets/task_category_visuals.dart';
import '../../data/models/academic_event_item.dart';
import '../view_models/calendar_view_model.dart';
import 'academic_event_sheet.dart';

/// Panel daftar kegiatan untuk hari terpilih di Kalender Akademik:
/// (1) Agenda akademik (edit/hapus optimistic + Urungkan),
/// (2) Jadwal kelas (dalam rentang semester & disembunyikan saat libur),
/// (3) Tenggat tugas berwarna mata kuliah.
class CalendarDayPanel extends StatelessWidget {
  const CalendarDayPanel({required this.vm, super.key});

  final CalendarViewModel vm;

  Future<void> _deleteEvent(
    BuildContext context,
    AcademicEventItem event,
  ) async {
    AppHaptics.selection();
    final ok = await vm.deleteEvent(event.id);
    if (!context.mounted) return;
    if (ok) {
      AppSnackbar.show(
        context,
        'Agenda "${event.title}" dihapus.',
        undoLabel: 'Urungkan',
        onUndo: () => vm.restoreEvent(event),
      );
    } else if (vm.errorMessage != null) {
      AppSnackbar.show(context, vm.errorMessage!, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final events = vm.selectedDateEvents;
    final schedules = vm.selectedDateSchedules;
    final assignments = vm.selectedDateAssignments;
    final isHoliday = vm.isSelectedDateHoliday;
    final isWithinTerm = vm.isSelectedDateWithinTerm;
    final holidayEvent = vm.getHolidayOn(vm.selectedDate);
    final use24Hour = vm.use24HourFormat;
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    final nothingAtAll =
        events.isEmpty && schedules.isEmpty && assignments.isEmpty;

    if (nothingAtAll) {
      return EmptyState(
        icon: Icons.event_available_outlined,
        title: isWithinTerm
            ? 'Tidak ada jadwal maupun tugas'
            : 'Di luar rentang semester aktif',
        description: isWithinTerm
            ? 'Hari ini bebas dari jadwal perkuliahan, agenda akademik, dan tenggat tugas.'
            : 'Tanggal ini berada di luar rentang tanggal semester aktif, sehingga jadwal kelas tidak ditampilkan.',
        actionLabel: 'Tambah Agenda',
        actionIcon: Icons.add_rounded,
        onAction: () => showAcademicEventSheet(
          context: context,
          vm: vm,
          initialDate: vm.selectedDate,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Agenda Akademik
        if (events.isNotEmpty) ...[
          _PanelGroupHeader(
            icon: Icons.event_note_rounded,
            label: 'Agenda Akademik (${events.length})',
            color: semantic.info,
          ),
          const SizedBox(height: AppSpacing.xs),
          ...events.map(
            (event) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: _AcademicEventTile(
                event: event,
                onEdit: () => showAcademicEventSheet(
                  context: context,
                  vm: vm,
                  existingEvent: event,
                ),
                onDelete: () => _deleteEvent(context, event),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],

        // 2. Jadwal Perkuliahan (atau catatan hari libur)
        if (isHoliday) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs + 2,
            ),
            margin: const EdgeInsets.only(bottom: AppSpacing.sm),
            decoration: BoxDecoration(
              color: semantic.infoContainer,
              borderRadius: AppRadius.circularSm,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.beach_access_rounded,
                  size: 18,
                  color: semantic.onInfoContainer,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    'Hari libur (${holidayEvent?.title ?? 'Libur Akademik'}) — jadwal kelas disembunyikan.',
                    style: textTheme.bodySmall?.copyWith(
                      color: semantic.onInfoContainer,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ] else if (schedules.isNotEmpty) ...[
          _PanelGroupHeader(
            icon: Icons.class_outlined,
            label: 'Jadwal Perkuliahan (${schedules.length})',
            color: colorScheme.primary,
          ),
          const SizedBox(height: AppSpacing.xs),
          ...schedules.map(
            (schedule) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: _CalendarScheduleTile(
                schedule: schedule,
                use24Hour: use24Hour,
                onTap: () => context.pushNamed(
                  AppRoutes.courseDetail,
                  pathParameters: {'courseId': schedule.courseId},
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],

        // 3. Tenggat Tugas
        if (assignments.isNotEmpty) ...[
          _PanelGroupHeader(
            icon: Icons.assignment_outlined,
            label: 'Tenggat Tugas (${assignments.length})',
            color: semantic.warning,
          ),
          const SizedBox(height: AppSpacing.xs),
          ...assignments.map(
            (task) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: _CalendarTaskTile(
                task: task,
                use24Hour: use24Hour,
                onTap: () => context.pushNamed(
                  AppRoutes.taskDetail,
                  pathParameters: {'taskId': task.id},
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _PanelGroupHeader extends StatelessWidget {
  const _PanelGroupHeader({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: AppSpacing.xs),
        Text(
          label,
          style: context.textTheme.labelLarge?.copyWith(color: color),
        ),
      ],
    );
  }
}

class _AcademicEventTile extends StatelessWidget {
  const _AcademicEventTile({
    required this.event,
    required this.onEdit,
    required this.onDelete,
  });

  final AcademicEventItem event;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final sameDay =
        event.startDate.year == event.endDate.year &&
        event.startDate.month == event.endDate.month &&
        event.startDate.day == event.endDate.day;
    final dateRangeText = sameDay
        ? DateFormatter.shortDate(event.startDate)
        : '${DateFormatter.shortDate(event.startDate)} – ${DateFormatter.shortDate(event.endDate)}';

    final (StatusTone tone, IconData icon) = switch (event.eventType) {
      AcademicEventType.examMid => (
        StatusTone.warning,
        Icons.edit_note_rounded,
      ),
      AcademicEventType.examFinal => (StatusTone.danger, Icons.school_rounded),
      AcademicEventType.holiday => (
        StatusTone.info,
        Icons.beach_access_rounded,
      ),
      AcademicEventType.registration => (
        StatusTone.primary,
        Icons.app_registration_rounded,
      ),
      AcademicEventType.other => (StatusTone.neutral, Icons.event_rounded),
    };

    return AppCard(
      onTap: onEdit,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs + 2,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: context.colorScheme.primary),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    StatusBadge(label: event.eventType.label, tone: tone),
                    Text(
                      dateRangeText,
                      style: AppTypography.tabular(textTheme.labelSmall),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(event.title, style: textTheme.titleSmall),
                if (event.notes.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    event.notes,
                    style: textTheme.bodySmall?.copyWith(
                      color: context.colorScheme.onSurfaceVariant,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: 'Hapus Agenda',
            icon: Icon(
              Icons.delete_outline_rounded,
              size: 19,
              color: semantic.danger,
            ),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}

class _CalendarScheduleTile extends StatelessWidget {
  const _CalendarScheduleTile({
    required this.schedule,
    required this.use24Hour,
    required this.onTap,
  });

  final ScheduleItem schedule;
  final bool use24Hour;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final courseColor = CourseColor.resolve(
      context,
      colorValue: schedule.courseColorValue,
      code: schedule.courseCode,
    );

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Row(
        children: [
          CourseIconBadge(
            courseCode: schedule.courseCode,
            colorValue: schedule.courseColorValue,
            iconKey: schedule.courseIconKey,
            size: 38,
            iconSize: 18,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: courseColor.container,
                        borderRadius: AppRadius.circularPill,
                      ),
                      child: Text(
                        schedule.courseCode,
                        style: textTheme.labelSmall?.copyWith(
                          color: courseColor.onContainer,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      schedule.sessionType.label,
                      style: textTheme.labelSmall?.copyWith(
                        color: context.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  schedule.courseName,
                  style: textTheme.titleSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${schedule.formattedTimeRange(use24Hour: use24Hour)} • ${schedule.room.isEmpty ? 'Ruang Kelas' : schedule.room}',
                  style: AppTypography.tabular(
                    textTheme.bodySmall?.copyWith(
                      color: context.colorScheme.onSurfaceVariant,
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
            color: context.colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}

class _CalendarTaskTile extends StatelessWidget {
  const _CalendarTaskTile({
    required this.task,
    required this.use24Hour,
    required this.onTap,
  });

  final AssignmentItem task;
  final bool use24Hour;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final semantic = context.semanticColors;
    final colorScheme = context.colorScheme;
    final accentColor = TaskCategoryVisuals.resolveAssignmentAccent(
      context,
      task,
    ).accent;
    final isDone = task.isCompleted;
    final dueTime = task.dueDate != null
        ? DateFormatter.timeOnly(task.dueDate!, use24Hour: use24Hour)
        : 'Tanpa jam';

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 44,
            decoration: BoxDecoration(
              color: isDone ? semantic.success : accentColor,
              borderRadius: AppRadius.circularPill,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  style: textTheme.titleSmall?.copyWith(
                    decoration: isDone ? TextDecoration.lineThrough : null,
                    color: isDone ? colorScheme.onSurfaceVariant : null,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${task.isPersonal ? 'Tugas Pribadi' : task.courseName} • $dueTime',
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
          StatusBadge(
            label: isDone ? 'Selesai' : task.priority.label,
            tone: isDone
                ? StatusTone.success
                : switch (task.priority) {
                    AssignmentPriority.high => StatusTone.danger,
                    AssignmentPriority.medium => StatusTone.warning,
                    AssignmentPriority.low => StatusTone.neutral,
                  },
          ),
        ],
      ),
    );
  }
}
