import 'package:flutter/material.dart';

/// Path to the brand logo asset (lotus + "Padmavati bangles" wordmark).
const String kPadmavatiLogoAsset = 'assets/images/logo.png';

/// Brand logo for Padmavati Bangles — renders the real [kPadmavatiLogoAsset]
/// image. Used for full-brand moments like the splash screen.
class PadmavatiLogo extends StatelessWidget {
  const PadmavatiLogo({super.key, this.size = 96});

  /// Approximate visual size; the logo width is derived from this.
  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      kPadmavatiLogoAsset,
      width: size * 2.0,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
    );
  }
}

/// The brand logo constrained to a given [size] (height), for compact spots
/// like the home app bar.
class LotusMark extends StatelessWidget {
  const LotusMark({super.key, this.size = 96});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      kPadmavatiLogoAsset,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
    );
  }
}
