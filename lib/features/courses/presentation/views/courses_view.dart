import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../../../core/widgets/motion/expandable_section.dart';
import '../../../../core/widgets/motion/fade_slide_in.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../data/models/course_item.dart';
import '../view_models/courses_view_model.dart';
import '../widgets/course_list_card.dart';

/// Layar Daftar Mata Kuliah 2.0:
/// kartu berwarna/ikon dengan nilai sementara & jumlah tugas aktif, pengurutan
/// Nama/Kode/SKS, serta seksi arsip terpisah yang dapat diciutkan.
class CoursesView extends StatelessWidget {
  const CoursesView({super.key});

  Future<void> _confirmDelete(
    BuildContext context,
    CoursesViewModel vm,
    CourseItem course,
  ) async {
    final confirm = await showConfirmSheet(
      context: context,
      title: 'Hapus Mata Kuliah?',
      message:
          'Apakah Anda yakin ingin menghapus "${course.name}"? '
          'Jadwal dan komponen penilaian terkait akan dihapus, sedangkan tugas terkait tetap disimpan sebagai tugas pribadi.',
      confirmLabel: 'Hapus Mata Kuliah',
    );

    if (!confirm || !context.mounted) return;
    final success = await vm.deleteCourse(course.id, force: true);
    if (!context.mounted) return;
    if (success) {
      AppSnackbar.show(
        context,
        'Mata kuliah "${course.name}" berhasil dihapus.',
      );
    } else if (vm.errorMessage != null) {
      AppSnackbar.show(context, vm.errorMessage!, isError: true);
    }
  }

  Future<void> _handleArchive(
    BuildContext context,
    CoursesViewModel vm,
    CourseItem course,
  ) async {
    AppHaptics.selection();
    final ok = await vm.archiveCourse(course.id);
    if (!context.mounted) return;
    if (ok) {
      AppSnackbar.show(
        context,
        '"${course.name}" diarsipkan.',
        undoLabel: 'Urungkan',
        onUndo: () => vm.unarchiveCourse(course.id),
      );
    } else if (vm.errorMessage != null) {
      AppSnackbar.show(context, vm.errorMessage!, isError: true);
    }
  }

  Future<void> _handleUnarchive(
    BuildContext context,
    CoursesViewModel vm,
    CourseItem course,
  ) async {
    AppHaptics.selection();
    final ok = await vm.unarchiveCourse(course.id);
    if (!context.mounted) return;
    if (ok) {
      AppSnackbar.show(
        context,
        'Arsip "${course.name}" dibuka kembali.',
        undoLabel: 'Urungkan',
        onUndo: () => vm.archiveCourse(course.id),
      );
    } else if (vm.errorMessage != null) {
      AppSnackbar.show(context, vm.errorMessage!, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CoursesViewModel>();
    final semesters = vm.availableSemesters;
    final selectedTerm = vm.currentSelectedSemester;
    final activeList = vm.activeCourses;
    final archivedList = vm.archivedCourses;
    final hasAnyCourse = activeList.isNotEmpty || archivedList.isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('Daftar Mata Kuliah')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.pushNamed(AppRoutes.addCourse),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Mata Kuliah'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.pageHorizontal,
              vertical: AppSpacing.xs,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<int>(
                  initialValue: selectedTerm?.id,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Semester',
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                  ),
                  items: semesters
                      .map(
                        (term) => DropdownMenuItem<int>(
                          value: term.id,
                          child: Text(
                            '${term.fullLabel}${term.isActive ? ' (Aktif)' : ''}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: vm.selectSemester,
                ),
                const SizedBox(height: AppSpacing.xs),
                TextField(
                  textInputAction: TextInputAction.search,
                  decoration: const InputDecoration(
                    hintText: 'Cari kode, nama, atau dosen...',
                    prefixIcon: Icon(Icons.search_rounded),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                  ),
                  onChanged: vm.setSearchQuery,
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xxs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Urutkan:',
                      style: context.textTheme.labelMedium?.copyWith(
                        color: context.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    ...CourseSortOption.values.map(
                      (option) => ChoiceChip(
                        label: Text(option.label),
                        selected: vm.sortOption == option,
                        showCheckmark: false,
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        onSelected: (_) {
                          AppHaptics.selection();
                          vm.setSortOption(option);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          Expanded(
            child: vm.isLoading
                ? const Center(child: CircularProgressIndicator())
                : !hasAnyCourse
                ? Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: EmptyState(
                        icon: Icons.school_outlined,
                        title: vm.searchQuery.isNotEmpty
                            ? 'Tidak ada mata kuliah yang cocok'
                            : 'Belum ada mata kuliah pada semester ini',
                        description: vm.searchQuery.isNotEmpty
                            ? 'Coba kata kunci lain atau hapus pencarian untuk melihat semua mata kuliah.'
                            : 'Tambahkan mata kuliah untuk mulai menyusun jadwal, tugas, dan bobot penilaian.',
                        actionLabel: vm.searchQuery.isNotEmpty
                            ? null
                            : 'Tambah Mata Kuliah',
                        actionIcon: Icons.add_rounded,
                        onAction: vm.searchQuery.isNotEmpty
                            ? null
                            : () => context.pushNamed(AppRoutes.addCourse),
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: vm.loadCourses,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.pageHorizontal,
                        AppSpacing.xs,
                        AppSpacing.pageHorizontal,
                        92,
                      ),
                      children: [
                        if (activeList.isEmpty && archivedList.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.md,
                            ),
                            child: AppCard(
                              variant: AppCardVariant.tonal,
                              child: Text(
                                'Semua mata kuliah pada tampilan ini sedang diarsipkan.',
                                style: context.textTheme.bodySmall,
                              ),
                            ),
                          ),
                        ...activeList.indexed.map((entry) {
                          final course = entry.$2;
                          return Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.sm,
                            ),
                            child: FadeSlideIn(
                              staggerIndex: entry.$1,
                              child: _buildCard(context, vm, course),
                            ),
                          );
                        }),
                        if (archivedList.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.sm),
                          AppCard(
                            variant: AppCardVariant.tonal,
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.xs,
                              vertical: AppSpacing.xxs,
                            ),
                            child: ExpandableSection(
                              title: 'Diarsipkan',
                              subtitle:
                                  '${archivedList.length} mata kuliah nonaktif',
                              trailingBadge: StatusBadge(
                                label: '${archivedList.length}',
                                tone: StatusTone.neutral,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.only(
                                  top: AppSpacing.xs,
                                ),
                                child: Column(
                                  children: archivedList
                                      .map(
                                        (course) => Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: AppSpacing.xs,
                                          ),
                                          child: _buildCard(
                                            context,
                                            vm,
                                            course,
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(
    BuildContext context,
    CoursesViewModel vm,
    CourseItem course,
  ) {
    return CourseListCard(
      course: course,
      activeTaskCount: vm.activeTaskCountFor(course.id),
      letterGrade: vm.letterGradeFor(course),
      onTap: () => context.pushNamed(
        AppRoutes.courseDetail,
        pathParameters: {'courseId': course.id},
      ),
      onEdit: () => context.pushNamed(
        AppRoutes.editCourse,
        pathParameters: {'courseId': course.id},
      ),
      onArchive: () => _handleArchive(context, vm, course),
      onUnarchive: () => _handleUnarchive(context, vm, course),
      onDelete: () => _confirmDelete(context, vm, course),
    );
  }
}
