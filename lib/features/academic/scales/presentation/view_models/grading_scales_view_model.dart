import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:ruangrencana/core/errors/error_mapper.dart';
import 'package:ruangrencana/core/events/app_event_bus.dart';
import 'package:ruangrencana/features/academic/grades/data/repositories/academic_repository.dart';
import 'package:ruangrencana/features/academic/scales/data/models/grading_scale_item.dart';

/// ViewModel untuk menampilkan dan mengelola profil skala konversi nilai universitas.
class GradingScalesViewModel extends ChangeNotifier {
  GradingScalesViewModel({required this.repository, this.eventBus}) {
    loadScales();
    _eventSub = eventBus?.stream.listen(_handleEvent);
  }

  final AcademicRepository repository;
  final AppEventBus? eventBus;

  StreamSubscription<AppEvent>? _eventSub;
  bool _disposed = false;

  List<GradingScaleItem> _scales = const [];
  GradingScaleItem? _defaultScale;
  bool _isLoading = false;
  String? _errorMessage;

  List<GradingScaleItem> get scales => _scales;
  GradingScaleItem? get defaultScale => _defaultScale;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void loadScales() {
    if (_disposed) return;
    _scales = repository.getAllGradingScales();
    _defaultScale = repository.getDefaultGradingScale();
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> setDefaultScale(int id) async {
    _isLoading = true;
    _errorMessage = null;
    _safeNotify();

    try {
      await repository.setDefaultGradingScale(id);
      loadScales();
      return true;
    } catch (e, st) {
      AppLogger.error(
        'GradingScalesViewModel',
        'Gagal menetapkan skala default',
        e,
        st,
      );
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal menetapkan skala nilai default. Silakan coba lagi.',
      );
      return false;
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<bool> deleteScale(int id) async {
    _isLoading = true;
    _errorMessage = null;
    _safeNotify();

    try {
      await repository.deleteGradingScale(id);
      loadScales();
      return true;
    } catch (e, st) {
      AppLogger.error(
        'GradingScalesViewModel',
        'Gagal menghapus skala penilaian',
        e,
        st,
      );
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal menghapus skala penilaian. Silakan coba lagi.',
      );
      return false;
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<int?> duplicateScale({
    required int sourceId,
    required String newName,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _safeNotify();

    try {
      final newId = await repository.duplicateGradingScale(
        sourceScaleId: sourceId,
        newName: newName,
      );
      loadScales();
      return newId;
    } catch (e, st) {
      AppLogger.error(
        'GradingScalesViewModel',
        'Gagal menduplikasi skala',
        e,
        st,
      );
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal menduplikasi skala penilaian. Silakan coba lagi.',
      );
      return null;
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  void _handleEvent(AppEvent event) {
    if (event is GradingScaleChanged || event is TermChanged) {
      loadScales();
    }
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_eventSub?.cancel());
    super.dispose();
  }
}
