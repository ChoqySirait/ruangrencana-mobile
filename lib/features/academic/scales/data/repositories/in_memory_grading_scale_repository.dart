import '../../../../../core/errors/app_failure.dart';
import '../../../../../core/events/app_event_bus.dart';
import '../../../../../core/utils/academic_calculator.dart';
import '../../../../../core/utils/clock.dart';
import '../models/grading_scale_item.dart';
import 'grading_scale_repository.dart';

/// Implementasi in-memory [GradingScaleRepository] untuk pengujian terisolasi.
class InMemoryGradingScaleRepository implements GradingScaleRepository {
  InMemoryGradingScaleRepository({
    this.eventBus,
    this.clock = const SystemClock(),
    this.isScaleInUse,
  }) {
    _scales.add(
      GradingScaleItem(
        id: 1,
        name: 'Standar 4.00 (Umum)',
        isDefault: true,
        usageCount: 0,
        createdAt: DateTime(2025, 1, 1),
        updatedAt: DateTime(2025, 1, 1),
        ranges: [
          for (var i = 0; i < sampleRules.length; i++)
            GradingScaleRangeItem(
              id: i + 1,
              gradingScaleId: 1,
              minimumScore: sampleRules[i].minScore,
              maximumScore: sampleRules[i].maxScore,
              letterGrade: sampleRules[i].letter,
              gradePoint: sampleRules[i].gradePoint,
            ),
        ],
      ),
    );
  }

  static const List<GradeScaleRule> sampleRules = [
    GradeScaleRule(minScore: 85, maxScore: 100, letter: 'A', gradePoint: 4.00),
    GradeScaleRule(
      minScore: 80,
      maxScore: 84.99,
      letter: 'A-',
      gradePoint: 3.70,
    ),
    GradeScaleRule(
      minScore: 75,
      maxScore: 79.99,
      letter: 'B+',
      gradePoint: 3.30,
    ),
    GradeScaleRule(
      minScore: 70,
      maxScore: 74.99,
      letter: 'B',
      gradePoint: 3.00,
    ),
    GradeScaleRule(
      minScore: 65,
      maxScore: 69.99,
      letter: 'B-',
      gradePoint: 2.70,
    ),
    GradeScaleRule(
      minScore: 60,
      maxScore: 64.99,
      letter: 'C+',
      gradePoint: 2.30,
    ),
    GradeScaleRule(
      minScore: 55,
      maxScore: 59.99,
      letter: 'C',
      gradePoint: 2.00,
    ),
    GradeScaleRule(
      minScore: 45,
      maxScore: 54.99,
      letter: 'D',
      gradePoint: 1.00,
    ),
    GradeScaleRule(minScore: 0, maxScore: 44.99, letter: 'E', gradePoint: 0.00),
  ];

  final AppEventBus? eventBus;
  final Clock clock;
  final bool Function(int scaleId)? isScaleInUse;
  final List<GradingScaleItem> _scales = [];

  @override
  List<GradingScaleItem> getAllGradingScales() => List.unmodifiable(_scales);

  @override
  GradingScaleItem? getGradingScaleById(int id) {
    for (final scale in _scales) {
      if (scale.id == id) return scale;
    }
    return null;
  }

  @override
  GradingScaleItem? getDefaultGradingScale() {
    for (final scale in _scales) {
      if (scale.isDefault) return scale;
    }
    return _scales.firstOrNull;
  }

  @override
  Future<void> load() async {}

  @override
  Future<int> createGradingScale({
    required String name,
    bool isDefault = false,
    List<GradeScaleRule>? initialRanges,
  }) async {
    if (name.trim().isEmpty) {
      throw const AppFailure(
        'Nama skala penilaian tidak boleh kosong.',
        code: 'INVALID_SCALE_NAME',
      );
    }

    if (initialRanges != null && initialRanges.isNotEmpty) {
      final val = AcademicCalculator.validateGradingScale(initialRanges);
      if (!val.isValid) {
        throw AppFailure(val.errors.first, code: 'INVALID_GRADING_SCALE');
      }
    }

    if (isDefault) {
      for (var i = 0; i < _scales.length; i++) {
        _scales[i] = _scales[i].copyWith(isDefault: false);
      }
    }

    final newId = _scales.isEmpty
        ? 1
        : _scales.map((e) => e.id).reduce((a, b) => a > b ? a : b) + 1;
    final now = clock.now();
    final ranges = initialRanges == null
        ? <GradingScaleRangeItem>[]
        : [
            for (var i = 0; i < initialRanges.length; i++)
              GradingScaleRangeItem(
                id: i + 1,
                gradingScaleId: newId,
                minimumScore: initialRanges[i].minScore,
                maximumScore: initialRanges[i].maxScore,
                letterGrade: initialRanges[i].letter,
                gradePoint: initialRanges[i].gradePoint,
              ),
          ];

    _scales.add(
      GradingScaleItem(
        id: newId,
        name: name.trim(),
        isDefault: isDefault || _scales.isEmpty,
        ranges: ranges,
        createdAt: now,
        updatedAt: now,
      ),
    );
    eventBus?.emit(const GradingScaleChanged());
    return newId;
  }

