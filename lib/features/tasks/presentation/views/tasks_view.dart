import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/settings/app_settings.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../../../core/widgets/motion/fade_through_switcher.dart';
import '../../../courses/data/models/course_item.dart';
import '../../../courses/data/repositories/course_repository.dart';
import '../../data/models/assignment_item.dart';
import '../../data/models/task_category_item.dart';
import '../../data/models/task_filter_state.dart';
import '../view_models/tasks_view_model.dart';
import '../widgets/quick_add_task_sheet.dart';
import '../widgets/swipeable_task_tile.dart';
import '../widgets/task_filter_sheet.dart';
import '../widgets/task_group_header.dart';
import '../widgets/tasks_view_sections.dart';

/// Halaman Tugas 2.0 dengan pengelompokan sticky (waktu/matkul/kategori/prioritas),
/// pencarian ter-debounce, filter lanjutan dengan chip hapus satuan, gestur
/// geser kanan/kiri + Urungkan, serta bottom sheet tambah cepat.
class TasksView extends StatefulWidget {
  const TasksView({super.key});

  @override
  State<TasksView> createState() => _TasksViewState();
}

class _TasksViewState extends State<TasksView> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openFilterSheet(
    BuildContext context,
    TasksViewModel vm,
    List<CourseItem> courses,
    List<TaskCategoryItem> categories,
  ) async {
    AppHaptics.selection();
    final next = await showTaskFilterSheet(
      context: context,
      initialFilter: vm.filterState,
      courses: courses,
      categories: categories,
    );
    if (next != null && mounted) {
      vm.applyFilterState(next);
    }
  }

  Future<void> _handleToggleComplete(
    BuildContext context,
    TasksViewModel vm,
    AssignmentItem task,
  ) async {
    final result = await vm.toggleCompleted(task.id);
    if (!context.mounted) return;

    if (!result.succeeded) {
      AppSnackbar.show(
        context,
        result.errorMessage ?? 'Gagal memperbarui status tugas.',
        isError: true,
      );
      return;
    }

    final nextTask = result.generatedNextTask;
    final message = result.isNowCompleted
        ? (nextTask != null && nextTask.dueDate != null
              ? 'Tugas selesai. Jadwal berikutnya dibuat untuk ${DateFormatter.shortDate(nextTask.dueDate!)}.'
              : 'Tugas "${task.title}" ditandai selesai.')
        : 'Tugas "${task.title}" dibuka kembali.';

    AppSnackbar.show(
      context,
      message,
      onUndo: () {
        if (result.isNowCompleted) {
          vm.undoCompletion(task.id, generatedNextTaskId: nextTask?.id);
        } else {
          vm.markCompleted(task.id);
        }
      },
    );
  }

  Future<void> _handleDelete(
    BuildContext context,
    TasksViewModel vm,
    AssignmentItem task,
  ) async {
    final deleted = await vm.deleteAssignment(task.id);
    if (!context.mounted) return;

    if (deleted == null) {
      AppSnackbar.show(
        context,
        vm.errorMessage ?? 'Gagal menghapus tugas.',
        isError: true,
      );
      return;
    }

    AppSnackbar.show(
      context,
      'Tugas "${deleted.title}" dihapus.',
      onUndo: () => vm.restoreAssignment(deleted),
    );
  }

  Future<void> _showTaskActions(
    BuildContext context,
    TasksViewModel vm,
    AssignmentItem task,
  ) async {
    final action = await showTaskActionsBottomSheet(context, task);
    if (!context.mounted || action == null) return;
    switch (action) {
      case 'toggle':
        await _handleToggleComplete(context, vm, task);
      case 'edit':
        await context.pushNamed(
          AppRoutes.editTask,
          pathParameters: {'taskId': task.id},
        );
      case 'duplicate':
        await context.pushNamed(
          AppRoutes.addTask,
          extra: buildDuplicateTaskDraft(task),
        );
      case 'delete':
        await _handleDelete(context, vm, task);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<TasksViewModel>();
    final courses = context.read<CourseRepository>().getActiveCourses();
    final categories = vm.categories;
    final groups = vm.groupedAssignments;
    final filterState = vm.filterState;
    final colorScheme = context.colorScheme;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final now = vm.clock.now();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tugas'),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month_rounded),
            tooltip: 'Kalender Akademik',
            onPressed: () => context.pushNamed(AppRoutes.calendar),
          ),
          PopupMenuButton<TaskGroupingMode>(
            icon: const Icon(Icons.view_agenda_outlined),
            tooltip: 'Kelompokkan Tugas',
            initialValue: vm.groupingMode,
            onSelected: (mode) {
              AppHaptics.selection();
              vm.setGroupingMode(mode);
            },
            itemBuilder: (context) => TaskGroupingMode.values
                .map(
                  (mode) => PopupMenuItem<TaskGroupingMode>(
                    value: mode,
                    child: TaskMenuCheckRow(
                      label: mode.label,
                      isSelected: vm.groupingMode == mode,
                    ),
                  ),
                )
                .toList(),
          ),
          PopupMenuButton<AssignmentSort>(
            icon: const Icon(Icons.sort_rounded),
            tooltip: 'Urutkan Tugas',
            initialValue: vm.selectedSort,
            onSelected: (sort) {
              AppHaptics.selection();
              vm.setSort(sort);
            },
            itemBuilder: (context) => AssignmentSort.values
                .map(
                  (sort) => PopupMenuItem<AssignmentSort>(
                    value: sort,
                    child: TaskMenuCheckRow(
                      label: sort.label,
                      isSelected: vm.selectedSort == sort,
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showQuickAddTaskSheet(context: context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Tugas'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageHorizontal,
              AppSpacing.xs,
              AppSpacing.pageHorizontal,
              AppSpacing.xs,
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Cari tugas, subtugas, atau matkul...',
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 18),
                              tooltip: 'Hapus pencarian',
                              onPressed: () {
                                _searchController.clear();
                                vm.clearSearch();
                                setState(() {});
                              },
                            )
                          : null,
                    ),
                    onChanged: (query) {
                      setState(() {});
                      vm.setSearchQuery(query);
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Badge(
                  isLabelVisible: filterState.advancedFilterCount > 0,
                  label: Text('${filterState.advancedFilterCount}'),
                  child: IconButton.filledTonal(
                    onPressed: () =>
                        _openFilterSheet(context, vm, courses, categories),
                    tooltip: 'Filter Lanjutan',
                    style: IconButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      backgroundColor: filterState.hasAdvancedFilters
                          ? colorScheme.primaryContainer
                          : colorScheme.surfaceContainerHighest,
                      foregroundColor: filterState.hasAdvancedFilters
                          ? colorScheme.onPrimaryContainer
                          : colorScheme.onSurfaceVariant,
                    ),
                    icon: const Icon(Icons.filter_list_rounded),
                  ),
                ),
              ],
            ),
          ),

          SizedBox(
            height: 48,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.pageHorizontal,
              ),
              itemCount: AssignmentFilter.values.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.xs),
              itemBuilder: (context, index) {
                final filter = AssignmentFilter.values[index];
                final isSelected = vm.selectedFilter == filter;
                final count = vm.countForFilter(filter);
                return Center(
                  child: ChoiceChip(
                    selected: isSelected,
                    showCheckmark: false,
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    label: Text('${filter.label} ($count)'),
                    onSelected: (_) {
                      if (!isSelected) {
                        AppHaptics.selection();
                        vm.setFilter(filter);
                      }
                    },
                  ),
                );
              },
            ),
          ),

          if (filterState.hasAdvancedFilters)
            ActiveTaskFilterChipsRow(
              filterState: filterState,
              courses: courses,
              categories: categories,
              onClearCourse: vm.clearCourseFilter,
              onClearCategory: vm.clearCategoryFilter,
              onClearPriority: vm.clearPriorityFilter,
              onResetAll: vm.resetFilters,
            ),

          const SizedBox(height: AppSpacing.xxs),

          Expanded(
            child: FadeThroughSwitcher(
              alignment: Alignment.topCenter,
              child: groups.isEmpty
                  ? Center(
                      key: ValueKey(
                        'empty-${vm.selectedFilter.name}-${vm.groupingMode.name}-${filterState.advancedFilterCount}',
                      ),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: TasksEmptyState(
                          vm: vm,
                          onClearSearch: () {
                            _searchController.clear();
                            vm.clearSearch();
                            setState(() {});
                          },
                          onQuickAdd: () =>
                              showQuickAddTaskSheet(context: context),
                        ),
                      ),
                    )
                  : CustomScrollView(
                      key: ValueKey(
                        'groups-${vm.selectedFilter.name}-${vm.groupingMode.name}',
                      ),
                      slivers: [
                        for (final group in groups)
                          _buildGroupSliver(
                            context: context,
                            vm: vm,
                            group: group,
                            now: now,
                            textScale: textScale,
                          ),
                        if (vm.hiddenCompletedCount > 0 ||
                            (vm.showHiddenCompleted &&
                                vm.hideCompletedAfterDays != null))
                          SliverToBoxAdapter(
                            child: HiddenCompletedTasksBanner(
                              hiddenCount: vm.hiddenCompletedCount,
                              showingHidden: vm.showHiddenCompleted,
                              onToggle: vm.toggleShowHiddenCompleted,
                            ),
                          ),
                        const SliverPadding(
                          padding: EdgeInsets.only(bottom: AppSpacing.xxl * 2),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGroupSliver({
    required BuildContext context,
    required TasksViewModel vm,
    required TaskGroup group,
    required DateTime now,
    required double textScale,
  }) {
    final isCollapsed = vm.isGroupCollapsed(group.id);

    return SliverMainAxisGroup(
      slivers: [
        SliverPersistentHeader(
          pinned: true,
          delegate: TaskGroupHeaderDelegate(
            group: group,
            isCollapsed: isCollapsed,
            textScale: textScale,
            onToggleCollapse: () => vm.toggleGroupCollapsed(group.id),
          ),
        ),
        if (!isCollapsed)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageHorizontal,
              AppSpacing.xs,
              AppSpacing.pageHorizontal,
              AppSpacing.sm,
            ),
            sliver: SliverList.separated(
              itemCount: group.items.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
              itemBuilder: (context, index) {
                final task = group.items[index];
                return SwipeableTaskTile(
                  key: ValueKey('task-item-${task.id}'),
                  item: task,
                  referenceTime: now,
                  urgentThresholdHours: vm.urgentThresholdHours,
                  use24HourFormat: vm.use24HourFormat,
                  heroTag: 'task-title-${task.id}',
                  onToggleComplete: () =>
                      _handleToggleComplete(context, vm, task),
                  onDelete: () => _handleDelete(context, vm, task),
                  onTap: () => context.pushNamed(
                    AppRoutes.taskDetail,
                    pathParameters: {'taskId': task.id},
                  ),
                  onShowActionsMenu: () => _showTaskActions(context, vm, task),
                );
              },
            ),
          ),
      ],
    );
  }
}
