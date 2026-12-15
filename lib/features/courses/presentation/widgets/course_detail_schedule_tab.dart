import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/utils/entity_id.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../../../core/widgets/motion/fade_slide_in.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../schedule/data/models/schedule_item.dart';
import '../../../settings/presentation/view_models/settings_view_model.dart';
import '../../data/models/course_item.dart';
import '../view_models/course_detail_view_model.dart';
import 'course_detail_tiles.dart';
import 'course_schedule_sheet.dart';

/// Tab Jadwal pada Detail Mata Kuliah:
/// daftar sesi mingguan, tambah/ubah lewat bottom sheet dengan deteksi bentrok,
/// serta hapus sesi optimistic dengan Urungkan.
class CourseDetailScheduleTab extends StatelessWidget {
  const CourseDetailScheduleTab({super.key});

  Future<void> _openEditor(
    BuildContext context,
    CourseDetailViewModel vm, {
    ScheduleItem? existing,
  }) async {
    final use24Hour = context
        .read<SettingsViewModel>()
        .settings
        .use24HourFormat;
    final excludeId = EntityId.parseInt(existing?.id);

    final draft = await showCourseScheduleEditorSheet(
      context: context,
      use24HourFormat: use24Hour,
      initialDraft: existing == null
          ? null
          : CourseScheduleDraft(
              existingScheduleId: excludeId,
              weekday: existing.dayOfWeek,
              startTime: existing.startTime,
              endTime: existing.endTime,
              room: existing.room,
              sessionType: existing.sessionType,
            ),
      onCheckConflicts:
          ({
            required int weekday,
            required String startTime,
            required String endTime,
          }) async {
            final found = await vm.checkScheduleConflict(
              weekday: weekday,
              startTime: startTime,
              endTime: endTime,
              excludeScheduleId: excludeId,
            );
            return found
                .map(
                  (c) =>
                      '${c.courseCode} — ${c.courseName} (${c.formattedTimeRange(use24Hour: use24Hour)})',
                )
                .toList(growable: false);
          },
    );

    if (draft == null || !context.mounted) return;

    final bool ok;
    if (existing == null) {
      ok = await vm.addSchedule(
        weekday: draft.weekday,
        startTime: draft.startTime,
        endTime: draft.endTime,
        classroom: draft.room,
        sessionType: draft.sessionType,
      );
    } else if (excludeId != null) {
      ok = await vm.updateSchedule(
        scheduleId: excludeId,
        weekday: draft.weekday,
        startTime: draft.startTime,
        endTime: draft.endTime,
        classroom: draft.room,
        sessionType: draft.sessionType,
      );
    } else {
      ok = false;
    }

    if (!context.mounted) return;
    if (ok) {
      AppSnackbar.show(
        context,
        existing == null
            ? 'Sesi jadwal berhasil ditambahkan.'
            : 'Sesi jadwal berhasil diperbarui.',
      );
    } else if (vm.errorMessage != null) {
      AppSnackbar.show(context, vm.errorMessage!, isError: true);
    }
  }

  Future<void> _deleteSchedule(
    BuildContext context,
    CourseDetailViewModel vm,
    ScheduleItem schedule,
  ) async {
    final sId = EntityId.parseInt(schedule.id);
    if (sId == null) return;
    AppHaptics.selection();
    final ok = await vm.deleteSchedule(sId);
    if (!context.mounted) return;
    if (ok) {
      AppSnackbar.show(
        context,
        'Sesi jadwal dihapus.',
        undoLabel: 'Urungkan',
        onUndo: () => vm.restoreSchedule(schedule),
      );
    } else if (vm.errorMessage != null) {
      AppSnackbar.show(context, vm.errorMessage!, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CourseDetailViewModel>();
    final use24Hour = context.select<SettingsViewModel, bool>(
      (s) => s.settings.use24HourFormat,
    );
    final schedules = vm.schedules;
    final conflictingIds = vm.conflictingScheduleIds;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageHorizontal,
        AppSpacing.md,
        AppSpacing.pageHorizontal,
        AppSpacing.xxl,
      ),
      children: [
        SectionHeader(
          title: 'Sesi Mingguan (${schedules.length})',
          actionLabel: 'Tambah Sesi',
          onActionTap: () => _openEditor(context, vm),
        ),
        const SizedBox(height: AppSpacing.xs),
        if (schedules.isEmpty)
          EmptyState(
            icon: Icons.schedule_rounded,
            title: 'Belum ada jadwal kuliah',
            description: 'Tambahkan hari, jam, ruang, dan jenis sesi agar muncul di halaman Jadwal & Kalender.',
            actionLabel: 'Tambah Sesi Jadwal',
            actionIcon: Icons.add_rounded,
            onAction: () => _openEditor(context, vm),
          )
        else
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
            child: Column(
              children: schedules.indexed.map((entry) {
                final idx = entry.$1;
                final schedule = entry.$2;
                return Column(
                  children: [
                    if (idx > 0) const Divider(height: 1),
                    FadeSlideIn(
                      staggerIndex: idx,
                      child: CourseScheduleTile(
                        schedule: schedule,
                        use24HourFormat: use24Hour,
                        isConflicting: conflictingIds.contains(schedule.id),
                        onEdit: () =>
                            _openEditor(context, vm, existing: schedule),
                        onDelete: () => _deleteSchedule(context, vm, schedule),
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
      ],
    );
  }
}
