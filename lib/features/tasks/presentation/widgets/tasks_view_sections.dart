import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../../courses/data/models/course_item.dart';
import '../../data/models/assignment_item.dart';
import '../../data/models/assignment_subtask_item.dart';
import '../../data/models/task_category_item.dart';
import '../../data/models/task_filter_state.dart';
import '../view_models/tasks_view_model.dart';

/// Membangun [TaskFormDraft] salinan dari [task] untuk aksi Duplikat Tugas.
TaskFormDraft buildDuplicateTaskDraft(AssignmentItem task) {
  return TaskFormDraft(
    title: '${task.title} (Salinan)',
    courseId: task.courseId,
    categoryId: task.categoryId,
    dueDate: task.dueDate,
    hasExplicitDueDate: true,
    priority: task.priority,
    notes: task.notes,
    subtasks: task.subtasks
        .map(
          (s) => AssignmentSubtaskItem(
            id: 0,
            assignmentId: '',
            title: s.title,
            isDone: false,
            sortOrder: s.sortOrder,
          ),
        )
        .toList(growable: false),
    reminderOffsets: List<int>.from(task.reminderOffsets),
    recurrenceRule: task.recurrenceRule,
  );
}

/// Menampilkan sheet aksi cepat tugas (alternatif aksesibel non-swipe untuk TalkBack).
Future<String?> showTaskActionsBottomSheet(
  BuildContext context,
  AssignmentItem task,
) {
  AppHaptics.medium();
  return showAppBottomSheet<String>(
    context: context,
    title: task.title,
    subtitle: task.displayContext,
    builder: (sheetContext) {
      final semantic = sheetContext.semanticColors;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: Icon(
              task.isCompleted
                  ? Icons.replay_rounded
                  : Icons.check_circle_outline_rounded,
              color: semantic.success,
            ),
            title: Text(
              task.isCompleted ? 'Buka Kembali Tugas' : 'Tandai Selesai',
            ),
            onTap: () => Navigator.of(sheetContext).pop('toggle'),
          ),
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: const Text('Ubah Tugas'),
            onTap: () => Navigator.of(sheetContext).pop('edit'),
          ),
          ListTile(
            leading: const Icon(Icons.copy_outlined),
            title: const Text('Duplikat Tugas'),
            onTap: () => Navigator.of(sheetContext).pop('duplicate'),
          ),
          ListTile(
            leading: Icon(Icons.delete_outline_rounded, color: semantic.danger),
            title: Text(
              'Hapus Tugas',
              style: TextStyle(color: semantic.danger),
            ),
            onTap: () => Navigator.of(sheetContext).pop('delete'),
          ),
        ],
      );
    },
  );
}

/// Banner ringkas di bagian bawah daftar saat tugas selesai lama disembunyikan.
class HiddenCompletedTasksBanner extends StatelessWidget {
  const HiddenCompletedTasksBanner({
    required this.hiddenCount,
    required this.showingHidden,
    required this.onToggle,
    super.key,
  });

  final int hiddenCount;
  final bool showingHidden;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;

