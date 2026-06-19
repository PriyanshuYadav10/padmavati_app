import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/phone_utils.dart';
import '../../../../core/utils/whatsapp_helper.dart';
import '../../../../shared/models/vendor.dart';
import '../../../../shared/widgets/gradient_button.dart';
import '../../../settings/presentation/providers/settings_provider.dart';

/// Bottom sheet to compose and send a WhatsApp message to selected vendors.
class WhatsAppComposeSheet extends ConsumerStatefulWidget {
  const WhatsAppComposeSheet({super.key, required this.recipients});

  final List<Vendor> recipients;

  static Future<void> show(BuildContext context, List<Vendor> recipients) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => WhatsAppComposeSheet(recipients: recipients),
    );
  }

  @override
  ConsumerState<WhatsAppComposeSheet> createState() => _WhatsAppComposeSheetState();
}

class _WhatsAppComposeSheetState extends ConsumerState<WhatsAppComposeSheet> {
  final _controller = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  int get _invalidCount =>
      widget.recipients.where((v) => !PhoneUtils.isValid(v.phone)).length;

  Future<void> _send() async {
    final message = _controller.text.trim();
    if (message.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a message')),
      );
      return;
    }

    setState(() => _sending = true);
    final phones = widget.recipients.map((v) => v.phone).toList();
    final result = await WhatsAppHelper.sendToMany(phones, message);
    if (!mounted) return;
    setState(() => _sending = false);

    Navigator.of(context).pop();
    final parts = <String>['Opened ${result.sent.length} chat(s)'];
    if (result.invalid.isNotEmpty) parts.add('${result.invalid.length} invalid');
    if (result.failed.isNotEmpty) parts.add('${result.failed.length} failed');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(parts.join(' • '))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final templates = ref.watch(settingsProvider).messageTemplates;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(left: 20, right: 20, top: 16, bottom: bottomInset + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(Icons.chat_rounded, color: AppColors.whatsapp),
              const SizedBox(width: 8),
              Text('Send WhatsApp Message', style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'To ${widget.recipients.length} vendor(s)'
            '${_invalidCount > 0 ? ' • $_invalidCount invalid number(s) will be skipped' : ''}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: _invalidCount > 0 ? AppColors.error : AppColors.textSecondary,
                ),
          ),
          const SizedBox(height: 16),
          if (templates.isNotEmpty) ...[
            Text('Templates', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: templates.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) => ActionChip(
                  label: Text(
                    'Template ${i + 1}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  onPressed: () => _controller.text = templates[i],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          TextField(
            controller: _controller,
            maxLines: 4,
            decoration: const InputDecoration(hintText: 'Type your message...'),
          ),
          const SizedBox(height: 16),
          GradientButton(
            label: 'Send on WhatsApp',
            icon: Icons.send_rounded,
            loading: _sending,
            gradient: const LinearGradient(colors: [AppColors.whatsapp, Color(0xFF128C7E)]),
            onPressed: _send,
          ),
          const SizedBox(height: 6),
          Center(
            child: Text(
              'Chats open one at a time (WhatsApp limitation).',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textHint),
            ),
          ),
        ],
      ),
    );
  }
}
