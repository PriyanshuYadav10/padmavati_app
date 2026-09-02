import 'package:dio/dio.dart';

import '../../../core/constants/api_constants.dart';

/// Raw HTTP access for the WhatsApp endpoints. Returns decoded JSON;
/// mapping to models happens in the repository.
class WaRemoteDataSource {
  WaRemoteDataSource(this._dio);

  final Dio _dio;

  Future<List<dynamic>> getConversations() async {
    final res = await _dio.get(ApiConstants.waConversations);
    return (res.data['data'] as List?) ?? const [];
  }

  /// Create (or fetch existing) a conversation for a phone number.
  Future<Map<String, dynamic>> createConversation({required String to, String? name}) async {
    final res = await _dio.post(ApiConstants.waConversations, data: {
      'to': to,
      if (name != null) 'name': name,
    });
    return res.data['data'] as Map<String, dynamic>;
  }

  /// Returns the raw response map so callers can read both `data` (messages)
  /// and `meta.conversation`.
  Future<Map<String, dynamic>> getMessages(
    int conversationId, {
    int after = 0,
    int limit = 200,
  }) async {
    final res = await _dio.get(
      ApiConstants.waMessages(conversationId),
      queryParameters: {'after': after, 'limit': limit},
    );
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> sendText({
    int? conversationId,
    String? to,
    required String text,
  }) async {
    final res = await _dio.post(ApiConstants.waSend, data: {
      if (conversationId != null) 'conversationId': conversationId,
      if (to != null) 'to': to,
      'text': text,
    });
    return res.data['data'] as Map<String, dynamic>;
  }

  /// Uploads a local file and sends it as media.
  Future<Map<String, dynamic>> sendMediaFile({
    int? conversationId,
    String? to,
    required String filePath,
    required String type, // image | document | video | audio
    String caption = '',
    String? filename,
  }) async {
    final form = FormData.fromMap({
      if (conversationId != null) 'conversationId': conversationId,
      if (to != null) 'to': to,
      'type': type,
      'caption': caption,
      'file': await MultipartFile.fromFile(filePath, filename: filename),
    });
    final res = await _dio.post(
      ApiConstants.waSendMedia,
      data: form,
      options: Options(contentType: 'multipart/form-data'),
    );
    return res.data['data'] as Map<String, dynamic>;
  }

  /// Resends an existing (already-uploaded) media, e.g. from the Gallery.
  Future<Map<String, dynamic>> sendMediaReuse({
    int? conversationId,
    String? to,
    required int reuseMediaId,
    String caption = '',
  }) async {
    final res = await _dio.post(ApiConstants.waSendMedia, data: {
      if (conversationId != null) 'conversationId': conversationId,
      if (to != null) 'to': to,
      'reuseMediaId': reuseMediaId,
      'caption': caption,
    });
    return res.data['data'] as Map<String, dynamic>;
  }

  Future<List<dynamic>> sendBulk({
    required List<String> to,
    String? text,
    Map<String, dynamic>? template,
  }) async {
    final res = await _dio.post(ApiConstants.waSendBulk, data: {
      'to': to,
      if (text != null) 'text': text,
      if (template != null) 'template': template,
    });
    return (res.data['data'] as List?) ?? const [];
  }

  /// Uploads an image (without sending) and returns its public URL, e.g. for a
  /// template's image header.
  Future<String> uploadImage(String filePath, {String? filename}) async {
    final form = FormData.fromMap({
      'file': await MultipartFile.fromFile(filePath, filename: filename),
    });
    final res = await _dio.post(
      ApiConstants.waUpload,
      data: form,
      options: Options(contentType: 'multipart/form-data'),
    );
    return res.data['data']['url'] as String;
  }

  Future<void> markRead(int conversationId) async {
    await _dio.post(ApiConstants.waMarkRead, data: {'conversationId': conversationId});
  }

  Future<void> deleteConversation(int id) async {
    await _dio.delete('${ApiConstants.waConversations}/$id');
  }

  Future<List<dynamic>> getGallery() async {
    final res = await _dio.get(ApiConstants.waGallery);
    return (res.data['data'] as List?) ?? const [];
  }

  Future<List<dynamic>> getTemplates() async {
    final res = await _dio.get(ApiConstants.waTemplates);
    return (res.data['data'] as List?) ?? const [];
  }

  Future<void> registerDevice(String token, {String platform = 'android'}) async {
    await _dio.post(ApiConstants.waDevice, data: {'token': token, 'platform': platform});
  }
}
