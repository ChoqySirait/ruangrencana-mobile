import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:ruangrencana/app/router/app_router.dart';
import 'package:ruangrencana/app/theme/app_radius.dart';
import 'package:ruangrencana/app/theme/app_spacing.dart';
import 'package:ruangrencana/app/theme/app_text_styles.dart';
import 'package:ruangrencana/app/theme/app_theme_extensions.dart';
import 'package:ruangrencana/core/events/app_event_bus.dart';
import 'package:ruangrencana/core/widgets/app_bottom_sheet.dart';
import 'package:ruangrencana/core/widgets/app_card.dart';
import 'package:ruangrencana/core/widgets/app_snackbar.dart';
import 'package:ruangrencana/core/widgets/empty_state.dart';
import 'package:ruangrencana/core/widgets/motion/fade_slide_in.dart';
import 'package:ruangrencana/core/widgets/status_badge.dart';
import 'package:ruangrencana/features/academic/grades/data/repositories/academic_repository.dart';
import 'package:ruangrencana/features/academic/scales/data/models/grading_scale_item.dart';
import 'package:ruangrencana/features/academic/scales/presentation/view_models/grading_scales_view_model.dart';

/// Tampilan daftar profil skala konversi penilaian universitas.
class GradingScaleListView extends StatelessWidget {
  const GradingScaleListView({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<GradingScalesViewModel>(
      create: (context) => GradingScalesViewModel(
        repository: context.read<AcademicRepository>(),
        eventBus: context.read<AppEventBus>(),
      ),
      child: const _GradingScaleListBody(),
    );
  }
}

class _GradingScaleListBody extends StatelessWidget {
  const _GradingScaleListBody();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<GradingScalesViewModel>();
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Skala Penilaian Kampus')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await context.pushNamed(AppRoutes.addGradingScale);
          vm.loadScales();
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Skala'),
      ),
      body: RefreshIndicator(
        onRefresh: () async => vm.loadScales(),
        child: ListView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.pageHorizontal,
            vertical: AppSpacing.md,
          ),
          children: [
            // Banner penjelasan
            AppCard(
              variant: AppCardVariant.tonal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    color: colorScheme.primary,
                    size: 22,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sistem Konversi Nilai Kampus',
                          style: textTheme.labelLarge,
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          'Skala penilaian mengonversi nilai angka (0-100) menjadi huruf mutu dan bobot IPK. Setiap semester dapat menerapkan skala berbeda sesuai kebijakan universitas.',
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            if (vm.errorMessage != null) ...[
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                margin: const EdgeInsets.only(bottom: AppSpacing.md),
                decoration: BoxDecoration(
                  color: semantic.dangerContainer,
                  borderRadius: AppRadius.circularSm,
                ),
                child: Text(
                  vm.errorMessage!,
                  style: textTheme.bodySmall?.copyWith(
                    color: semantic.onDangerContainer,
                  ),
                ),
              ),
            ],

            if (vm.scales.isEmpty) ...[
              EmptyState(
                icon: Icons.tune_outlined,
                title: 'Belum ada skala nilai',
                description: 'Tambahkan skala konversi nilai sesuai aturan penilaian kampus Anda.',
                actionLabel: 'Tambah Skala',
                actionIcon: Icons.add_rounded,
                onAction: () async {
                  await context.pushNamed(AppRoutes.addGradingScale);
                  vm.loadScales();
                },
              ),
            ] else ...[
              for (var i = 0; i < vm.scales.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: FadeSlideIn(
                    staggerIndex: i,
                    child: _GradingScaleCard(
                      scale: vm.scales[i],
                      onSetDefault: () => vm.setDefaultScale(vm.scales[i].id),
                      onDelete: () => _confirmDelete(context, vm, vm.scales[i]),
                      onDuplicate: () =>
                          _promptDuplicate(context, vm, vm.scales[i]),
                      onEdit: () async {
                        await context.pushNamed(
                          AppRoutes.editGradingScale,
                          pathParameters: {
                            'scaleId': vm.scales[i].id.toString(),
                          },
                        );
                        vm.loadScales();
                      },
                    ),
                  ),
                ),
            ],
            const SizedBox(height: 88),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    GradingScalesViewModel vm,
    GradingScaleItem scale,
  ) async {
    if (scale.isDefault) {
      AppSnackbar.show(
        context,
        'Skala bawaan (default) tidak dapat dihapus.',
        isError: true,
      );
      return;
    }

    if (scale.usageCount > 0) {
      AppSnackbar.show(
        context,
        'Skala ini sedang digunakan oleh ${scale.usageCount} semester dan tidak dapat dihapus.',
        isError: true,
      );
      return;
    }

    final confirm = await showConfirmSheet(
      context: context,
      title: 'Hapus Skala Nilai',
      message: 'Hapus profil skala nilai "${scale.name}"?',
      confirmLabel: 'Hapus Skala',
    );

    if (confirm && context.mounted) {
      final success = await vm.deleteScale(scale.id);
      if (context.mounted && success) {
        AppSnackbar.show(context, 'Skala "${scale.name}" berhasil dihapus.');
      }
    }
  }

