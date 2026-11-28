import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';

/// Initials in a tinted square.
///
/// Used instead of stock photos: a made-up face next to a real doctor's
/// name misleads patients, and initials never fail to load.
class DoctorAvatar extends StatelessWidget {
  final String name;
  final double size;

  const DoctorAvatar({super.key, required this.name, this.size = 52});

  String get _initials {
    final cleaned = name.replaceFirst(
      RegExp(r'^dr\.?\s*', caseSensitive: false),
      '',
    );
    final parts = cleaned.trim().split(RegExp(r'\s+'));

    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();

    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(size * 0.24),
        ),
        child: Text(
          _initials,
          style: AppText.name.copyWith(
            fontSize: size * 0.36,
            color: AppColors.primary,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }
}
