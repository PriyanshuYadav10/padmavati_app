/// Helpers for normalising phone numbers into WhatsApp-friendly format.
class PhoneUtils {
  PhoneUtils._();

  /// Default country code applied when a number has no leading '+'.
  /// India (91) — change to your primary market if needed.
  static const String defaultCountryCode = '91';

  /// Returns digits only with a country code, e.g. "919812345678".
  /// Returns null if the number is too short/invalid to message.
  static String? toWhatsAppNumber(String raw) {
    if (raw.trim().isEmpty) return null;

    final hasPlus = raw.trim().startsWith('+');
    var digits = raw.replaceAll(RegExp(r'[^\d]'), '');

    if (digits.length < 6) return null;

    if (!hasPlus) {
      // Local number without country code -> prepend default (only if it looks
      // like a national number, i.e. not already starting with the code).
      if (digits.length <= 10) {
        digits = '$defaultCountryCode$digits';
      }
    }
    return digits;
  }

  static bool isValid(String raw) => toWhatsAppNumber(raw) != null;
}
