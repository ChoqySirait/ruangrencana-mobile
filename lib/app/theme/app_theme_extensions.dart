import 'package:material_ui/material_ui.dart';

import 'app_course_colors.dart';
import 'app_motion.dart';
import 'app_semantic_colors.dart';

/// Ekstensi ergonomis pada [BuildContext] untuk mengakses token tema,
/// warna semantik, palet mata kuliah, dan konfigurasi motion.
extension AppThemeContext on BuildContext {
  ThemeData get theme => Theme.of(this);
  ColorScheme get colorScheme => Theme.of(this).colorScheme;
  TextTheme get textTheme => Theme.of(this).textTheme;
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;

  AppSemanticColors get semanticColors =>
      Theme.of(this).extension<AppSemanticColors>() ??
      AppSemanticColors.fromBrightness(Theme.of(this).brightness);

  AppCourseColors get courseColors =>
      Theme.of(this).extension<AppCourseColors>() ??
      AppCourseColors.fromBrightness(Theme.of(this).brightness);

  AppMotionConfig get motion => AppMotion.of(this);
}