  Future<void> _promptDuplicate(
    BuildContext context,
    GradingScalesViewModel vm,
    GradingScaleItem scale,
  ) async {
    final controller = TextEditingController(text: '${scale.name} (Salinan)');
    try {
      await showAppBottomSheet<void>(
        context: context,
        title: 'Duplikasi Skala Nilai',
        subtitle: 'Buat salinan dari "${scale.name}" untuk disesuaikan.',
        builder: (sheetCtx) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: controller,
                autofocus: true,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Nama Skala Baru',
                  hintText: 'Contoh: Standar 4.00 Revisi 2026',
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(sheetCtx),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: FilledButton(
                      onPressed: () async {
                        final name = controller.text.trim();
                        if (name.isEmpty) return;
                        Navigator.pop(sheetCtx);
                        final newId = await vm.duplicateScale(
                          sourceId: scale.id,
                          newName: name,
                        );
                        if (context.mounted && newId != null) {
                          AppSnackbar.show(
                            context,
                            'Skala berhasil diduplikasi.',
                          );
                        }
                      },
                      child: const Text('Duplikasi'),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      );
    } finally {
      controller.dispose();
    }
  }
}

class _GradingScaleCard extends StatelessWidget {
  const _GradingScaleCard({
    required this.scale,
    required this.onSetDefault,
    required this.onDelete,
    required this.onDuplicate,
    required this.onEdit,
  });

  final GradingScaleItem scale;
  final VoidCallback onSetDefault;
  final VoidCallback onDelete;
  final VoidCallback onDuplicate;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final isValid = scale.isValid;
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xxs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(scale.name, style: textTheme.titleMedium),
                        if (scale.isDefault)
                          const StatusBadge(
                            label: 'Bawaan',
                            tone: StatusTone.primary,
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: 2,
                      children: [
                        Text(
                          '${scale.ranges.length} rentang nilai',
                          style: textTheme.bodySmall,
                        ),
                        Text('•', style: textTheme.bodySmall),
                        Text(
                          scale.usageCount > 0
                              ? 'Digunakan di ${scale.usageCount} semester'
                              : 'Belum digunakan semester manapun',
                          style: textTheme.bodySmall?.copyWith(
                            color: scale.usageCount > 0
                                ? semantic.success
                                : colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Opsi skala',
                onSelected: (val) {
                  switch (val) {
                    case 'edit':
                      onEdit();
                      break;
                    case 'set_default':
                      onSetDefault();
                      break;
                    case 'duplicate':
                      onDuplicate();
                      break;
                    case 'delete':
                      onDelete();
                      break;
                  }
                },
                itemBuilder: (ctx) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined, size: 20),
                        SizedBox(width: AppSpacing.xs),
                        Text('Edit Skala'),
                      ],
                    ),
                  ),
                  if (!scale.isDefault)
                    const PopupMenuItem(
                      value: 'set_default',
                      child: Row(
                        children: [
                          Icon(Icons.star_outline_rounded, size: 20),
                          SizedBox(width: AppSpacing.xs),
                          Text('Jadikan Bawaan'),
                        ],
                      ),
                    ),
                  const PopupMenuItem(
                    value: 'duplicate',
                    child: Row(
                      children: [
                        Icon(Icons.copy_outlined, size: 20),
                        SizedBox(width: AppSpacing.xs),
                        Text('Duplikasi'),
                      ],
                    ),
                  ),
                  if (!scale.isDefault && scale.usageCount == 0)
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(
                            Icons.delete_outline_rounded,
                            color: semantic.danger,
                            size: 20,
                          ),
                          const SizedBox(width: AppSpacing.xs),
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
          const SizedBox(height: AppSpacing.sm),

          // Indikator validitas jika ada error konfigurasi
          if (!isValid) ...[
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: semantic.dangerContainer,
                borderRadius: AppRadius.circularXs,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: semantic.onDangerContainer,
                    size: 16,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      scale.validation.errors.first,
                      style: textTheme.bodySmall?.copyWith(
                        color: semantic.onDangerContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],

          // Preview chip tingkatan nilai (A, B, C, ...)
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: scale.ranges.map((r) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xxs,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainer,
                  borderRadius: AppRadius.circularPill,
                ),
                child: Text(
                  '${r.letterGrade} (${r.gradePoint.toStringAsFixed(1)}) • ${r.minimumScore.toStringAsFixed(0)}-${r.maximumScore.toStringAsFixed(0)}',
                  style: AppTypography.tabular(
                    textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurface,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
