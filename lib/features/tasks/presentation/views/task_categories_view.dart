import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/events/app_event_bus.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../data/models/task_category_item.dart';
import '../../data/repositories/task_category_repository.dart';
import '../view_models/task_categories_view_model.dart';
import '../widgets/task_category_editor_sheet.dart';
import '../widgets/task_category_visuals.dart';

/// Halaman Kelola Kategori Tugas (Pengaturan → Tugas → Kelola Kategori):
/// tambah, ubah nama/warna/ikon dari palet kurasi, urutkan dengan drag,
/// dan hapus kategori non-sistem dengan konfirmasi jumlah tugas terdampak.
class TaskCategoriesView extends StatelessWidget {
  const TaskCategoriesView({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (ctx) => TaskCategoriesViewModel(
        repository: ctx.read<TaskCategoryRepository>(),
        eventBus: ctx.read<AppEventBus>(),
      ),
      child: const _TaskCategoriesBody(),
    );
  }
}

class _TaskCategoriesBody extends StatelessWidget {
  const _TaskCategoriesBody();

  Future<void> _addCategory(
    BuildContext context,
    TaskCategoriesViewModel vm,
  ) async {
    final result = await showTaskCategoryEditorSheet(context: context);
    if (result == null || !context.mounted) return;

    final ok = await vm.createCategory(
      name: result.name,
      colorValue: result.colorValue,
      iconKey: result.iconKey,
    );
    if (!context.mounted) return;
    if (ok) {
      AppSnackbar.show(context, 'Kategori "${result.name}" ditambahkan.');
    } else {
      AppSnackbar.show(
        context,
        vm.errorMessage ?? 'Gagal menambah kategori.',
        isError: true,
      );
    }
  }

  Future<void> _editCategory(
    BuildContext context,
    TaskCategoriesViewModel vm,
    TaskCategoryItem category,
  ) async {
    final result = await showTaskCategoryEditorSheet(
      context: context,
      existing: category,
    );
    if (result == null || !context.mounted) return;

    final ok = await vm.updateCategory(
      id: category.id,
      name: result.name,
      colorValue: result.colorValue,
      iconKey: result.iconKey,
    );
    if (!context.mounted) return;
    if (ok) {
      AppSnackbar.show(context, 'Kategori "${result.name}" diperbarui.');
    } else {
      AppSnackbar.show(
        context,
        vm.errorMessage ?? 'Gagal memperbarui kategori.',
        isError: true,
      );
    }
  }

  Future<void> _deleteCategory(
    BuildContext context,
    TaskCategoriesViewModel vm,
    TaskCategoryItem category,
  ) async {
    final affectedCount = await vm.countAffectedAssignments(category.id);
    if (!context.mounted) return;

    final detailMessage = affectedCount > 0
        ? 'Kategori "${category.name}" sedang dipakai oleh $affectedCount tugas. '
              'Jika dihapus, tugas-tugas tersebut akan tetap ada namun menjadi tanpa kategori.'
        : 'Apakah Anda yakin ingin menghapus kategori "${category.name}"?';

    final confirmed = await showConfirmSheet(
      context: context,
      title: 'Hapus Kategori',
      message: detailMessage,
      confirmLabel: 'Hapus Kategori',
    );
    if (!confirmed || !context.mounted) return;

    final ok = await vm.deleteCategory(category.id);
    if (!context.mounted) return;
    if (ok) {
      AppSnackbar.show(context, 'Kategori "${category.name}" dihapus.');
    } else {
      AppSnackbar.show(
        context,
        vm.errorMessage ?? 'Gagal menghapus kategori.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<TaskCategoriesViewModel>();
    final categories = vm.categories;
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Kategori')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addCategory(context, vm),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Kategori'),
      ),
      body: categories.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: EmptyState(
                  icon: Icons.label_outline_rounded,
                  title: 'Belum ada kategori tugas',
                  description: 'Buat kategori untuk mengelompokkan tugas kuliah, praktikum, maupun kegiatan pribadimu.',
                  actionLabel: 'Tambah Kategori',
                  actionIcon: Icons.add_rounded,
                  onAction: () => _addCategory(context, vm),
                ),
              ),
            )
          : CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pageHorizontal,
                      AppSpacing.sm,
                      AppSpacing.pageHorizontal,
                      AppSpacing.sm,
                    ),
                    child: AppCard(
                      variant: AppCardVariant.tonal,
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 18,
                            color: colorScheme.primary,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              'Seret gagang di kiri untuk mengatur urutan. '
                              'Kategori bawaan dapat diubah nama, warna, dan ikonnya, tetapi tidak dihapus.',
                              style: textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pageHorizontal,
                    0,
                    AppSpacing.pageHorizontal,
                    AppSpacing.xxl * 2,
                  ),
                  sliver: SliverReorderableList(
                    itemCount: categories.length,
                    onReorderItem: (oldIndex, newIndex) async {
                      AppHaptics.selection();
                      final ok = await vm.reorderCategories(oldIndex, newIndex);
                      if (!ok && context.mounted) {
                        AppSnackbar.show(
                          context,
                          vm.errorMessage ?? 'Gagal menyimpan urutan kategori.',
                          isError: true,
                        );
                      }
                    },
                    itemBuilder: (context, index) {
                      final cat = categories[index];
                      final token = TaskCategoryVisuals.resolveCategoryColor(
                        context,
                        colorValue: cat.colorValue,
                        name: cat.name,
                      );

                      return Padding(
                        key: ValueKey('cat-${cat.id}'),
                        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                        child: AppCard(
                          padding: EdgeInsets.zero,
                          onTap: () => _editCategory(context, vm, cat),
                          child: Row(
                            children: [
                              ReorderableDragStartListener(
                                index: index,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.sm,
                                    vertical: AppSpacing.md,
                                  ),
                                  child: Icon(
                                    Icons.drag_indicator_rounded,
                                    size: 20,
                                    color: colorScheme.onSurfaceVariant,
                                    semanticLabel: 'Urutkan ${cat.name}',
                                  ),
                                ),
                              ),
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: token.container,
                                  borderRadius: AppRadius.circularSm,
                                ),
                                child: Icon(
                                  TaskCategoryVisuals.iconFor(cat.iconKey),
                                  size: 20,
                                  color: token.onContainer,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      cat.name,
                                      style: textTheme.titleSmall,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    if (cat.isSystem) ...[
                                      const SizedBox(height: 2),
                                      const StatusBadge(
                                        label: 'Bawaan',
                                        tone: StatusTone.neutral,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.edit_outlined, size: 20),
                                tooltip: 'Ubah ${cat.name}',
                                onPressed: () =>
                                    _editCategory(context, vm, cat),
                              ),
                              if (!cat.isSystem)
                                IconButton(
                                  icon: Icon(
                                    Icons.delete_outline_rounded,
                                    size: 20,
                                    color: semantic.danger,
                                  ),
                                  tooltip: 'Hapus ${cat.name}',
                                  onPressed: () =>
                                      _deleteCategory(context, vm, cat),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}
