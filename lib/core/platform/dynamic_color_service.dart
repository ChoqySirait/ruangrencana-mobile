import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../errors/error_mapper.dart';

/// Hasil pembacaan warna dinamis Material You dari perangkat Android 12+.
class DynamicColorPalette {
  const DynamicColorPalette({
    required this.primary,
    this.secondary,
    this.tertiary,
  });

  final Color primary;
  final Color? secondary;
  final Color? tertiary;
}

/// Kontrak layanan pembacaan warna dinamis Material You (Android 12+).
///
/// Sengaja dibuat memakai platform channel ringan agar kompatibel 100%
/// dengan `package:material_ui/material_ui.dart` tanpa konflik tipe paket
/// pihak ketiga.
abstract class DynamicColorService {
  bool get isSupported;
  DynamicColorPalette? get palette;
  Future<DynamicColorPalette?> load();
}

/// Implementasi platform channel untuk membaca warna wallpaper Android 12+.
class PlatformDynamicColorService implements DynamicColorService {
  PlatformDynamicColorService({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(_channelName);

  static const String _channelName =
      'com.ruangrencana.ruangrencana/dynamic_color';

  final MethodChannel _channel;
  DynamicColorPalette? _palette;
  bool _supported = false;

  @override
  bool get isSupported => _supported;

  @override
  DynamicColorPalette? get palette => _palette;

  @override
  Future<DynamicColorPalette?> load() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      _supported = false;
      _palette = null;
      return null;
    }

    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'getDynamicSeedColors',
      );
      if (raw == null || raw['supported'] != true) {
        _supported = false;
        _palette = null;
        return null;
      }

      final primaryArgb = raw['primary'] as int?;
      if (primaryArgb == null) {
        _supported = false;
        _palette = null;
        return null;
      }

      final secondaryArgb = raw['secondary'] as int?;
      final tertiaryArgb = raw['tertiary'] as int?;

      _supported = true;
      _palette = DynamicColorPalette(
        primary: Color(primaryArgb),
        secondary: secondaryArgb != null ? Color(secondaryArgb) : null,
        tertiary: tertiaryArgb != null ? Color(tertiaryArgb) : null,
      );
      return _palette;
    } on MissingPluginException {
      _supported = false;
      _palette = null;
      return null;
    } catch (e, st) {
      AppLogger.warn(
        'DynamicColorService',
        'Gagal membaca warna Material You dari perangkat',
        e,
      );
      debugPrintStack(stackTrace: st);
      _supported = false;
      _palette = null;
      return null;
    }
  }
}

/// Implementasi in-memory / statis untuk pengujian atau perangkat tanpa dukungan.
class StaticDynamicColorService implements DynamicColorService {
  const StaticDynamicColorService({this.palette});

  @override
  final DynamicColorPalette? palette;

  @override
  bool get isSupported => palette != null;

  @override
  Future<DynamicColorPalette?> load() async => palette;
}
