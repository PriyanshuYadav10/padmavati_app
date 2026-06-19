import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Typography scale. We use Poppins (rounded, friendly) to echo the playful
/// hand-drawn logo wordmark. If fonts can't be fetched, Flutter falls back to
/// the platform default automatically.
class AppTypography {
  AppTypography._();

  static TextTheme get textTheme {
    final base = GoogleFonts.poppinsTextTheme();
    return base.copyWith(
      displayLarge: base.displayLarge?.copyWith(fontWeight: FontWeight.w700, color: AppColors.textPrimary),
      headlineMedium: base.headlineMedium?.copyWith(fontWeight: FontWeight.w700, color: AppColors.textPrimary),
      headlineSmall: base.headlineSmall?.copyWith(fontWeight: FontWeight.w600, color: AppColors.textPrimary),
      titleLarge: base.titleLarge?.copyWith(fontWeight: FontWeight.w600, color: AppColors.textPrimary),
      titleMedium: base.titleMedium?.copyWith(fontWeight: FontWeight.w600, color: AppColors.textPrimary),
      bodyLarge: base.bodyLarge?.copyWith(color: AppColors.textPrimary),
      bodyMedium: base.bodyMedium?.copyWith(color: AppColors.textSecondary),
      bodySmall: base.bodySmall?.copyWith(color: AppColors.textSecondary),
      labelLarge: base.labelLarge?.copyWith(fontWeight: FontWeight.w600),
    );
  }

  /// Brand wordmark style used in splash / headers.
  static TextStyle brandTitle({double fontSize = 28, Color? color}) => GoogleFonts.poppins(
        fontSize: fontSize,
        fontWeight: FontWeight.w800,
        color: color ?? AppColors.primary,
        letterSpacing: 0.5,
      );
}
