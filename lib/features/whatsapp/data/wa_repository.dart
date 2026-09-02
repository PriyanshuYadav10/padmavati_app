import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import '../domain/wa_conversation.dart';
import '../domain/wa_message.dart';
import '../domain/wa_template.dart';
import 'wa_remote_data_source.dart';

/// A page of messages plus the (refreshed) conversation they belong to.
class MessagePage {
  MessagePage({required this.messages, this.conversation});
  final List<WaMessage> messages;
  final WaConversation? conversation;
}

/// Result of a bulk send: one entry per recipient.
class BulkSendItem {
  BulkSendItem({required this.to, required this.ok, this.error});
  final String to;
  final bool ok;
  final String? error;
}

/// Maps raw WhatsApp API data to models and normalises errors to [ApiException].
class WaRepository {
  WaRepository(this._remote);

  final WaRemoteDataSource _remote;

  Future<List<WaConversation>> getConversations() => _guard(() async {
        final data = await _remote.getConversations();
        return data
            .map((e) => WaConversation.fromJson(e as Map<String, dynamic>))
            .toList();
      });

  Future<WaConversation> startConversation({required String to, String? name}) =>
      _guard(() async {
        final data = await _remote.createConversation(to: to, name: name);
        return WaConversation.fromJson(data);
      });

  Future<MessagePage> getMessages(int conversationId, {int after = 0}) =>
      _guard(() async {
        final res = await _remote.getMessages(conversationId, after: after);
        final list = (res['data'] as List?) ?? const [];
        final messages =
            list.map((e) => WaMessage.fromJson(e as Map<String, dynamic>)).toList();
        WaConversation? conv;
        final meta = res['meta'];
        if (meta is Map && meta['conversation'] is Map) {
          conv = WaConversation.fromJson(
              (meta['conversation'] as Map).cast<String, dynamic>());
        }
        return MessagePage(messages: messages, conversation: conv);
      });

  Future<WaMessage> sendText({int? conversationId, String? to, required String text}) =>
      _guard(() async {
        final data =
            await _remote.sendText(conversationId: conversationId, to: to, text: text);
        return WaMessage.fromJson(data);
      });

  Future<WaMessage> sendMediaFile({
    int? conversationId,
    String? to,
    required String filePath,
    required String type,
    String caption = '',
    String? filename,
  }) =>
      _guard(() async {
        final data = await _remote.sendMediaFile(
          conversationId: conversationId,
          to: to,
          filePath: filePath,
          type: type,
          caption: caption,
          filename: filename,
        );
        return WaMessage.fromJson(data);
      });

  Future<WaMessage> sendMediaReuse({
    int? conversationId,
    String? to,
    required int reuseMediaId,
    String caption = '',
  }) =>
      _guard(() async {
        final data = await _remote.sendMediaReuse(
          conversationId: conversationId,
          to: to,
          reuseMediaId: reuseMediaId,
          caption: caption,
        );
        return WaMessage.fromJson(data);
      });

  Future<List<BulkSendItem>> sendBulk({
    required List<String> to,
    String? text,
    Map<String, dynamic>? template,
  }) =>
      _guard(() async {
        final data = await _remote.sendBulk(to: to, text: text, template: template);
        return data
            .map((e) => BulkSendItem(
                  to: (e as Map)['to']?.toString() ?? '',
                  ok: e['ok'] == true,
                  error: e['error']?.toString(),
                ))
            .toList();
      });

  Future<String> uploadImage(String filePath, {String? filename}) =>
      _guard(() => _remote.uploadImage(filePath, filename: filename));

  Future<void> markRead(int conversationId) =>
      _guard(() => _remote.markRead(conversationId));

  Future<void> deleteConversation(int id) =>
      _guard(() => _remote.deleteConversation(id));

  Future<List<WaMessage>> getGallery() => _guard(() async {
        final data = await _remote.getGallery();
        return data
            .map((e) => WaMessage.fromJson(e as Map<String, dynamic>))
            .toList();
      });

  Future<List<WaTemplate>> getTemplates() => _guard(() async {
        final data = await _remote.getTemplates();
        return data
            .map((e) => WaTemplate.fromJson(e as Map<String, dynamic>))
            .toList();
      });

  Future<void> registerDevice(String token, {String platform = 'android'}) =>
      _guard(() => _remote.registerDevice(token, platform: platform));

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
