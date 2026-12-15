import 'clock.dart';

/// Rentang aman untuk `showDatePicker` yang menjamin `initialDate` selalu berada
/// di dalam `[firstDate, lastDate]` sehingga tidak pernah memicu assertion crash (E6).
class SafeDatePickerRange {
  const SafeDatePickerRange({
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
  });

  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;
}

/// Menghitung rentang dinamis `showDatePicker` (±[yearsBack]/[yearsForward] tahun
/// dari waktu sekarang) dan memperluas batas bila [initialDate] berada di luar
/// rentang baku atau meng-clamp ke rentang aman.
SafeDatePickerRange buildSafeDatePickerRange({
  required DateTime initialDate,
  Clock clock = const SystemClock(),
  int yearsBack = 5,
  int yearsForward = 5,
}) {
  final now = clock.now();
  var firstDate = DateTime(now.year - yearsBack, 1, 1);
  var lastDate = DateTime(now.year + yearsForward, 12, 31);

  final normalizedInitial = DateTime(
    initialDate.year,
    initialDate.month,
    initialDate.day,
  );

  // Perluas rentang secara dinamis apabila data lama di luar jendela ±5 tahun
  if (normalizedInitial.isBefore(firstDate)) {
    firstDate = DateTime(normalizedInitial.year - 1, 1, 1);
  }
  if (normalizedInitial.isAfter(lastDate)) {
    lastDate = DateTime(normalizedInitial.year + 1, 12, 31);
  }

  DateTime clampedInitial = normalizedInitial;
  if (clampedInitial.isBefore(firstDate)) {
    clampedInitial = firstDate;
  } else if (clampedInitial.isAfter(lastDate)) {
    clampedInitial = lastDate;
  }

  return SafeDatePickerRange(
    initialDate: clampedInitial,
    firstDate: firstDate,
    lastDate: lastDate,
  );
}
