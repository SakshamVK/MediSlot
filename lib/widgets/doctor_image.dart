import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Network photo with a loading indicator and an icon fallback on error.
class DoctorImage extends StatelessWidget {
  final String url;
  final double width;
  final double height;
  final double iconSize;

  const DoctorImage({
    super.key,
    required this.url,
    required this.width,
    required this.height,
    this.iconSize = 40,
  });

  @override
  Widget build(BuildContext context) {
    return Image.network(
      url,
      width: width,
      height: height,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;

        return _placeholder(
          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      },
      errorBuilder: (context, error, stackTrace) => _placeholder(
        Icon(Icons.person, size: iconSize, color: AppColors.primary),
      ),
    );
  }

  Widget _placeholder(Widget child) {
    return Container(
      width: width,
      height: height,
      color: AppColors.primaryLight,
      alignment: Alignment.center,
      child: child,
    );
  }
}
