import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medislot/widgets/time_slot.dart';

void main() {
  testWidgets('tapping an available slot calls onTap', (tester) async {
    var taps = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TimeSlot(
            time: '10:00 AM',
            isSelected: false,
            isUnavailable: false,
            onTap: () => taps++,
          ),
        ),
      ),
    );

    await tester.tap(find.text('10:00 AM'));
    await tester.pump();

    expect(taps, 1);
  });

  testWidgets('tapping an unavailable slot does nothing', (tester) async {
    var taps = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TimeSlot(
            time: '10:00 AM',
            isSelected: false,
            isUnavailable: true,
            onTap: () => taps++,
          ),
        ),
      ),
    );

    await tester.tap(find.text('10:00 AM'));
    await tester.pump();

    expect(taps, 0);
  });
}
