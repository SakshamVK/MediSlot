import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_colors.dart';

class TimeSlot extends StatelessWidget {
  final String time;
  final bool isSelected;

  /// True when the slot is taken or its time has already passed.
  final bool isUnavailable;
  final VoidCallback onTap;

  const TimeSlot({
    super.key,
    required this.time,
    required this.isSelected,
    required this.isUnavailable,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final background = isUnavailable
        ? AppColors.background
        : isSelected
        ? AppColors.primary
        : AppColors.surface;

    final foreground = isUnavailable
        ? AppColors.textSecondary
        : isSelected
        ? Colors.white
        : AppColors.textPrimary;

    return Semantics(
      button: true,
      enabled: !isUnavailable,
      selected: isSelected,
      label: isUnavailable ? '$time, unavailable' : time,
      child: InkWell(
        onTap: isUnavailable
            ? null
            : () {
                HapticFeedback.selectionClick();
                onTap(); // must be invoked, not just referenced
              },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 13),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Text(
            time,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: foreground,
              decoration: isUnavailable ? TextDecoration.lineThrough : null,
            ),
          ),
        ),
      ),
    );
  }
}
