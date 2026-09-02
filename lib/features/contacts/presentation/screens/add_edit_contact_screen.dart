import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/phone_utils.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/models/contact.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/gradient_button.dart';
import '../providers/contact_providers.dart';

/// Add a new contact or edit an existing one. Pass [contact] to edit.
class AddEditContactScreen extends ConsumerStatefulWidget {
  const AddEditContactScreen({super.key, this.contact});

  final Contact? contact;

  bool get isEdit => contact != null;

  @override
  ConsumerState<AddEditContactScreen> createState() => _AddEditContactScreenState();
}

class _AddEditContactScreenState extends ConsumerState<AddEditContactScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _location;
  late final TextEditingController _city;
  late final TextEditingController _notes;
  late String _businessType;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final v = widget.contact;
    _name = TextEditingController(text: v?.name ?? '');
    _phone = TextEditingController(text: v?.phone ?? '');
    _location = TextEditingController(text: v?.location ?? '');
    _city = TextEditingController(text: v?.city ?? '');
    _notes = TextEditingController(text: v?.notes ?? '');
    _businessType = (v?.businessType.isNotEmpty ?? false) ? v!.businessType : AppConstants.businessTypes.first;
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _location.dispose();
    _city.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    // Store the number in canonical WhatsApp format (with country code) so it
    // matches the waId WhatsApp reports for replies — prevents a template sent
    // to "7357730549" and the reply from "917357730549" splitting into two chats.
    final normalizedPhone =
        PhoneUtils.toWhatsAppNumber(_phone.text) ?? _phone.text.trim();

    final contact = Contact(
      id: widget.contact?.id,
      name: _name.text,
      phone: normalizedPhone,
      location: _location.text,
      city: _city.text,
      businessType: _businessType,
      notes: _notes.text,
    );

    try {
      final notifier = ref.read(contactsProvider.notifier);
      if (widget.isEdit) {
        await notifier.edit(widget.contact!.id!, contact);
      } else {
        await notifier.add(contact);
      }
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.isEdit ? 'Contact updated' : 'Contact added')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppColors.error),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.isEdit ? 'Edit Contact' : 'Add Contact')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            AppTextField(
              controller: _name,
              label: 'Contact Name',
              hint: 'e.g. Shree Bangle House',
              icon: Icons.storefront_rounded,
              required: true,
              validator: Validators.name,
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _phone,
              label: 'Phone Number',
              hint: 'e.g. +91 98123 45678',
              icon: Icons.phone_rounded,
              required: true,
              keyboardType: TextInputType.phone,
              validator: Validators.phone,
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _location,
              label: 'Location / Area',
              hint: 'e.g. Johari Bazaar',
              icon: Icons.place_rounded,
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _city,
              label: 'City',
              hint: 'e.g. Jaipur',
              icon: Icons.location_city_rounded,
            ),
            const SizedBox(height: 16),
            _BusinessTypeField(
              value: _businessType,
              onChanged: (v) => setState(() => _businessType = v),
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _notes,
              label: 'Notes',
              hint: 'Any other details...',
              icon: Icons.notes_rounded,
              maxLines: 3,
            ),
            const SizedBox(height: 28),
            GradientButton(
              label: widget.isEdit ? 'Save Changes' : 'Add Contact',
              icon: Icons.check_rounded,
              loading: _saving,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}

class _BusinessTypeField extends StatelessWidget {
  const _BusinessTypeField({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Business Type', style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: value,
          decoration: const InputDecoration(prefixIcon: Icon(Icons.category_rounded, size: 20, color: AppColors.textHint)),
          items: AppConstants.businessTypes
              .map((t) => DropdownMenuItem(value: t, child: Text(t)))
              .toList(),
          onChanged: (v) => v != null ? onChanged(v) : null,
        ),
      ],
    );
  }
}
