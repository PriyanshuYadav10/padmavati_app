import 'package:url_launcher/url_launcher.dart';

import 'phone_utils.dart';

/// Result of attempting to message a batch of recipients.
class WhatsAppSendResult {
  WhatsAppSendResult({required this.sent, required this.invalid, required this.failed});

  final List<String> sent; // numbers a chat was opened for
  final List<String> invalid; // numbers that couldn't be normalised
  final List<String> failed; // numbers WhatsApp refused to open for
}

/// Opens WhatsApp chats prefilled with a message.
///
/// WhatsApp (and the OS) only allow opening one chat at a time via deep link,
/// so for multiple recipients we open them sequentially. Invalid numbers are
/// collected and reported back instead of throwing.
class WhatsAppHelper {
  WhatsAppHelper._();

  /// Opens a single chat. Returns true if a handler was launched.
  static Future<bool> sendToOne(String phone, String message) async {
    final number = PhoneUtils.toWhatsAppNumber(phone);
    if (number == null) return false;

    final uri = Uri.parse('https://wa.me/$number?text=${Uri.encodeComponent(message)}');
    if (await canLaunchUrl(uri)) {
      return launchUrl(uri, mode: LaunchMode.externalApplication);
    }
    return false;
  }

  /// Opens chats for each recipient one after another.
  static Future<WhatsAppSendResult> sendToMany(List<String> phones, String message) async {
    final sent = <String>[];
    final invalid = <String>[];
    final failed = <String>[];

    for (final phone in phones) {
      final number = PhoneUtils.toWhatsAppNumber(phone);
      if (number == null) {
        invalid.add(phone);
        continue;
      }
      final ok = await sendToOne(phone, message);
      if (ok) {
        sent.add(phone);
      } else {
        failed.add(phone);
      }
    }

    return WhatsAppSendResult(sent: sent, invalid: invalid, failed: failed);
  }
}
