import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../data/models/task_category_item.dart';
import '../../data/repositories/task_category_repository.dart';
import 'task_category_editor_sheet.dart';
import 'task_category_visuals.dart';

/// Nilai kembalian pemilih kategori: [cleared] = pilih "Tanpa Kategori",
/// atau [categoryId] = ID kategori terpilih.
class TaskCategoryPickerResult {
  const TaskCategoryPickerResult({this.categoryId, this.cleared = false});

  final int? categoryId;
  final bool cleared;
}

/// Menampilkan bottom sheet pemilih kategori tugas lengkap dengan opsi
/// **Tambah kategori baru** langsung dari picker.
Future<TaskCategoryPickerResult?> showTaskCategoryPickerSheet({
  required BuildContext context,
  required int? selectedCategoryId,
}) {
  return showAppBottomSheet<TaskCategoryPickerResult>(
    context: context,
    title: 'Pilih Kategori',
    builder: (sheetContext) =>
        _TaskCategoryPickerBody(selectedCategoryId: selectedCategoryId),
  );
}

class _TaskCategoryPickerBody extends StatefulWidget {
  const _TaskCategoryPickerBody({required this.selectedCategoryId});

  final int? selectedCategoryId;

  @override
  State<_TaskCategoryPickerBody> createState() =>
      _TaskCategoryPickerBodyState();
}

class _TaskCategoryPickerBodyState extends State<_TaskCategoryPickerBody> {
  late List<TaskCategoryItem> _categories;

  @override
  void initState() {
    super.initState();
    _categories = context.read<TaskCategoryRepository>().getAllCategories();
  }

  Future<void> _createCategoryInline() async {
    final result = await showTaskCategoryEditorSheet(context: context);
    if (result == null || !mounted) return;

    try {
      final repo = context.read<TaskCategoryRepository>();
      final newId = await repo.createCategory(
        name: result.name,
        colorValue: result.colorValue,
        iconKey: result.iconKey,
      );
      if (!mounted) return;
      Navigator.of(context).pop(TaskCategoryPickerResult(categoryId: newId));
    } catch (e, st) {
      AppLogger.error(
        'TaskCategoryPicker',
        'Gagal menambah kategori baru',
        e,
        st,
      );
      if (!mounted) return;
      AppSnackbar.show(
        context,
        ErrorMapper.toUserMessage(
          e,
          fallback: 'Gagal menambah kategori baru. Silakan coba lagi.',
        ),
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          leading: Icon(
            Icons.label_off_outlined,
            color: colorScheme.onSurfaceVariant,
          ),
          title: const Text('Tanpa Kategori'),
          trailing: widget.selectedCategoryId == null
              ? Icon(Icons.check_rounded, color: colorScheme.primary)
              : null,
          onTap: () {
            AppHaptics.selection();
            Navigator.of(context)
                .pop(const TaskCategoryPickerResult(cleared: true));
          },
        ),
        const Divider(height: 1),
        ..._categories.map((cat) {
          final token = TaskCategoryVisuals.resolveCategoryColor(
            context,
            colorValue: cat.colorValue,
            name: cat.name,
          );
          final isSelected = widget.selectedCategoryId == cat.id;
          return ListTile(
            leading: Container(
              width: 34,
              height: 34,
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
            title: Text(cat.name),
            trailing: isSelected
                ? Icon(Icons.check_rounded, color: colorScheme.primary)
                : null,
            onTap: () {
              AppHaptics.selection();
              Navigator.of(context)
                  .pop(TaskCategoryPickerResult(categoryId: cat.id));
            },
          );
        }),
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton.icon(
          onPressed: _createCategoryInline,
          icon: const Icon(Icons.add_rounded),
          label: const Text('Tambah Kategori Baru'),
        ),
      ],
    );
  }
}
