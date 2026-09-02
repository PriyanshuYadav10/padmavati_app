import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/contact.dart';
import '../../../contacts/presentation/providers/contact_providers.dart';

/// Full-screen contact picker. Returns the chosen contacts, or null if cancelled.
/// [multi] toggles between multi-select (checkboxes) and single-tap select.
class ContactPicker extends ConsumerStatefulWidget {
  const ContactPicker({super.key, this.multi = true, this.title = 'Select contacts'});

  final bool multi;
  final String title;

  static Future<List<Contact>?> show(
    BuildContext context, {
    bool multi = true,
    String title = 'Select contacts',
  }) {
    return Navigator.of(context).push<List<Contact>>(
      MaterialPageRoute(builder: (_) => ContactPicker(multi: multi, title: title)),
    );
  }

  @override
  ConsumerState<ContactPicker> createState() => _ContactPickerState();
}

class _ContactPickerState extends ConsumerState<ContactPicker> {
  final _selected = <String>{}; // contact ids
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(contactsProvider).value ?? const [];
    final q = _query.trim().toLowerCase();
    final contacts =
        q.isEmpty ? all : all.where((c) => c.searchHaystack.contains(q)).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          if (widget.multi && _selected.isNotEmpty)
            TextButton(
              onPressed: () => _confirm(all),
              child: Text('Done (${_selected.length})',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(
                hintText: 'Search contacts…',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ),
          Expanded(
            child: contacts.isEmpty
                ? const Center(child: Text('No contacts found'))
                : ListView.builder(
                    itemCount: contacts.length,
                    itemBuilder: (_, i) {
                      final c = contacts[i];
                      final id = c.id ?? '';
                      final sel = _selected.contains(id);
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppColors.accentFor(c.name),
                          child: Text(
                            c.name.isNotEmpty ? c.name[0].toUpperCase() : '?',
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                        title: Text(c.name),
                        subtitle: Text(c.phone),
                        trailing: widget.multi
                            ? Checkbox(
                                value: sel,
                                onChanged: (_) => _toggle(id),
                                activeColor: AppColors.primary,
                              )
                            : null,
                        onTap: () {
                          if (widget.multi) {
                            _toggle(id);
                          } else {
                            Navigator.of(context).pop([c]);
                          }
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _toggle(String id) {
    setState(() {
      _selected.contains(id) ? _selected.remove(id) : _selected.add(id);
    });
  }

  void _confirm(List<Contact> all) {
    final chosen = all.where((c) => _selected.contains(c.id)).toList();
    Navigator.of(context).pop(chosen);
  }
}
