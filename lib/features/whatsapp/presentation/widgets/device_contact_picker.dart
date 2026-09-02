import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';

import '../../../../core/theme/app_colors.dart';

/// One selectable phone entry from the device address book.
class DeviceContactPick {
  const DeviceContactPick({required this.name, required this.phone});
  final String name;
  final String phone;
}

/// Picks a contact (and one of their phone numbers) from the phone's native
/// address book. Requests READ_CONTACTS permission on open.
class DeviceContactPicker extends StatefulWidget {
  const DeviceContactPicker({super.key});

  static Future<DeviceContactPick?> show(BuildContext context) {
    return Navigator.of(context).push<DeviceContactPick>(
      MaterialPageRoute(builder: (_) => const DeviceContactPicker()),
    );
  }

  @override
  State<DeviceContactPicker> createState() => _DeviceContactPickerState();
}

class _DeviceContactPickerState extends State<DeviceContactPicker> {
  bool _loading = true;
  bool _denied = false;
  String _query = '';
  List<_Entry> _entries = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _denied = false;
    });
    final granted = await FlutterContacts.requestPermission(readonly: true);
    if (!granted) {
      if (mounted) {
        setState(() {
          _loading = false;
          _denied = true;
        });
      }
      return;
    }
    final contacts = await FlutterContacts.getContacts(withProperties: true);
    final entries = <_Entry>[];
    for (final c in contacts) {
      for (final p in c.phones) {
        final number = p.number.trim();
        if (number.isEmpty) continue;
        entries.add(_Entry(name: c.displayName, phone: number));
      }
    }
    entries.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    if (mounted) {
      setState(() {
        _entries = entries;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? _entries
        : _entries
            .where((e) =>
                e.name.toLowerCase().contains(q) ||
                e.phone.replaceAll(RegExp(r'\s'), '').contains(q))
            .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('New chat')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _denied
              ? _PermissionDenied(onRetry: _load)
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: TextField(
                        onChanged: (v) => setState(() => _query = v),
                        decoration: const InputDecoration(
                          hintText: 'Search name or number…',
                          prefixIcon: Icon(Icons.search_rounded),
                        ),
                      ),
                    ),
                    Expanded(
                      child: filtered.isEmpty
                          ? const Center(child: Text('No contacts found'))
                          : ListView.builder(
                              itemCount: filtered.length,
                              itemBuilder: (_, i) {
                                final e = filtered[i];
                                return ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: AppColors.accentFor(e.name),
                                    child: Text(
                                      e.name.isNotEmpty ? e.name[0].toUpperCase() : '#',
                                      style: const TextStyle(color: Colors.white),
                                    ),
                                  ),
                                  title: Text(e.name.isEmpty ? e.phone : e.name),
                                  subtitle: Text(e.phone),
                                  onTap: () => Navigator.of(context)
                                      .pop(DeviceContactPick(name: e.name, phone: e.phone)),
                                );
                              },
                            ),
                    ),
                  ],
                ),
    );
  }
}

class _Entry {
  const _Entry({required this.name, required this.phone});
  final String name;
  final String phone;
}

class _PermissionDenied extends StatelessWidget {
  const _PermissionDenied({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.contacts_outlined, size: 48, color: AppColors.textHint),
            const SizedBox(height: 12),
            const Text(
              'Contacts permission is needed to start a chat from your phone contacts.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Grant permission'),
            ),
            const SizedBox(height: 8),
            const Text(
              'If you previously denied it, enable Contacts for this app in '
              'Android Settings → Apps → Padmavati Bangles → Permissions.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppColors.textHint),
            ),
          ],
        ),
      ),
    );
  }
}
