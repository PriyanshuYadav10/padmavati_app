/// App-wide constant values.
class AppConstants {
  AppConstants._();

  static const String appName = 'Padmavati Bangles';
  static const String appTagline = 'Contact Management';

  static const Duration splashDuration = Duration(seconds: 2);

  // Local storage keys
  static const String kPasscodeEnabled = 'passcode_enabled';
  static const String kPasscodeValue = 'passcode_value';
  static const String kMessageTemplates = 'message_templates';

  static const int passcodeLength = 4;

  static const List<String> defaultMessageTemplates = [
    'Hello! We have new bangle collections available. Would you like to place an order?',
    'Greetings from Padmavati Bangles! Please share your latest requirements.',
    'New stock has arrived. Reply to know more about wholesale rates.',
  ];

  static const List<String> businessTypes = [
    'Wholesale',
    'Retail',
    'Manufacturer',
    'Distributor',
    'Other',
  ];
}
