import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_course_colors.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../data/models/assignment_item.dart';

/// Satu opsi ikon kurasi untuk kategori tugas.
@immutable
class TaskCategoryIconOption {
  const TaskCategoryIconOption({
    required this.key,
    required this.label,
    required this.icon,
  });

  final String key;
  final String label;
  final IconData icon;
}

/// Pasangan warna identitas (strip/titik + container + onContainer) untuk satu tugas.
@immutable
class TaskAccentPalette {
  const TaskAccentPalette({
    required this.accent,
    required this.container,
    required this.onContainer,
  });

  final Color accent;
  final Color container;
  final Color onContainer;
}

/// Pemetaan ikon dan resolusi warna kurasi untuk kategori & tugas
/// yang konsisten di mode terang maupun gelap tanpa literal warna.
abstract final class TaskCategoryVisuals {
  static const List<TaskCategoryIconOption> curatedIcons = [
    TaskCategoryIconOption(
      key: 'assignment',
      label: 'Tugas',
      icon: Icons.assignment_outlined,
    ),
    TaskCategoryIconOption(
      key: 'quiz',
      label: 'Kuis',
      icon: Icons.quiz_outlined,
    ),
    TaskCategoryIconOption(
      key: 'science',
      label: 'Praktikum',
      icon: Icons.science_outlined,
    ),
    TaskCategoryIconOption(
      key: 'folder',
      label: 'Proyek',
      icon: Icons.folder_outlined,
    ),
    TaskCategoryIconOption(
      key: 'school',
      label: 'Ujian',
      icon: Icons.school_outlined,
    ),
    TaskCategoryIconOption(
      key: 'groups',
      label: 'Organisasi',
      icon: Icons.groups_outlined,
    ),
    TaskCategoryIconOption(
      key: 'person',
      label: 'Pribadi',
      icon: Icons.person_outline_rounded,
    ),
    TaskCategoryIconOption(
      key: 'menu_book',
      label: 'Bacaan',
      icon: Icons.menu_book_outlined,
    ),
    TaskCategoryIconOption(
      key: 'code',
      label: 'Koding',
      icon: Icons.code_rounded,
    ),
    TaskCategoryIconOption(
      key: 'work',
      label: 'Kerja',
      icon: Icons.work_outline_rounded,
    ),
    TaskCategoryIconOption(
      key: 'event',
      label: 'Agenda',
      icon: Icons.event_outlined,
    ),
    TaskCategoryIconOption(
      key: 'star',
      label: 'Penting',
      icon: Icons.star_outline_rounded,
    ),
    TaskCategoryIconOption(
      key: 'lightbulb',
      label: 'Ide',
      icon: Icons.lightbulb_outline_rounded,
    ),
    TaskCategoryIconOption(
      key: 'home',
      label: 'Rumah',
      icon: Icons.home_outlined,
    ),
    TaskCategoryIconOption(
      key: 'label',
      label: 'Label',
      icon: Icons.label_outline_rounded,
    ),
  ];

  static IconData iconFor(String? iconKey) {
    if (iconKey == null || iconKey.trim().isEmpty) {
      return Icons.label_outline_rounded;
    }
    for (final option in curatedIcons) {
      if (option.key == iconKey) return option.icon;
    }
    return Icons.label_outline_rounded;
  }

  /// Resolusi warna kategori memakai palet kurasi 12 warna [AppCourseColors].
  static CourseColorToken resolveCategoryColor(
    BuildContext context, {
    int? colorValue,
    required String name,
  }) {
    return CourseColor.resolve(context, colorValue: colorValue, code: name);
  }

  /// Resolusi warna identitas satu tugas:
  /// 1. Jika terikat mata kuliah → warna mata kuliah.
  /// 2. Jika tugas pribadi berkategori → warna kategori.
  /// 3. Jika tugas pribadi tanpa kategori → warna sekunder tema aktif.
  static TaskAccentPalette resolveAssignmentAccent(
    BuildContext context,
    AssignmentItem item,
  ) {
    if (!item.isPersonal) {
      final token = CourseColor.resolve(
        context,
        colorValue: item.courseColorValue,
        code: item.courseCode.isNotEmpty ? item.courseCode : item.courseName,
      );
      return TaskAccentPalette(
        accent: token.accent,
        container: token.container,
        onContainer: token.onContainer,
      );
    }

    if (item.categoryId != null ||
        (item.categoryName != null && item.categoryName!.trim().isNotEmpty)) {
      final token = CourseColor.resolve(
        context,
        colorValue: item.categoryColorValue,
        code: item.categoryName ?? 'Kategori',
      );
      return TaskAccentPalette(
        accent: token.accent,
        container: token.container,
        onContainer: token.onContainer,
      );
    }

    final scheme = context.colorScheme;
    return TaskAccentPalette(
      accent: scheme.secondary,
      container: scheme.secondaryContainer,
      onContainer: scheme.onSecondaryContainer,
    );
  }
}
