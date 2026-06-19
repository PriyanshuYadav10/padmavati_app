import '../../core/constants/app_constants.dart';

/// Local app settings (passcode + message templates). Persisted on-device.
class AppSettings {
  const AppSettings({
    this.passcodeEnabled = false,
    this.passcode,
    this.messageTemplates = AppConstants.defaultMessageTemplates,
  });

  final bool passcodeEnabled;
  final String? passcode;
  final List<String> messageTemplates;

  AppSettings copyWith({
    bool? passcodeEnabled,
    String? passcode,
    bool clearPasscode = false,
    List<String>? messageTemplates,
  }) {
    return AppSettings(
      passcodeEnabled: passcodeEnabled ?? this.passcodeEnabled,
      passcode: clearPasscode ? null : (passcode ?? this.passcode),
      messageTemplates: messageTemplates ?? this.messageTemplates,
    );
  }
}
