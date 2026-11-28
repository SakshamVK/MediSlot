import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';

/// A week of dates that fits the screen without scrolling.
class DateStrip extends StatelessWidget {
  final List<DateTime> dates;
  final DateTime selected;
  final ValueChanged<DateTime> onSelected;

  const DateStrip({
    super.key,
    required this.dates,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();

    return Row(
      children: [
        for (final date in dates)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: _cell(date, today),
            ),
          ),
      ],
    );
  }

  Widget _cell(DateTime date, DateTime today) {
    final isSelected = DateUtils.isSameDay(date, selected);
    final isToday = DateUtils.isSameDay(date, today);

    return Semantics(
      button: true,
      selected: isSelected,
      label: DateFormat('EEEE d MMMM').format(date),
      onTap: () => onSelected(date),
      excludeSemantics: true,
      child: Material(
        color: isSelected ? AppColors.primary : AppColors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(
            color: isSelected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: InkWell(
          onTap: () => onSelected(date),
          child: SizedBox(
            height: 64,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  isToday ? 'Today' : DateFormat('EEE').format(date),
                  style: AppText.caption.copyWith(
                    fontSize: 11.5,
                    color: isSelected
                        ? Colors.white.withValues(alpha: 0.85)
                        : AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${date.day}',
                  style: AppText.heading.copyWith(
                    fontSize: 18,
                    color: isSelected ? Colors.white : AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
