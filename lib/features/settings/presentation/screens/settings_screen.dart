import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../passcode/presentation/passcode_screen.dart';
import '../providers/settings_provider.dart';
import '../widgets/message_templates_sheet.dart';

/// Settings: local passcode management + WhatsApp message templates.
/// No authentication / login — everything here is stored on-device.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _togglePasscode(BuildContext context, WidgetRef ref, bool enable) async {
    final notifier = ref.read(settingsProvider.notifier);
    if (enable) {
      final ok = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => const PasscodeScreen(mode: PasscodeMode.create)),
      );
      if (ok == true && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Passcode enabled')));
      }
    } else {
      await notifier.disablePasscode();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Passcode disabled')));
      }
    }
  }

  Future<void> _changePasscode(BuildContext context) async {
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const PasscodeScreen(mode: PasscodeMode.create)),
    );
    if (ok == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Passcode changed')));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SectionTitle('Security'),
          _SettingsCard(
            children: [
              SwitchListTile(
                value: settings.passcodeEnabled,
                activeThumbColor: AppColors.primary,
                contentPadding: EdgeInsets.zero,
                secondary: const _LeadingIcon(Icons.lock_rounded),
                title: const Text('App Passcode'),
                subtitle: Text(
                  settings.passcodeEnabled
                      ? 'Required each time the app opens'
                      : 'Lock the app with a ${AppConstants.passcodeLength}-digit code',
                ),
                onChanged: (v) => _togglePasscode(context, ref, v),
              ),
              if (settings.passcodeEnabled) ...[
                const Divider(height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const _LeadingIcon(Icons.password_rounded),
                  title: const Text('Change Passcode'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _changePasscode(context),
                ),
              ],
            ],
          ),
          const SizedBox(height: 20),
          _SectionTitle('WhatsApp'),
          _SettingsCard(
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const _LeadingIcon(Icons.message_rounded),
                title: const Text('Message Templates'),
                subtitle: Text('${settings.messageTemplates.length} saved'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => MessageTemplatesSheet.show(context),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _SectionTitle('About'),
          _SettingsCard(
            children: [
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: _LeadingIcon(Icons.info_outline_rounded),
                title: Text(AppConstants.appName),
                subtitle: Text('Version 1.0.0'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title.toUpperCase(),
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: AppColors.primary,
              letterSpacing: 1,
            ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Column(children: children),
      ),
    );
  }
}

class _LeadingIcon extends StatelessWidget {
  const _LeadingIcon(this.icon);
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(color: AppColors.surfaceTint, borderRadius: BorderRadius.circular(12)),
      child: Icon(icon, color: AppColors.primary, size: 20),
    );
  }
}
