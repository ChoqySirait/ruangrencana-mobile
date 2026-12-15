import '../../../../../core/utils/academic_calculator.dart';

/// Definisi satu preset skala konversi nilai kampus yang dipakai bersama
/// oleh Onboarding dan Formulir Skala Penilaian.
class GradingScalePreset {
  const GradingScalePreset({
    required this.key,
    required this.name,
    required this.shortLabel,
    required this.description,
    required this.rules,
  });

  final String key;
  final String name;
  final String shortLabel;
  final String description;
  final List<GradeScaleRule> rules;
}

/// Kumpulan preset skala konversi nilai standar kampus di Indonesia.
abstract final class GradingScalePresets {
  static const String keyStandardPlusMinus = 'standard_plus_minus';
  static const String keyScale7 = 'scale_7';
  static const String keySimple5 = 'simple_5';

  static const GradingScalePreset standardPlusMinus = GradingScalePreset(
    key: keyStandardPlusMinus,
    name: 'Skala 4.00 Plus/Minus',
    shortLabel: 'Plus/Minus (9 tingkat)',
    description:
        'A, A-, B+, B, B-, C+, C, D, E — paling umum di banyak kampus.',
    rules: [
      GradeScaleRule(
        letter: 'A',
        gradePoint: 4.00,
        minScore: 85.0,
        maxScore: 100.0,
      ),
      GradeScaleRule(
        letter: 'A-',
        gradePoint: 3.70,
        minScore: 80.0,
        maxScore: 84.99,
      ),
      GradeScaleRule(
        letter: 'B+',
        gradePoint: 3.30,
        minScore: 75.0,
        maxScore: 79.99,
      ),
      GradeScaleRule(
        letter: 'B',
        gradePoint: 3.00,
        minScore: 70.0,
        maxScore: 74.99,
      ),
      GradeScaleRule(
        letter: 'B-',
        gradePoint: 2.70,
        minScore: 65.0,
        maxScore: 69.99,
      ),
      GradeScaleRule(
        letter: 'C+',
        gradePoint: 2.30,
        minScore: 60.0,
        maxScore: 64.99,
      ),
      GradeScaleRule(
        letter: 'C',
        gradePoint: 2.00,
        minScore: 55.0,
        maxScore: 59.99,
      ),
      GradeScaleRule(
        letter: 'D',
        gradePoint: 1.00,
        minScore: 45.0,
        maxScore: 54.99,
      ),
      GradeScaleRule(
        letter: 'E',
        gradePoint: 0.00,
        minScore: 0.0,
        maxScore: 44.99,
      ),
    ],
  );

  static const GradingScalePreset scale7 = GradingScalePreset(
    key: keyScale7,
    name: 'Skala 4.00 AB/BC (7 Tingkat)',
    shortLabel: 'AB/BC (7 tingkat)',
    description: 'A, AB, B, BC, C, D, E — umum digunakan di ITB, ITS, dan kampus teknik.',
    rules: [
      GradeScaleRule(
        letter: 'A',
        gradePoint: 4.00,
        minScore: 85.0,
        maxScore: 100.0,
      ),
      GradeScaleRule(
        letter: 'AB',
        gradePoint: 3.50,
        minScore: 77.5,
        maxScore: 84.99,
      ),
      GradeScaleRule(
        letter: 'B',
        gradePoint: 3.00,
        minScore: 70.0,
        maxScore: 77.49,
      ),
      GradeScaleRule(
        letter: 'BC',
        gradePoint: 2.50,
        minScore: 62.5,
        maxScore: 69.99,
      ),
      GradeScaleRule(
        letter: 'C',
        gradePoint: 2.00,
        minScore: 55.0,
        maxScore: 62.49,
      ),
      GradeScaleRule(
        letter: 'D',
        gradePoint: 1.00,
        minScore: 40.0,
        maxScore: 54.99,
      ),
      GradeScaleRule(
        letter: 'E',
        gradePoint: 0.00,
        minScore: 0.0,
        maxScore: 39.99,
      ),
    ],
  );

  static const GradingScalePreset simple5 = GradingScalePreset(
    key: keySimple5,
    name: 'Skala 4.00 Standar (A–E)',
    shortLabel: 'Standar A–E (5 tingkat)',
    description: 'A, B, C, D, E — ringkas tanpa pecahan plus/minus.',
    rules: [
      GradeScaleRule(
        letter: 'A',
        gradePoint: 4.00,
        minScore: 85.0,
        maxScore: 100.0,
      ),
      GradeScaleRule(
        letter: 'B',
        gradePoint: 3.00,
        minScore: 70.0,
        maxScore: 84.99,
      ),
      GradeScaleRule(
        letter: 'C',
        gradePoint: 2.00,
        minScore: 55.0,
        maxScore: 69.99,
      ),
      GradeScaleRule(
        letter: 'D',
        gradePoint: 1.00,
        minScore: 40.0,
        maxScore: 54.99,
      ),
      GradeScaleRule(
        letter: 'E',
        gradePoint: 0.00,
        minScore: 0.0,
        maxScore: 39.99,
      ),
    ],
  );

  static const List<GradingScalePreset> all = [
    standardPlusMinus,
    scale7,
    simple5,
  ];

  static GradingScalePreset byKey(String key) {
    for (final preset in all) {
      if (preset.key == key) return preset;
    }
    return standardPlusMinus;
  }
}
