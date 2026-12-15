import '../errors/app_failure.dart';

/// Helper tunggal untuk konversi ID entitas antara lapisan model (`String`)
/// dan lapisan basis data SQLite (`INTEGER`).
abstract final class EntityId {
  /// Mem-parsing string ID menjadi integer, atau mengembalikan `null` jika
  /// kosong/tidak berbentuk angka valid.
  static int? parseInt(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    return int.tryParse(trimmed);
  }

  /// Mem-parsing string ID wajib menjadi integer; melempar [AppFailure]
  /// apabila nilainya tidak valid.
  static int requireInt(
    String? value, {
    String code = 'INVALID_ENTITY_ID',
    String message = 'ID data tidak valid.',
  }) {
    final parsed = parseInt(value);
    if (parsed == null) {
      throw AppFailure(message, code: code);
    }
    return parsed;
  }

  /// Mengonversi ID integer dari database menjadi representasi string model.
  static String fromInt(int id) => id.toString();
}
