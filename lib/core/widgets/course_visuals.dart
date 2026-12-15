import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_course_colors.dart';
import '../../app/theme/app_motion.dart';
import '../../app/theme/app_radius.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_theme_extensions.dart';
import 'color_swatch_picker.dart';
import 'motion/app_haptics.dart';

/// Satu opsi ikon akademik terkurasi untuk identitas mata kuliah.
@immutable
class CourseIconOption {
  const CourseIconOption({
    required this.key,
    required this.label,
    required this.icon,
  });

  final String key;
  final String label;
  final IconData icon;
}

/// Utilitas terpusat untuk 16 ikon akademik dan pemilih warna mata kuliah
/// berbasis [AppCourseColors] yang dipakai konsisten lintas fitur.
abstract final class CourseVisuals {
  static const String defaultIconKey = 'book';

  /// 16 ikon akademik terkurasi untuk beragam rumpun ilmu mahasiswa Indonesia.
  static const List<CourseIconOption> iconOptions = [
    CourseIconOption(key: 'book', label: 'Buku', icon: Icons.menu_book_rounded),
    CourseIconOption(
      key: 'school',
      label: 'Kuliah',
      icon: Icons.school_rounded,
    ),
    CourseIconOption(key: 'code', label: 'Komputer', icon: Icons.code_rounded),
    CourseIconOption(
      key: 'science',
      label: 'Sains',
      icon: Icons.science_rounded,
    ),
    CourseIconOption(
      key: 'math',
      label: 'Matematika',
      icon: Icons.calculate_rounded,
    ),
    CourseIconOption(
      key: 'analytics',
      label: 'Statistika',
      icon: Icons.analytics_rounded,
    ),
    CourseIconOption(
      key: 'engineering',
      label: 'Teknik',
      icon: Icons.engineering_rounded,
    ),
    CourseIconOption(
      key: 'architecture',
      label: 'Desain',
      icon: Icons.architecture_rounded,
    ),
    CourseIconOption(
      key: 'economy',
      label: 'Ekonomi',
      icon: Icons.trending_up_rounded,
    ),
    CourseIconOption(key: 'law', label: 'Hukum', icon: Icons.balance_rounded),
    CourseIconOption(
      key: 'health',
      label: 'Kesehatan',
      icon: Icons.medical_services_rounded,
    ),
    CourseIconOption(
      key: 'language',
      label: 'Bahasa',
      icon: Icons.translate_rounded,
    ),
    CourseIconOption(key: 'art', label: 'Seni', icon: Icons.palette_rounded),
    CourseIconOption(
      key: 'history',
      label: 'Sejarah',
      icon: Icons.account_balance_rounded,
    ),
    CourseIconOption(
      key: 'global',
      label: 'Jaringan',
      icon: Icons.public_rounded,
    ),
    CourseIconOption(
      key: 'psychology',
      label: 'Riset',
      icon: Icons.psychology_rounded,
    ),
  ];

  /// Mengembalikan [IconData] untuk [iconKey]; fallback ke `menu_book_rounded`.
  static IconData iconFor(String? iconKey) {
    if (iconKey == null || iconKey.trim().isEmpty) {
      return Icons.menu_book_rounded;
    }
    for (final option in iconOptions) {
      if (option.key == iconKey) return option.icon;
    }
    return Icons.menu_book_rounded;
  }

  /// Mengembalikan [IconData?] hanya bila pengguna memilih ikon secara eksplisit.
  static IconData? optionalIconFor(String? iconKey) {
    if (iconKey == null || iconKey.trim().isEmpty) return null;
    return iconFor(iconKey);
  }

  /// Membangun daftar opsi untuk [ColorSwatchPicker] dari palet [AppCourseColors] aktif.
  static List<ColorSwatchOption<int>> colorSwatchOptions(BuildContext context) {
    final palette = context.courseColors.palette;
    return palette
        .map(
          (token) => ColorSwatchOption<int>(
            value: token.storageValue,
            label: token.name,
            color: token.accent,
          ),
        )
        .toList(growable: false);
  }
}

/// Lencana ikon bulat/kotak lembut berwarna identitas mata kuliah.
class CourseIconBadge extends StatelessWidget {
  const CourseIconBadge({
    required this.courseCode,
    this.colorValue,
    this.iconKey,
    this.size = 40,
    this.iconSize = 20,
    super.key,
  });

  final String courseCode;
  final int? colorValue;
  final String? iconKey;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final token = CourseColor.resolve(
      context,
      colorValue: colorValue,
      code: courseCode,
    );

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: token.container,
        borderRadius: AppRadius.circularSm,
      ),
      child: Icon(
        CourseVisuals.iconFor(iconKey),
        size: iconSize,
        color: token.onContainer,
      ),
    );
  }
}

/// Grid pemilih 16 ikon akademik dengan target sentuh ≥ 48×48 dp dan animasi halus.
class CourseIconPicker extends StatelessWidget {
  const CourseIconPicker({
    required this.selectedIconKey,
    required this.previewColorToken,
    required this.onSelected,
    super.key,
  });

  final String? selectedIconKey;
  final CourseColorToken previewColorToken;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final motion = context.motion;
    final activeKey = selectedIconKey ?? CourseVisuals.defaultIconKey;

    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: CourseVisuals.iconOptions
          .map((option) {
            final isSelected = option.key == activeKey;
            return Semantics(
              button: true,
              selected: isSelected,
              label: 'Ikon ${option.label}',
              child: Tooltip(
                message: option.label,
                child: InkWell(
                  onTap: () {
                    AppHaptics.selection();
                    onSelected(option.key);
                  },
                  borderRadius: AppRadius.circularSm,
                  child: AnimatedContainer(
                    duration: motion.duration(AppMotion.short),
                    curve: motion.curve(AppMotion.emphasized),
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? previewColorToken.container
                          : colorScheme.surfaceContainerLow,
                      borderRadius: AppRadius.circularSm,
                      border: Border.all(
                        color: isSelected
                            ? previewColorToken.accent
                            : colorScheme.outlineVariant,
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: Icon(
                      option.icon,
                      size: 22,
                      color: isSelected
                          ? previewColorToken.onContainer
                          : colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            );
          })
          .toList(growable: false),
    );
  }
}
