import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_course_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../courses/data/models/course_item.dart';
import '../../data/models/task_category_item.dart';
import 'task_category_visuals.dart';

/// Dropdown pemilihan mata kuliah berwarna + opsi Pribadi pada Form Tugas.
class TaskCourseDropdownField extends StatelessWidget {
  const TaskCourseDropdownField({
    required this.courses,
    required this.selectedCourseId,
    required this.onChanged,
    super.key,
  });

  final List<CourseItem> courses;
  final String? selectedCourseId;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    return DropdownButtonFormField<String?>(
      initialValue: selectedCourseId,
      isExpanded: true,
      decoration: const InputDecoration(
        hintText: 'Pilih mata kuliah atau tugas pribadi',
      ),
      items: [
        DropdownMenuItem<String?>(
          value: null,
          child: Row(
            children: [
              Icon(
                Icons.person_outline_rounded,
                size: 18,
                color: colorScheme.secondary,
              ),
              const SizedBox(width: AppSpacing.xs),
              const Expanded(
                child: Text(
                  'Pribadi / Tanpa Mata Kuliah',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        ...courses.map((course) {
          final token = CourseColor.resolve(
            context,
            colorValue: course.colorValue,
            code: course.code,
          );
          return DropdownMenuItem<String?>(
            value: course.id,
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: token.accent,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    '${course.code} — ${course.name}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          );
        }),
      ],
      onChanged: onChanged,
    );
  }
}

/// Kartu pemilih kategori pada Form Tugas.
class TaskCategorySelectorTile extends StatelessWidget {
  const TaskCategorySelectorTile({
    required this.category,
    required this.onTap,
    super.key,
  });

  final TaskCategoryItem? category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;
    final cat = category;

    if (cat == null) {
      return AppCard(
        padding: EdgeInsets.zero,
        child: ListTile(
          dense: true,
          leading: Icon(
            Icons.label_outline_rounded,
            size: 20,
            color: colorScheme.onSurfaceVariant,
          ),
          title: Text(
            'Tanpa kategori',
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          trailing: Icon(
            Icons.chevron_right_rounded,
            color: colorScheme.onSurfaceVariant,
          ),
          onTap: onTap,
        ),
      );
    }

    final token = TaskCategoryVisuals.resolveCategoryColor(
      context,
      colorValue: cat.colorValue,
      name: cat.name,
    );

    return AppCard(
      padding: EdgeInsets.zero,
      child: ListTile(
        dense: true,
        leading: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: token.container,
            borderRadius: AppRadius.circularXs,
          ),
          child: Icon(
            TaskCategoryVisuals.iconFor(cat.iconKey),
            size: 18,
            color: token.onContainer,
          ),
        ),
        title: Text(cat.name, style: textTheme.bodyMedium),
        trailing: Icon(
          Icons.chevron_right_rounded,
          color: colorScheme.onSurfaceVariant,
        ),
        onTap: onTap,
      ),
    );
  }
}

/// Baris pemilih tanggal & jam (responsif terhadap skala teks ≥ 1.5).
class TaskDueDateTimeRow extends StatelessWidget {
  const TaskDueDateTimeRow({
    required this.dueDate,
    required this.use24Hour,
    required this.onPickDate,
    required this.onPickTime,
    super.key,
  });

  final DateTime? dueDate;
  final bool use24Hour;
  final VoidCallback onPickDate;
  final VoidCallback onPickTime;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;

    final dateCard = AppCard(
      padding: EdgeInsets.zero,
      child: ListTile(
        dense: true,
        leading: Icon(
          Icons.calendar_today_outlined,
          size: 20,
          color: colorScheme.primary,
        ),
        title: Text('Tanggal', style: textTheme.bodySmall),
        subtitle: Text(
          dueDate != null ? DateFormatter.shortDate(dueDate!) : 'Tanpa tenggat',
          style: AppTypography.tabular(
            textTheme.labelMedium?.copyWith(color: colorScheme.onSurface),
          ),
        ),
        onTap: onPickDate,
      ),
    );
    final timeCard = AppCard(
      padding: EdgeInsets.zero,
      child: ListTile(
        dense: true,
        leading: Icon(
          Icons.access_time_rounded,
          size: 20,
          color: colorScheme.primary,
        ),
        title: Text('Jam', style: textTheme.bodySmall),
        subtitle: Text(
          dueDate != null
              ? DateFormatter.timeOnly(dueDate!, use24Hour: use24Hour)
              : '-',
          style: AppTypography.tabular(
            textTheme.labelMedium?.copyWith(color: colorScheme.onSurface),
          ),
        ),
        onTap: onPickTime,
      ),
    );

    if (MediaQuery.textScalerOf(context).scale(1.0) >= 1.5) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          dateCard,
          const SizedBox(height: AppSpacing.xs),
          timeCard,
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: dateCard),
        const SizedBox(width: AppSpacing.xs),
        Expanded(child: timeCard),
      ],
    );
  }
}
