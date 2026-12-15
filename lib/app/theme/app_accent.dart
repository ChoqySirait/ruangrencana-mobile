import 'package:material_ui/material_ui.dart';

import '../../core/platform/dynamic_color_service.dart';
import 'app_colors.dart';

/// Preset warna aksen kurasi RuangRencana.
///
/// Seluruh preset menghasilkan [ColorScheme] terang dan gelap dengan
/// `DynamicSchemeVariant.fidelity`, dengan penyesuaian khusus pada preset
/// bawaan [AppAccent.navy] agar identitas `#17324D` + `#2D8C83` terjaga tepat.
enum AppAccent {
  navy(
    key: 'navy',
    label: 'Navy',
    seedColor: AppColors.seedNavy,
    swatchColor: AppColors.primaryNavy,
  ),
  teal(
    key: 'teal',
    label: 'Teal',
    seedColor: AppColors.seedTeal,
    swatchColor: AppColors.seedTeal,
  ),
  samudra(
    key: 'samudra',
    label: 'Samudra',
    seedColor: AppColors.seedSamudra,
    swatchColor: AppColors.seedSamudra,
  ),
  lavender(
    key: 'lavender',
    label: 'Lavender',
    seedColor: AppColors.seedLavender,
    swatchColor: AppColors.seedLavender,
  ),
  daun(
    key: 'daun',
    label: 'Daun',
    seedColor: AppColors.seedDaun,
    swatchColor: AppColors.seedDaun,
  ),
  senja(
    key: 'senja',
    label: 'Senja',
    seedColor: AppColors.seedSenja,
    swatchColor: AppColors.seedSenja,
  );

  const AppAccent({
    required this.key,
    required this.label,
    required this.seedColor,
    required this.swatchColor,
  });

  final String key;
  final String label;
  final Color seedColor;
  final Color swatchColor;

  /// Mengonversi kunci penyimpanan [AppSettings.accentKey] menjadi [AppAccent].
  static AppAccent fromKey(String? key) {
    for (final accent in AppAccent.values) {
      if (accent.key == key) return accent;
    }
    return AppAccent.navy;
  }

  /// Membentuk [ColorScheme] sesuai kecerahan, aksen, dan dukungan Material You.
  static ColorScheme buildColorScheme({
    required Brightness brightness,
    required AppAccent accent,
    DynamicColorPalette? dynamicPalette,
    bool useDynamicColor = false,
  }) {
    if (useDynamicColor && dynamicPalette != null) {
      return ColorScheme.fromSeed(
        seedColor: dynamicPalette.primary,
        brightness: brightness,
        dynamicSchemeVariant: DynamicSchemeVariant.tonalSpot,
      );
    }

    final base = ColorScheme.fromSeed(
      seedColor: accent.seedColor,
      brightness: brightness,
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
    );

    if (accent == AppAccent.navy) {
      if (brightness == Brightness.light) {
        return base.copyWith(
          primary: AppColors.primaryNavy,
          onPrimary: const Color(0xFFFFFFFF),
          primaryContainer: const Color(0xFFD8E6F4),
          onPrimaryContainer: const Color(0xFF0E2338),
          secondary: const Color(0xFF1F746C),
          onSecondary: const Color(0xFFFFFFFF),
          secondaryContainer: const Color(0xFFD9F2EE),
          onSecondaryContainer: const Color(0xFF0B443E),
          surface: AppColors.lightSurface,
          onSurface: AppColors.lightOnSurface,
          onSurfaceVariant: AppColors.lightOnSurfaceVariant,
          surfaceContainerLowest: AppColors.lightSurfaceLowest,
          surfaceContainerLow: AppColors.lightSurfaceLow,
          surfaceContainer: AppColors.lightSurfaceContainer,
          surfaceContainerHigh: AppColors.lightSurfaceHigh,
          surfaceContainerHighest: AppColors.lightSurfaceHighest,
          outline: AppColors.lightOutline,
          outlineVariant: AppColors.lightOutlineVariant,
        );
      }

      return base.copyWith(
        primary: const Color(0xFF9AC5F0),
        onPrimary: const Color(0xFF0B2540),
        primaryContainer: const Color(0xFF1E3E5E),
        onPrimaryContainer: const Color(0xFFD8E8F8),
        secondary: const Color(0xFF67CFC5),
        onSecondary: const Color(0xFF003732),
        secondaryContainer: const Color(0xFF134B45),
        onSecondaryContainer: const Color(0xFFB5F2EB),
        surface: AppColors.darkSurface,
        onSurface: AppColors.darkOnSurface,
        onSurfaceVariant: AppColors.darkOnSurfaceVariant,
        surfaceContainerLowest: AppColors.darkSurfaceLowest,
        surfaceContainerLow: AppColors.darkSurfaceLow,
        surfaceContainer: AppColors.darkSurfaceContainer,
        surfaceContainerHigh: AppColors.darkSurfaceHigh,
        surfaceContainerHighest: AppColors.darkSurfaceHighest,
        outline: AppColors.darkOutline,
        outlineVariant: AppColors.darkOutlineVariant,
      );
    }

    // Pastikan kontras permukaan tetap tenang & konsisten di seluruh aksen
    if (brightness == Brightness.light) {
      return base.copyWith(
        surface: AppColors.lightSurface,
        surfaceContainerLowest: AppColors.lightSurfaceLowest,
        surfaceContainerLow: AppColors.lightSurfaceLow,
      );
    }

    return base;
  }
}