  @override
  Future<void> updateGradingScale({
    required int id,
    required String name,
    bool isDefault = false,
    List<GradeScaleRule>? ranges,
  }) async {
    if (name.trim().isEmpty) {
      throw const AppFailure(
        'Nama skala penilaian tidak boleh kosong.',
        code: 'INVALID_SCALE_NAME',
      );
    }
    final index = _scales.indexWhere((s) => s.id == id);
    if (index == -1) {
      throw const AppFailure(
        'Skala nilai tidak ditemukan.',
        code: 'SCALE_NOT_FOUND',
      );
    }

    var updatedRanges = _scales[index].ranges;
    if (ranges != null) {
      final val = AcademicCalculator.validateGradingScale(ranges);
      if (!val.isValid) {
        throw AppFailure(val.errors.first, code: 'INVALID_GRADING_SCALE');
      }
      updatedRanges = [
        for (var i = 0; i < ranges.length; i++)
          GradingScaleRangeItem(
            id: i + 1,
            gradingScaleId: id,
            minimumScore: ranges[i].minScore,
            maximumScore: ranges[i].maxScore,
            letterGrade: ranges[i].letter,
            gradePoint: ranges[i].gradePoint,
          ),
      ];
    }

    if (isDefault) {
      for (var i = 0; i < _scales.length; i++) {
        _scales[i] = _scales[i].copyWith(isDefault: false);
      }
    }

    _scales[index] = _scales[index].copyWith(
      name: name.trim(),
      isDefault: isDefault,
      ranges: updatedRanges,
      updatedAt: clock.now(),
    );
    eventBus?.emit(const GradingScaleChanged());
  }

  @override
  Future<void> setDefaultGradingScale(int id) async {
    final scale = getGradingScaleById(id);
    if (scale == null) {
      throw const AppFailure(
        'Skala nilai tidak ditemukan.',
        code: 'SCALE_NOT_FOUND',
      );
    }
    for (var i = 0; i < _scales.length; i++) {
      _scales[i] = _scales[i].copyWith(isDefault: _scales[i].id == id);
    }
    eventBus?.emit(const GradingScaleChanged());
  }

  @override
  Future<void> deleteGradingScale(int id) async {
    final scale = getGradingScaleById(id);
    if (scale == null) {
      throw const AppFailure(
        'Skala nilai tidak ditemukan.',
        code: 'SCALE_NOT_FOUND',
      );
    }
    if (scale.isDefault) {
      throw const AppFailure(
        'Skala nilai bawaan (default) tidak dapat dihapus.',
        code: 'CANNOT_DELETE_DEFAULT',
      );
    }
    if (isScaleInUse?.call(id) ?? false) {
      throw const AppFailure(
        'Skala nilai ini sedang digunakan oleh semester akademik dan tidak dapat dihapus.',
        code: 'SCALE_IN_USE',
      );
    }
    _scales.removeWhere((s) => s.id == id);
    eventBus?.emit(const GradingScaleChanged());
  }

  @override
  Future<int> duplicateGradingScale({
    required int sourceScaleId,
    required String newName,
  }) async {
    final source = getGradingScaleById(sourceScaleId);
    if (source == null) {
      throw const AppFailure(
        'Skala sumber tidak ditemukan.',
        code: 'SCALE_NOT_FOUND',
      );
    }
    return createGradingScale(
      name: newName,
      isDefault: false,
      initialRanges: source.rules,
    );
  }

  @override
  Future<void> setGradingScaleRanges({
    required int scaleId,
    required List<GradeScaleRule> rules,
  }) async {
    final val = AcademicCalculator.validateGradingScale(rules);
    if (!val.isValid) {
      throw AppFailure(val.errors.first, code: 'INVALID_GRADING_SCALE');
    }
    final index = _scales.indexWhere((s) => s.id == scaleId);
    if (index == -1) {
      throw const AppFailure(
        'Skala nilai tidak ditemukan.',
        code: 'SCALE_NOT_FOUND',
      );
    }
    final ranges = [
      for (var i = 0; i < rules.length; i++)
        GradingScaleRangeItem(
          id: i + 1,
          gradingScaleId: scaleId,
          minimumScore: rules[i].minScore,
          maximumScore: rules[i].maxScore,
          letterGrade: rules[i].letter,
          gradePoint: rules[i].gradePoint,
        ),
    ];
    _scales[index] = _scales[index].copyWith(
      ranges: ranges,
      updatedAt: clock.now(),
    );
    eventBus?.emit(const GradingScaleChanged());
  }

  @override
  Future<int> addGradingScaleRange({
    required int scaleId,
    required double minScore,
    required double maxScore,
    required String letter,
    required double gradePoint,
  }) async {
    final index = _scales.indexWhere((s) => s.id == scaleId);
    if (index == -1) {
      throw const AppFailure(
        'Skala nilai tidak ditemukan.',
        code: 'SCALE_NOT_FOUND',
      );
    }
    final existing = List<GradingScaleRangeItem>.from(_scales[index].ranges);
    final newRange = GradingScaleRangeItem(
      id: existing.length + 1,
      gradingScaleId: scaleId,
      minimumScore: minScore,
      maximumScore: maxScore,
      letterGrade: letter.trim(),
      gradePoint: gradePoint,
    );
    existing.add(newRange);
    _scales[index] = _scales[index].copyWith(
      ranges: existing,
      updatedAt: clock.now(),
    );
    eventBus?.emit(const GradingScaleChanged());
    return newRange.id;
  }

  @override
  Future<void> deleteGradingScaleRange(int rangeId) async {
    for (var i = 0; i < _scales.length; i++) {
      final ranges = _scales[i].ranges.where((r) => r.id != rangeId).toList();
      _scales[i] = _scales[i].copyWith(ranges: ranges);
    }
    eventBus?.emit(const GradingScaleChanged());
  }
}
