/// Satu pilihan preset offset pengingat tugas (dalam menit sebelum tenggat).
class TaskReminderPreset {
  const TaskReminderPreset({
    required this.offsetMinutes,
    required this.label,
    required this.shortLabel,
  });

  final int offsetMinutes;
  final String label;
  final String shortLabel;
}

/// Kumpulan preset pengingat standar untuk form tugas, detail tugas, dan Pengaturan → Tugas.
abstract final class TaskReminderPresets {
  static const List<TaskReminderPreset> all = [
    TaskReminderPreset(
      offsetMinutes: 0,
      label: 'Saat tenggat',
      shortLabel: 'Saat tenggat',
    ),
    TaskReminderPreset(
      offsetMinutes: 60,
      label: '1 jam sebelumnya',
      shortLabel: '1 jam',
    ),
    TaskReminderPreset(
      offsetMinutes: 180,
      label: '3 jam sebelumnya',
      shortLabel: '3 jam',
    ),
    TaskReminderPreset(
      offsetMinutes: 1440,
      label: '1 hari sebelumnya',
      shortLabel: '1 hari',
    ),
    TaskReminderPreset(
      offsetMinutes: 2880,
      label: '2 hari sebelumnya',
      shortLabel: '2 hari',
    ),
    TaskReminderPreset(
      offsetMinutes: 10080,
      label: '1 minggu sebelumnya',
      shortLabel: '1 minggu',
    ),
  ];

  /// Mengembalikan label ramah Bahasa Indonesia untuk nilai offset menit.
  static String labelFor(int offsetMinutes) {
    for (final preset in all) {
      if (preset.offsetMinutes == offsetMinutes) {
        return preset.label;
      }
    }
    if (offsetMinutes <= 0) return 'Saat tenggat';
    if (offsetMinutes % 10080 == 0) {
      return '${offsetMinutes ~/ 10080} minggu sebelumnya';
    }
    if (offsetMinutes % 1440 == 0) {
      return '${offsetMinutes ~/ 1440} hari sebelumnya';
    }
    if (offsetMinutes % 60 == 0) {
      return '${offsetMinutes ~/ 60} jam sebelumnya';
    }
    return '$offsetMinutes menit sebelumnya';
  }

  /// Mengembalikan ringkasan singkat daftar offset (diurutkan dari terjauh ke terdekat).
  static String formatSummary(List<int> offsets) {
    if (offsets.isEmpty) return 'Tidak ada';
    final sorted = offsets.toSet().toList()..sort((a, b) => b.compareTo(a));
    if (sorted.length == 1) {
      return labelFor(sorted.first);
    }
    final shortLabels = sorted
        .map((m) {
          for (final preset in all) {
            if (preset.offsetMinutes == m) return preset.shortLabel;
          }
          return labelFor(m);
        })
        .join(', ');
    return '$shortLabels sebelumnya';
  }
}
