import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_course_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/date_picker_helper.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../../courses/data/models/course_item.dart';
import '../../../courses/data/repositories/course_repository.dart';
import '../../data/models/assignment_item.dart';
import '../../data/models/task_category_item.dart';
import '../../data/models/task_filter_state.dart';
import '../view_models/tasks_view_model.dart';
import 'task_category_visuals.dart';

/// Menampilkan bottom sheet Tambah Cepat tugas.
///
/// Jika dibuka dari halaman Detail Mata Kuliah, oper [initialCourseId]
/// agar mata kuliah langsung terisi otomatis.
Future<void> showQuickAddTaskSheet({
  required BuildContext context,
  String? initialCourseId,
}) async {
  final result = await showAppBottomSheet<_QuickAddOutcome>(
    context: context,
    title: 'Tambah Cepat Tugas',
    builder: (sheetContext) =>
        _QuickAddTaskSheetBody(initialCourseId: initialCourseId),
  );

  if (!context.mounted || result == null) return;

  if (result.openFullForm && result.draft != null) {
    await context.pushNamed(AppRoutes.addTask, extra: result.draft);
  } else if (result.savedItem != null) {
    AppSnackbar.show(
      context,
      'Tugas "${result.savedItem!.title}" berhasil ditambahkan.',
    );
  }
}

class _QuickAddOutcome {
  const _QuickAddOutcome.saved(this.savedItem)
    : openFullForm = false,
      draft = null;

  const _QuickAddOutcome.openFull(this.draft)
    : openFullForm = true,
      savedItem = null;

  final bool openFullForm;
  final TaskFormDraft? draft;
  final AssignmentItem? savedItem;
}

enum _QuickDuePreset { today, tomorrow, nextWeek, custom, none }

class _QuickAddTaskSheetBody extends StatefulWidget {
  const _QuickAddTaskSheetBody({this.initialCourseId});

  final String? initialCourseId;

  @override
  State<_QuickAddTaskSheetBody> createState() => _QuickAddTaskSheetBodyState();
}

class _QuickAddTaskSheetBodyState extends State<_QuickAddTaskSheetBody> {
  final _titleController = TextEditingController();
  late List<CourseItem> _courses;
  late List<TaskCategoryItem> _categories;

  String? _selectedCourseId;
  int? _selectedCategoryId;
  DateTime? _selectedDueDate;
  _QuickDuePreset _duePreset = _QuickDuePreset.today;
  AssignmentPriority _priority = AssignmentPriority.medium;
  String? _titleError;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _courses = context.read<CourseRepository>().getActiveCourses();
    _categories = context.read<TasksViewModel>().categories;

    final initCourse = widget.initialCourseId;
    if (initCourse != null && _courses.any((c) => c.id == initCourse)) {
      _selectedCourseId = initCourse;
    }

    final now = context.read<Clock>().now();
    _selectedDueDate = DateTime(now.year, now.month, now.day, 23, 59);
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  void _selectDuePreset(_QuickDuePreset preset) async {
    AppHaptics.selection();
    final clock = context.read<Clock>();
    final now = clock.now();

    switch (preset) {
      case _QuickDuePreset.today:
        setState(() {
          _duePreset = preset;
          _selectedDueDate = DateTime(now.year, now.month, now.day, 23, 59);
        });
      case _QuickDuePreset.tomorrow:
        setState(() {
          _duePreset = preset;
          _selectedDueDate = DateTime(now.year, now.month, now.day + 1, 23, 59);
        });
      case _QuickDuePreset.nextWeek:
        setState(() {
          _duePreset = preset;
          _selectedDueDate = DateTime(now.year, now.month, now.day + 7, 23, 59);
        });
      case _QuickDuePreset.none:
        setState(() {
          _duePreset = preset;
          _selectedDueDate = null;
        });
      case _QuickDuePreset.custom:
        final base =
            _selectedDueDate ?? DateTime(now.year, now.month, now.day, 23, 59);
        final range = buildSafeDatePickerRange(initialDate: base, clock: clock);
        final picked = await showDatePicker(
          context: context,
          initialDate: range.initialDate,
          firstDate: range.firstDate,
          lastDate: range.lastDate,
        );
        if (picked == null || !mounted) return;
        setState(() {
          _duePreset = _QuickDuePreset.custom;
          _selectedDueDate = DateTime(
            picked.year,
            picked.month,
            picked.day,
            base.hour,
            base.minute,
          );
        });
    }
  }

