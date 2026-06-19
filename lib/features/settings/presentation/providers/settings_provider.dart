import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/storage/local_storage.dart';
import '../../../../shared/models/app_settings.dart';

/// Manages local app settings: passcode enable/disable/change + message
/// templates. Everything is persisted on-device via [LocalStorage].
class SettingsNotifier extends Notifier<AppSettings> {
  LocalStorage get _storage => ref.read(localStorageProvider);

  @override
  AppSettings build() {
    return AppSettings(
      passcodeEnabled: _storage.getBool(AppConstants.kPasscodeEnabled),
      passcode: _storage.getString(AppConstants.kPasscodeValue),
      messageTemplates: _storage.getStringList(
        AppConstants.kMessageTemplates,
        defaultValue: AppConstants.defaultMessageTemplates,
      ),
    );
  }

  /// Enables the passcode and stores it locally.
  Future<void> enablePasscode(String passcode) async {
    await _storage.setBool(AppConstants.kPasscodeEnabled, true);
    await _storage.setString(AppConstants.kPasscodeValue, passcode);
    state = state.copyWith(passcodeEnabled: true, passcode: passcode);
  }

  /// Disables the passcode and removes it from storage.
  Future<void> disablePasscode() async {
    await _storage.setBool(AppConstants.kPasscodeEnabled, false);
    await _storage.remove(AppConstants.kPasscodeValue);
    state = state.copyWith(passcodeEnabled: false, clearPasscode: true);
  }

  Future<void> changePasscode(String newPasscode) => enablePasscode(newPasscode);

  bool verifyPasscode(String input) => state.passcode == input;

  Future<void> saveTemplates(List<String> templates) async {
    await _storage.setStringList(AppConstants.kMessageTemplates, templates);
    state = state.copyWith(messageTemplates: templates);
  }
}

final settingsProvider =
    NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);
