import 'dart:async';

import 'package:flutter/services.dart';

/// Pembungkus umpan balik haptik halus untuk interaksi penting
/// (centang tugas, perpindahan tab/segmen, aksi destruktif/konfirmasi).
abstract final class AppHaptics {
  static void selection() {
    unawaited(HapticFeedback.selectionClick());
  }

  static void light() {
    unawaited(HapticFeedback.lightImpact());
  }

  static void medium() {
    unawaited(HapticFeedback.mediumImpact());
  }
}
