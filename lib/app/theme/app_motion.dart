import 'package:material_ui/material_ui.dart';

/// Token durasi, kurva Material 3, dan status "Kurangi animasi" aplikasi.
///
/// Seluruh komponen motion di `lib/core/widgets/motion/` wajib membaca
/// [AppMotion.of] sehingga saat `reduceMotion` aplikasi atau pengaturan
/// aksesibilitas sistem (`MediaQuery.disableAnimations`) aktif, gerak
/// otomatis diganti fade singkat atau dihentikan tanpa memblokir input.
abstract final class AppMotion {
  // Durasi standar (selalu ≤ 500 ms sesuai panduan motion M3)
  static const Duration instant = Duration.zero;
  static const Duration micro = Duration(milliseconds: 120);
  static const Duration short = Duration(milliseconds: 160);
  static const Duration short2 = Duration(milliseconds: 200);
  static const Duration medium = Duration(milliseconds: 280);
  static const Duration medium2 = Duration(milliseconds: 350);
  static const Duration long = Duration(milliseconds: 450);

  // Durasi pergantian tema
  static const Duration themeChange = medium;

  // Jeda stagger daftar (dibatasi maksimal 8 item pertama)
  static const Duration staggerDelay = Duration(milliseconds: 32);
  static const int maxStaggerItems = 8;

  // Kurva Material 3
  static const Curve emphasized = Cubic(0.2, 0.0, 0.0, 1.0);
  static const Curve emphasizedDecelerate = Easing.emphasizedDecelerate;
  static const Curve emphasizedAccelerate = Easing.emphasizedAccelerate;
  static const Curve standard = Easing.standard;

  /// Mengambil konfigurasi motion aktif untuk [context] dengan menggabungkan
  /// preferensi aplikasi (`AppMotionScope`) dan aksesibilitas sistem.
  static AppMotionConfig of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppMotionScope>();
    final systemDisabled = MediaQuery.disableAnimationsOf(context);
    final appReduced = scope?.reduceMotion ?? false;
    return AppMotionConfig(isReduced: systemDisabled || appReduced);
  }
}

/// Konfigurasi motion efektif yang diringkas per [BuildContext].
@immutable
class AppMotionConfig {
  const AppMotionConfig({required this.isReduced});

  final bool isReduced;

  /// Mengembalikan [Duration.zero] (atau [reduced]) saat animasi dikurangi.
  Duration duration(Duration normal, {Duration reduced = Duration.zero}) {
    return isReduced ? reduced : normal;
  }

  /// Mengganti gerak spasial dengan fade singkat saat animasi dikurangi.
  Duration fadeDuration(Duration normal) {
    return isReduced ? const Duration(milliseconds: 90) : normal;
  }

  /// Kurva linear saat animasi dikurangi agar tidak ada pantulan/akselerasi.
  Curve curve(Curve normal) {
    return isReduced ? Curves.linear : normal;
  }
}

/// InheritedWidget untuk menyebarkan preferensi `AppSettings.reduceMotion`
/// ke seluruh pohon widget secara efisien.
class AppMotionScope extends InheritedWidget {
  const AppMotionScope({
    required this.reduceMotion,
    required super.child,
    super.key,
  });

  final bool reduceMotion;

  @override
  bool updateShouldNotify(AppMotionScope oldWidget) {
    return oldWidget.reduceMotion != reduceMotion;
  }
}
