import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppText {
  AppText._();

  static TextStyle _serif(
    double size,
    FontWeight weight, {
    double? height,
    double? spacing,
    Color color = AppColors.textPrimary,
  }) {
    return TextStyle(
      fontFamily: 'IBMPlexSerif',
      fontSize: size,
      fontWeight: weight,
      height: height,
      letterSpacing: spacing,
      color: color,
    );
  }

  static TextStyle _sans(
    double size,
    FontWeight weight, {
    double? height,
    double? spacing,
    Color color = AppColors.textPrimary,
  }) {
    return TextStyle(
      fontFamily: 'IBMPlexSans',
      fontSize: size,
      fontWeight: weight,
      height: height,
      letterSpacing: spacing,
      color: color,
    );
  }

  /// Screen headline.
  static TextStyle get display =>
      _serif(28, FontWeight.w600, height: 1.15, spacing: -0.4);

  /// Page and sheet titles.
  static TextStyle get title =>
      _serif(20, FontWeight.w600, height: 1.25, spacing: -0.2);

  /// Doctor names.
  static TextStyle get name => _serif(17, FontWeight.w600, height: 1.25);

  /// Large times and numbers.
  static TextStyle get figure => _serif(
    34,
    FontWeight.w500,
    height: 1.1,
    spacing: -0.5,
  ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  /// Section headings.
  static TextStyle get heading => _sans(15, FontWeight.w600, height: 1.3);

  static TextStyle get body => _sans(14, FontWeight.w400, height: 1.55);

  static TextStyle get bodySoft =>
      _sans(14, FontWeight.w400, height: 1.55, color: AppColors.textSecondary);

  /// Short UI labels and meta lines that need a little weight.
  static TextStyle get label => _sans(13.5, FontWeight.w500, height: 1.3);

  static TextStyle get caption =>
      _sans(12.5, FontWeight.w400, height: 1.4, color: AppColors.textSecondary);

  static TextStyle get button => _sans(15, FontWeight.w600);
}
