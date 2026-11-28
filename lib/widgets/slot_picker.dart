import 'package:flutter/material.dart';

import '../core/theme/app_text.dart';
import '../core/utils/slot_time.dart';
import 'time_slot.dart';

/// Time slots grouped into morning and afternoon so the day is easy to scan.
class SlotPicker extends StatelessWidget {
  final List<String> slots;
  final String? selected;
  final bool Function(String slot) isUnavailable;
  final ValueChanged<String> onSelected;

  const SlotPicker({
    super.key,
    required this.slots,
    required this.selected,
    required this.isUnavailable,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final reference = DateTime(2000);

    final morning = slots
        .where((slot) => slotDateTime(reference, slot).hour < 12)
        .toList();
    final afternoon = slots
        .where((slot) => slotDateTime(reference, slot).hour >= 12)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (morning.isNotEmpty) _group('Morning', morning),
        if (morning.isNotEmpty && afternoon.isNotEmpty)
          const SizedBox(height: 20),
        if (afternoon.isNotEmpty) _group('Afternoon', afternoon),
      ],
    );
  }

  Widget _group(String title, List<String> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppText.caption),
        const SizedBox(height: 8),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          crossAxisCount: 3,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 2.6,
          children: [
            for (final slot in items)
              TimeSlot(
                time: slot,
                isSelected: selected == slot,
                isUnavailable: isUnavailable(slot),
                onTap: () => onSelected(slot),
              ),
          ],
        ),
      ],
    );
  }
}
