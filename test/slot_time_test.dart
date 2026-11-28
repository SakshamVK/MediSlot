import 'package:flutter_test/flutter_test.dart';
import 'package:medislot/core/utils/slot_time.dart';

void main() {
  final day = DateTime(2026, 11, 28);

  group('slotDateTime', () {
    test('parses morning, noon and afternoon slots', () {
      expect(slotDateTime(day, '09:30 AM'), DateTime(2026, 11, 28, 9, 30));
      expect(slotDateTime(day, '12:00 PM'), DateTime(2026, 11, 28, 12, 0));
      expect(slotDateTime(day, '02:30 PM'), DateTime(2026, 11, 28, 14, 30));
    });

    test('treats 12:xx AM as just after midnight', () {
      expect(slotDateTime(day, '12:30 AM'), DateTime(2026, 11, 28, 0, 30));
    });

    test('rejects malformed labels', () {
      expect(() => slotDateTime(day, '25:00 PM'), throwsFormatException);
      expect(() => slotDateTime(day, 'noon'), throwsFormatException);
    });
  });

  group('isSlotInPast', () {
    final now = DateTime(2026, 11, 28, 14, 0);

    test('earlier today is past, later today is not', () {
      expect(isSlotInPast(day, '09:00 AM', now: now), isTrue);
      expect(isSlotInPast(day, '02:00 PM', now: now), isTrue);
      expect(isSlotInPast(day, '02:30 PM', now: now), isFalse);
    });

    test('other days are decided by the date', () {
      expect(
        isSlotInPast(DateTime(2026, 11, 27), '05:00 PM', now: now),
        isTrue,
      );
      expect(
        isSlotInPast(DateTime(2026, 11, 29), '09:00 AM', now: now),
        isFalse,
      );
    });
  });
}
