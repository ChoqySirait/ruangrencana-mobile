import 'package:material_ui/material_ui.dart';

/// Satu entri warna identitas mata kuliah yang sudah terkurasi untuk
/// kecerahan aktif (terang atau gelap).
@immutable
class CourseColorToken {
  const CourseColorToken({
    required this.name,
    required this.storageValue,
    required this.accent,
    required this.container,
    required this.onContainer,
  });

  /// Nama ramah Bahasa Indonesia untuk pembaca layar & pemilih warna.
  final String name;

  /// Nilai ARGB stabil yang disimpan di kolom `courses.color_value`.
  final int storageValue;

  /// Warna penanda utama (dot/strip indikator) dengan kontras memadai.
  final Color accent;

  /// Latar chip/badge mata kuliah.
  final Color container;

  /// Warna teks/ikon di atas [container] (lolos WCAG AA ≥ 4.5:1).
  final Color onContainer;

  CourseColorToken lerp(CourseColorToken other, double t) {
    return CourseColorToken(
      name: t < 0.5 ? name : other.name,
      storageValue: t < 0.5 ? storageValue : other.storageValue,
      accent: Color.lerp(accent, other.accent, t) ?? accent,
      container: Color.lerp(container, other.container, t) ?? container,
      onContainer: Color.lerp(onContainer, other.onContainer, t) ?? onContainer,
    );
  }
}

/// Helper deterministik untuk memetakan `colorValue` atau kode mata kuliah
/// ke salah satu dari 12 warna kurasi [AppCourseColors].
abstract final class CourseColor {
  /// Nilai ARGB kanonis untuk 12 warna mata kuliah (disimpan di SQLite).
  static const List<int> storageValues = [
    0xFF17324D, // 0: Navy
    0xFF1A736A, // 1: Teal
    0xFF1D6FA5, // 2: Samudra
    0xFF4755C4, // 3: Indigo
    0xFF6C5CE7, // 4: Lavender
    0xFF963D85, // 5: Plum
    0xFFB23A5A, // 6: Mawar
    0xFFC2513A, // 7: Koral
    0xFFA46113, // 8: Senja
    0xFF537326, // 9: Zaitun
    0xFF28754A, // 10: Daun
    0xFF4A6073, // 11: Batu
  ];

  /// Menentukan indeks palet (0..11) secara deterministik dari [colorValue]
  /// atau hash FNV-1a stabil dari [code] ketika [colorValue] bernilai `null`.
  static int resolveIndex(int? colorValue, String code) {
    if (colorValue != null) {
      final exact = storageValues.indexOf(colorValue);
      if (exact >= 0) return exact;
      return _nearestPaletteIndex(colorValue);
    }
    return _stableHash(code.trim().toUpperCase()) % storageValues.length;
  }

  /// Mengembalikan [CourseColorToken] sesuai tema aktif dari [context].
  static CourseColorToken resolve(
    BuildContext context, {
    int? colorValue,
    required String code,
  }) {
    final palette =
        Theme.of(context).extension<AppCourseColors>() ??
        AppCourseColors.fromBrightness(Theme.of(context).brightness);
    return palette.resolve(colorValue, code);
  }

  /// Mengembalikan [CourseColorToken] tanpa `BuildContext` (mis. untuk pengujian).
  static CourseColorToken resolveForBrightness(
    Brightness brightness, {
    int? colorValue,
    required String code,
  }) {
    return AppCourseColors.fromBrightness(brightness).resolve(colorValue, code);
  }

  /// Hash FNV-1a 32-bit agar deterministik lintas sesi VM dan platform.
  static int _stableHash(String input) {
    if (input.isEmpty) return 0;
    var hash = 0x811C9DC5;
    for (var i = 0; i < input.length; i++) {
      hash ^= input.codeUnitAt(i);
      hash = (hash * 0x01000193) & 0x7FFFFFFF;
    }
    return hash;
  }

