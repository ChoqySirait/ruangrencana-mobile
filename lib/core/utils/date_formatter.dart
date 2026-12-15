import 'package:intl/intl.dart';

/// Utilitas pemformatan tanggal, hari, dan waktu dalam Bahasa Indonesia (`id_ID`)
/// berbasis paket `intl` dengan dukungan format 24 jam maupun 12 jam.
abstract final class DateFormatter {
  static const String locale = 'id_ID';

  static DateTime _referenceForWeekday(int weekday) {
    // 2026-01-05 adalah hari Senin (weekday == 1)
    final safeWeekday = weekday.clamp(1, 7);
    return DateTime(2026, 1, 5 + (safeWeekday - 1));
  }

  /// Mengembalikan nama hari lengkap untuk weekday 1 (Senin) sampai 7 (Minggu).
  static String fullDayName(int weekday) {
    return DateFormat('EEEE', locale).format(_referenceForWeekday(weekday));
  }

  /// Mengembalikan singkatan hari untuk weekday 1 (Sen) sampai 7 (Min).
  static String shortDayName(int weekday) {
    final formatted = DateFormat(
      'EEE',
      locale,
    ).format(_referenceForWeekday(weekday));
    return formatted.length > 3 ? formatted.substring(0, 3) : formatted;
  }

  /// Format ringkas: "18 Nov 2026" dalam zona waktu lokal pengguna.
  static String shortDate(DateTime date) {
    return DateFormat('d MMM yyyy', locale).format(date.toLocal());
  }

  /// Format bulan & tahun: "November 2026".
  static String monthYear(DateTime date) {
    return DateFormat('MMMM yyyy', locale).format(date.toLocal());
  }

  /// Format tanggal dengan waktu: "18 Nov, 23:59" (24 jam) atau "18 Nov, 11:59 PM" (12 jam).
  static String shortDateWithTime(DateTime date, {bool use24Hour = true}) {
    final local = date.toLocal();
    final datePart = DateFormat('d MMM', locale).format(local);
    return '$datePart, ${timeOnly(local, use24Hour: use24Hour)}';
  }

  /// Mengembalikan label relatif singkat terhadap [reference] dengan konsistensi waktu UTC.
  static String relativeDeadlineLabel(DateTime dueDate, DateTime reference) {
    final diff = dueDate.toUtc().difference(reference.toUtc());
    if (diff.isNegative) {
      final overdueDays = diff.inDays.abs();
      if (overdueDays == 0) {
        return 'Lewat tenggat hari ini';
      }
      return 'Terlambat $overdueDays hari';
    }
    if (diff.inHours < 24) {
      return 'Tenggat kurang dari 24 jam';
    }
    if (diff.inDays == 1) {
      return 'Besok';
    }
    return '${diff.inDays} hari lagi';
  }

  /// Format waktu saja: "14:30" (24 jam) atau "02:30 PM" (12 jam).
  static String timeOnly(DateTime date, {bool use24Hour = true}) {
    final local = date.toLocal();
    final pattern = use24Hour ? 'HH:mm' : 'hh:mm a';
    return DateFormat(pattern, locale).format(local);
  }

  /// Memformat string jam `HH:mm` sesuai preferensi 24 jam / 12 jam.
  static String formatTimeString(String hhmm, {bool use24Hour = true}) {
    final parts = hhmm.trim().split(':');
    if (parts.length != 2) return hhmm;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return hhmm;
    return timeOnly(DateTime(2026, 1, 1, h, m), use24Hour: use24Hour);
  }

  /// Format tanggal lengkap: "Senin, 18 Nov 2026".
  static String fullDate(DateTime date) {
    return DateFormat('EEEE, d MMM yyyy', locale).format(date.toLocal());
  }

  /// Format tanggal lengkap dengan waktu: "Senin, 18 Nov 2026, 23:59".
  static String fullDateWithTime(DateTime date, {bool use24Hour = true}) {
    final local = date.toLocal();
    return '${fullDate(local)}, ${timeOnly(local, use24Hour: use24Hour)}';
  }
}