    if (showingHidden) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageHorizontal,
          AppSpacing.sm,
          AppSpacing.pageHorizontal,
          0,
        ),
        child: Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () {
              AppHaptics.selection();
              onToggle();
            },
            icon: const Icon(Icons.visibility_off_outlined, size: 16),
            label: const Text('Sembunyikan tugas selesai lama'),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageHorizontal,
        AppSpacing.md,
        AppSpacing.pageHorizontal,
        0,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLow,
          borderRadius: AppRadius.circularSm,
        ),
        child: Row(
          children: [
            Icon(
              Icons.visibility_off_outlined,
              size: 16,
              color: colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                '$hiddenCount tugas selesai lama disembunyikan',
                style: textTheme.bodySmall,
              ),
            ),
            TextButton(
              onPressed: () {
                AppHaptics.selection();
                onToggle();
              },
              child: const Text('Tampilkan'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Baris item pilihan pada PopupMenu dengan ikon centang aktif.
class TaskMenuCheckRow extends StatelessWidget {
  const TaskMenuCheckRow({
    required this.label,
    required this.isSelected,
    super.key,
  });

  final String label;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;
    return Row(
      children: [
        Icon(
          isSelected ? Icons.check_circle_rounded : Icons.circle_outlined,
          size: 18,
          color: isSelected
              ? colorScheme.primary
              : colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(
          label,
          style: textTheme.bodyMedium?.copyWith(
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            color: isSelected ? colorScheme.primary : colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}

/// Baris chip filter lanjutan aktif yang bisa dihapus satu per satu.
class ActiveTaskFilterChipsRow extends StatelessWidget {
  const ActiveTaskFilterChipsRow({
    required this.filterState,
    required this.courses,
    required this.categories,
    required this.onClearCourse,
    required this.onClearCategory,
    required this.onClearPriority,
    required this.onResetAll,
    super.key,
  });

  final TaskFilterState filterState;
  final List<CourseItem> courses;
  final List<TaskCategoryItem> categories;
  final VoidCallback onClearCourse;
  final VoidCallback onClearCategory;
  final VoidCallback onClearPriority;
  final VoidCallback onResetAll;

  String? _resolveCourseLabel() {
    final id = filterState.courseId;
    if (id == null) return null;
    if (id == kPersonalCourseFilterValue) return 'Pribadi';
    for (final c in courses) {
      if (c.id == id) return c.code.isNotEmpty ? c.code : c.name;
    }
    return 'Mata kuliah';
  }

  String? _resolveCategoryLabel() {
    final id = filterState.categoryId;
    if (id == null) return null;
    for (final c in categories) {
      if (c.id == id) return c.name;
    }
    return 'Kategori';
  }

  @override
  Widget build(BuildContext context) {
    final courseLabel = _resolveCourseLabel();
    final categoryLabel = _resolveCategoryLabel();
    final priority = filterState.priority;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageHorizontal,
        AppSpacing.xxs,
        AppSpacing.pageHorizontal,
        AppSpacing.xxs,
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xxs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (courseLabel != null)
              InputChip(
                label: Text(courseLabel),
                onDeleted: () {
                  AppHaptics.selection();
                  onClearCourse();
                },
                deleteButtonTooltipMessage: 'Hapus filter mata kuliah',
              ),
            if (categoryLabel != null)
              InputChip(
                label: Text(categoryLabel),
                onDeleted: () {
                  AppHaptics.selection();
                  onClearCategory();
                },
                deleteButtonTooltipMessage: 'Hapus filter kategori',
              ),
            if (priority != null)
              InputChip(
                label: Text('Prioritas ${priority.label}'),
                onDeleted: () {
                  AppHaptics.selection();
                  onClearPriority();
                },
                deleteButtonTooltipMessage: 'Hapus filter prioritas',
              ),
            if (filterState.advancedFilterCount >= 2)
              TextButton(
                onPressed: () {
                  AppHaptics.selection();
                  onResetAll();
                },
                child: const Text('Reset'),
              ),
          ],
        ),
      ),
    );
  }
}

/// Empty state kontekstual untuk halaman Tugas 2.0.
class TasksEmptyState extends StatelessWidget {
  const TasksEmptyState({
    required this.vm,
    required this.onClearSearch,
    required this.onQuickAdd,
    super.key,
  });

  final TasksViewModel vm;
  final VoidCallback onClearSearch;
  final VoidCallback onQuickAdd;

  @override
  Widget build(BuildContext context) {
    if (vm.searchQuery.isNotEmpty) {
      return EmptyState(
        icon: Icons.search_off_rounded,
        title: 'Tugas tidak ditemukan',
        description:
            'Tidak ada tugas yang cocok dengan "${vm.searchQuery}". Coba kata kunci lain.',
        actionLabel: 'Hapus Pencarian',
        actionIcon: Icons.clear_rounded,
        onAction: onClearSearch,
      );
    }

    if (vm.filterState.hasAdvancedFilters) {
      return EmptyState(
        icon: Icons.filter_alt_off_outlined,
        title: 'Tidak ada tugas sesuai filter',
        description:
            'Coba hapus sebagian filter mata kuliah, kategori, atau prioritas.',
        actionLabel: 'Reset Filter',
        actionIcon: Icons.refresh_rounded,
        onAction: vm.resetFilters,
      );
    }

    if (vm.allAssignments.isEmpty) {
      return EmptyState(
        icon: Icons.assignment_outlined,
        title: 'Belum ada tugas tercatat',
        description: 'Catat tugas kuliah, proyek, atau pengingat pribadimu agar tenggat selalu terkendali.',
        actionLabel: 'Tambah Tugas',
        actionIcon: Icons.add_rounded,
        onAction: onQuickAdd,
      );
    }

    return switch (vm.selectedFilter) {
      AssignmentFilter.overdue => EmptyState(
        icon: Icons.verified_outlined,
        title: 'Tidak ada tugas terlambat',
        description: 'Mantap! Semua tenggat masih dalam kendali.',
        actionLabel: 'Lihat Semua Tugas',
        onAction: () => vm.setFilter(AssignmentFilter.all),
      ),
      AssignmentFilter.completed => EmptyState(
        icon: Icons.check_circle_outline_rounded,
        title: 'Belum ada tugas selesai',
        description: vm.hiddenCompletedCount > 0
            ? '${vm.hiddenCompletedCount} tugas selesai lama disembunyikan oleh Pengaturan Tugas.'
            : 'Centang tugas yang sudah kamu selesaikan agar tercatat di sini.',
        actionLabel: vm.hiddenCompletedCount > 0
            ? 'Tampilkan Tugas Lama'
            : 'Lihat Tugas Mendatang',
        onAction: vm.hiddenCompletedCount > 0
            ? vm.toggleShowHiddenCompleted
            : () => vm.setFilter(AssignmentFilter.upcoming),
      ),
      AssignmentFilter.upcoming || AssignmentFilter.all => EmptyState(
        icon: Icons.task_alt_rounded,
        title: 'Tidak ada tugas mendatang',
        description: 'Semua tugasmu sudah beres. Tambahkan tugas baru kapan saja saat ada tenggat berikutnya.',
        actionLabel: 'Tambah Tugas',
        actionIcon: Icons.add_rounded,
        onAction: onQuickAdd,
      ),
    };
  }
}
