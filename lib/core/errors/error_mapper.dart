import 'package:flutter/foundation.dart';

import 'app_failure.dart';

/// Logger terstruktur ringan untuk kebutuhan diagnostik selama pengembangan.
///
/// Menggunakan [debugPrint] agar tidak menabrak aturan `avoid_print` dan
/// tidak membocorkan informasi teknis mentah ke antarmuka pengguna.
abstract final class AppLogger {
  static void info(String tag, String message) {
    debugPrint('[INFO][$tag] $message');
  }

  static void warn(String tag, String message, [Object? error]) {
    final suffix = error != null ? ' | $error' : '';
    debugPrint('[WARN][$tag] $message$suffix');
  }

  static void error(
    String tag,
    String message, [
    Object? error,
    StackTrace? stackTrace,
  ]) {
    final suffix = error != null ? ' | $error' : '';
    debugPrint('[ERROR][$tag] $message$suffix');
    if (stackTrace != null && kDebugMode) {
      debugPrintStack(stackTrace: stackTrace, maxFrames: 8);
    }
  }
}

/// Pemeta terpusat dari [AppFailure] atau exception mentah ke pesan Bahasa Indonesia
/// yang ramah pengguna (menjelaskan apa yang terjadi dan apa yang bisa dilakukan).
abstract final class ErrorMapper {
  /// Mengubah [error] apa pun menjadi kalimat aman bagi pengguna.
  ///
  /// Tidak pernah meneruskan `e.toString()`, nama exception, atau kode internal ke UI.
  static String toUserMessage(
    Object error, {
    String fallback =
        'Terjadi kendala saat memproses data. Silakan coba lagi beberapa saat.',
  }) {
    if (error is AppFailure) {
      final mapped = _messageByCode(error.code);
      if (mapped != null) return mapped;
      // Untuk kegagalan validasi domain buatan kita sendiri yang pesannya sudah
      // berbahasa Indonesia ramah, tampilkan pesan domain bila tidak berisi detail mentah.
      if (_isSafeUserFacingMessage(error.message)) {
        return error.message;
      }
      return fallback;
    }

    if (error is FormatException) {
      return 'Format data yang dimasukkan tidak valid. Periksa kembali isian lalu coba lagi.';
    }

    return fallback;
  }

  static String? _messageByCode(String? code) {
    return switch (code) {
      'DB_OPEN_FAILED' => 'Database aplikasi tidak dapat dibuka. Tutup lalu buka kembali aplikasi, atau tekan Coba lagi.',
      'DB_TRANSACTION_FAILED' => 'Penyimpanan data gagal diselesaikan. Tidak ada perubahan yang disimpan, silakan coba lagi.',
      'DB_MIGRATION_GAP' || 'DB_MIGRATION_INCOMPLETE' => 'Pembaruan struktur data aplikasi belum lengkap. Tekan Coba lagi untuk mengulang pembaruan.',
      'DB_FOREIGN_KEY_VIOLATION' => 'Ditemukan ketidaksesuaian relasi data saat pembaruan database. Tekan Coba lagi atau pulihkan dari cadangan.',
      'COURSE_NOT_FOUND' => 'Mata kuliah yang dipilih tidak ditemukan. Pilih mata kuliah lain atau simpan sebagai tugas pribadi.',
      'ASSIGNMENT_NOT_FOUND' => 'Tugas yang dimaksud tidak ditemukan. Muat ulang daftar tugas lalu coba lagi.',
      'SEMESTER_NOT_FOUND' => 'Semester yang dipilih tidak ditemukan. Muat ulang daftar semester lalu coba lagi.',
      'SCALE_NOT_FOUND' => 'Skala konversi nilai tidak ditemukan. Pilih skala nilai lain lalu coba lagi.',
      'COMPONENT_NOT_FOUND' => 'Komponen penilaian tidak ditemukan. Muat ulang detail mata kuliah lalu coba lagi.',
      'CATEGORY_NOT_FOUND' => 'Kategori tugas tidak ditemukan. Muat ulang daftar kategori lalu coba lagi.',
      'ACADEMIC_EVENT_NOT_FOUND' =>
        'Agenda akademik tidak ditemukan. Muat ulang kalender lalu coba lagi.',
      'INVALID_ENTITY_ID' => 'Data yang dipilih tidak lagi valid. Muat ulang halaman lalu coba lagi.',
      'RECURRENCE_REQUIRES_DUE_DATE' => 'Tugas berulang harus memiliki tanggal tenggat. Tentukan tenggat waktu terlebih dahulu.',
      'INVALID_ASSIGNMENT_TITLE' =>
        'Judul tugas tidak boleh kosong. Lengkapi judul lalu simpan kembali.',
      _ => null,
    };
  }

  static bool _isSafeUserFacingMessage(String message) {
    final trimmed = message.trim();
    if (trimmed.isEmpty) return false;
    final lower = trimmed.toLowerCase();
    const technicalTokens = [
      'exception',
      'sqflite',
      'sqlite',
      'databaseexception',
      'stacktrace',
      'nosuchmethod',
      'rangeerror',
      'stateerror',
      'type \'',
      'null check operator',
    ];
    for (final token in technicalTokens) {
      if (lower.contains(token)) return false;
    }
    return true;
  }
}
