import 'app_radius.dart';

/// Sistem jarak berbasis kelipatan 8 poin (8-point spacing system)
/// untuk menjaga konsistensi ritme tata letak di seluruh layar.
abstract final class AppSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 40;

  // Padding halaman standar
  static const double pageHorizontal = md;
  static const double pageVertical = md;

  // Alias radius menuju AppRadius untuk kompatibilitas
  static const double radiusSm = AppRadius.xs;
  static const double radiusMd = AppRadius.sm;
  static const double radiusLg = AppRadius.md;
  static const double radiusXl = AppRadius.lg;
  static const double radiusSheet = AppRadius.xl;
  static const double radiusPill = AppRadius.pill;
}