  /// Jika pengguna memiliki nilai warna kustom lama, petakan ke warna kurasi terdekat.
  static int _nearestPaletteIndex(int argb) {
    final r1 = (argb >> 16) & 0xFF;
    final g1 = (argb >> 8) & 0xFF;
    final b1 = argb & 0xFF;

    var bestIdx = 0;
    var bestDist = 1 << 30;
    for (var i = 0; i < storageValues.length; i++) {
      final v = storageValues[i];
      final dr = r1 - ((v >> 16) & 0xFF);
      final dg = g1 - ((v >> 8) & 0xFF);
      final db = b1 - (v & 0xFF);
      final dist = dr * dr + dg * dg + db * db;
      if (dist < bestDist) {
        bestDist = dist;
        bestIdx = i;
      }
    }
    return bestIdx;
  }
}

/// Palet kurasi 12 warna identitas mata kuliah untuk mode terang dan gelap.
@immutable
class AppCourseColors extends ThemeExtension<AppCourseColors> {
  const AppCourseColors({required this.palette});

  final List<CourseColorToken> palette;

  CourseColorToken resolve(int? colorValue, String code) {
    final idx = CourseColor.resolveIndex(colorValue, code);
    return palette[idx % palette.length];
  }

  static const AppCourseColors light = AppCourseColors(
    palette: [
      CourseColorToken(
        name: 'Navy',
        storageValue: 0xFF17324D,
        accent: Color(0xFF17324D),
        container: Color(0xFFE3ECF5),
        onContainer: Color(0xFF10273D),
      ),
      CourseColorToken(
        name: 'Teal',
        storageValue: 0xFF1A736A,
        accent: Color(0xFF1A736A),
        container: Color(0xFFDEF3F0),
        onContainer: Color(0xFF0D4A44),
      ),
      CourseColorToken(
        name: 'Samudra',
        storageValue: 0xFF1D6FA5,
        accent: Color(0xFF166194),
        container: Color(0xFFE0F0FA),
        onContainer: Color(0xFF0E4166),
      ),
      CourseColorToken(
        name: 'Indigo',
        storageValue: 0xFF4755C4,
        accent: Color(0xFF4250BF),
        container: Color(0xFFE8EAFA),
        onContainer: Color(0xFF273187),
      ),
      CourseColorToken(
        name: 'Lavender',
        storageValue: 0xFF6C5CE7,
        accent: Color(0xFF5D4CD6),
        container: Color(0xFFEEEBFC),
        onContainer: Color(0xFF392B96),
      ),
      CourseColorToken(
        name: 'Plum',
        storageValue: 0xFF963D85,
        accent: Color(0xFF8C357C),
        container: Color(0xFFF7E6F3),
        onContainer: Color(0xFF611E55),
      ),
      CourseColorToken(
        name: 'Mawar',
        storageValue: 0xFFB23A5A,
        accent: Color(0xFFA83252),
        container: Color(0xFFFCE8ED),
        onContainer: Color(0xFF731C35),
      ),
      CourseColorToken(
        name: 'Koral',
        storageValue: 0xFFC2513A,
        accent: Color(0xFFB34630),
        container: Color(0xFFFDECE8),
        onContainer: Color(0xFF7A2818),
      ),
      CourseColorToken(
        name: 'Senja',
        storageValue: 0xFFA46113,
        accent: Color(0xFF99590F),
        container: Color(0xFFFCF0DF),
        onContainer: Color(0xFF683B06),
      ),
      CourseColorToken(
        name: 'Zaitun',
        storageValue: 0xFF537326,
        accent: Color(0xFF4B6B20),
        container: Color(0xFFECF4E0),
        onContainer: Color(0xFF314912),
      ),
      CourseColorToken(
        name: 'Daun',
        storageValue: 0xFF28754A,
        accent: Color(0xFF236E44),
        container: Color(0xFFE1F4E9),
        onContainer: Color(0xFF134A2B),
      ),
      CourseColorToken(
        name: 'Batu',
        storageValue: 0xFF4A6073,
        accent: Color(0xFF465B6E),
        container: Color(0xFFE8EEF3),
        onContainer: Color(0xFF293A48),
      ),
    ],
  );

