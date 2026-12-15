import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:ruangrencana/app/router/app_router.dart';
import 'package:ruangrencana/app/theme/app_spacing.dart';
import 'package:ruangrencana/app/theme/app_theme_extensions.dart';
import 'package:ruangrencana/core/widgets/app_bottom_sheet.dart';
import 'package:ruangrencana/core/widgets/app_card.dart';
import 'package:ruangrencana/core/widgets/app_snackbar.dart';
import 'package:ruangrencana/core/widgets/course_color_widgets.dart';
import 'package:ruangrencana/core/widgets/empty_state.dart';
import 'package:ruangrencana/core/widgets/motion/fade_slide_in.dart';
import 'package:ruangrencana/core/widgets/status_badge.dart';
import 'package:ruangrencana/features/courses/data/models/course_item.dart';
import 'package:ruangrencana/features/courses/presentation/view_models/courses_view_model.dart';

/// Layar Daftar Mata Kuliah dengan filter berbasis semester dan status arsip.
class CoursesView extends StatelessWidget {
  const CoursesView({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CoursesViewModel>();
    final semesters = vm.availableSemesters;
    final selectedTerm = vm.currentSelectedSemester;
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Mata Kuliah'),
        actions: [
          IconButton(
            icon: const Icon(Icons.archive_outlined),
            tooltip: vm.showArchived
                ? 'Tampilkan Mata Kuliah Aktif'
                : 'Tampilkan Arsip',
            color: vm.showArchived ? colorScheme.primary : null,
            onPressed: vm.toggleShowArchived,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.pushNamed(AppRoutes.addCourse),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Mata Kuliah'),
      ),
      body: Column(
        children: [
          // Bar Pemilih Semester & Pencarian
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.pageHorizontal,
              vertical: AppSpacing.xs,
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: selectedTerm?.id,
                        decoration: const InputDecoration(
                          labelText: 'Semester',
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xs,
                          ),
                        ),
                        items: semesters.map((term) {
                          return DropdownMenuItem<int>(
                            value: term.id,
                            child: Text(
                              '${term.fullLabel}${term.isActive ? ' (Aktif)' : ''}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                        onChanged: (val) => vm.selectSemester(val),
                      ),
                    ),
                  ],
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
              ],
            ),
          ),

          if (vm.showArchived)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.pageHorizontal,
                vertical: AppSpacing.xs,
              ),
              color: colorScheme.surfaceContainer,
              child: Row(
                children: [
                  Icon(
                    Icons.archive_outlined,
                    size: 16,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      'Menampilkan mata kuliah yang diarsipkan',
                      style: textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),

          Expanded(
            child: vm.isLoading
                ? const Center(child: CircularProgressIndicator())
                : vm.courses.isEmpty
                ? Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: EmptyState(
                        icon: Icons.school_outlined,
                        title: vm.showArchived
                            ? 'Tidak ada mata kuliah diarsipkan'
                            : 'Belum ada mata kuliah pada semester ini',
                        description: vm.showArchived
                            ? 'Mata kuliah yang Anda arsipkan akan muncul di sini.'
                            : 'Tambahkan mata kuliah untuk mulai menyusun jadwal dan bobot penilaian.',
                        actionLabel: vm.showArchived
                            ? null
                            : 'Tambah Mata Kuliah',
                        actionIcon: Icons.add_rounded,
                        onAction: vm.showArchived
                            ? null
                            : () => context.pushNamed(AppRoutes.addCourse),
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: () async => vm.loadCourses(),
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.pageHorizontal,
                        AppSpacing.xs,
                        AppSpacing.pageHorizontal,
                        88,
                      ),
                      itemCount: vm.courses.length,
                      itemBuilder: (context, index) {
                        final course = vm.courses[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: FadeSlideIn(
                            staggerIndex: index,
                            child: _CourseItemCard(
                              course: course,
                              isArchived: vm.showArchived,
                              onTap: () => context.pushNamed(
                                AppRoutes.courseDetail,
                                pathParameters: {'courseId': course.id},
                              ),
                              onEdit: () => context.pushNamed(
                                AppRoutes.editCourse,
                                pathParameters: {'courseId': course.id},
                              ),
                              onArchive: () => vm.archiveCourse(course.id),
                              onUnarchive: () => vm.unarchiveCourse(course.id),
                              onDelete: () async {
                                final confirm = await showConfirmSheet(
                                  context: context,
                                  title: 'Hapus Mata Kuliah?',
                                  message:
                                      'Apakah Anda yakin ingin menghapus "${course.name}"? '
                                      'Jadwal dan komponen penilaian terkait akan dihapus.',
                                  confirmLabel: 'Hapus Mata Kuliah',
                                );

                                if (confirm && context.mounted) {
                                  final success = await vm.deleteCourse(
                                    course.id,
                                    force: true,
                                  );
                                  if (context.mounted && success) {
                                    AppSnackbar.show(
                                      context,
                                      'Mata kuliah "${course.name}" berhasil dihapus.',
                                    );
                                  }
                                }
                              },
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

class _CourseItemCard extends StatelessWidget {
  const _CourseItemCard({
    required this.course,
    required this.isArchived,
    required this.onTap,
    required this.onEdit,
    required this.onArchive,
    required this.onUnarchive,
    required this.onDelete,
  });

  final CourseItem course;
  final bool isArchived;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onArchive;
  final VoidCallback onUnarchive;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final calc = course.gradeCalculation;
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final isReducedMotion = context.motion.isReduced;

    Widget codeChip = CourseChip(
      label: course.code,
      courseCode: course.code,
      colorValue: course.colorValue,
    );
    if (!isReducedMotion) {
      codeChip = Hero(
        tag: 'course-chip-${course.id}',
        child: Material(type: MaterialType.transparency, child: codeChip),
      );
    }

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xxs,
                  children: [
                    codeChip,
                    StatusBadge(
                      label: '${course.sks} SKS',
                      tone: StatusTone.neutral,
                    ),
                    if (isArchived)
                      const StatusBadge(
                        label: 'Diarsipkan',
                        tone: StatusTone.warning,
                      )
                    else
                      StatusBadge(
                        label: calc.isFinalReady ? 'Final' : 'Sementara',
                        tone: calc.isFinalReady
                            ? StatusTone.success
                            : StatusTone.neutral,
                      ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Opsi mata kuliah',
                onSelected: (val) {
                  switch (val) {
                    case 'edit':
                      onEdit();
                      break;
                    case 'archive':
                      onArchive();
                      break;
                    case 'unarchive':
                      onUnarchive();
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
                        Icon(Icons.edit_outlined, size: 18),
                        SizedBox(width: 8),
                        Text('Edit'),
                      ],
                    ),
                  ),
                  if (!isArchived)
                    const PopupMenuItem(
                      value: 'archive',
                      child: Row(
                        children: [
                          Icon(Icons.archive_outlined, size: 18),
                          SizedBox(width: 8),
                          Text('Arsipkan'),
                        ],
                      ),
                    )
                  else
                    const PopupMenuItem(
                      value: 'unarchive',
                      child: Row(
                        children: [
                          Icon(Icons.unarchive_outlined, size: 18),
                          SizedBox(width: 8),
                          Text('Buka Arsip'),
                        ],
                      ),
                    ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                          color: semantic.danger,
                        ),
                        const SizedBox(width: 8),
                        Text('Hapus', style: TextStyle(color: semantic.danger)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(course.name, style: textTheme.titleMedium),
          if (course.lecturer.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text(course.lecturer, style: textTheme.bodySmall),
          ],
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Icon(
                Icons.schedule_rounded,
                size: 14,
                color: colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: AppSpacing.xxs),
              Expanded(
                child: Text(
                  course.scheduleLabel,
                  style: textTheme.bodySmall,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
