import 'package:flutter/material.dart';

/// Brand palette extracted from the Padmavati Bangles logo.
///
/// The logo is a pink lotus over a multi-colour wordmark on white. We use the
/// lotus pink as the primary brand colour, purple as secondary, and keep the
/// remaining wordmark colours as a celebratory accent set (used for tags,
/// avatars, chips, etc.).
class AppColors {
  AppColors._();

  // ---- Core brand ----
  /// Lotus pink — the "P" / flower. Primary brand colour.
  static const Color primary = Color(0xFFE6007E);
  static const Color primaryDark = Color(0xFFC10068);
  static const Color primaryLight = Color(0xFFFF5BA8);

  /// Purple — the "v". Secondary brand colour.
  static const Color secondary = Color(0xFF7B2CBF);
  static const Color secondaryLight = Color(0xFFB07CE0);

  /// Orange — the "d"/"ti". Tertiary accent.
  static const Color tertiary = Color(0xFFF47B20);

  // ---- Wordmark accent set (the rainbow letters) ----
  static const Color accentOrange = Color(0xFFF47B20);
  static const Color accentGreen = Color(0xFF7AC143);
  static const Color accentBlue = Color(0xFF2D6CDF);
  static const Color accentPurple = Color(0xFF7B2CBF);
  static const Color accentMagenta = Color(0xFFE6308A);
  static const Color accentTeal = Color(0xFF14A89C);

  /// Cycled to give contact avatars/tags varied brand colours.
  static const List<Color> accents = [
    primary,
    accentOrange,
    accentGreen,
    accentBlue,
    accentPurple,
    accentTeal,
    accentMagenta,
  ];

  // ---- Neutrals ----
  static const Color background = Color(0xFFFFFBFD); // barely-pink white
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceTint = Color(0xFFFFF4F9); // soft pink card tint
  static const Color border = Color(0xFFF0DCE7);

  static const Color textPrimary = Color(0xFF2B2B2B); // "bangles" black
  static const Color textSecondary = Color(0xFF6E6470);
  static const Color textHint = Color(0xFFA99FAD);

  // ---- Semantic ----
  static const Color success = Color(0xFF2E9E5B);
  static const Color whatsapp = Color(0xFF25D366);
  static const Color error = Color(0xFFE53935);

  // ---- Gradients ----
  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, secondary],
  );

  static const LinearGradient sunsetGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [tertiary, primary],
  );

  static const LinearGradient splashGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFFFFFF), Color(0xFFFFF0F7)],
  );

  /// Deterministic accent for a given key (e.g. contact name) so the same
  /// contact always gets the same colour.
  static Color accentFor(String key) {
    if (key.isEmpty) return primary;
    final hash = key.codeUnits.fold<int>(0, (a, b) => a + b);
    return accents[hash % accents.length];
  }
}
