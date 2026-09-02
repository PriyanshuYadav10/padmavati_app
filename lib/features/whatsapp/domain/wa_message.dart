/// A single WhatsApp message (inbound or outbound) plus optional media.
class WaMessage {
  const WaMessage({
    required this.id,
    required this.conversationId,
    required this.direction,
    required this.type,
    this.waMessageId,
    this.body,
    this.media,
    this.status = 'sent',
    this.errorText,
    this.createdAt,
    this.waTimestamp,
  });

  final int id;
  final int conversationId;
  final String? waMessageId;

  /// 'in' (from the customer) or 'out' (from us).
  final String direction;

  /// text | image | document | audio | video | sticker | template | ...
  final String type;
  final String? body; // text content OR media caption
  final WaMedia? media;
  final String status; // pending | sent | delivered | read | failed
  final String? errorText;
  final DateTime? createdAt;
  final DateTime? waTimestamp;

  bool get isOutbound => direction == 'out';
  bool get isImage => type == 'image' || type == 'sticker';
  bool get isDocument => type == 'document';
  bool get isVideo => type == 'video';
  bool get isAudio => type == 'audio';
  bool get isMedia => media != null;
  bool get isFailed => status == 'failed';

  DateTime get timestamp => createdAt ?? waTimestamp ?? DateTime.now();

  factory WaMessage.fromJson(Map<String, dynamic> json) {
    return WaMessage(
      id: _int(json['id']),
      conversationId: _int(json['conversationId']),
      waMessageId: json['waMessageId']?.toString(),
      direction: json['direction']?.toString() ?? 'out',
      type: json['type']?.toString() ?? 'text',
      body: json['body']?.toString(),
      media: json['media'] is Map<String, dynamic>
          ? WaMedia.fromJson(json['media'] as Map<String, dynamic>)
          : null,
      status: json['status']?.toString() ?? 'sent',
      errorText: json['errorText']?.toString(),
      createdAt: _date(json['createdAt']),
      waTimestamp: _date(json['waTimestamp']),
    );
  }

  static int _int(dynamic v) => v is int ? v : int.tryParse('$v') ?? 0;
  static DateTime? _date(dynamic v) =>
      v == null ? null : DateTime.tryParse(v.toString())?.toLocal();
}

/// Media attached to a message; [url] points at the backend /uploads path.
class WaMedia {
  const WaMedia({
    required this.id,
    this.url,
    this.mimeType,
    this.filename,
    this.size,
  });

  final int id;
  final String? url;
  final String? mimeType;
  final String? filename;
  final int? size;

  factory WaMedia.fromJson(Map<String, dynamic> json) => WaMedia(
        id: json['id'] is int ? json['id'] as int : int.tryParse('${json['id']}') ?? 0,
        url: json['url']?.toString(),
        mimeType: json['mimeType']?.toString(),
        filename: json['filename']?.toString(),
        size: json['size'] is int ? json['size'] as int : int.tryParse('${json['size']}'),
      );
}
