import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:ruangrencana/core/errors/error_mapper.dart';
import 'package:ruangrencana/core/utils/academic_calculator.dart';
import 'package:ruangrencana/features/academic/grades/data/repositories/academic_repository.dart';
import 'package:ruangrencana/features/academic/scales/data/models/grading_scale_presets.dart';
import 'package:ruangrencana/features/academic/terms/data/models/academic_term_item.dart';

/// Draf representasi rentang skor untuk formulir konfigurasi skala nilai.
class GradingScaleRangeDraft {
  GradingScaleRangeDraft({
    this.id,
    required this.letter,
    required this.gradePoint,
    required this.minScore,
    required this.maxScore,
  });

  final int? id;
  String letter;
  double gradePoint;
  double minScore;
  double maxScore;

  GradeScaleRule toRule() => GradeScaleRule(
    letter: letter.trim(),
    gradePoint: gradePoint,
    minScore: minScore,
    maxScore: maxScore,
  );

  GradingScaleRangeDraft copyWith({
    int? id,
    String? letter,
    double? gradePoint,
    double? minScore,
    double? maxScore,
  }) {
    return GradingScaleRangeDraft(
      id: id ?? this.id,
      letter: letter ?? this.letter,
      gradePoint: gradePoint ?? this.gradePoint,
      minScore: minScore ?? this.minScore,
      maxScore: maxScore ?? this.maxScore,
    );
  }
}

/// ViewModel untuk membuat atau mengubah konfigurasi skala konversi nilai universitas.
class GradingScaleFormViewModel extends ChangeNotifier {
  GradingScaleFormViewModel({
    required this.repository,
    this.scaleId,
    this.onSaved,
  }) {
    unawaited(_init());
  }

  final AcademicRepository repository;
  final int? scaleId;
  final AsyncCallback? onSaved;

  String _name = '';
  bool _isDefault = false;
  final List<GradingScaleRangeDraft> _ranges = [];
  bool _isLoading = false;
  String? _errorMessage;
  List<AcademicTermItem> _affectedTerms = const [];

  String get name => _name;
  bool get isDefault => _isDefault;
  List<GradingScaleRangeDraft> get ranges => List.unmodifiable(_ranges);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<AcademicTermItem> get affectedTerms => _affectedTerms;
  bool get isEditing => scaleId != null;

  List<GradeScaleRule> get currentRules =>
      _ranges.map((r) => r.toRule()).toList(growable: false);

  GradingScaleValidationResult get validationResult =>
      AcademicCalculator.validateGradingScale(currentRules);

  bool get isValid => validationResult.isValid;

  Future<void> _init() async {
    if (scaleId != null) {
      final existing = repository.getGradingScaleById(scaleId!);
      if (existing != null) {
        _name = existing.name;
        _isDefault = existing.isDefault;
        _ranges.clear();
        for (final r in existing.ranges) {
          _ranges.add(
            GradingScaleRangeDraft(
              id: r.id,
              letter: r.letterGrade,
              gradePoint: r.gradePoint,
              minScore: r.minimumScore,
              maxScore: r.maximumScore,
            ),
          );
        }
      }
      try {
        _affectedTerms = await repository.getTermsUsingScale(scaleId!);
      } catch (e, st) {
        AppLogger.warn(
          'GradingScaleFormViewModel',
          'Gagal memuat semester yang memakai skala $scaleId',
          e,
        );
        AppLogger.error(
          'GradingScaleFormViewModel',
          'Detail error muat semester terdampak',
          e,
          st,
        );
        _affectedTerms = const [];
      }
    } else {
      // Default ke preset Standar 4.00 jika skala baru
      applyPreset('standard_plus_minus');
      _name = 'Skala Baru';
    }
    notifyListeners();
  }

  void setName(String val) {
    _name = val;
    notifyListeners();
  }

  void setIsDefault(bool val) {
    _isDefault = val;
    notifyListeners();
  }

  void addRange() {
    // Sisipkan rentang baru di akhir atau batas bawah
    double newMin = 0.0;
    double newMax = 44.99;
    if (_ranges.isNotEmpty) {
      final last = _ranges.last;
      newMin = (last.minScore - 10.0).clamp(0.0, 100.0);
      newMax = (last.minScore - 0.01).clamp(0.0, 100.0);
    }
    _ranges.add(
      GradingScaleRangeDraft(
        letter: '?',
        gradePoint: 0.0,
        minScore: newMin,
        maxScore: newMax,
      ),
    );
    notifyListeners();
  }

  void updateRange(
    int index, {
    String? letter,
    double? gradePoint,
    double? minScore,
    double? maxScore,
  }) {
    if (index >= 0 && index < _ranges.length) {
      final curr = _ranges[index];
      _ranges[index] = curr.copyWith(
        letter: letter,
        gradePoint: gradePoint,
        minScore: minScore,
        maxScore: maxScore,
      );
      notifyListeners();
    }
  }

  void removeRange(int index) {
    if (index >= 0 && index < _ranges.length) {
      _ranges.removeAt(index);
      notifyListeners();
    }
  }

  void applyPreset(String presetKey) {
    _ranges.clear();
    final preset = GradingScalePresets.byKey(presetKey);
    _ranges.addAll(
      preset.rules.map(
        (rule) => GradingScaleRangeDraft(
          letter: rule.letter,
          gradePoint: rule.gradePoint,
          minScore: rule.minScore,
          maxScore: rule.maxScore,
        ),
      ),
    );
    notifyListeners();
  }

  Future<int?> save({bool saveAsNewDuplicate = false}) async {
    final validation = validationResult;
    if (!validation.isValid) {
      _errorMessage = validation.errors.first;
      notifyListeners();
      return null;
    }

    if (_name.trim().isEmpty) {
      _errorMessage = 'Nama skala penilaian tidak boleh kosong.';
      notifyListeners();
      return null;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      int resultId;
      if (isEditing && !saveAsNewDuplicate) {
        await repository.updateGradingScale(
          id: scaleId!,
          name: _name.trim(),
          isDefault: _isDefault,
          ranges: currentRules,
        );
        resultId = scaleId!;
      } else {
        final targetName = saveAsNewDuplicate
            ? '$_name (Salinan)'
            : _name.trim();
        resultId = await repository.createGradingScale(
          name: targetName,
          isDefault: _isDefault,
          initialRanges: currentRules,
        );
      }

      if (onSaved != null) await onSaved!();
      return resultId;
    } catch (e, st) {
      AppLogger.error(
        'GradingScaleFormViewModel',
        'Gagal menyimpan konfigurasi skala nilai',
        e,
        st,
      );
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal menyimpan konfigurasi skala nilai. Periksa rentang lalu coba lagi.',
      );
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
