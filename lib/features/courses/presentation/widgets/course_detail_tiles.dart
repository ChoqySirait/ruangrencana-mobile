import 'package:material_ui/material_ui.dart';
import 'package:ruangrencana/app/theme/app_colors.dart';
import 'package:ruangrencana/app/theme/app_spacing.dart';
import 'package:ruangrencana/app/theme/app_text_styles.dart';
import 'package:ruangrencana/core/utils/date_formatter.dart';
import 'package:ruangrencana/features/courses/data/models/course_item.dart';
import 'package:ruangrencana/features/schedule/data/models/schedule_item.dart';

/// Baris informasi ringkas ikon + teks pada header Detail Mata Kuliah.
class CourseInfoRow extends StatelessWidget {
  const CourseInfoRow({required this.icon, required this.text, super.key});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.textSecondary),
        const SizedBox(width: AppSpacing.xs),
        Expanded(child: Text(text, style: AppTextStyles.bodyMedium)),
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
    super.key,
  });

  final ScheduleItem schedule;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const CircleAvatar(
        backgroundColor: AppColors.primarySoft,
        child: Icon(Icons.access_time_rounded, color: AppColors.primaryNavy),
      ),
      title: Text(
        '${DateFormatter.fullDayName(schedule.dayOfWeek)}, ${schedule.timeRange}',
        style: AppTextStyles.titleSmall,
      ),
      subtitle: Text(
        '${schedule.room.isNotEmpty ? schedule.room : 'Ruang Kelas'} • ${schedule.sessionType.label}',
        style: AppTextStyles.bodySmall,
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
            icon: const Icon(
              Icons.delete_outline,
              size: 20,
              color: AppColors.error,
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
    return ListTile(
      title: Row(
        children: [
          Expanded(
            child: Text(component.name, style: AppTextStyles.titleSmall),
          ),
          if (component.hasScore)
            Text(
              component.score!.toStringAsFixed(1),
              style: AppTextStyles.titleMedium.copyWith(
                color: AppColors.primaryNavy,
                fontWeight: FontWeight.bold,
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
            style: AppTextStyles.bodySmall,
          ),
          if (component.notes.isNotEmpty)
            Text(
              'Catatan: ${component.notes}',
              style: AppTextStyles.bodySmall.copyWith(
                fontStyle: FontStyle.italic,
                color: AppColors.textSecondary,
              ),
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
                  horizontal: 10,
                  vertical: 4,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('Beri Nilai', style: TextStyle(fontSize: 12)),
            ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, size: 20),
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
                const PopupMenuItem(
                  value: 'delete_score',
                  child: Row(
                    children: [
                      Icon(
                        Icons.remove_circle_outline,
                        size: 18,
                        color: AppColors.error,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Hapus Nilai',
                        style: TextStyle(color: AppColors.error),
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
              const PopupMenuItem(
                value: 'delete_comp',
                child: Row(
                  children: [
                    Icon(
                      Icons.delete_outline,
                      size: 18,
                      color: AppColors.error,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Hapus Komponen',
                      style: TextStyle(color: AppColors.error),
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
