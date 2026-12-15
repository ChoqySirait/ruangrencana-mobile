import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_course_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/color_swatch_picker.dart';
import '../../../../core/widgets/course_visuals.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../data/models/course_item.dart';
import '../view_models/course_form_view_model.dart';

/// Kartu pratinjau identitas warna & ikon pada Form Mata Kuliah.
class CourseFormPreviewCard extends StatelessWidget {
  const CourseFormPreviewCard({
    required this.code,
    required this.name,
    required this.credits,
    required this.iconKey,
    required this.token,
    super.key,
  });

  final String code;
  final String name;
  final int credits;
  final String? iconKey;
  final CourseColorToken token;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;
    return AppCard(
      variant: AppCardVariant.tonal,
      backgroundColor: token.container,
      borderColor: token.accent.withValues(alpha: 0.4),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: token.accent,
              borderRadius: AppRadius.circularSm,
            ),
            child: Icon(
              CourseVisuals.iconFor(iconKey),
              color: context.isDarkMode
                  ? colorScheme.surface
                  : colorScheme.surfaceContainerLowest,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$code • $credits SKS',
                  style: AppTypography.tabular(
                    textTheme.labelMedium?.copyWith(
                      color: token.onContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  name,
                  style: textTheme.titleSmall?.copyWith(
                    color: token.onContainer,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Seksi pemilih warna, ikon akademik, dan daftar sesi jadwal mingguan
/// pada Form Mata Kuliah.
class CourseFormAppearanceAndScheduleSection extends StatelessWidget {
  const CourseFormAppearanceAndScheduleSection({
    required this.vm,
    required this.previewToken,
    required this.use24HourFormat,
    required this.onAddSchedule,
    required this.onEditSchedule,
    super.key,
  });

  final CourseFormViewModel vm;
  final CourseColorToken previewToken;
  final bool use24HourFormat;
  final VoidCallback onAddSchedule;
  final ValueChanged<int> onEditSchedule;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'Warna Identitas',
          actionLabel: vm.colorValue != null ? 'Otomatis' : null,
          onActionTap: vm.colorValue != null
              ? () {
                  AppHaptics.selection();
                  vm.setColorValue(null);
                }
              : null,
        ),
        const SizedBox(height: AppSpacing.xs),
        AppCard(
          child: ColorSwatchPicker<int>(
            options: CourseVisuals.colorSwatchOptions(context),
            selectedValue: previewToken.storageValue,
            onSelected: vm.setColorValue,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        const SectionHeader(title: 'Ikon Mata Kuliah'),
        const SizedBox(height: AppSpacing.xs),
        AppCard(
          child: CourseIconPicker(
            selectedIconKey: vm.iconKey,
            previewColorToken: previewToken,
            onSelected: vm.setIconKey,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        SectionHeader(
          title: 'Jadwal Mingguan',
          actionLabel: 'Tambah Sesi',
          onActionTap: onAddSchedule,
        ),
        const SizedBox(height: AppSpacing.xs),
        if (vm.scheduleDrafts.isEmpty)
          AppCard(
            variant: AppCardVariant.tonal,
            child: Row(
              children: [
                Icon(
                  Icons.schedule_rounded,
                  color: colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Belum ada sesi jadwal. Tambahkan satu atau beberapa hari perkuliahan/praktikum.',
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          ...vm.scheduleDrafts.indexed.map((entry) {
            final idx = entry.$1;
            final draft = entry.$2;
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: _ScheduleDraftTile(
                draft: draft,
                use24HourFormat: use24HourFormat,
                isConflicting: vm.isDraftConflicting(idx),
                onEdit: () => onEditSchedule(idx),
                onRemove: () {
                  AppHaptics.selection();
                  vm.removeScheduleDraft(idx);
                },
              ),
            );
          }),
      ],
    );
  }
}

class _ScheduleDraftTile extends StatelessWidget {
  const _ScheduleDraftTile({
    required this.draft,
    required this.use24HourFormat,
    required this.isConflicting,
    required this.onEdit,
    required this.onRemove,
  });

  final CourseScheduleDraft draft;
  final bool use24HourFormat;
  final bool isConflicting;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final timeRange =
        '${DateFormatter.formatTimeString(draft.startTime, use24Hour: use24HourFormat)} – ${DateFormatter.formatTimeString(draft.endTime, use24Hour: use24HourFormat)}';

    return AppCard(
      onTap: onEdit,
      borderColor: isConflicting ? semantic.warning : null,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${DateFormatter.fullDayName(draft.weekday)}, $timeRange',
                      style: AppTypography.tabular(textTheme.titleSmall),
                    ),
                    StatusBadge(
                      label: draft.sessionType.label,
                      tone: StatusTone.neutral,
                    ),
                    if (isConflicting)
                      const StatusBadge(
                        label: 'Bentrok',
                        tone: StatusTone.warning,
                        icon: Icons.warning_amber_rounded,
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  draft.room.trim().isEmpty ? 'Ruang Kelas' : draft.room.trim(),
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Ubah Sesi',
            icon: const Icon(Icons.edit_outlined, size: 20),
            onPressed: onEdit,
          ),
          IconButton(
            tooltip: 'Hapus Sesi',
            icon: Icon(
              Icons.delete_outline_rounded,
              size: 20,
              color: semantic.danger,
            ),
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }
}
