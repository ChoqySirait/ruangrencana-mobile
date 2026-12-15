import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_course_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../../courses/data/models/course_item.dart';
import '../../data/models/assignment_item.dart';
import '../../data/models/task_category_item.dart';
import '../../data/models/task_filter_state.dart';
import 'task_category_visuals.dart';

/// Menampilkan bottom sheet filter lanjutan (Status, Mata Kuliah / Pribadi,
/// Kategori, dan Prioritas) lalu mengembalikan [TaskFilterState] terpilih.
Future<TaskFilterState?> showTaskFilterSheet({
  required BuildContext context,
  required TaskFilterState initialFilter,
  required List<CourseItem> courses,
  required List<TaskCategoryItem> categories,
}) {
  return showAppBottomSheet<TaskFilterState>(
    context: context,
    title: 'Filter Tugas',
    subtitle: 'Saring daftar berdasarkan status, mata kuliah, kategori, atau prioritas.',
    builder: (sheetContext) => _TaskFilterSheetContent(
      initialFilter: initialFilter,
      courses: courses,
      categories: categories,
    ),
  );
}

class _TaskFilterSheetContent extends StatefulWidget {
  const _TaskFilterSheetContent({
    required this.initialFilter,
    required this.courses,
    required this.categories,
  });

  final TaskFilterState initialFilter;
  final List<CourseItem> courses;
  final List<TaskCategoryItem> categories;

  @override
  State<_TaskFilterSheetContent> createState() =>
      _TaskFilterSheetContentState();
}

class _TaskFilterSheetContentState extends State<_TaskFilterSheetContent> {
  late TaskFilterState _draft;

  @override
  void initState() {
    super.initState();
    _draft = widget.initialFilter;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // 1. Status
        Text('Status', style: textTheme.labelLarge),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: AssignmentFilter.values.map((status) {
            final selected = _draft.status == status;
            return ChoiceChip(
              label: Text(status.label),
              selected: selected,
              showCheckmark: false,
              materialTapTargetSize: MaterialTapTargetSize.padded,
              onSelected: (_) {
                AppHaptics.selection();
                setState(() => _draft = _draft.copyWith(status: status));
              },
            );
          }).toList(),
        ),
        const SizedBox(height: AppSpacing.md),

        // 2. Prioritas
        Text('Prioritas', style: textTheme.labelLarge),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            ChoiceChip(
              label: const Text('Semua'),
              selected: _draft.priority == null,
              showCheckmark: false,
              materialTapTargetSize: MaterialTapTargetSize.padded,
              onSelected: (_) {
                AppHaptics.selection();
                setState(() => _draft = _draft.copyWith(priority: null));
              },
            ),
            ...AssignmentPriority.values.map((priority) {
              final selected = _draft.priority == priority;
              return ChoiceChip(
                label: Text(priority.label),
                selected: selected,
                showCheckmark: false,
                materialTapTargetSize: MaterialTapTargetSize.padded,
                onSelected: (_) {
                  AppHaptics.selection();
                  setState(
                    () => _draft = _draft.copyWith(
                      priority: selected ? null : priority,
                    ),
                  );
                },
              );
            }),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        // 3. Mata Kuliah / Pribadi
        Text('Mata Kuliah', style: textTheme.labelLarge),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            ChoiceChip(
              label: const Text('Semua'),
              selected: _draft.courseId == null,
              showCheckmark: false,
              materialTapTargetSize: MaterialTapTargetSize.padded,
              onSelected: (_) {
                AppHaptics.selection();
                setState(() => _draft = _draft.copyWith(courseId: null));
              },
            ),
            ChoiceChip(
              avatar: Icon(
                Icons.person_outline_rounded,
                size: 16,
                color: _draft.isPersonalOnly
                    ? colorScheme.onSecondaryContainer
                    : colorScheme.onSurfaceVariant,
              ),
              label: const Text('Pribadi'),
              selected: _draft.isPersonalOnly,
              showCheckmark: false,
              materialTapTargetSize: MaterialTapTargetSize.padded,
              onSelected: (_) {
                AppHaptics.selection();
                setState(
                  () => _draft = _draft.copyWith(
                    courseId: _draft.isPersonalOnly
                        ? null
                        : kPersonalCourseFilterValue,
                  ),
                );
              },
            ),
            ...widget.courses.map((course) {
              final selected = _draft.courseId == course.id;
              final token = CourseColor.resolve(
                context,
                colorValue: course.colorValue,
                code: course.code,
              );
              return ChoiceChip(
                avatar: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: token.accent,
                    shape: BoxShape.circle,
                  ),
                ),
                label: Text(
                  course.code.isNotEmpty ? course.code : course.name,
                  overflow: TextOverflow.ellipsis,
                ),
                selected: selected,
                showCheckmark: false,
                materialTapTargetSize: MaterialTapTargetSize.padded,
                onSelected: (_) {
                  AppHaptics.selection();
                  setState(
                    () => _draft = _draft.copyWith(
                      courseId: selected ? null : course.id,
                    ),
                  );
                },
              );
            }),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        // 4. Kategori
        if (widget.categories.isNotEmpty) ...[
          Text('Kategori', style: textTheme.labelLarge),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              ChoiceChip(
                label: const Text('Semua'),
                selected: _draft.categoryId == null,
                showCheckmark: false,
                materialTapTargetSize: MaterialTapTargetSize.padded,
                onSelected: (_) {
                  AppHaptics.selection();
                  setState(() => _draft = _draft.copyWith(categoryId: null));
                },
              ),
              ...widget.categories.map((cat) {
                final selected = _draft.categoryId == cat.id;
                final token = TaskCategoryVisuals.resolveCategoryColor(
                  context,
                  colorValue: cat.colorValue,
                  name: cat.name,
                );
                return ChoiceChip(
                  avatar: Icon(
                    TaskCategoryVisuals.iconFor(cat.iconKey),
                    size: 16,
                    color: token.accent,
                  ),
                  label: Text(cat.name),
                  selected: selected,
                  showCheckmark: false,
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  onSelected: (_) {
                    AppHaptics.selection();
                    setState(
                      () => _draft = _draft.copyWith(
                        categoryId: selected ? null : cat.id,
                      ),
                    );
                  },
                );
              }),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
        ] else
          const SizedBox(height: AppSpacing.md),

        // Tombol Reset & Terapkan
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _draft.hasAnyFilter
                    ? () {
                        AppHaptics.selection();
                        setState(() => _draft = const TaskFilterState());
                      }
                    : null,
                child: const Text('Reset'),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: FilledButton(
                onPressed: () {
                  AppHaptics.selection();
                  Navigator.of(context).pop(_draft);
                },
                child: const Text('Terapkan'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
