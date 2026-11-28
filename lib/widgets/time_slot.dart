import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';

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
    final Color background;
    final Color foreground;
    final Color outline;

    if (isUnavailable) {
      background = Colors.transparent;
      foreground = AppColors.textSecondary.withValues(alpha: 0.65);
      outline = AppColors.border;
    } else if (isSelected) {
      background = AppColors.primary;
      foreground = Colors.white;
      outline = AppColors.primary;
    } else {
      background = AppColors.surface;
      foreground = AppColors.textPrimary;
      outline = AppColors.border;
    }

    return Semantics(
      button: true,
      enabled: !isUnavailable,
      selected: isSelected,
      label: isUnavailable ? '$time, unavailable' : time,
      onTap: isUnavailable ? null : onTap,
      excludeSemantics: true,
      child: Material(
        color: background,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: outline),
        ),
        child: InkWell(
          onTap: isUnavailable
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  onTap();
                },
          child: Center(
            child: Text(
              time,
              style: AppText.label.copyWith(
                color: foreground,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                decoration: isUnavailable ? TextDecoration.lineThrough : null,
                decorationColor: foreground,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
