import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_course_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/color_swatch_picker.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../data/models/task_category_item.dart';
import 'task_category_visuals.dart';

/// Hasil input pengguna dari [showTaskCategoryEditorSheet].
class TaskCategoryEditorResult {
  const TaskCategoryEditorResult({
    required this.name,
    required this.colorValue,
    required this.iconKey,
  });

  final String name;
  final int colorValue;
  final String iconKey;
}

/// Menampilkan bottom sheet tambah/ubah kategori tugas (nama, palet warna kurasi,
/// dan palet ikon kurasi). Digunakan baik di Pengaturan → Kelola Kategori maupun
/// langsung dari pemilih kategori pada Form Tugas.
Future<TaskCategoryEditorResult?> showTaskCategoryEditorSheet({
  required BuildContext context,
  TaskCategoryItem? existing,
}) {
  return showAppBottomSheet<TaskCategoryEditorResult>(
    context: context,
    title: existing == null ? 'Kategori Baru' : 'Ubah Kategori',
    subtitle: existing?.isSystem == true
        ? 'Kategori bawaan dapat diubah nama, warna, dan ikonnya.'
        : 'Pilih nama, warna, dan ikon agar tugas mudah dipindai.',
    builder: (sheetContext) => _TaskCategoryEditorBody(existing: existing),
  );
}

class _TaskCategoryEditorBody extends StatefulWidget {
  const _TaskCategoryEditorBody({this.existing});

  final TaskCategoryItem? existing;

  @override
  State<_TaskCategoryEditorBody> createState() =>
      _TaskCategoryEditorBodyState();
}

class _TaskCategoryEditorBodyState extends State<_TaskCategoryEditorBody> {
  final _nameController = TextEditingController();
  late int _selectedColorValue;
  late String _selectedIconKey;
  String? _nameError;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      _nameController.text = existing.name;
      _selectedColorValue =
          existing.colorValue ??
          CourseColor.storageValues[CourseColor.resolveIndex(
            null,
            existing.name,
          )];
      _selectedIconKey = existing.iconKey ?? 'label';
    } else {
      _selectedColorValue = CourseColor.storageValues.first;
      _selectedIconKey = 'label';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _submit() {
    final trimmed = _nameController.text.trim();
    if (trimmed.isEmpty) {
      setState(() => _nameError = 'Nama kategori wajib diisi.');
      return;
    }
    AppHaptics.light();
    Navigator.of(context).pop(
      TaskCategoryEditorResult(
        name: trimmed,
        colorValue: _selectedColorValue,
        iconKey: _selectedIconKey,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;
    final palette = context.courseColors.palette;

    final colorOptions = palette
        .map(
          (token) => ColorSwatchOption<int>(
            value: token.storageValue,
            label: token.name,
            color: token.accent,
          ),
        )
        .toList(growable: false);

    final previewToken = CourseColor.resolve(
      context,
      colorValue: _selectedColorValue,
      code: _nameController.text.isEmpty ? 'Kategori' : _nameController.text,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Pratinjau chip kategori
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: previewToken.container,
              borderRadius: AppRadius.circularPill,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  TaskCategoryVisuals.iconFor(_selectedIconKey),
                  size: 18,
                  color: previewToken.onContainer,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  _nameController.text.trim().isEmpty
                      ? 'Pratinjau Kategori'
                      : _nameController.text.trim(),
                  style: textTheme.labelLarge?.copyWith(
                    color: previewToken.onContainer,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        Text('Nama Kategori', style: textTheme.labelLarge),
        const SizedBox(height: AppSpacing.xs),
        TextField(
          controller: _nameController,
          autofocus: widget.existing == null,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
          onChanged: (_) {
            setState(() {
              if (_nameError != null) _nameError = null;
            });
          },
          decoration: InputDecoration(
            hintText: 'Contoh: Riset, Beasiswa, Panitia',
            errorText: _nameError,
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        Text('Warna', style: textTheme.labelLarge),
        const SizedBox(height: AppSpacing.xs),
        ColorSwatchPicker<int>(
          options: colorOptions,
          selectedValue: _selectedColorValue,
          showLabels: false,
          onSelected: (value) => setState(() => _selectedColorValue = value),
        ),
        const SizedBox(height: AppSpacing.md),

        Text('Ikon', style: textTheme.labelLarge),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: TaskCategoryVisuals.curatedIcons.map((option) {
            final isSelected = option.key == _selectedIconKey;
            return Semantics(
              button: true,
              selected: isSelected,
              label: 'Ikon ${option.label}',
              child: Tooltip(
                message: option.label,
                child: InkWell(
                  onTap: () {
                    AppHaptics.selection();
                    setState(() => _selectedIconKey = option.key);
                  },
                  borderRadius: AppRadius.circularSm,
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? previewToken.container
                          : colorScheme.surfaceContainerLow,
                      borderRadius: AppRadius.circularSm,
                      border: Border.all(
                        color: isSelected
                            ? previewToken.accent
                            : colorScheme.outlineVariant,
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: Icon(
                      option.icon,
                      size: 20,
                      color: isSelected
                          ? previewToken.onContainer
                          : colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: AppSpacing.lg),

        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Batal'),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: FilledButton(
                onPressed: _submit,
                child: Text(widget.existing == null ? 'Tambah' : 'Simpan'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
