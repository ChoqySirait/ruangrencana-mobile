import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_accent.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../../../core/platform/dynamic_color_service.dart';
import '../../../../core/settings/app_settings.dart';
import '../../../../core/settings/settings_repository.dart';
import '../../../tasks/data/models/assignment_item.dart';

/// ViewModel untuk Pengaturan aplikasi, termasuk seksi Tampilan (tema, aksen,
/// Material You, skala teks, dan kurangi animasi).
class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel({
    required this.repository,
    required this.dynamicColorService,
  }) : _settings = repository.current {
    _sub = repository.watch().listen(_onSettingsChanged);
  }

  final SettingsRepository repository;
  final DynamicColorService dynamicColorService;

  StreamSubscription<AppSettings>? _sub;
  AppSettings _settings;
  String? _errorMessage;
  bool _disposed = false;

  AppSettings get settings => _settings;
  String? get errorMessage => _errorMessage;

  AppAccent get currentAccent => AppAccent.fromKey(_settings.accentKey);
  bool get isDynamicColorSupported => dynamicColorService.isSupported;
  DynamicColorPalette? get dynamicPalette => dynamicColorService.palette;

  /// Label ringkas tema aktif untuk ditampilkan di halaman utama Pengaturan.
  String get themeModeLabel => switch (_settings.themeMode) {
    ThemeMode.light => 'Terang',
    ThemeMode.dark => 'Gelap',
    ThemeMode.system => 'Ikuti sistem',
  };

  /// Ringkasan tampilan aktif (mis. "Sistem • Navy" atau "Gelap • Material You").
  String get appearanceSummary {
    final colorLabel = (_settings.useDynamicColor && isDynamicColorSupported)
        ? 'Material You'
        : currentAccent.label;
    return '$themeModeLabel • $colorLabel';
  }

  /// Ringkasan pengaturan tugas aktif untuk halaman utama Pengaturan.
  String get taskSettingsSummary {
    return '${_settings.defaultTaskGrouping.label} • ${_settings.urgentThresholdHours} jam';
  }

  Future<bool> setThemeMode(ThemeMode mode) {
    return _mutate((current) => current.copyWith(themeMode: mode));
  }

  Future<bool> setAccent(AppAccent accent) {
    return _mutate((current) => current.copyWith(accentKey: accent.key));
  }

  Future<bool> setUseDynamicColor(bool enabled) {
    return _mutate((current) => current.copyWith(useDynamicColor: enabled));
  }

  Future<bool> setTextScale(double scale) {
    final safeScale = AppSettings.allowedTextScales.contains(scale)
        ? scale
        : 1.0;
    return _mutate((current) => current.copyWith(textScale: safeScale));
  }

  Future<bool> setReduceMotion(bool enabled) {
    return _mutate((current) => current.copyWith(reduceMotion: enabled));
  }

  // --- Pengaturan Tugas ---

  Future<bool> setDefaultTaskSort(AssignmentSort sort) {
    return _mutate((current) => current.copyWith(defaultTaskSort: sort));
  }

  Future<bool> setDefaultTaskGrouping(TaskGroupingMode mode) {
    return _mutate((current) => current.copyWith(defaultTaskGrouping: mode));
  }

  Future<bool> setUrgentThresholdHours(int hours) {
    final safeHours = hours.clamp(1, 336);
    return _mutate(
      (current) => current.copyWith(urgentThresholdHours: safeHours),
    );
  }

  Future<bool> setHideCompletedAfterDays(int? days) {
    return _mutate((current) => current.copyWith(hideCompletedAfterDays: days));
  }

  Future<bool> setDefaultReminderOffsets(List<int> offsets) {
    final normalized = offsets.where((m) => m >= 0).toSet().toList()
      ..sort((a, b) => b.compareTo(a));
    return _mutate(
      (current) => current.copyWith(
        defaultReminderOffsets: List.unmodifiable(normalized),
      ),
    );
  }

  Future<bool> _mutate(AppSettings Function(AppSettings current) update) async {
    _errorMessage = null;
    try {
      _settings = await repository.update(update);
      _safeNotify();
      return true;
    } catch (e, st) {
      AppLogger.error('SettingsViewModel', 'Gagal menyimpan pengaturan', e, st);
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal menyimpan pengaturan. Silakan coba lagi.',
      );
      _safeNotify();
      return false;
    }
  }

  void _onSettingsChanged(AppSettings next) {
    _settings = next;
    _safeNotify();
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_sub?.cancel());
    super.dispose();
  }
}
