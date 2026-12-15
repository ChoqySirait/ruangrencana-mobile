import 'package:material_ui/material_ui.dart';

/// Palet warna mentah internal RuangRencana.
///
/// **PENTING**: Berkas ini hanya boleh diimpor di dalam `lib/app/theme/`.
/// Widget fitur dan komponen bersama wajib mengambil warna dari
/// `Theme.of(context).colorScheme`, `AppSemanticColors`, atau `AppCourseColors`.
abstract final class AppColors {
  // Identitas merek utama
  static const Color primaryNavy = Color(0xFF17324D);
  static const Color secondaryTeal = Color(0xFF2D8C83);

  // Seed preset aksen kurasi
  static const Color seedNavy = primaryNavy;
  static const Color seedTeal = secondaryTeal;
  static const Color seedSamudra = Color(0xFF1D6FA5);
  static const Color seedLavender = Color(0xFF6C5CE7);
  static const Color seedDaun = Color(0xFF2E7D4F);
  static const Color seedSenja = Color(0xFFC86428);

  // Permukaan netral mode terang (navy default)
  static const Color lightBackground = Color(0xFFF6F8FB);
  static const Color lightSurface = Color(0xFFF6F8FB);
  static const Color lightSurfaceLowest = Color(0xFFFFFFFF);
  static const Color lightSurfaceLow = Color(0xFFFFFFFF);
  static const Color lightSurfaceContainer = Color(0xFFEEF2F7);
  static const Color lightSurfaceHigh = Color(0xFFE5ECF4);
  static const Color lightSurfaceHighest = Color(0xFFDCE4EE);
  static const Color lightOutline = Color(0xFF717D8C);
  static const Color lightOutlineVariant = Color(0xFFD9E1EB);
  static const Color lightOnSurface = Color(0xFF16202A);
  static const Color lightOnSurfaceVariant = Color(0xFF4F5D6E);

  // Permukaan netral mode gelap (navy default)
  static const Color darkSurface = Color(0xFF0F141A);
  static const Color darkSurfaceLowest = Color(0xFF0A0E13);
  static const Color darkSurfaceLow = Color(0xFF151C24);
  static const Color darkSurfaceContainer = Color(0xFF1B242E);
  static const Color darkSurfaceHigh = Color(0xFF232D39);
  static const Color darkSurfaceHighest = Color(0xFF2B3745);
  static const Color darkOutline = Color(0xFF8896A6);
  static const Color darkOutlineVariant = Color(0xFF2E3B4A);
  static const Color darkOnSurface = Color(0xFFE8EEF5);
  static const Color darkOnSurfaceVariant = Color(0xFFAAB7C6);

  // Alias sementara untuk transisi Gelombang A → Gelombang B
  // (akan dihapus dari pemakaian di luar lib/app/theme pada Gelombang B)
  static const Color background = lightBackground;
  static const Color surface = lightSurfaceLowest;
  static const Color surfaceSubtle = lightSurfaceContainer;
  static const Color border = lightOutlineVariant;
  static const Color textPrimary = lightOnSurface;
  static const Color textSecondary = lightOnSurfaceVariant;
  static const Color textOnPrimary = Color(0xFFFFFFFF);
  static const Color warning = Color(0xFF9A6300);
  static const Color error = Color(0xFFB42318);
  static const Color success = Color(0xFF1E756D);
  static const Color primarySoft = Color(0xFFE6EEF6);
  static const Color secondarySoft = Color(0xFFE2F4F1);
  static const Color warningSoft = Color(0xFFFEF3DC);
  static const Color errorSoft = Color(0xFFFEECEB);
}
