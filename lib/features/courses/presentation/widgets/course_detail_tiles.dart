import 'package:material_ui/material_ui.dart';
import 'package:ruangrencana/app/theme/app_spacing.dart';
import 'package:ruangrencana/app/theme/app_text_styles.dart';
import 'package:ruangrencana/app/theme/app_theme_extensions.dart';
import 'package:ruangrencana/core/utils/date_formatter.dart';
import 'package:ruangrencana/core/widgets/status_badge.dart';
import 'package:ruangrencana/features/courses/data/models/course_item.dart';
import 'package:ruangrencana/features/schedule/data/models/schedule_item.dart';

/// Baris informasi ringkas ikon + teks pada header Detail Mata Kuliah.
class CourseInfoRow extends StatelessWidget {
  const CourseInfoRow({required this.icon, required this.text, super.key});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;

    return Row(
      children: [
        Icon(icon, size: 16, color: colorScheme.onSurfaceVariant),
        const SizedBox(width: AppSpacing.xs),
        Expanded(child: Text(text, style: textTheme.bodyMedium)),
      ],
    );
  }
}

/// Tile satu sesi jadwal mingguan pada halaman Detail Mata Kuliah.
class CourseScheduleTile extends StatelessWidget {
  const CourseScheduleTile({
    required this.schedule,
    required this.onEdit,
    required this.onDelete,
    this.use24HourFormat = true,
    this.isConflicting = false,
    super.key,
  });

  final ScheduleItem schedule;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final bool use24HourFormat;
  final bool isConflicting;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final timeRange = schedule.formattedTimeRange(use24Hour: use24HourFormat);

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: isConflicting
            ? semantic.warningContainer
            : colorScheme.primaryContainer,
        child: Icon(
          isConflicting
              ? Icons.warning_amber_rounded
              : Icons.access_time_rounded,
          color: isConflicting
              ? semantic.onWarningContainer
              : colorScheme.onPrimaryContainer,
        ),
      ),
      title: Wrap(
        spacing: AppSpacing.xs,
        runSpacing: 2,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            '${DateFormatter.fullDayName(schedule.dayOfWeek)}, $timeRange',
            style: AppTypography.tabular(textTheme.titleSmall),
          ),
          if (isConflicting)
            const StatusBadge(label: 'Bentrok', tone: StatusTone.warning),
        ],
      ),
      subtitle: Text(
        '${schedule.room.isNotEmpty ? schedule.room : 'Ruang Kelas'} • ${schedule.sessionType.label}',
        style: textTheme.bodySmall,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.edit_outlined, size: 20),
            tooltip: 'Edit Jadwal',
            onPressed: onEdit,
          ),
          IconButton(
            icon: Icon(
              Icons.delete_outline_rounded,
              size: 20,
              color: semantic.danger,
            ),
            tooltip: 'Hapus Jadwal',
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}

/// Tile komponen penilaian beserta skor dan menu aksi pada Detail Mata Kuliah.
class CourseAssessmentComponentTile extends StatelessWidget {
  const CourseAssessmentComponentTile({
    required this.component,
    required this.onSetScore,
    required this.onEditComponent,
    required this.onDeleteComponent,
    required this.onDeleteScore,
    super.key,
  });

  final CourseAssessmentComponent component;
  final VoidCallback onSetScore;
  final VoidCallback onEditComponent;
  final VoidCallback onDeleteComponent;
  final VoidCallback onDeleteScore;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    return ListTile(
      title: Row(
        children: [
          Expanded(child: Text(component.name, style: textTheme.titleSmall)),
          if (component.hasScore)
            Text(
              component.score!.toStringAsFixed(1),
              style: AppTypography.tabular(
                textTheme.titleMedium?.copyWith(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Bobot ${component.weightPercent.toStringAsFixed(0)}% • '
            '${component.isMandatory ? 'Wajib' : 'Opsional'}'
            '${component.hasScore ? ' • Kontribusi: ${(component.score! * component.weightPercent / 100.0).toStringAsFixed(1)}' : ''}',
            style: AppTypography.tabular(textTheme.bodySmall),
          ),
          if (component.notes.isNotEmpty)
            Text(
              'Catatan: ${component.notes}',
              style: textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic),
            ),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (component.hasScore)
            IconButton(
              icon: const Icon(Icons.edit_note_rounded, size: 22),
              tooltip: 'Ubah Nilai',
              onPressed: onSetScore,
            )
          else
            OutlinedButton(
              onPressed: onSetScore,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xxs,
                ),
                minimumSize: const Size(48, 36),
              ),
              child: Text('Beri Nilai', style: textTheme.labelSmall),
            ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, size: 20),
            tooltip: 'Opsi komponen',
            onSelected: (val) {
              switch (val) {
                case 'edit_score':
                  onSetScore();
                  break;
                case 'delete_score':
                  onDeleteScore();
                  break;
                case 'edit_comp':
                  onEditComponent();
                  break;
                case 'delete_comp':
                  onDeleteComponent();
                  break;
              }
            },
            itemBuilder: (ctx) => [
              if (component.hasScore) ...[
                const PopupMenuItem(
                  value: 'edit_score',
                  child: Row(
                    children: [
                      Icon(Icons.edit_outlined, size: 18),
                      SizedBox(width: 8),
                      Text('Ubah Nilai'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'delete_score',
                  child: Row(
                    children: [
                      Icon(
                        Icons.remove_circle_outline,
                        size: 18,
                        color: semantic.danger,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Hapus Nilai',
                        style: TextStyle(color: semantic.danger),
                      ),
                    ],
                  ),
                ),
                const PopupMenuDivider(),
              ],
              const PopupMenuItem(
                value: 'edit_comp',
                child: Row(
                  children: [
                    Icon(Icons.tune_rounded, size: 18),
                    SizedBox(width: 8),
                    Text('Edit Komponen'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'delete_comp',
                child: Row(
                  children: [
                    Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: semantic.danger,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Hapus Komponen',
                      style: TextStyle(color: semantic.danger),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