  static const AppCourseColors dark = AppCourseColors(
    palette: [
      CourseColorToken(
        name: 'Navy',
        storageValue: 0xFF17324D,
        accent: Color(0xFF8DBBE8),
        container: Color(0xFF1B344D),
        onContainer: Color(0xFFD6E8FA),
      ),
      CourseColorToken(
        name: 'Teal',
        storageValue: 0xFF1A736A,
        accent: Color(0xFF68D1C6),
        container: Color(0xFF123F3B),
        onContainer: Color(0xFFB8F2EC),
      ),
      CourseColorToken(
        name: 'Samudra',
        storageValue: 0xFF1D6FA5,
        accent: Color(0xFF77C2F2),
        container: Color(0xFF123752),
        onContainer: Color(0xFFCDE9FC),
      ),
      CourseColorToken(
        name: 'Indigo',
        storageValue: 0xFF4755C4,
        accent: Color(0xFF9FA8FA),
        container: Color(0xFF242B61),
        onContainer: Color(0xFFDDE0FF),
      ),
      CourseColorToken(
        name: 'Lavender',
        storageValue: 0xFF6C5CE7,
        accent: Color(0xFFB5A9FF),
        container: Color(0xFF31286B),
        onContainer: Color(0xFFE5DFFF),
      ),
      CourseColorToken(
        name: 'Plum',
        storageValue: 0xFF963D85,
        accent: Color(0xFFE39AD5),
        container: Color(0xFF4D1E45),
        onContainer: Color(0xFFFADAF3),
      ),
      CourseColorToken(
        name: 'Mawar',
        storageValue: 0xFFB23A5A,
        accent: Color(0xFFF595AE),
        container: Color(0xFF571C2D),
        onContainer: Color(0xFFFFDAE4),
      ),
      CourseColorToken(
        name: 'Koral',
        storageValue: 0xFFC2513A,
        accent: Color(0xFFF5A08E),
        container: Color(0xFF592419),
        onContainer: Color(0xFFFFDDD6),
      ),
      CourseColorToken(
        name: 'Senja',
        storageValue: 0xFFA46113,
        accent: Color(0xFFF0B86E),
        container: Color(0xFF4D310B),
        onContainer: Color(0xFFFDE3BF),
      ),
      CourseColorToken(
        name: 'Zaitun',
        storageValue: 0xFF537326,
        accent: Color(0xFFB2D67A),
        container: Color(0xFF2D3E13),
        onContainer: Color(0xFFE2F5C4),
      ),
      CourseColorToken(
        name: 'Daun',
        storageValue: 0xFF28754A,
        accent: Color(0xFF7ED6A4),
        container: Color(0xFF153E28),
        onContainer: Color(0xFFC8F5DC),
      ),
      CourseColorToken(
        name: 'Batu',
        storageValue: 0xFF4A6073,
        accent: Color(0xFFA3B9CC),
        container: Color(0xFF263440),
        onContainer: Color(0xFFDCE7F0),
      ),
    ],
  );

  static AppCourseColors fromBrightness(Brightness brightness) {
    return brightness == Brightness.dark ? dark : light;
  }

  @override
  AppCourseColors copyWith({List<CourseColorToken>? palette}) {
    return AppCourseColors(palette: palette ?? this.palette);
  }

  @override
  AppCourseColors lerp(
    covariant ThemeExtension<AppCourseColors>? other,
    double t,
  ) {
    if (other is! AppCourseColors) return this;
    final count = palette.length < other.palette.length
        ? palette.length
        : other.palette.length;
    return AppCourseColors(
      palette: List.generate(
        count,
        (i) => palette[i].lerp(other.palette[i], t),
        growable: false,
      ),
    );
  }
}
