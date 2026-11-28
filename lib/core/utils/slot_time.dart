final RegExp _slotPattern = RegExp(
  r'^(\d{1,2}):(\d{2})\s*(AM|PM)$',
  caseSensitive: false,
);

/// Converts a slot label such as `'02:30 PM'` on [date] into a [DateTime].
///
/// Throws a [FormatException] if the label is not a valid 12-hour time.
DateTime slotDateTime(DateTime date, String slot) {
  final match = _slotPattern.firstMatch(slot.trim());

  if (match == null) {
    throw FormatException('Invalid appointment time: $slot');
  }

  var hour = int.parse(match.group(1)!);
  final minute = int.parse(match.group(2)!);
  final isPm = match.group(3)!.toUpperCase() == 'PM';

  if (hour < 1 || hour > 12 || minute > 59) {
    throw FormatException('Invalid appointment time: $slot');
  }

  if (isPm && hour != 12) hour += 12;
  if (!isPm && hour == 12) hour = 0;

  return DateTime(date.year, date.month, date.day, hour, minute);
}

/// Whether the slot on [date] has already started.
bool isSlotInPast(DateTime date, String slot, {DateTime? now}) {
  return !slotDateTime(date, slot).isAfter(now ?? DateTime.now());
}
