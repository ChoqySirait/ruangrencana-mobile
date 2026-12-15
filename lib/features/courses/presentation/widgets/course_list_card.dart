import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_course_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/course_color_widgets.dart';
import '../../../../core/widgets/course_visuals.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../data/models/course_item.dart';

/// Kartu satu mata kuliah pada halaman Daftar Mata Kuliah:
/// warna & ikon identitas (`Hero` ke Detail), SKS, nilai sementara, jumlah tugas aktif,
/// jadwal ringkas, serta menu edit/arsip/hapus.
class CourseListCard extends StatelessWidget {
  const CourseListCard({
    required this.course,
    required this.activeTaskCount,
    required this.letterGrade,
    required this.onTap,
    required this.onEdit,
    required this.onArchive,
    required this.onUnarchive,
    required this.onDelete,
    super.key,
  });

  final CourseItem course;
  final int activeTaskCount;
  final String? letterGrade;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onArchive;
  final VoidCallback onUnarchive;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final calc = course.gradeCalculation;
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final isReducedMotion = context.motion.isReduced;
    final courseColor = CourseColor.resolve(
      context,
      colorValue: course.colorValue,
      code: course.code,
    );
    final score = calc.provisionalAverage;

    Widget codeChip = CourseChip(
      label: course.code,
      courseCode: course.code,
      colorValue: course.colorValue,
      icon: CourseVisuals.optionalIconFor(course.iconKey),
    );
    if (!isReducedMotion) {
      codeChip = Hero(
        tag: 'course-chip-${course.id}',
        child: Material(type: MaterialType.transparency, child: codeChip),
      );
    }

    return AppCard(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 4,
            height: 76,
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
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xxs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          codeChip,
                          StatusBadge(
                            label: '${course.sks} SKS',
                            tone: StatusTone.neutral,
                          ),
                          if (course.isArchived)
                            const StatusBadge(
                              label: 'Arsip',
                              tone: StatusTone.warning,
                            )
                          else if (score != null)
                            StatusBadge(
                              label: letterGrade != null
                                  ? '$letterGrade (${score.toStringAsFixed(1)})'
                                  : score.toStringAsFixed(1),
                              tone: calc.isFinalReady
                                  ? StatusTone.success
                                  : StatusTone.primary,
                            ),
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      tooltip: 'Opsi mata kuliah',
                      onSelected: (val) {
                        switch (val) {
                          case 'edit':
                            onEdit();
                          case 'archive':
                            onArchive();
                          case 'unarchive':
                            onUnarchive();
                          case 'delete':
                            onDelete();
                        }
                      },
                      itemBuilder: (ctx) => [
                        const PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit_outlined, size: 18),
                              SizedBox(width: 8),
                              Text('Edit'),
                            ],
                          ),
                        ),
                        if (!course.isArchived)
                          const PopupMenuItem(
                            value: 'archive',
                            child: Row(
                              children: [
                                Icon(Icons.archive_outlined, size: 18),
                                SizedBox(width: 8),
                                Text('Arsipkan'),
                              ],
                            ),
                          )
                        else
                          const PopupMenuItem(
                            value: 'unarchive',
                            child: Row(
                              children: [
                                Icon(Icons.unarchive_outlined, size: 18),
                                SizedBox(width: 8),
                                Text('Buka Arsip'),
                              ],
                            ),
                          ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(
                                Icons.delete_outline_rounded,
                                size: 18,
                                color: semantic.danger,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Hapus',
                                style: TextStyle(color: semantic.danger),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Text(
                  course.name,
                  style: textTheme.titleMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (course.lecturer.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    course.lecturer,
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.xxs,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.schedule_rounded,
                          size: 14,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            course.scheduleLabel,
                            style: AppTypography.tabular(textTheme.bodySmall),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.task_alt_rounded,
                          size: 14,
                          color: activeTaskCount > 0
                              ? colorScheme.primary
                              : colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          activeTaskCount > 0
                              ? '$activeTaskCount tugas aktif'
                              : 'Tidak ada tugas aktif',
                          style: textTheme.bodySmall?.copyWith(
                            color: activeTaskCount > 0
                                ? colorScheme.primary
                                : colorScheme.onSurfaceVariant,
                            fontWeight: activeTaskCount > 0
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
