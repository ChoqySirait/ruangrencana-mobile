import 'package:material_ui/material_ui.dart';

/// Token radius sudut konsisten berbasis Material 3.
abstract final class AppRadius {
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 28;
  static const double pill = 999;

  static const BorderRadius circularXs = BorderRadius.all(Radius.circular(xs));
  static const BorderRadius circularSm = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius circularMd = BorderRadius.all(Radius.circular(md));
  static const BorderRadius circularLg = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius circularXl = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius circularPill = BorderRadius.all(
    Radius.circular(pill),
  );
  static const BorderRadius sheetTop = BorderRadius.vertical(
    top: Radius.circular(xl),
  );
}

/// Token elevasi minimal (hierarki utama tetap memakai lapisan permukaan).
abstract final class AppElevation {
  static const double none = 0;
  static const double subtle = 1;
  static const double raised = 2;
  static const double modal = 3;
}
