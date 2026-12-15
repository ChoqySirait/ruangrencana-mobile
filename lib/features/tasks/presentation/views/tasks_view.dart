import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../../../core/widgets/motion/fade_slide_in.dart';
import '../../../../core/widgets/motion/fade_through_switcher.dart';
import '../../data/models/assignment_item.dart';
import '../view_models/tasks_view_model.dart';
import '../widgets/assignment_card.dart';

/// Halaman Tugas Kuliah dengan fitur pencarian teks, filter status
/// (Semua, Mendatang, Terlambat, Selesai), pengurutan fleksibel,
/// akses ke Kalender Akademik, dan aksi CRUD tugas.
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

  Widget _buildEmptyState(BuildContext context, TasksViewModel vm) {
    if (vm.searchQuery.isNotEmpty) {
      return EmptyState(
        icon: Icons.search_off_rounded,
        title: 'Tugas tidak ditemukan',
        description:
            'Tidak ada tugas yang cocok dengan "${vm.searchQuery}". Coba kata kunci lain.',
        actionLabel: 'Hapus Pencarian',
        actionIcon: Icons.clear_rounded,
        onAction: () {
          _searchController.clear();
          vm.clearSearch();
          setState(() {});
        },
      );
    }

    if (vm.allAssignments.isEmpty) {
      return EmptyState(
        icon: Icons.assignment_outlined,
        title: 'Belum ada tugas tercatat',
        description: 'Catat tugas kuliah, proyek, atau pengingat pribadimu agar tenggat selalu terkendali.',
        actionLabel: 'Tambah Tugas',
        actionIcon: Icons.add_rounded,
        onAction: () => context.pushNamed(AppRoutes.addTask),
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
        description:
            'Centang tugas yang sudah kamu selesaikan agar tercatat di sini.',
        actionLabel: 'Lihat Tugas Mendatang',
        onAction: () => vm.setFilter(AssignmentFilter.upcoming),
      ),
      AssignmentFilter.upcoming || AssignmentFilter.all => EmptyState(
        icon: Icons.task_alt_rounded,
        title: 'Tidak ada tugas mendatang',
        description: 'Semua tugasmu sudah beres. Tambahkan tugas baru kapan saja saat ada tenggat berikutnya.',
        actionLabel: 'Tambah Tugas',
        actionIcon: Icons.add_rounded,
        onAction: () => context.pushNamed(AppRoutes.addTask),
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<TasksViewModel>();
    final items = vm.filteredAssignments;
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tugas Kuliah'),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month_rounded),
            tooltip: 'Kalender Akademik',
            onPressed: () => context.pushNamed(AppRoutes.calendar),
          ),
          PopupMenuButton<AssignmentSort>(
            icon: const Icon(Icons.sort_rounded),
            tooltip: 'Urutkan Tugas',
            initialValue: vm.selectedSort,
            onSelected: (sort) {
              AppHaptics.selection();
              vm.setSort(sort);
            },
            itemBuilder: (context) => AssignmentSort.values.map((sort) {
              final isSelected = vm.selectedSort == sort;
              return PopupMenuItem<AssignmentSort>(
                value: sort,
                child: Row(
                  children: [
                    Icon(
                      isSelected
                          ? Icons.check_circle_rounded
                          : Icons.circle_outlined,
                      size: 18,
                      color: isSelected
                          ? colorScheme.primary
                          : colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      sort.label,
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.normal,
                        color: isSelected
                            ? colorScheme.primary
                            : colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.pushNamed(AppRoutes.addTask),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Tugas'),
      ),
      body: Column(
        children: [
          // Bar Pencarian
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageHorizontal,
              AppSpacing.xs,
              AppSpacing.pageHorizontal,
              AppSpacing.xs,
            ),
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Cari tugas, catatan, atau mata kuliah...',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        tooltip: 'Hapus pencarian',
                        onPressed: () {
                          _searchController.clear();
                          vm.clearSearch();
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

          // Filter chip horizontal
          SizedBox(
            height: 52,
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
          const SizedBox(height: AppSpacing.xxs),

          // Daftar Tugas dengan transisi fade-through antar filter
          Expanded(
            child: FadeThroughSwitcher(
              alignment: Alignment.topCenter,
              child: items.isEmpty
                  ? Center(
                      key: ValueKey('empty-${vm.selectedFilter.name}'),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: _buildEmptyState(context, vm),
                      ),
                    )
                  : ListView.separated(
                      key: ValueKey('list-${vm.selectedFilter.name}'),
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.pageHorizontal,
                        AppSpacing.xs,
                        AppSpacing.pageHorizontal,
                        AppSpacing.xxl * 2,
                      ),
                      itemCount: items.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (context, index) {
                        final task = items[index];
                        return FadeSlideIn(
                          staggerIndex: index,
                          child: AssignmentCard(
                            item: task,
                            heroTag: 'task-title-${task.id}',
                            referenceTime: vm.clock.now(),
                            onToggleComplete: () => vm.toggleCompleted(task.id),
                            onTap: () => context.pushNamed(
                              AppRoutes.taskDetail,
                              pathParameters: {'taskId': task.id},
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
