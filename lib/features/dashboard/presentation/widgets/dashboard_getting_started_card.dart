import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/status_badge.dart';

/// Kartu panduan 1-2-3 "Mulai susun semestermu" di Beranda untuk pengguna baru.
///
/// Langkah yang sudah selesai otomatis tercentang dan kartu menghilang otomatis
/// setelah pengguna melengkapi ketiga langkah dasar.
class DashboardGettingStartedCard extends StatelessWidget {
  const DashboardGettingStartedCard({
    required this.hasCourses,
    required this.hasSchedules,
    required this.hasAssignments,
    super.key,
  });

  final bool hasCourses;
  final bool hasSchedules;
  final bool hasAssignments;

  int get _completedCount =>
      (hasCourses ? 1 : 0) + (hasSchedules ? 1 : 0) + (hasAssignments ? 1 : 0);

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;

    return AppCard(
      variant: AppCardVariant.tonal,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Mulai susun semestermu',
                      style: textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Ikuti 3 langkah singkat ini biar jadwal dan progresmu langsung jalan.',
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              StatusBadge(
                label: '$_completedCount/3',
                tone: StatusTone.primary,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: AppRadius.circularPill,
            child: LinearProgressIndicator(
              value: _completedCount / 3,
              minHeight: 6,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          _ChecklistStepTile(
            stepNumber: 1,
            title: 'Tambah mata kuliah',
            subtitle: 'Masukkan kode, nama, dan SKS mata kuliah semester ini.',
            isDone: hasCourses,
            onTap: () => context.pushNamed(AppRoutes.addCourse),
          ),
          const SizedBox(height: AppSpacing.xs),
          _ChecklistStepTile(
            stepNumber: 2,
            title: 'Atur jadwal kelas',
            subtitle: hasCourses
                ? 'Buka daftar mata kuliah untuk menambahkan hari, jam, dan ruang.'
                : 'Tambahkan mata kuliah dulu, lalu atur jadwal kelasnya.',
            isDone: hasSchedules,
            onTap: () => context.pushNamed(
              hasCourses ? AppRoutes.courses : AppRoutes.addCourse,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          _ChecklistStepTile(
            stepNumber: 3,
            title: 'Catat tugas pertama',
            subtitle: 'Simpan tugas kuliah atau pengingat pribadi beserta tenggatnya.',
            isDone: hasAssignments,
            onTap: () => context.pushNamed(AppRoutes.addTask),
          ),
          if (!hasCourses) ...[
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => context.pushNamed(AppRoutes.addCourse),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Tambah mata kuliah pertama'),
                style: FilledButton.styleFrom(
                  backgroundColor: colorScheme.primary,
                  foregroundColor: colorScheme.onPrimary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ChecklistStepTile extends StatelessWidget {
  const _ChecklistStepTile({
    required this.stepNumber,
    required this.title,
    required this.subtitle,
    required this.isDone,
    required this.onTap,
  });

  final int stepNumber;
  final String title;
  final String subtitle;
  final bool isDone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    return AppCard(
      variant: AppCardVariant.filled,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: isDone
                  ? semantic.successContainer
                  : colorScheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: isDone
                  ? Icon(
                      Icons.check_rounded,
                      size: 18,
                      color: semantic.onSuccessContainer,
                    )
                  : Text(
                      '$stepNumber',
                      style: textTheme.labelLarge?.copyWith(
                        color: colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.titleSmall?.copyWith(
                    decoration: isDone ? TextDecoration.lineThrough : null,
                    color: isDone
                        ? colorScheme.onSurfaceVariant
                        : colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(subtitle, style: textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Icon(
            isDone ? Icons.check_circle_rounded : Icons.chevron_right_rounded,
            size: 20,
            color: isDone ? semantic.success : colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}