  Future<void> _pickCourse() async {
    AppHaptics.selection();
    final picked = await showAppBottomSheet<String?>(
      context: context,
      title: 'Pilih Mata Kuliah',
      builder: (ctx) {
        final colorScheme = ctx.colorScheme;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(
                Icons.person_outline_rounded,
                color: colorScheme.secondary,
              ),
              title: const Text('Pribadi / Tanpa Mata Kuliah'),
              trailing: _selectedCourseId == null
                  ? Icon(Icons.check_rounded, color: colorScheme.primary)
                  : null,
              onTap: () => Navigator.of(ctx).pop(kPersonalCourseFilterValue),
            ),
            if (_courses.isNotEmpty) const Divider(height: 1),
            ..._courses.map((course) {
              final token = CourseColor.resolve(
                ctx,
                colorValue: course.colorValue,
                code: course.code,
              );
              final isSelected = _selectedCourseId == course.id;
              return ListTile(
                leading: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: token.accent,
                    shape: BoxShape.circle,
                  ),
                ),
                title: Text(
                  '${course.code} — ${course.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: isSelected
                    ? Icon(Icons.check_rounded, color: colorScheme.primary)
                    : null,
                onTap: () => Navigator.of(ctx).pop(course.id),
              );
            }),
          ],
        );
      },
    );

    if (picked == null || !mounted) return;
    setState(() {
      _selectedCourseId = picked == kPersonalCourseFilterValue ? null : picked;
    });
  }

  Future<void> _pickCategory() async {
    AppHaptics.selection();
    final picked = await showAppBottomSheet<int>(
      context: context,
      title: 'Pilih Kategori',
      builder: (ctx) {
        final colorScheme = ctx.colorScheme;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(
                Icons.label_off_outlined,
                color: colorScheme.onSurfaceVariant,
              ),
              title: const Text('Tanpa Kategori'),
              trailing: _selectedCategoryId == null
                  ? Icon(Icons.check_rounded, color: colorScheme.primary)
                  : null,
              onTap: () => Navigator.of(ctx).pop(-1),
            ),
            if (_categories.isNotEmpty) const Divider(height: 1),
            ..._categories.map((cat) {
              final token = TaskCategoryVisuals.resolveCategoryColor(
                ctx,
                colorValue: cat.colorValue,
                name: cat.name,
              );
              final isSelected = _selectedCategoryId == cat.id;
              return ListTile(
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
                title: Text(cat.name),
                trailing: isSelected
                    ? Icon(Icons.check_rounded, color: colorScheme.primary)
                    : null,
                onTap: () => Navigator.of(ctx).pop(cat.id),
              );
            }),
          ],
        );
      },
    );

    if (picked == null || !mounted) return;
    setState(() {
      _selectedCategoryId = picked == -1 ? null : picked;
    });
  }

  void _cyclePriority() {
    AppHaptics.selection();
    setState(() {
      _priority = switch (_priority) {
        AssignmentPriority.low => AssignmentPriority.medium,
        AssignmentPriority.medium => AssignmentPriority.high,
        AssignmentPriority.high => AssignmentPriority.low,
      };
    });
  }

  CourseItem? get _selectedCourse {
    if (_selectedCourseId == null) return null;
    for (final c in _courses) {
      if (c.id == _selectedCourseId) return c;
    }
    return null;
  }

  TaskCategoryItem? get _selectedCategory {
    if (_selectedCategoryId == null) return null;
    for (final c in _categories) {
      if (c.id == _selectedCategoryId) return c;
    }
    return null;
  }

  TaskFormDraft _buildDraft() {
    return TaskFormDraft(
      title: _titleController.text.trim(),
      courseId: _selectedCourseId,
      categoryId: _selectedCategoryId,
      dueDate: _selectedDueDate,
      hasExplicitDueDate: true,
      priority: _priority,
    );
  }

  Future<void> _submit() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _titleError = 'Judul tugas wajib diisi.');
      return;
    }

    setState(() {
      _isSaving = true;
      _titleError = null;
    });

    final vm = context.read<TasksViewModel>();
    final course = _selectedCourse;
    final defaultReminders = _selectedDueDate != null
        ? vm.defaultReminderOffsets
        : const <int>[];

    final saved = await vm.saveNewAssignment(
      title: title,
      courseId: course?.id,
      courseName: course?.name ?? '',
      courseCode: course?.code ?? '',
      courseColorValue: course?.colorValue,
      categoryId: _selectedCategoryId,
      dueDate: _selectedDueDate,
      priority: _priority,
      reminderOffsets: defaultReminders,
    );

    if (!mounted) return;

    if (saved == null) {
      setState(() {
        _isSaving = false;
        _titleError = vm.errorMessage ?? 'Gagal menyimpan tugas.';
      });
      return;
    }

    AppHaptics.light();
    Navigator.of(context).pop(_QuickAddOutcome.saved(saved));
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final course = _selectedCourse;
    final category = _selectedCategory;

    final priorityColor = switch (_priority) {
      AssignmentPriority.high => semantic.danger,
      AssignmentPriority.medium => semantic.warning,
      AssignmentPriority.low => colorScheme.onSurfaceVariant,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: _titleController,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
          onChanged: (_) {
            if (_titleError != null) {
              setState(() => _titleError = null);
            }
          },
          decoration: InputDecoration(
            hintText: 'Tulis judul tugas, kuis, atau pengingat...',
            errorText: _titleError,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),

        // Baris chip tenggat cepat
        Text(
          'Tenggat',
          style: textTheme.labelMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.xxs),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ChoiceChip(
                label: const Text('Hari ini'),
                selected: _duePreset == _QuickDuePreset.today,
                showCheckmark: false,
                materialTapTargetSize: MaterialTapTargetSize.padded,
                onSelected: (_) => _selectDuePreset(_QuickDuePreset.today),
              ),
              const SizedBox(width: AppSpacing.xs),
              ChoiceChip(
                label: const Text('Besok'),
                selected: _duePreset == _QuickDuePreset.tomorrow,
                showCheckmark: false,
                materialTapTargetSize: MaterialTapTargetSize.padded,
                onSelected: (_) => _selectDuePreset(_QuickDuePreset.tomorrow),
              ),
              const SizedBox(width: AppSpacing.xs),
              ChoiceChip(
                label: const Text('Minggu depan'),
                selected: _duePreset == _QuickDuePreset.nextWeek,
                showCheckmark: false,
                materialTapTargetSize: MaterialTapTargetSize.padded,
                onSelected: (_) => _selectDuePreset(_QuickDuePreset.nextWeek),
              ),
              const SizedBox(width: AppSpacing.xs),
              ChoiceChip(
                avatar: const Icon(Icons.calendar_today_outlined, size: 15),
                label: Text(
                  _duePreset == _QuickDuePreset.custom &&
                          _selectedDueDate != null
                      ? DateFormatter.shortDate(_selectedDueDate!)
                      : 'Pilih…',
                ),
                selected: _duePreset == _QuickDuePreset.custom,
                showCheckmark: false,
                materialTapTargetSize: MaterialTapTargetSize.padded,
                onSelected: (_) => _selectDuePreset(_QuickDuePreset.custom),
              ),
              const SizedBox(width: AppSpacing.xs),
              ChoiceChip(
                label: const Text('Tanpa tenggat'),
                selected: _duePreset == _QuickDuePreset.none,
                showCheckmark: false,
                materialTapTargetSize: MaterialTapTargetSize.padded,
                onSelected: (_) => _selectDuePreset(_QuickDuePreset.none),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),

        // Baris chip cepat konteks: Mata kuliah / Kategori / Prioritas
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            ActionChip(
              avatar: course != null
                  ? Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: CourseColor.resolve(
                          context,
                          colorValue: course.colorValue,
                          code: course.code,
                        ).accent,
                        shape: BoxShape.circle,
                      ),
                    )
                  : Icon(
                      Icons.person_outline_rounded,
                      size: 16,
                      color: colorScheme.onSurfaceVariant,
                    ),
              label: Text(
                course != null
                    ? (course.code.isNotEmpty ? course.code : course.name)
                    : 'Pribadi',
              ),
              materialTapTargetSize: MaterialTapTargetSize.padded,
              onPressed: _pickCourse,
            ),
            ActionChip(
              avatar: Icon(
                category != null
                    ? TaskCategoryVisuals.iconFor(category.iconKey)
                    : Icons.label_outline_rounded,
                size: 16,
                color: category != null
                    ? TaskCategoryVisuals.resolveCategoryColor(
                        context,
                        colorValue: category.colorValue,
                        name: category.name,
                      ).accent
                    : colorScheme.onSurfaceVariant,
              ),
              label: Text(category?.name ?? 'Kategori'),
              materialTapTargetSize: MaterialTapTargetSize.padded,
              onPressed: _pickCategory,
            ),
            ActionChip(
              avatar: Icon(Icons.flag_outlined, size: 16, color: priorityColor),
              label: Text('Prioritas ${_priority.label}'),
              materialTapTargetSize: MaterialTapTargetSize.padded,
              onPressed: _cyclePriority,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        // Aksi bawah: Detail lengkap + Simpan
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _isSaving
                    ? null
                    : () {
                        AppHaptics.selection();
                        Navigator.of(context)
                            .pop(_QuickAddOutcome.openFull(_buildDraft()));
                      },
                icon: const Icon(Icons.tune_rounded, size: 18),
                label: const Text('Detail lengkap'),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: FilledButton.icon(
                onPressed: _isSaving ? null : _submit,
                icon: const Icon(Icons.check_rounded, size: 18),
                label: Text(_isSaving ? 'Menyimpan…' : 'Simpan'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
