import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

abstract final class AppTypography {
  static const String headingFont = 'Manrope';
  static const String bodyFont = 'DM Sans';

  static const TextTheme textTheme = TextTheme(
    headlineLarge: TextStyle(
      fontFamily: headingFont,
      fontSize: 28,
      fontWeight: FontWeight.w800,
      height: 1.2,
      color: AppColors.ink,
    ),
    headlineMedium: TextStyle(
      fontFamily: headingFont,
      fontSize: 22,
      fontWeight: FontWeight.w700,
      height: 1.25,
      color: AppColors.ink,
    ),
    headlineSmall: TextStyle(
      fontFamily: headingFont,
      fontSize: 18,
      fontWeight: FontWeight.w700,
      height: 1.3,
      color: AppColors.ink,
    ),
    titleMedium: TextStyle(
      fontFamily: headingFont,
      fontSize: 16,
      fontWeight: FontWeight.w600,
      height: 1.35,
      color: AppColors.ink,
    ),
    titleSmall: TextStyle(
      fontFamily: bodyFont,
      fontSize: 14,
      fontWeight: FontWeight.w600,
      height: 1.35,
      color: AppColors.ink,
    ),
    bodyLarge: TextStyle(
      fontFamily: bodyFont,
      fontSize: 15,
      fontWeight: FontWeight.w400,
      height: 1.45,
      color: AppColors.ink,
    ),
    bodyMedium: TextStyle(
      fontFamily: bodyFont,
      fontSize: 14,
      fontWeight: FontWeight.w400,
      height: 1.45,
      color: AppColors.ink,
    ),
    bodySmall: TextStyle(
      fontFamily: bodyFont,
      fontSize: 12,
      fontWeight: FontWeight.w400,
      height: 1.4,
      color: AppColors.mutedText,
    ),
    labelLarge: TextStyle(
      fontFamily: bodyFont,
      fontSize: 14,
      fontWeight: FontWeight.w600,
      color: AppColors.ink,
    ),
    labelMedium: TextStyle(
      fontFamily: bodyFont,
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: AppColors.mutedText,
    ),
    labelSmall: TextStyle(
      fontFamily: bodyFont,
      fontSize: 12,
      fontWeight: FontWeight.w500,
      color: AppColors.mutedText,
    ),
  );
}