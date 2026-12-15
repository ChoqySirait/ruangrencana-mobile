import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:ruangrencana/app/router/app_router.dart';
import 'package:ruangrencana/app/theme/app_radius.dart';
import 'package:ruangrencana/app/theme/app_spacing.dart';
import 'package:ruangrencana/app/theme/app_text_styles.dart';
import 'package:ruangrencana/app/theme/app_theme_extensions.dart';
import 'package:ruangrencana/core/utils/date_formatter.dart';
import 'package:ruangrencana/core/widgets/app_bottom_sheet.dart';
import 'package:ruangrencana/core/widgets/app_card.dart';
import 'package:ruangrencana/core/widgets/app_snackbar.dart';
import 'package:ruangrencana/core/widgets/empty_state.dart';
import 'package:ruangrencana/core/widgets/motion/fade_slide_in.dart';
import 'package:ruangrencana/core/widgets/section_header.dart';
import 'package:ruangrencana/core/widgets/status_badge.dart';
import 'package:ruangrencana/features/academic/terms/data/models/academic_term_item.dart';
import 'package:ruangrencana/features/academic/terms/presentation/view_models/semester_view_model.dart';

/// Layar untuk mengelola dan beralih antar semester akademik.
class SemesterListView extends StatelessWidget {
  const SemesterListView({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SemesterViewModel>();
    final active = vm.activeSemester;
    final historical = vm.historicalSemesters;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Semester')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.pushNamed(AppRoutes.addSemester),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Semester'),
      ),
      body: vm.isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () async => vm.refresh(),
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.pageHorizontal,
                  vertical: AppSpacing.md,
                ),
                children: [
                  if (vm.errorMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      margin: const EdgeInsets.only(bottom: AppSpacing.md),
                      decoration: BoxDecoration(
                        color: semantic.dangerContainer,
                        borderRadius: AppRadius.circularSm,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.error_outline_rounded,
                            color: semantic.onDangerContainer,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              vm.errorMessage!,
                              style: textTheme.bodySmall?.copyWith(
                                color: semantic.onDangerContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // Seksi Semester Aktif
                  const SectionHeader(title: 'Semester Aktif'),
                  const SizedBox(height: AppSpacing.xs),
                  if (active == null)
                    EmptyState(
                      compact: true,
                      icon: Icons.calendar_today_outlined,
                      title: 'Belum ada semester aktif',
                      description: 'Buat semester baru atau aktifkan salah satu semester di bawah.',
                      actionLabel: 'Tambah Semester',
                      actionIcon: Icons.add_rounded,
                      onAction: () => context.pushNamed(AppRoutes.addSemester),
                    )
                  else
                    FadeSlideIn(
                      staggerIndex: 0,
                      child: _SemesterCard(
                        term: active,
                        isActive: true,
                        onEdit: () => context.pushNamed(
                          AppRoutes.editSemester,
                          pathParameters: {'termId': active.id.toString()},
                        ),
                      ),
                    ),

                  const SizedBox(height: AppSpacing.lg),

                  // Seksi Riwayat Semester
                  const SectionHeader(title: 'Riwayat Semester'),
                  const SizedBox(height: AppSpacing.xs),
                  if (historical.isEmpty)
                    const EmptyState(
                      compact: true,
                      icon: Icons.history_rounded,
                      title: 'Belum ada riwayat semester',
                      description: 'Semester lampau atau semester lain yang Anda buat akan muncul di sini.',
                    )
                  else
                    ...historical.indexed.map(
                      (entry) => Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: FadeSlideIn(
                          staggerIndex: entry.$1 + 1,
                          child: _SemesterCard(
                            term: entry.$2,
                            isActive: false,
                            onActivate: () async {
                              final term = entry.$2;
                              final confirm = await showConfirmSheet(
                                context: context,
                                title: 'Ganti Semester Aktif?',
                                message:
                                    'Apakah Anda yakin ingin beralih ke ${term.fullLabel}? '
                                    'Jadwal dan mata kuliah aktif akan disesuaikan dengan semester ini.',
                                confirmLabel: 'Aktifkan',
                                isDestructive: false,
                                icon: Icons.swap_horiz_rounded,
                              );

                              if (confirm && context.mounted) {
                                final success = await vm.setActiveSemester(
                                  term.id,
                                );
                                if (context.mounted && success) {
                                  AppSnackbar.show(
                                    context,
                                    '${term.fullLabel} sekarang menjadi semester aktif.',
                                  );
                                }
                              }
                            },
                            onEdit: () => context.pushNamed(
                              AppRoutes.editSemester,
                              pathParameters: {
                                'termId': entry.$2.id.toString(),
                              },
                            ),
                            onDelete: () async {
                              final term = entry.$2;
                              final confirm = await showConfirmSheet(
                                context: context,
                                title: 'Hapus Semester?',
                                message:
                                    'Apakah Anda yakin ingin menghapus ${term.fullLabel}? '
                                    'Semester yang masih memiliki mata kuliah tidak dapat dihapus.',
                                confirmLabel: 'Hapus Semester',
                              );

                              if (confirm && context.mounted) {
                                final success = await vm.deleteSemester(
                                  term.id,
                                );
                                if (context.mounted) {
                                  if (success) {
                                    AppSnackbar.show(
                                      context,
                                      'Semester "${term.fullLabel}" berhasil dihapus.',
                                    );
                                  } else if (vm.errorMessage != null) {
                                    AppSnackbar.show(
                                      context,
                                      vm.errorMessage!,
                                      isError: true,
                                    );
                                  }
                                }
                              }
                            },
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 88),
                ],
              ),
            ),
    );
  }
}

class _SemesterCard extends StatelessWidget {
  const _SemesterCard({
    required this.term,
    required this.isActive,
    this.onActivate,
    this.onEdit,
    this.onDelete,
  });

  final AcademicTermItem term;
  final bool isActive;
  final VoidCallback? onActivate;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final dateRangeStr = (term.startDate != null && term.endDate != null)
        ? '${DateFormatter.shortDate(term.startDate!)} - ${DateFormatter.shortDate(term.endDate!)}'
        : 'Rentang tanggal belum ditentukan';

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xxs,
                  children: [
                    StatusBadge(
                      label: term.shortLabel,
                      tone: isActive ? StatusTone.primary : StatusTone.neutral,
                    ),
                    StatusBadge(
                      label: isActive ? 'Aktif' : 'Riwayat',
                      tone: isActive ? StatusTone.success : StatusTone.neutral,
                    ),
                  ],
                ),
              ),
              if (onEdit != null)
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  tooltip: 'Edit Semester',
                  onPressed: onEdit,
                ),
              if (!isActive && onDelete != null)
                IconButton(
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: semantic.danger,
                  ),
                  tooltip: 'Hapus Semester',
                  onPressed: onDelete,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(term.fullLabel, style: textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xxs),
          Text(dateRangeStr, style: AppTypography.tabular(textTheme.bodySmall)),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                '${term.courseCount} mata kuliah • ${term.totalCredits} SKS',
                style: AppTypography.tabular(
                  textTheme.labelMedium?.copyWith(color: colorScheme.primary),
                ),
              ),
              if (!isActive && onActivate != null)
                OutlinedButton.icon(
                  onPressed: onActivate,
                  icon: const Icon(
                    Icons.check_circle_outline_rounded,
                    size: 16,
                  ),
                  label: const Text('Jadikan Aktif'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
